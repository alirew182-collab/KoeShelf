/// Сервер комнат KoeShelf: WebSocket + JSON, без базы и без сторонних пакетов.
///
/// Через сервер идут только команды, название материала и позиция. Файлы, видео и голос он не передаёт:
/// каждый участник открывает материал сам. Сообщения чата нигде не сохраняются.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const protocol = 1, maxMembers = 20;

/// В разговоре каждый связан с каждым напрямую: больше людей перегрузят связь телефона.
const maxTalkers = 6;

class RoomLimits {
  const RoomLimits({
    this.rooms = 500,
    this.message = 16 * 1024,
    this.perSecond = 12,
    this.badJoins = 10,
    this.hold = const Duration(seconds: 45),
    this.empty = const Duration(minutes: 1),
    this.enter = const Duration(seconds: 10),
    this.creates = 6,
    this.idle = const Duration(hours: 12),
    this.perAddress = 40,
  });

  /// Комнат на сервере, размер сообщения в байтах, сообщений в секунду от участника.
  final int rooms, message, perSecond;

  /// Неверных кодов в минуту с одного адреса.
  final int badJoins;

  /// Сколько ждать вернувшегося участника и сколько живёт пустая комната.
  final Duration hold, empty, idle;

  /// За сколько соединение должно войти в комнату и сколько комнат в минуту создаёт один адрес.
  final Duration enter;
  final int creates;

  /// Соединений с одного адреса.
  final int perAddress;
}

/// Канал связи с участником: сокет, ретранслятор или само приложение.
abstract class RoomLink {
  /// Откуда пришёл: по адресу считаются неверные коды и лимиты.
  String get address;

  /// Проверенный открытый ключ участника. По нему его узнают после обрыва и не пускают после исключения.
  String? get identity => null;

  /// Имя и право следить за порядком, если их назначает сервер сообщества, а не сам участник.
  String? get name => null;
  bool get power => false;

  /// Старшинство на сервере сообщества: старшего младший не исключит.
  int get rank => 0;

  /// Может ли писать в чат.
  bool get voice => true;
  void put(String s);
  void close(int code);
}

class _Member {
  _Member(this.id, this.token, this.name, [this.identity]);
  final String id, token;
  final String? identity;
  final joined = DateTime.now();
  String name, address = '';
  RoomSeat? link;
  int rank = 0;
  bool ready = false;

  /// Создатель: управляет комнатой, даже когда ведёт другой.
  bool maker = false;

  /// Наблюдатель: видит всё, но не пишет, не говорит и не ведёт.
  bool watch = false;

  /// Разговор: null — не участвует, false — слушает, true — микрофон включён.
  bool? mic;

  /// Показывает свой экран.
  bool screen = false;

  /// Где участник находится, словами: «страница 5 из 20».
  String at = '';
  Timer? gone;
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'online': link != null,
    'ready': ready,
    'at': at,
    'maker': maker,
    'watch': watch,
    'mic': link == null ? null : mic,
  };
}

class _Room {
  _Room(this.code, this.title, this.kind, this.limit, this.lang);
  String code, title, kind, lang;
  int limit;
  String _host = '';
  String get host => _host;

  /// Сайты прежнего ведущего новому не принадлежат.
  set host(String v) {
    if (v != _host) sources = const [];
    _host = v;
  }

  /// Ключ создателя: вернувшись в опустевшую комнату, он снова ведущий.
  late String owner;
  bool locked = false, chat = false;
  final members = <String, _Member>{};
  final banned = <String>{};

  /// Наблюдатели: выйти и войти снова недостаточно, чтобы вернуть себе голос.
  /// У входящего без своего ключа помним адрес: другого постоянного признака нет.
  final quiet = <String>{};

  /// Кто уже был здесь: их закрытая дверь пропускает обратно.
  final known = <String>{};
  Map<String, Object?>? content, pos;

  /// Сайты, с которых читает ведущий: участнику предложат подключить такие же.
  List<Map<String, Object?>> sources = const [];
  int? timer;
  Timer? closing;
  DateTime used = DateTime.now();
  Map<String, Object?> toJson() => {
    'code': code,
    'title': title,
    'kind': kind,
    'lang': lang,
    'limit': limit,
    'host': host,
    'locked': locked, //
    'chat': chat,
    'content': content,
    'sources': sources,
    'timer': timer,
    // Экран показывает только нынешний ведущий, пока он в разговоре: смена ведущего выключает показ сама.
    'screen': switch (members[host]) {
      final _Member m when m.screen && m.mic != null && m.link != null => host,
      _ => null,
    },
    'members': [for (final m in members.values) m.toJson()],
  };
}

/// Место одного соединения в сервере комнат.
class RoomSeat {
  RoomSeat._(this.link);
  final RoomLink link;
  _Room? room;
  _Member? me;
  double budget = 0;
  int strikes = 0;
  DateTime last = DateTime.now();
  Timer? deadline;
  bool get inside => room != null;
  void send(Map<String, Object?> m) => link.put(jsonEncode(m));
}

/// Правила комнат без сети: создание, вход, права, рассылка. Как доставить сообщение, решает [RoomLink].
class RoomHub {
  RoomHub(this.limits) {
    _sweep = Timer.periodic(const Duration(minutes: 1), (_) => _clean());
  }
  final RoomLimits limits;
  final _rooms = <String, _Room>{};
  final _seats = <RoomSeat>{};
  final _bad = <String, List<DateTime>>{}, _made = <String, List<DateTime>>{};
  final _rnd = Random.secure();
  late final Timer _sweep;

  int get rooms => _rooms.length;
  int get clients => _seats.length;

  /// Комнаты этого сервера создаёт только программа, на которой он запущен.
  bool ownOnly = false;

  RoomSeat connect(RoomLink link) {
    final c = RoomSeat._(link)..budget = limits.perSecond * 2;
    _seats.add(c);
    c.deadline = Timer(
      limits.enter,
      () => c.room == null ? _drop(c, 1008) : null,
    );
    return c;
  }

  void _drop(RoomSeat c, int code) {
    lost(c);
    c.link.close(code);
  }

  Future<void> stop() async {
    _sweep.cancel();
    for (final r in [..._rooms.values]) {
      _close(r, 'server');
    }
    for (final c in [..._seats]) {
      _drop(c, 1001);
    }
  }

  void _clean() {
    final now = DateTime.now();
    for (final m in [_bad, _made]) {
      m.removeWhere((_, l) => l.every((t) => now.difference(t).inMinutes >= 1));
    }
    for (final r in [..._rooms.values]) {
      if (now.difference(r.used) > limits.idle) _close(r, 'idle');
    }
  }

  /// Участник пропустил сообщения: состав и место ещё раз. [again] — он вошёл заново и не знает, кто он.
  void refresh(RoomSeat c, {bool again = false}) {
    final r = c.room, me = c.me;
    if (r == null || me == null) return;
    if (again) return _enter(c, r, me);
    c.send({'t': 'room', 'room': r.toJson()});
    if (r.pos != null) c.send({'t': 'pos', ...r.pos!});
  }

  /// Исключает участника по ключу: его убрали с сервера сообщества.
  void expel(String identity) {
    for (final r in [..._rooms.values]) {
      final x = r.members.values
          .where((m) => m.identity == identity)
          .firstOrNull;
      if (x != null) _kick(r, x);
    }
  }

  void _kick(_Room r, _Member x) {
    r.banned.addAll([x.token, ?x.identity]);
    x.link?.send({'t': 'kicked'});
    _remove(r, x);
  }

  static const _letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  String _code() {
    while (true) {
      final c = [
        for (var i = 0; i < 8; i++) _letters[_rnd.nextInt(_letters.length)],
      ].join();
      if (!_rooms.containsKey(c)) return c;
    }
  }

  String _token() =>
      [for (var i = 0; i < 32; i++) _rnd.nextInt(16).toRadixString(16)].join();

  static String _text(Object? v, int max, [String otherwise = '']) {
    final s = v is String
        ? v.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ').trim()
        : '';
    return s.isEmpty ? otherwise : (s.length > max ? s.substring(0, max) : s);
  }

  void _error(RoomSeat c, String code) {
    c.send({'t': 'error', 'code': code});
    // Случайная ошибка прощается, упрямый нарушитель отключается.
    if ({'rate', 'size', 'format', 'unknown'}.contains(code) &&
            ++c.strikes > 40 ||
        code == 'size')
      _drop(c, 1008);
  }

  static bool _num(Object? v, num max) =>
      v is num && v.isFinite && v >= 0 && v <= max;

  /// Материал комнаты: только известные поля. Всё остальное отбрасывается, глубоких структур не бывает.
  static Map<String, Object?>? _content(Object? v) =>
      v is Map &&
          const {'chapter', 'youtube', 'web', 'file'}.contains(v['type']) &&
          v['id'] is String &&
          (v['id'] as String).length <= 2048
      ? {'type': v['type'], 'id': v['id'], 'title': _text(v['title'], 200)}
      : null;

  /// Только имена и номера: ни адресов, ни настроек. Что из этого подключать, решает участник по своему списку.
  static List<Map<String, Object?>>? _sources(Object? v) => v is! List
      ? null
      : [
          for (final x in v.take(20))
            if (x is Map &&
                x['id'] is String &&
                RegExp(r'^\d{1,20}$').hasMatch(x['id'] as String) &&
                x['pkg'] is String &&
                RegExp(r'^[\w.]{3,100}$').hasMatch(x['pkg'] as String))
              {'id': x['id'], 'pkg': x['pkg'], 'name': _text(x['name'], 40)},
        ];

  static Map<String, Object?>? _place(Object? v) {
    if (v is! Map) return null;
    if (_num(v['page'], 1e6) && _num(v['part'] ?? 0, 1))
      return {'page': v['page'], 'part': v['part'] ?? 0};
    if (_num(v['time'], 1e6) && v['playing'] is bool && _num(v['rate'], 8)) {
      return {'time': v['time'], 'playing': v['playing'], 'rate': v['rate']};
    }
    return null;
  }

  /// Любое сообщение участника. Ошибка разбора стоит места ему, а не серверу.
  void message(RoomSeat c, Object? raw) {
    if (!_seats.contains(c)) return;
    try {
      _message(c, raw);
    } catch (_) {
      _drop(c, 1008);
    }
  }

  void _message(RoomSeat c, Object? raw) {
    // Ведро: короткие всплески допустимы, непрерывный поток — нет.
    final now = DateTime.now();
    c.budget = min(
      limits.perSecond * 2,
      c.budget +
          now.difference(c.last).inMilliseconds / 1000 * limits.perSecond,
    );
    c.last = now;
    if (c.budget < 1) return _error(c, 'rate');
    c.budget--;
    if (raw is! String || raw.length > limits.message) return _error(c, 'size');
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return _error(c, 'format');
    }
    final t = m['t'];
    if (t == 'ping') {
      if (m['c'] is! int) return _error(c, 'format');
      return c.send({
        't': 'pong',
        'c': m['c'],
        's': now.millisecondsSinceEpoch,
      });
    }
    final r = c.room, me = c.me;
    if (r == null || me == null) {
      return switch (t) {
        'create' => _create(c, m),
        'join' => _join(c, m),
        _ => _error(c, 'no-room'),
      };
    }
    r.used = now;
    final host = r.host == me.id;
    switch (t) {
      case 'leave':
        _remove(r, me);
      case 'name':
        me.name = c.link.name ?? _text(m['v'], 30, me.name);
        _update(r);
      case 'ready':
        me.ready = m['v'] == true;
        _update(r);
      case 'at':
        me.at = _text(m['v'], 60);
        _update(r);
      case 'react':
        if (me.watch) return _error(c, 'watch-only');
        final e = _text(m['v'], 8);
        if (e.isNotEmpty) _all(r, {'t': 'react', 'from': me.id, 'v': e});
      case 'chat':
        if (me.watch) return _error(c, 'watch-only');
        if (!r.chat || !c.link.voice) return _error(c, 'chat-off');
        final s = _text(m['v'], 500);
        if (s.isNotEmpty)
          _all(r, {'t': 'chat', 'from': me.id, 'name': me.name, 'v': s});
      case 'mic':
        final v = m['v'];
        if (v != null && (me.watch || !c.link.voice))
          return _error(c, 'watch-only');
        if (v != null &&
            me.mic == null &&
            r.members.values.where((x) => x.mic != null).length >= maxTalkers)
          return _error(c, 'call-full');
        me.mic = v is bool ? v : null;
        if (me.mic == null) me.screen = false;
        _update(r);
      case 'screen':
        if (m['v'] == true && (r.host != me.id || me.mic == null))
          return _error(c, 'not-host');
        me.screen = m['v'] == true;
        _update(r);
      case 'rtc':
        // Сервер только передаёт знакомство двух участников разговора. Сам звук идёт мимо него.
        final to = r.members[m['to']], v = m['v'];
        if (me.mic == null || to?.mic == null || to!.link == null) return;
        if (v is! Map ||
            !const {'offer', 'answer'}.contains(v['type']) ||
            v['sdp'] is! String)
          return _error(c, 'format');
        to.link!.send({
          't': 'rtc',
          'from': me.id,
          'v': {'type': v['type'], 'sdp': v['sdp']},
        });
      default:
        // Всё остальное — только ведущему и создателю. Проверка на сервере: чужой клиент её не обойдёт.
        const order = {'kick', 'close', 'lock', 'quiet'};
        const own = {...order, 'role', 'set', 'newcode'};
        if (!host &&
            !(c.link.power && order.contains(t)) &&
            !(me.maker && own.contains(t)))
          return _error(c, 'not-host');
        _command(c, r, me, '$t', m);
    }
  }

  void _command(
    RoomSeat c,
    _Room r,
    _Member me,
    String t,
    Map<String, dynamic> m,
  ) {
    final now = DateTime.now().millisecondsSinceEpoch;
    switch (t) {
      case 'pos':
        final v = _place(m['v']);
        if (v == null) return _error(c, 'format');
        r.pos = {'v': v, 'at': now};
        _all(r, {'t': 'pos', 'v': v, 'at': now}, except: me.id);
      case 'content':
        final v = _content(m['v']);
        if (v == null && m['v'] != null) return _error(c, 'format');
        r.content = v;
        r.pos = null;
        r.timer = null;
        for (final x in r.members.values) {
          x.ready = false;
        }
        _update(r);
      case 'sources':
        // Только нынешний ведущий: у создателя, который не ведёт, свои сайты.
        if (r.host != me.id) return _error(c, 'not-host');
        final v = _sources(m['v']);
        if (v == null) return _error(c, 'format');
        r.sources = v;
        _update(r);
      case 'check':
        for (final x in r.members.values) {
          x.ready = x.id == me.id;
        }
        _all(r, {'t': 'check'});
        _update(r);
      case 'timer':
        final s = m['v'];
        r.timer = s is int && s > 0 && s <= 3600 ? now + s * 1000 : null;
        _all(r, {'t': 'timer', 'until': r.timer});
      case 'lock':
        r.locked = m['v'] == true;
        _update(r);
      case 'set':
        if (m['chat'] is bool) r.chat = m['chat'] as bool;
        if (m['limit'] case final int l)
          r.limit = l.clamp(max(2, r.members.length), maxMembers);
        r.title = _text(m['title'], 80, r.title);
        _update(r);
      case 'role':
        if (!r.members.containsKey(m['id'])) return _error(c, 'no-member');
        r.host = m['id'] as String;
        _hush(r, r.members[r.host]!, false);
        _update(r);
      case 'quiet':
        final x = r.members[m['id']];
        if (x == null || x == me || x.maker || x.id == r.host)
          return _error(c, 'no-member');
        if ((x.link?.link.rank ?? x.rank) > c.link.rank)
          return _error(c, 'not-host');
        _hush(r, x, m['v'] == true);
        _update(r);
      case 'kick':
        final x = r.members[m['id']];
        if (x == null || x == me) return _error(c, 'no-member');
        // Сторожит порядок только над младшими, а ведущий не трогает тех, кто старше его.
        final mine = c.link.rank, his = x.link?.link.rank ?? x.rank;
        if (his > mine ||
            x.maker ||
            r.host != me.id && !me.maker && his == mine)
          return _error(c, 'not-host');
        _kick(r, x);
        // Без ключа участника исключённый вошёл бы снова по тому же коду.
        if (x.identity == null) _recode(r);
      case 'newcode':
        _recode(r);
      case 'close':
        _close(r, 'host');
      default:
        _error(c, 'unknown');
    }
  }

  /// Старое приглашение перестаёт действовать, участники остаются.
  void _hush(_Room r, _Member x, bool on) {
    x.watch = on;
    final key = x.identity ?? x.address;
    on ? r.quiet.add(key) : r.quiet.remove(key);
    if (on) {
      x.mic = null;
      x.screen = false;
    }
  }

  void _recode(_Room r) {
    _rooms.remove(r.code);
    r.code = _code();
    _rooms[r.code] = r;
    _update(r);
  }

  void _create(RoomSeat c, Map<String, dynamic> m) {
    if (_rooms.length >= limits.rooms) return _error(c, 'full-server');
    if (ownOnly && (c.link.address != '127.0.0.1' || _rooms.isNotEmpty))
      return _error(c, 'own-only');
    final made = _made[c.link.address] ??= [];
    made.removeWhere((t) => DateTime.now().difference(t).inMinutes >= 1);
    if (made.length >= limits.creates) return _error(c, 'wait');
    made.add(DateTime.now());
    final limit = m['limit'];
    final r = _Room(
      _code(),
      _text(m['title'], 80, 'KoeShelf'),
      const {'read', 'watch', 'listen', 'talk'}.contains(m['kind'])
          ? m['kind'] as String
          : 'talk',
      limit is int ? limit.clamp(2, maxMembers) : maxMembers,
      _text(m['lang'], 5, 'ru'),
    )..chat = m['chat'] == true;
    final me = _Member(
      _token().substring(0, 8),
      _token(),
      c.link.name ?? _text(m['name'], 30, 'Host'),
      c.link.identity,
    )..maker = true;
    r
      ..host = me.id
      ..owner = me.token
      ..known.add(me.token)
      ..members[me.id] = me;
    _rooms[r.code] = r;
    _enter(c, r, me);
  }

  void _join(RoomSeat c, Map<String, dynamic> m) {
    final token = m['token'], who = c.link.identity;
    // Свой ключ проверяется раньше счётчика ошибок: чужие неверные коды не мешают вернуться.
    // Код мог смениться, пока участника не было.
    for (final r in _rooms.values) {
      for (final x in r.members.values) {
        if (who != null
            ? x.identity == who
            : token is String && x.token == token)
          return _back(c, r, x);
      }
    }
    final bad = _bad[c.link.address] ??= [];
    bad.removeWhere((t) => DateTime.now().difference(t).inMinutes >= 1);
    if (bad.length >= limits.badJoins) return _error(c, 'wait');
    final r = _rooms[_text(m['code'], 12).toUpperCase()];
    if (r == null) {
      bad.add(DateTime.now());
      return _error(c, 'no-room');
    }
    final maker = token is String && token == r.owner;
    if (r.banned.contains(token) || r.banned.contains(who))
      return _error(c, 'kicked');
    if (r.locked &&
        !maker &&
        !r.known.contains(token) &&
        !r.known.contains(who))
      return _error(c, 'locked');
    if (r.members.length >= r.limit) return _error(c, 'full');
    final me = _Member(
      _token().substring(0, 8),
      maker ? r.owner : _token(),
      c.link.name ?? _text(m['name'], 30, 'Guest'),
      who,
    );
    me.maker = maker;
    me.watch = !maker && r.quiet.contains(who ?? c.link.address);
    r.members[me.id] = me;
    r.known.addAll([me.token, ?who]);
    if (maker) r.host = me.id;
    _enter(c, r, me);
  }

  void _back(RoomSeat c, _Room r, _Member me) {
    final old = me.link;
    if (old != null && old != c) {
      old
        ..room = null
        ..me = null;
      _seats.remove(old);
      old.link.close(1000);
    }
    _enter(c, r, me);
  }

  void _enter(RoomSeat c, _Room r, _Member me) {
    c.deadline?.cancel();
    me.gone?.cancel();
    r.closing?.cancel();
    me
      ..link = c
      ..address = c.link.address;
    c
      ..room = r
      ..me = me;
    r.used = DateTime.now();
    c.send({
      't': 'joined',
      'you': me.id,
      'token': me.token,
      'protocol': protocol,
      'room': r.toJson(),
      'pos': r.pos, //
      's': DateTime.now().millisecondsSinceEpoch,
    });
    _update(r, except: me.id);
  }

  /// Связь с участником пропала: место ждёт его [RoomLimits.hold].
  void lost(RoomSeat c) {
    c.deadline?.cancel();
    if (!_seats.remove(c)) return;
    final r = c.room, me = c.me;
    if (r == null || me == null || me.link != c) return;
    me.link = null;
    me.gone = Timer(limits.hold, () => _remove(r, me));
    _update(r);
  }

  void _remove(_Room r, _Member me) {
    me.gone?.cancel();
    me.link
      ?..room = null
      ..me = null;
    me.link = null;
    if (r.members.remove(me.id) == null) return;
    if (r.members.isEmpty) {
      r.closing = Timer(limits.empty, () => _close(r, 'empty'));
      return;
    }
    if (r.host == me.id) {
      // Роль уходит тому, кто в комнате дольше всех и сейчас на связи.
      final l = r.members.values.toList()
        ..sort((a, b) => a.joined.compareTo(b.joined));
      final next =
          l.where((x) => x.link != null && !x.watch).firstOrNull ??
          l.where((x) => !x.watch).firstOrNull ??
          l.where((x) => x.link != null).firstOrNull ??
          l.first;
      // Одни наблюдатели: вести больше некому, запрет теряет смысл.
      if (next.watch) _hush(r, next, false);
      r.host = next.id;
    }
    _update(r);
  }

  void _close(_Room r, String why) {
    r.closing?.cancel();
    _rooms.remove(r.code);
    _all(r, {'t': 'closed', 'why': why});
    for (final m in r.members.values) {
      m.gone?.cancel();
      m.link
        ?..room = null
        ..me = null;
    }
    r.members.clear();
  }

  void _update(_Room r, {String? except}) =>
      _all(r, {'t': 'room', 'room': r.toJson()}, except: except);

  void _all(_Room r, Map<String, Object?> m, {String? except}) {
    final s = jsonEncode(m);
    for (final x in [...r.members.values]) {
      if (x.id != except) x.link?.link.put(s);
    }
  }
}

class _Socket extends RoomLink {
  _Socket(this.ws, this.address);
  final WebSocket ws;
  @override
  final String address;
  @override
  void put(String s) {
    // Пока закрытие согласуется, readyState ещё «открыто», а писать уже нельзя.
    try {
      if (ws.readyState == WebSocket.open) ws.add(s);
    } on StateError {
      // Участник уже уходит.
    }
  }

  @override
  void close(int code) =>
      unawaited(ws.close(code).then((_) {}, onError: (Object _) {}));
}

/// Вход сервера: кто открыл соединение и молчит, отключается, а одному адресу достаётся ограниченное число
/// таких соединений.
class _Door extends Stream<Socket> implements ServerSocket {
  _Door(this._in, this._most, this._patience);
  final ServerSocket _in;
  final int? _most;
  final Duration _patience;
  final _silent = <String, Map<int, Timer>>{};

  /// Соединение прислало запрос: дальше за него отвечают лимиты комнат.
  void asked(HttpConnectionInfo? c) {
    if (c != null) _forget(c.remoteAddress.address, c.remotePort);
  }

  void _forget(String address, int port) {
    final l = _silent[address];
    l?.remove(port)?.cancel();
    if (l?.isEmpty ?? false) _silent.remove(address);
  }

  @override
  StreamSubscription<Socket> listen(
    void Function(Socket)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _in
      .where(_let)
      .listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );

  bool _let(Socket s) {
    final a = s.remoteAddress.address, port = s.remotePort;
    final l = _silent[a] ??= {};
    if (_most != null && l.length >= _most) {
      s.destroy();
      return false;
    }
    l[port]?.cancel();
    l[port] = Timer(_patience, () {
      _forget(a, port);
      s.destroy();
    });
    return true;
  }

  @override
  InternetAddress get address => _in.address;
  @override
  int get port => _in.port;
  @override
  Future<ServerSocket> close() {
    for (final l in _silent.values) {
      for (final t in l.values) {
        t.cancel();
      }
    }
    _silent.clear();
    return _in.close();
  }
}

/// Комнаты по WebSocket: отдельный сервер или устройство в домашней сети.
class RoomServer extends RoomHub {
  RoomServer._(this._http, super.limits, this.proxy);
  bool _warned = false;
  final HttpServer _http;

  /// За своим прокси адрес участника берётся из X-Forwarded-For. Иначе заголовку верить нельзя.
  final bool proxy;
  int get port => _http.port;

  static Future<RoomServer> start({
    Object? address,
    int port = 8787,
    RoomLimits limits = const RoomLimits(),
    bool proxy = false,
    Duration patience = const Duration(seconds: 10),
  }) async {
    final door = _Door(
      await ServerSocket.bind(address ?? InternetAddress.anyIPv4, port),
      // За прокси все соединения приходят с одного адреса, их считает он сам.
      proxy ? null : limits.perAddress * 4,
      patience,
    );
    final http = HttpServer.listenOn(door)..idleTimeout = patience;
    final s = RoomServer._(http, limits, proxy);
    http.listen((q) {
      door.asked(q.connectionInfo);
      if (!proxy && !s._warned && q.headers.value('x-forwarded-for') != null) {
        s._warned = true;
        stderr.writeln(
          'Запросы идут через прокси. Задайте TRUST_PROXY=1, иначе лимиты будут общими на всех.',
        );
      }
      s._request(q);
    }, onError: (Object _) {});
    return s;
  }

  @override
  Future<void> stop() async {
    await super.stop();
    await _http.close(force: true);
  }

  Future<void> _request(HttpRequest q) async {
    try {
      await _answer(q);
    } catch (_) {
      // Рукопожатие или ответ не удались — соединения нет, убирать нечего.
    }
  }

  Future<void> _answer(HttpRequest q) async {
    // Тело запроса комнатам не нужно, а недосланное держало бы соединение сколько угодно.
    if (q.contentLength > 0 || q.headers.chunkedTransferEncoding) {
      (await q.response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    if (q.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(q)) {
      final seen = q.connectionInfo?.remoteAddress.address ?? '';
      final address = proxy
          ? (q.headers.value('x-forwarded-for')?.split(',').last.trim() ?? seen)
          : seen;
      // Заголовок Origin ставит только браузер: чужая страница не должна подключаться от имени человека.
      final web = q.headers.value('origin') != null;
      if (web ||
          _seats.where((c) => c.link.address == address).length >=
              limits.perAddress) {
        q.response.statusCode = web
            ? HttpStatus.forbidden
            : HttpStatus.tooManyRequests;
        return q.response.close();
      }
      // Без сжатия крошечный пакет не развернётся в сотни мегабайт.
      final ws =
          await WebSocketTransformer.upgrade(
              q,
              compression: CompressionOptions.compressionOff,
            )
            ..pingInterval = const Duration(seconds: 15);
      final c = connect(_Socket(ws, address));
      ws.listen(
        (m) => message(c, m),
        onDone: () => lost(c),
        onError: (Object _) => lost(c),
      );
      return;
    }
    final r = q.response
      ..headers.contentType = ContentType('text', 'plain', charset: 'utf-8');
    if (q.uri.path == '/') {
      r.write('KoeShelf Rooms, protocol $protocol\n');
    } else if (q.uri.path.startsWith('/r/')) {
      r.write(
        'Приглашение в комнату KoeShelf. Скопируйте адрес этой страницы и вставьте его в приложении: Комнаты → Войти.\n'
        'KoeShelf room invitation. Copy the address of this page and paste it in the app: Rooms → Join.\n',
      );
    } else {
      r.statusCode = HttpStatus.notFound;
    }
    await r.close();
  }
}
