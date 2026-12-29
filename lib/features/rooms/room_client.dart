import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:koeshelf_rooms/rooms.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../extensions/extensions_repository.dart' show extensionsPossible;
import '../spaces/space.dart';
import '../spaces/space_room.dart';
import '../spaces/spaces.dart';
import 'room_pipe.dart';

final roomProvider = ChangeNotifierProvider<RoomClient>(RoomClient.new);

/// Экран, место в котором можно разделить с комнатой: читалка или плеер.
abstract interface class RoomTarget {
  /// Что открыто: по этому описанию материал откроет другой участник.
  Map<String, Object?> get content;

  /// Где мы: страница и доля в ней либо время и «играет».
  Map<String, Object?>? get position;

  /// Место словами, для списка участников.
  String get spot;
  Future<void> goTo(Map<String, dynamic> pos, double secondsAgo);
}

enum RoomMode { follow, free }

class RoomMember {
  RoomMember(Map<String, dynamic> j)
    : id = j['id'] as String,
      name = j['name'] as String,
      online = j['online'] as bool,
      ready = j['ready'] as bool,
      at = j['at'] as String,
      maker = j['maker'] == true,
      watch = j['watch'] == true,
      mic = j['mic'] as bool?;
  final String id, name, at;
  final bool online, ready;

  /// Создатель комнаты и наблюдатель, который только смотрит.
  final bool maker, watch;

  /// Разговор: null — не в нём, false — слушает, true — микрофон включён.
  final bool? mic;
}

/// Без шифрования комнату можно держать только дома: по дороге через интернет её код и роль ведущего видны чужим.
bool safeServer(Uri u) {
  if (u.isScheme('https') || u.isScheme('wss')) return true;
  final h = u.host.toLowerCase();
  if (h == 'localhost' || h.endsWith('.local')) return true;
  final a = InternetAddress.tryParse(h);
  if (a == null) return false;
  if (a.isLoopback || a.isLinkLocal) return true;
  final b = a.rawAddress;
  if (b.length == 16) return b[0] & 0xfe == 0xfc;
  return b[0] == 10 || b[0] == 192 && b[1] == 168 || b[0] == 172 && b[1] >= 16 && b[1] < 32;
}

/// Приглашение: адрес сервера и код. Понимает ссылку целиком, `host:port` + код и просто код.
({Uri? server, String code})? parseInvite(String s) {
  final t = s.trim();
  final u = Uri.tryParse(t);
  if (u != null &&
      u.host.isNotEmpty &&
      u.pathSegments.length >= 2 &&
      u.pathSegments[u.pathSegments.length - 2] == 'r') {
    return (
      server: u.replace(path: '', query: null).removeFragment(),
      code: u.pathSegments.last.toUpperCase(),
    );
  }
  final code = t.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^[A-Z2-9]{8}$').hasMatch(code) ? (server: null, code: code) : null;
}

Uri wsAddress(Uri server) =>
    server.replace(scheme: server.isScheme('https') || server.isScheme('wss') ? 'wss' : 'ws', path: '/ws');

/// Сайт, с которого читает ведущий.
typedef RoomSource = ({String id, String pkg, String name});

/// Комната: связь с сервером, состав, режим следования за ведущим.
class RoomClient extends ChangeNotifier {
  RoomClient(this._ref);
  final Ref _ref;

  RoomServer? _own;
  RoomPipe? _ws;
  Uri? server;

  /// Комната на своём сервере сообщества: через интернет, без адресов.
  Space? space;
  SpaceRoom? spaceRoom;
  SpaceRoomHost? _host;
  Future<RoomPipe> Function()? _dialer;
  String? _token, me;
  Timer? _again, _tick;
  int _tries = 0;
  bool connecting = false, _wanted = false;

  String code = '', title = '', kind = 'talk', host = '';
  int limit = maxMembers;

  /// Кто сейчас показывает свой экран.
  String? screen;
  bool locked = false, chat = false;
  List<RoomMember> members = const [];
  Map<String, dynamic>? content;
  DateTime? timer;
  RoomMode mode = RoomMode.follow;

  /// Сайты, которые участник согласился открывать вслед за ведущим в этой комнате.
  final sites = <String>{};

  /// С каких сайтов читает ведущий. Чужие слова: подключается только то, что есть в своём списке сайтов.
  List<RoomSource> sources = const [];

  /// Про какие сайты участника уже спросили: второй раз сами не спрашиваем.
  final asked = <String>{};

  /// Ведущий назвал свои сайты.
  final offered = StreamController<void>.broadcast();
  final messages = <({String name, String text})>[];

  /// Последнее место ведущего и поправка часов: у участников время на часах разное.
  ({Map<String, dynamic> v, int at})? _pos;
  int _shift = 0;
  int _best = 1 << 30;

  /// Коротко показать на экране: реакция, вход, ошибка.
  final notes = StreamController<String>.broadcast();

  /// Комната не пустила в разговор: микрофон не должен оставаться включённым.
  final refused = StreamController<String>.broadcast(sync: true);

  /// Ведущий открыл другой материал — оболочка приложения переходит к нему.
  final opened = StreamController<Map<String, dynamic>>.broadcast();

  /// Знакомство устройств для разговора.
  final signals = StreamController<Map<String, dynamic>>.broadcast();

  bool get inside => me != null;
  RoomMember? get mine => members.where((m) => m.id == me).firstOrNull;

  /// Создатель управляет комнатой, даже когда ведёт другой.
  bool get isMaker => mine?.maker ?? false;
  bool get online => _ws != null;
  bool get isHost => inside && host == me;
  bool get hosting => _own != null || _host != null;
  int get _now => DateTime.now().millisecondsSinceEpoch + _shift;
  Duration? get left {
    final d = timer?.difference(DateTime.fromMillisecondsSinceEpoch(_now));
    return d == null || d.isNegative ? null : d;
  }

  String get myName => _ref.read(settingsProvider).raw['room_name'] ?? tr('Читатель');

  /// Ссылка для приглашения. Для сервера на этом устройстве — адрес в домашней сети.
  String get invite => '${server!.replace(scheme: server!.scheme == 'wss' ? 'https' : 'http')}/r/$code'
      .replaceFirst(RegExp(r'(?<=[^:/])//r/'), '/r/');

  static Future<String> localAddress() async {
    final all = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final l = [
      for (final i in all)
        for (final a in i.addresses)
          if (!a.isLoopback && !a.isLinkLocal) a.address,
    ];
    bool home(String a) =>
        a.startsWith('192.168.') || a.startsWith('10.') || RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a);
    l.sort(
      (a, b) =>
          (a.startsWith('192.168.')
              ? 0
              : home(a)
              ? 1
              : 2) -
          (b.startsWith('192.168.')
              ? 0
              : home(b)
              ? 1
              : 2),
    );
    return l.firstOrNull ?? '127.0.0.1';
  }

  /// [on] — адрес своего сервера; null — сервером станет это устройство, для домашней сети.
  Future<void> create({
    Uri? on,
    required String title,
    required String kind,
    int limit = maxMembers,
    bool chat = false,
  }) async {
    await leave();
    var at = on;
    if (at == null) {
      try {
        _own = await RoomServer.start(port: 8787);
      } on SocketException {
        // Порт занят другой программой — берём любой свободный.
        _own = await RoomServer.start(port: 0);
      }
      _own!.ownOnly = true;
      at = Uri(scheme: 'http', host: await localAddress(), port: _own!.port);
    }
    await _connect(at, {
      't': 'create',
      'title': title,
      'kind': kind,
      'limit': limit,
      'chat': chat,
      'name': myName,
      'lang': lang, //
    });
  }

  Future<void> join(String invite, {Uri? on}) async {
    final i = parseInvite(invite);
    if (i == null) throw AppError(tr('Это не похоже на приглашение. Вставьте ссылку целиком.'));
    final at = i.server ?? on;
    if (at == null) {
      throw AppError(tr('Одного кода мало. Попросите друга прислать ссылку и вставьте её целиком.'));
    }
    await leave();
    await _connect(at, {'t': 'join', 'code': i.code, 'name': myName});
  }

  Completer<void>? _first;
  LiveRoom? _aim;

  Future<void> _connect(Uri at, Map<String, Object?> hello) async {
    if (space == null && !safeServer(at)) {
      throw AppError(
        tr('Адрес сервера должен начинаться с https://. Без шифрования можно только в домашней сети.'),
      );
    }
    server = at;
    _wanted = true;
    final first = _first = Completer<void>();
    unawaited(first.future.catchError((Object _) {}));
    try {
      await _dial(hello);
      await first.future.timeout(Duration(seconds: space == null ? 10 : 20));
    } catch (e) {
      final far = space != null, s = space, aim = _aim;
      await leave();
      // Ведущий молчит: в следующий раз комната откроется на этом устройстве.
      if (far && aim != null && e is! AppError) s!.silent(aim);
      if (e is AppError) rethrow;
      throw AppError(
        far
            ? tr(
                'Устройство, на котором открыта комната, не отвечает. Попробуйте ещё раз или откройте комнату сами.',
              )
            : tr('Сервер комнаты не отвечает. Проверьте адрес и что вы в одной сети.'),
      );
    }
  }

  /// Войти в комнату сервера. Если она ни у кого не открыта — открыть её на этом устройстве.
  Future<void> enter(Space s, SpaceRoom room) async {
    await leave();
    // Только что приняли: новый список участников приходит на миг позже разрешения.
    for (var i = 0; i < 50 && s.active && s.doc!.member(s.me) == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final hub = _ref.read(spacesProvider), live = s.liveIn(room.id);
    space = s;
    spaceRoom = room;
    _aim = null;
    (_hub = hub).addListener(_still);
    if (live != null && live.host != s.me) {
      _dialer = () async {
        final now = _aim = s.liveIn(room.id) ?? live;
        if (now.host == s.me || !s.online) throw const SocketException('offline');
        return SpaceRoomPipe(s, now);
      };
      return _connect(Uri(), {'t': 'join', 'name': myName});
    }
    if (!canStart(s.role, s.doc!)) {
      space = spaceRoom = null;
      _hub?.removeListener(_still);
      _hub = null;
      throw AppError(tr('Комната ещё не открыта. Её может открыть модератор.'));
    }
    // Сервер только что создан или приложение только что открыто: связь появляется через секунду-другую.
    if (!s.online) {
      connecting = true;
      notifyListeners();
      for (var i = 0; i < 50 && !s.online; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      connecting = false;
      notifyListeners();
    }
    if (!s.online) {
      space = spaceRoom = null;
      _hub?.removeListener(_still);
      _hub = null;
      throw AppError(tr('Нет связи с интернетом. Комната откроется, когда связь появится.'));
    }
    final h = _host = SpaceRoomHost(hub, s, room);
    _dialer = () async => h.start();
    await _connect(Uri(), {
      't': 'create',
      'title': room.title,
      'kind': room.kind,
      'limit': room.limit,
      'chat': room.chat && s.doc!.chat,
      'name': myName,
      'lang': lang, //
    });
    h.announce();
  }

  Future<void> _dial(Map<String, Object?> hello) async {
    connecting = true;
    notifyListeners();
    final RoomPipe ws;
    try {
      // Своему серверу не нужен адрес в сети: он на этом же устройстве.
      ws =
          await (_dialer?.call() ??
              SocketPipe.dial(
                _own == null ? wsAddress(server!) : Uri.parse('ws://127.0.0.1:${_own!.port}/ws'),
              ));
    } finally {
      connecting = false;
    }
    if (!_wanted) return ws.close();
    _ws = ws;
    ws.incoming.listen(
      (m) => _ws == ws ? _message(m) : null,
      onDone: () => _lost(ws),
      onError: (Object _) => _lost(ws),
    );
    send(hello);
    _best = 1 << 30;
    // Через ретранслятор каждое сообщение дороже: для поправки часов хватает двух.
    for (var i = 0; i < (_dialer == null ? 4 : 2); i++) {
      Timer(Duration(milliseconds: 150 + i * 400), _ping);
    }
  }

  void _ping() => send({'t': 'ping', 'c': DateTime.now().millisecondsSinceEpoch});

  void send(Map<String, Object?> m) {
    if (_ws?.open ?? false) _ws!.add(jsonEncode(m));
  }

  void _lost(RoomPipe ws) {
    if (_ws != ws) return;
    _ws = null;
    notifyListeners();
    if (_wanted && _token != null) _retry();
  }

  /// Связь пропала: возвращаемся на то же место, паузы растут до 10 секунд.
  void _retry() {
    _again?.cancel();
    // Хозяин комнаты пропал: ждать бесконечно незачем, комнату может открыть любой.
    if (space != null && _tries >= 6) {
      notes.add(
        tr('Устройство, на котором была открыта комната, пропало из сети. Откройте её заново на сервере.'),
      );
      unawaited(leave());
      return;
    }
    final wait = [1, 2, 4, 7, 10][_tries.clamp(0, 4)];
    _tries++;
    _again = Timer(Duration(seconds: wait), () async {
      try {
        await _dial({'t': 'join', 'code': code, 'token': _token, 'name': myName});
      } catch (_) {
        if (_wanted) _retry();
      }
    });
  }

  static String _why(String code) => switch (code) {
    'no-room' => tr('Такой комнаты нет. Возможно, её закрыли или сменили код.'),
    'locked' => tr('Ведущий закрыл вход в комнату.'),
    'full' => tr('В комнате нет мест.'),
    'kicked' => tr('Ведущий исключил вас из этой комнаты.'),
    'wait' => tr('Слишком много неверных кодов. Подождите минуту.'),
    'full-server' => tr('Сервер занят: комнат слишком много.'),
    'chat-off' => tr('Чат здесь выключен или закрыт для гостей.'),
    'not-host' => tr('Это может делать только ведущий.'),
    'watch-only' => tr('Вы наблюдатель: можно смотреть, но не писать и не говорить.'),
    'call-full' => tr('В разговоре уже шесть человек, больше не помещается.'),
    'rate' => tr('Слишком много действий подряд.'),
    _ => tr('Сервер отклонил действие: {0}', [code]),
  };

  void _message(Object? raw) {
    final Map<String, dynamic> m;
    try {
      m = jsonDecode('$raw') as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (m['t']) {
      case 'joined':
        me = m['you'] as String;
        _token = m['token'] as String;
        _tries = 0;
        _told = null;
        _room(m['room'] as Map<String, dynamic>);
        // Ведущий мог открыть другое, пока связи не было.
        share();
        if (m['pos'] case final Map<String, dynamic> p) {
          _pos = (v: p['v'] as Map<String, dynamic>, at: p['at'] as int);
          unawaited(_follow());
        }
        _tick ??= Timer.periodic(const Duration(seconds: 1), (_) => _second());
        if (_first?.isCompleted == false) _first!.complete();
      case 'room':
        _room(m['room'] as Map<String, dynamic>);
      case 'pos':
        _pos = (v: m['v'] as Map<String, dynamic>, at: m['at'] as int);
        unawaited(_follow());
      case 'pong':
        // Самый быстрый ответ даёт самую точную поправку.
        final now = DateTime.now().millisecondsSinceEpoch, trip = now - (m['c'] as int);
        if (trip < _best) {
          _best = trip;
          _shift = (m['s'] as int) + trip ~/ 2 - now;
        }
      case 'check':
        notes.add(tr('Проверка готовности: отметьтесь в комнате.'));
      case 'timer':
        final t = m['until'] as int?;
        timer = t == null ? null : DateTime.fromMillisecondsSinceEpoch(t);
      case 'rtc':
        signals.add(m);
        return;
      case 'react':
        notes.add('${_name(m['from'])} ${m['v']}');
      case 'chat':
        messages.add((name: m['name'] as String, text: m['v'] as String));
        if (messages.length > 200) messages.removeAt(0);
      case 'kicked':
        notes.add(_why('kicked'));
        unawaited(leave());
      case 'closed':
        notes.add(tr('Комната закрыта.'));
        unawaited(leave());
      case 'error':
        final e = m['code'] as String;
        if (_first?.isCompleted == false) {
          _first!.completeError(AppError(_why(e)));
        } else {
          if (e != 'rate') notes.add(_why(e));
          if ({'call-full', 'watch-only'}.contains(e)) refused.add(e);
          if (me != null && _tries > 0 && {'no-room', 'kicked', 'full', 'locked'}.contains(e)) {
            unawaited(leave());
          }
        }
    }
    notifyListeners();
  }

  String _name(Object? id) => members.where((m) => m.id == id).firstOrNull?.name ?? '';

  void _room(Map<String, dynamic> r) {
    final old = {for (final m in members) m.id: m.name}, was = host;
    code = r['code'] as String;
    _host?.code = code;
    title = r['title'] as String;
    kind = r['kind'] as String;
    host = r['host'] as String;
    limit = r['limit'] as int;
    screen = r['screen'] as String?;
    locked = r['locked'] as bool;
    chat = r['chat'] as bool;
    final t = r['timer'] as int?;
    timer = t == null ? null : DateTime.fromMillisecondsSinceEpoch(t);
    members = [for (final m in r['members'] as List) RoomMember(m as Map<String, dynamic>)];
    if (old.isNotEmpty) {
      for (final m in members) {
        if (!old.containsKey(m.id)) notes.add(tr('{0}: в комнате', [m.name]));
      }
      if (was != host) {
        notes.add(isHost ? tr('Теперь ведущий — вы.') : tr('Ведущий теперь {0}.', [_name(host)]));
      }
    }
    final h = _host;
    if (h != null) {
      final what = (r['content'] as Map?)?['title'] as String? ?? '',
          n = members.where((m) => m.online).length;
      if (what != h.title || n != h.people) {
        h
          ..title = what
          ..people = n
          ..announce();
      }
    }
    if (was != host) _told = null;
    // Комната на старой версии приложения этого не умеет и посчитала бы сообщение ошибкой.
    _names = r['sources'] is List;
    final had = sources;
    sources = [
      if (r['sources'] case final List l)
        for (final x in l) (id: '${x['id']}', pkg: '${x['pkg']}', name: '${x['name']}'),
    ];
    if (!isHost && sources.isNotEmpty && !listEquals(had, sources)) offered.add(null);
    unawaited(_tellSources());
    final c = r['content'] as Map<String, dynamic>?;
    final changed = jsonEncode(c) != jsonEncode(content);
    content = c;
    if (changed) {
      _pos = null;
      if (c != null && !isHost && mode == RoomMode.follow) opened.add(c);
    }
  }

  bool _names = false;
  List<Object>? _told;

  /// Участники видят названия сайтов ведущего, чтобы подключить такие же. Сайты 18+ не называем.
  Future<void> _tellSources() async {
    if (!isHost || !_names || !online || !extensionsPossible) return;
    final all = await _ref.read(extensionsProvider).load();
    if (!isHost || !online || identical(all, _told)) return;
    final first = _told == null;
    _told = all;
    final v = [
      for (final s in all)
        if (!s.adult && s.pkg.isNotEmpty) {'id': s.id, 'pkg': s.pkg, 'name': s.name},
    ].take(20).toList();
    if (first && v.isEmpty && sources.isEmpty) return;
    send({'t': 'sources', 'v': v});
  }

  // ---------- Место ----------

  RoomTarget? target;

  void attach(RoomTarget t) {
    target = t;
    if (!inside) return;
    if (isHost) {
      share();
    } else {
      unawaited(_follow());
    }
  }

  void detach(RoomTarget t) {
    if (target == t) target = null;
  }

  static bool same(Map<String, Object?>? a, Map<String, Object?>? b) =>
      a != null && b != null && a['type'] == b['type'] && _bare(a['id']) == _bare(b['id']);

  /// Глава сайта — это сайт и её адрес. Название манги и язык у участников бывают свои.
  static Object? _bare(Object? id) {
    if (id is! String || !id.startsWith('ext:')) return id;
    final u = Uri.tryParse(id), chapter = u?.queryParameters['c'];
    return chapter == null ? id : '${u!.host} $chapter';
  }

  /// Ведущий показывает комнате то, что у него открыто.
  void share() {
    final t = target;
    if (t == null || !isHost || same(t.content, content)) return;
    _sent = null;
    send({'t': 'content', 'v': t.content});
  }

  String? _sent, _place;
  int _quiet = 0;

  void _second() {
    if (timer != null) notifyListeners();
    unawaited(_tellSources());
    final t = target;
    if (t == null || !online) return;
    if (t.spot != _place) send({'t': 'at', 'v': _place = t.spot});
    if (!isHost || !same(t.content, content)) return;
    final p = t.position;
    if (p == null) return;
    final now = jsonEncode(p);
    // Во время просмотра время шлём каждые 3 секунды, в чтении — только когда место сменилось.
    final due = p['playing'] == true ? ++_quiet >= 3 || _jumped(p) : now != _sent;
    if (!due) return;
    _quiet = 0;
    _sent = now;
    _lastSent = (p, DateTime.now());
    send({'t': 'pos', 'v': p});
  }

  (Map<String, Object?>, DateTime)? _lastSent;

  /// Перемотка или пауза: сообщить сразу, не дожидаясь трёх секунд.
  bool _jumped(Map<String, Object?> p) {
    final l = _lastSent;
    if (l == null || l.$1['playing'] != true) return true;
    final expect =
        (l.$1['time']! as num) +
        DateTime.now().difference(l.$2).inMilliseconds / 1000 * (l.$1['rate']! as num);
    return ((p['time']! as num) - expect).abs() > 1.5 || p['rate'] != l.$1['rate'];
  }

  Future<void> _follow({bool force = false}) async {
    final t = target, p = _pos;
    if (t == null || p == null || isHost || !force && mode != RoomMode.follow || !same(t.content, content)) {
      return;
    }
    await t.goTo(p.v, ((_now - p.at) / 1000).clamp(0, 86400).toDouble());
  }

  void setMode(RoomMode m) {
    mode = m;
    notifyListeners();
    if (m == RoomMode.follow) resync();
  }

  /// «Синхронизировать»: открыть то же, что у ведущего, и перейти к его месту.
  void resync() {
    if (content != null && !same(target?.content, content)) {
      opened.add(content!);
    } else {
      unawaited(_follow(force: true));
    }
  }

  SpacesHub? _hub;

  /// Сервер или саму комнату удалили: оставаться в ней не с кем и незачем.
  void _still() {
    final s = space, room = spaceRoom;
    if (s == null || room == null) return;
    final gone = s.doc?.gone ?? false;
    if (s.active && s.doc!.rooms.any((x) => x.id == room.id)) return;
    // Об удалении всего сервера участнику уже сказано.
    if (!gone || s.mine) notes.add(tr('Комната закрыта.'));
    unawaited(leave());
  }

  Future<void> leave() async {
    _hub?.removeListener(_still);
    _hub = null;
    _wanted = false;
    _again?.cancel();
    _tick?.cancel();
    _tick = null;
    send({'t': 'leave'});
    final ws = _ws;
    _ws = null;
    unawaited(ws?.close());
    final own = _own, host_ = _host;
    _own = null;
    _host = null;
    _dialer = null;
    space = null;
    spaceRoom = null;
    me = _token = null;
    members = const [];
    content = null;
    timer = null;
    _pos = null;
    _place = null;
    _tries = 0;
    mode = RoomMode.follow;
    messages.clear();
    sites.clear();
    sources = const [];
    _told = null;
    asked.clear();
    notifyListeners();
    await own?.stop();
    await host_?.stop();
  }

  @override
  void dispose() {
    _hub?.removeListener(_still);
    _wanted = false;
    _again?.cancel();
    _tick?.cancel();
    unawaited(_ws?.close());
    unawaited(_own?.stop());
    unawaited(_host?.stop());
    unawaited(notes.close());
    unawaited(signals.close());
    unawaited(opened.close());
    unawaited(offered.close());
    super.dispose();
  }
}
