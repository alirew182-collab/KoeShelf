import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart' show Hmac, Pbkdf2, SecretKey;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:path/path.dart' as p;

import '../../core/app_dir.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import 'nostr.dart';
import 'space.dart';

final spacesProvider = ChangeNotifierProvider<SpacesHub>((ref) => SpacesHub());

/// Открытые ретрансляторы. Работают даром и без обещаний, поэтому их несколько и список можно сменить.
const defaultRelays = ['wss://nos.lol', 'wss://relay.primal.net', 'wss://nostr.mom', 'wss://offchain.pub'];

const _stored = 30078, _day = 86400;

/// Открытая сейчас комната: объявление от устройства, на котором она живёт.
class LiveRoom {
  LiveRoom(this.room, this.host, this.hostName, this.topic, this.people, this.title, this.since, this.seen);
  final String room, host, hostName, topic, title;
  final int people, since;
  final DateTime seen;

  /// Когда это устройство увидело комнату впервые.
  DateTime first = DateTime.now();
}

/// Сервер на этом устройстве: свой или чужой, в который мы вошли.
class Space {
  Space({required this.id, required this.secretKey, required this.me, required this.relays, this.desk});
  final String id;

  /// Ключ этого устройства для этого сервера. В других серверах он другой, связать их нельзя.
  final String secretKey, me;
  List<String> relays;
  OwnerDesk? desk;
  SpaceDoc? _doc;
  List<int>? _key;
  int _epoch = 0;

  /// `ok`, `asked` — заявка ушла, `wait` — ждёт решения, остальное — причина отказа.
  String status = 'asked';
  String? invite, myName;
  int _at = 0, _publishedAt = 0, _liveAt = 0, _sentAt = 0;
  bool dirty = false;

  /// Выполненные команды по отправителям и граница, раньше которой ничего не принимается: повтор старой
  /// просьбы вернул бы снятую роль.
  final _done = <String, Map<String, int>>{};
  final _floor = <String, int>{};
  int _from = 0;
  final _asks = <String, List<DateTime>>{};
  bool _busy = false, _again = false;
  DateTime? _due;
  Map<String, dynamic>? _staff;

  /// Ответы владельца на наши команды и команды, на которые ответа ещё нет.
  final waiting = <String, String>{};
  final answers = <String, Map<String, String>>{};
  final live = <String, LiveRoom>{};
  final _regrant = <String>{};
  RelayPool? _pool;
  final _inbox = <NostrEvent>[], _held = <NostrEvent>[];
  final _roleAt = <String, int>{};
  DateTime? _inboxFrom;
  Timer? _sort, _again2;
  RelayPool? get pool => _pool;
  Timer? _flush;

  /// Документ под ключом, которого у нас ещё нет.
  NostrEvent? _wrapped;
  DateTime? _hello;

  bool get mine => desk != null;
  SpaceDoc? get doc => desk?.doc ?? _doc;
  List<int>? get key => desk?.key ?? _key;
  int get epoch => desk?.epoch ?? _epoch;
  bool get online => (_pool?.connected ?? 0) > 0;
  bool get active => status == 'ok' && doc != null && !doc!.gone;
  Role get role => doc?.member(me)?.role ?? Role.guest;
  bool get staff => role.index >= Role.mod.index;
  String get name => doc?.name ?? tr('Сервер');

  /// То, что видят только владелец и модераторы.
  OwnerDesk? get panel {
    if (desk != null) return desk;
    final s = _staff;
    if (s == null || !staff || doc == null) return null;
    return OwnerDesk(id, doc!)..readStaff(s);
  }

  String topic(String what) => hmacHex(key!, '$id $what').substring(0, 32);

  /// Комнаты, чей ведущий не ответил. Новое объявление от него снимает отметку.
  final _silent = <String, DateTime>{};
  void silent(LiveRoom r) => _silent[r.host + r.topic] = live['${r.room}${r.host}']?.seen ?? r.seen;

  /// Самая ранняя из открытых: если комнату открыли двое сразу, все сойдутся в одной.
  LiveRoom? liveIn(String room) {
    final now = DateTime.now();
    final l = [
      for (final x in live.values)
        if (x.room == room && now.difference(x.seen).inSeconds < 200 && _silent[x.host + x.topic] != x.seen)
          // Ведущего могли убрать с сервера уже после объявления.
          if (doc?.member(x.host) case final m? when canStart(m.role, doc!)) x,
    ]..sort((a, b) => a.since != b.since ? a.since - b.since : a.host.compareTo(b.host));
    return l.firstOrNull;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'sk': secretKey,
    'me': me,
    'relays': relays,
    'key': key == null ? null : base64Encode(key!),
    'epoch': epoch,
    'doc': doc?.toJson(),
    'staff': desk?.staffJson() ?? _staff,
    'mine': mine,
    'status': status,
    'invite': invite,
    'name': myName,
    'at': _at,
    'pub': _publishedAt,
    'dirty': dirty,
    'done': _done,
    'floor': _floor,
    'from': _from,
    'roleAt': _roleAt,
    'sent': _sentAt,
    'rekeyed': desk?.rekeyed ?? false,
    'waiting': waiting,
    'regrant': [..._regrant],
  };

  static const _old = 'old';

  static Space? parse(Object? j) {
    if (j is! Map || !isHex(j['id'], 32) || !isHex(j['sk'], 32) || !isHex(j['me'], 32)) return null;
    final doc = SpaceDoc.parse(j['doc']), key = j['key'] is String ? base64Decode(j['key'] as String) : null;
    final s = Space(
      id: j['id'] as String,
      secretKey: j['sk'] as String,
      me: j['me'] as String,
      relays: (j['relays'] as List).cast<String>().where(RelayPool.allowed).toList(),
    );
    s
      ..status = j['status'] as String? ?? 'asked'
      ..invite = j['invite'] as String?
      ..myName = j['name'] as String?
      .._at = j['at'] as int? ?? 0
      .._publishedAt = j['pub'] as int? ?? 0
      ..dirty = j['dirty'] == true
      .._done.addAll({
        // Прежняя сборка хранила простой список выполненных просьб.
        if (j['done'] case final List<dynamic> l) _old: {for (final x in l) '$x': 0},
        if (j['done'] case final Map<dynamic, dynamic> m)
          for (final MapEntry(:key, :value) in m.entries) key as String: (value as Map).cast<String, int>(),
      })
      .._floor.addAll((j['floor'] as Map? ?? const {}).cast<String, int>())
      .._from = j['from'] as int? ?? 0
      .._sentAt = j['sent'] as int? ?? 0
      .._roleAt.addAll((j['roleAt'] as Map? ?? const {}).cast<String, int>())
      ..waiting.addAll((j['waiting'] as Map? ?? const {}).cast<String, String>())
      .._regrant.addAll((j['regrant'] as List? ?? const []).cast<String>());
    final staff = j['staff'] as Map<String, dynamic>?;
    if (j['mine'] == true) {
      if (doc == null || key == null) return null;
      s.desk = OwnerDesk(s.id, doc, key: key, epoch: j['epoch'] as int)
        ..readStaff(staff ?? const {})
        ..rekeyed = j['rekeyed'] == true;
    } else {
      s
        .._doc = doc
        .._key = key
        .._epoch = j['epoch'] as int? ?? 0
        .._staff = staff;
    }
    return s;
  }
}

/// Все серверы этого устройства: хранение, доставка, ответы владельца.
class SpacesHub extends ChangeNotifier {
  SpacesHub({this.folder});

  /// Где лежит файл с серверами; null — папка данных приложения.
  final Directory? folder;
  final spaces = <Space>[];

  /// Отсюда вышли, но владелец ещё не знает: просьба ждёт связи и переживает перезапуск.
  final _leaving = <Space>[];
  final notes = StreamController<String>.broadcast();
  Future<void>? _loaded;
  bool _disposed = false;

  Space? byId(String id) => spaces.where((s) => s.id == id).firstOrNull;

  Future<File> get _file async => File(p.join((folder ?? await appDataDir()).path, 'spaces.json'));

  Future<void> load() => _loaded ??= () async {
    final f = await _file;
    if (f.existsSync()) {
      var bad = false;
      try {
        for (final j in jsonDecode(await f.readAsString()) as List) {
          // Один непонятный сервер не должен прятать остальные.
          Space? s;
          try {
            s = Space.parse(j);
          } catch (_) {}
          if (s != null && !s.mine && (j as Map)['leaving'] == true) {
            _leaving.add(s);
          } else if (s == null) {
            bad = true;
          } else if (byId(s.id) == null) {
            spaces.add(s);
          }
        }
      } catch (_) {
        bad = true;
      }
      // Испорченный файл не теряем: в нём ключи владельца.
      if (bad) {
        final copy = File('${f.path}.broken');
        final had = copy.existsSync();
        // Одну и ту же копию при каждом запуске не множим.
        if (!had ||
            copy.lengthSync() != f.lengthSync() ||
            await copy.readAsString() != await f.readAsString()) {
          await f.copy(had ? '${copy.path}.${DateTime.now().millisecondsSinceEpoch}' : copy.path);
        }
      }
    }
    for (final s in spaces) {
      _open(s);
      // Заявка могла остаться в памяти закрытой программы: отправляем её ещё раз.
      if (!s.mine && s.status == 'asked' && s.invite != null) {
        unawaited(_send(s, {'t': 'join', 's': s.invite, 'name': s.myName ?? ''}));
      }
    }
    for (final s in _leaving) {
      _open(s);
      unawaited(_bye(s));
    }
    notifyListeners();
  }();

  Future<void> _saving = Future.value();
  Timer? _retry;

  /// Сбой диска не останавливает следующие записи: предупреждаем один раз и пробуем снова.
  Future<void> _save() => _saving = _saving.then((_) async {
    if (_disposed && spaces.isEmpty) return;
    try {
      final f = await _file, part = File('${f.path}.part');
      await part.writeAsString(
        jsonEncode([
          for (final s in spaces) s.toJson(),
          for (final s in _leaving) {...s.toJson(), 'leaving': true},
        ]),
        flush: true,
      );
      await part.rename(f.path);
      _retry?.cancel();
      _retry = null;
    } on FileSystemException {
      if (_disposed) return;
      if (_retry == null) {
        notes.add(
          tr('Серверы не сохранились на диск. Проверьте свободное место: приложение попробует ещё раз.'),
        );
      }
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 5), () => unawaited(_save()));
    }
  });

  /// «Удалить все данные»: серверы и ключи этого устройства.
  Future<void> wipe() async {
    await load();
    final all = [...spaces, ..._leaving];
    spaces.clear();
    _leaving.clear();
    for (final s in all) {
      await _shut(s);
    }
    notifyListeners();
    await _saving;
    // Вместе с файлом уходят его черновик и копии: в них те же ключи. Ошибку увидит человек.
    final f = await _file;
    if (!f.parent.existsSync()) return;
    for (final x in f.parent.listSync().whereType<File>()) {
      if (p.basename(x.path).startsWith('spaces.json')) await x.delete();
    }
  }

  void _changed([Space? s]) {
    if (_disposed) return;
    notifyListeners();
    unawaited(_save());
  }

  // ---------- Соединение ----------

  void _open(Space s) {
    if (s.doc?.gone == true && !s.dirty || s._pool != null) return;
    final pool = s._pool = RelayPool(
      s.relays,
      onChange: () {
        if (!_disposed) notifyListeners();
      },
    );
    if (s.mine) {
      final since = DateTime.now().millisecondsSinceEpoch ~/ 1000 - 14 * _day;
      pool.subscribe('in', [
        {
          'kinds': [_stored],
          '#p': [s.id],
          'since': since,
        },
      ], (e) => _receive(s, e));
      // Ретрансляторы не обещают хранить вечно: раз в сутки документ отправляется заново.
      if (s.dirty || DateTime.now().millisecondsSinceEpoch - s._publishedAt > _day * 1000) _later(s);
    } else {
      pool.subscribe('doc', [
        {
          'kinds': [_stored],
          'authors': [s.id],
          '#d': ['s', 'g:${s.me}'],
        },
      ], (e) => _fromOwner(s, e));
    }
    _watchLive(s);
    pool.start();
  }

  void _watchLive(Space s) {
    if (s.key == null || !s.active) return s._pool?.unsubscribe('live');
    final t = s.topic('rooms');
    s._pool?.subscribe('live', [
      {
        'kinds': [_stored],
        '#t': [t],
        'since': DateTime.now().millisecondsSinceEpoch ~/ 1000 - 600,
      },
    ], (e) => _live(s, e));
  }

  Future<void> _live(Space s, NostrEvent e) async {
    if (s.key == null || s.doc?.member(e.pub) == null || !canStart(s.doc!.member(e.pub)!.role, s.doc!)) {
      return;
    }
    final j = await unseal(s.key!, e.content, 'live ${s.id} ${e.pub}');
    if (j is! Map || !isHex(j['room'], 8) || !isHex(j['topic'], 16)) return;
    final id = '${j['room']}${e.pub}', at = DateTime.fromMillisecondsSinceEpoch(e.at * 1000);
    final now = DateTime.now(), old = s.live[id];
    // Объявление из будущего держало бы комнату открытой вечно.
    if (at.difference(now).inSeconds > 120 || (old?.seen.isAfter(at) ?? false)) return;
    if (j['end'] == true) {
      s.live[id] = LiveRoom(j['room'] as String, e.pub, '', j['topic'] as String, 0, '', 0, DateTime(2000));
    } else {
      var since = j['since'] is int ? j['since'] as int : 0;
      // Запись о закрытой комнате начала не хранит: наследовать его нельзя.
      final same = old != null && old.topic == j['topic'] && old.seen.year > 2000;
      // Открыть комнату раньше, чем о ней объявили, нельзя.
      since = max(since, e.at * 1000);
      if (same) {
        since = old.since;
      } else if (s.liveIn(j['room'] as String) case final cur?
          when cur.host != e.pub && now.difference(cur.first).inSeconds >= 10 && since <= cur.since) {
        // Комната давно открыта у другого: пришедший позже не может объявить себя первым.
        since = cur.since + 1;
      }
      s.live[id] = LiveRoom(
        j['room'] as String,
        e.pub,
        s.doc!.member(e.pub)!.name,
        j['topic'] as String,
        j['n'] is int ? (j['n'] as int).clamp(0, 20) : 1,
        clip(j['title'], 200),
        since,
        at,
      )..first = same ? old.first : now;
    }
    if (!_disposed) notifyListeners();
  }

  /// Объявить свою открытую комнату участникам сервера.
  Future<void> announce(
    Space s,
    String room,
    String topic,
    int people,
    String title,
    int since, {
    bool end = false,
  }) async {
    if (s.key == null || s._pool == null) return;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    // Каждое объявление моложе прежнего, иначе «комната закрыта» в ту же секунду потерялось бы.
    final at = s._liveAt = s._liveAt >= now ? s._liveAt + 1 : now;
    final body = await seal(s.key!, {
      'room': room,
      'topic': topic,
      'n': people,
      'title': title,
      'since': since,
      if (end) 'end': true,
    }, 'live ${s.id} ${s.me}');
    final e = await NostrCrypto.instance.sign(
      s.secretKey,
      s.me,
      _stored,
      [
        ['d', 'l:$room'],
        ['t', s.topic('rooms')],
        ['expiration', '${now + 600}'],
      ],
      body,
      at: at,
    );
    await _live(s, e);
    await s._pool!.publish(e);
  }

  Future<NostrEvent> _event(Space s, String d, String body, {String? to, bool brief = false}) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    // Новая версия документа обязана быть моложе прежней, даже если часы отстали.
    s._at = s._at >= now ? s._at + 1 : now;
    return NostrCrypto.instance.sign(
      s.secretKey,
      s.me,
      _stored,
      [
        ['d', d],
        if (to != null) ['p', to],
        if (brief) ['expiration', '${now + 14 * _day}'],
      ],
      body,
      at: s._at,
    );
  }

  // ---------- Владелец ----------

  /// Ретрансляторы отдают накопленное от новых к старым: собираем просьбы и выполняем по порядку.
  void _receive(Space s, NostrEvent e) {
    if (_disposed || s._inbox.length >= 2000) return;
    final from = s._inboxFrom ??= DateTime.now();
    s._inbox.add(e);
    final spent = DateTime.now().difference(from).inMilliseconds;
    s._sort?.cancel();
    s._sort = Timer(Duration(milliseconds: (2000 - spent).clamp(0, 300)), () => _drain(s));
  }

  Future<void> _drain(Space s) async {
    final l = [...s._inbox]..sort((a, b) => a.at - b.at);
    s._inbox.clear();
    s._inboxFrom = null;
    for (final e in l) {
      if (_disposed || s._pool == null) return;
      await _command(s, e);
    }
  }

  /// Заявки сверх предела ждут своей очереди, а не пропадают.
  void _hold(Space s, NostrEvent e) {
    if (s._held.length >= 300 || s._held.where((x) => x.pub == e.pub).length >= 6) return;
    s._held.add(e);
    s._again2 ??= Timer(const Duration(seconds: 10), () {
      s._again2 = null;
      final l = [...s._held];
      s._held.clear();
      for (final x in l) {
        _receive(s, x);
      }
    });
  }

  Future<void> _command(Space s, NostrEvent e) async {
    final desk = s.desk;
    if (desk == null || e.pub == s.id) return;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000, oldest = now - 14 * _day;
    bool stale() =>
        (s._done[e.pub]?.containsKey(e.id) ?? false) ||
        (s._done[Space._old]?.containsKey(e.id) ?? false) ||
        e.at <= max(s._floor[e.pub] ?? 0, s._from);
    if (e.at < oldest || e.at > now + _day || stale()) return;
    // Незнакомый с ключом из ссылки может слать что угодно: на него уходит не больше минуты внимания.
    if (desk.doc.member(e.pub) == null && !_allow(s, e.pub)) return _hold(s, e);
    final k = await NostrCrypto.instance.shared(s.secretKey, e.pub);
    final m = await unseal(k, e.content, 'cmd ${e.pub} ${s.id}');
    if (m is! Map<String, dynamic> || stale()) return;
    final done = s._done[e.pub] ??= {};
    done[e.id] = e.at;
    done.removeWhere((_, at) => at < oldest);
    if (done.length > 300) {
      final first = done.entries.reduce((a, b) => a.value <= b.value ? a : b);
      done.remove(first.key);
      s._floor[e.pub] = first.value;
    }
    if (s._done.length > 400) {
      final x = s._done.keys.firstWhere(
        (p) => p != Space._old && desk.doc.member(p) == null,
        orElse: () => '',
      );
      s._done.remove(x);
    }
    final before = desk.pending.length, whom = m['t'] == 'role' ? '${m['pub']}' : null;
    String answer;
    try {
      // Старое решение о роли не отменяет более новое.
      answer = whom != null && e.at < (s._roleAt[whom] ?? 0) ? 'old' : desk.command(e.pub, m);
      if (whom != null && answer == 'ok') s._roleAt[whom] = e.at;
    } catch (_) {
      answer = 'format';
    }
    final id = m['id'];
    if (isHex(id, 8)) {
      final a = s.answers[e.pub] ??= {};
      a[id as String] = answer;
      if (a.length > 10) a.remove(a.keys.first);
    }
    s._regrant.add(e.pub);
    if (desk.pending.length > before) {
      notes.add(tr('{0}: просится на сервер «{1}»', [desk.pending.last.name, s.name]));
    }
    _later(s);
  }

  /// Незнакомцы: не чаще шести раз в минуту каждый и двухсот сорока все вместе.
  bool _allow(Space s, String pub) {
    final now = DateTime.now();
    s._asks.removeWhere((_, l) {
      l.removeWhere((t) => now.difference(t).inSeconds >= 60);
      return l.isEmpty;
    });
    final own = s._asks[pub] ??= [];
    if (own.length >= 6 || s._asks.values.fold(0, (n, l) => n + l.length) >= 240) return false;
    own.add(now);
    return true;
  }

  void _later(Space s) {
    s.dirty = true;
    s._flush?.cancel();
    // Несколько команд подряд уходят одним документом, но поток команд не откладывает его бесконечно.
    final now = DateTime.now(), due = s._due ??= now.add(const Duration(seconds: 2));
    final left = due.difference(now), wait = const Duration(milliseconds: 300);
    s._flush = Timer(left < wait ? (left.isNegative ? Duration.zero : left) : wait, () => _publish(s));
    _changed(s);
  }

  Future<void> _publish(Space s) async {
    s._due = null;
    if (s._busy) {
      s._again = true;
      return;
    }
    s._busy = true;
    try {
      await _send_(s);
    } finally {
      s._busy = false;
      if (s._again && !_disposed) {
        s._again = false;
        _later(s);
      }
    }
  }

  Future<void> _send_(Space s) async {
    final desk = s.desk!, pool = s._pool;
    if (pool == null || _disposed) return;
    final everyone = desk.rekeyed;
    desk.rekeyed = false;
    if (everyone) {
      s._regrant.addAll(desk.doc.members.map((m) => m.pub));
      _watchLive(s);
    }
    // Состав, заявки и приглашения модераторы видят всегда свежими.
    s._regrant.addAll([
      for (final m in desk.doc.members)
        if (m.role.index >= Role.mod.index) m.pub,
    ]);
    s._regrant.remove(s.id);
    s.dirty = true;
    final body = await seal(
      desk.key,
      desk.doc.toJson(names: desk.doc.showMembers),
      'doc ${s.id} ${desk.epoch}',
    );
    var ok = await pool.publish(await _event(s, 's', jsonEncode({'e': desk.epoch, 'c': body})));
    // Сначала свои: новый ключ не должен ждать ответов незнакомцам.
    final first = [
      for (final p in s._regrant)
        if (desk.doc.member(p) != null) p,
    ];
    for (final pub in {...first, ...s._regrant}) {
      if (_disposed) return;
      final m = desk.doc.member(pub);
      if (m == null && s._again) break;
      final status = m != null
          ? 'ok'
          : desk.banned.containsKey(pub)
          ? 'banned'
          : desk.pending.any((w) => w.pub == pub)
          ? 'wait'
          : s.answers[pub]?.values.lastOrNull ?? 'removed';
      final sent = jsonEncode(s.answers[pub]);
      final k = await NostrCrypto.instance.shared(s.secretKey, pub);
      final grant = await seal(k, {
        'status': status == 'ok' && m == null ? 'removed' : status,
        'answers': s.answers[pub],
        if (m != null) ...{
          'epoch': desk.epoch,
          'key': base64Encode(desk.key),
          if (m.role.index >= Role.mod.index) 'staff': desk.staffJson(),
        },
      }, 'grant ${s.id} $pub');
      if (await pool.publish(await _event(s, 'g:$pub', grant, to: pub))) {
        // Пока ответ уходил, человек мог попросить ещё о чём-то: тогда отвечаем и на это.
        if (jsonEncode(s.answers[pub]) == sent) {
          s._regrant.remove(pub);
          if (m == null) s.answers.remove(pub);
        }
      } else {
        ok = false;
      }
    }
    if (ok) {
      s
        ..dirty = false
        .._publishedAt = DateTime.now().millisecondsSinceEpoch;
      if (desk.doc.gone) unawaited(_shut(s));
    } else if (!_disposed) {
      s._flush = Timer(const Duration(seconds: 30), () => _publish(s));
    }
    _changed(s);
  }

  Future<void> _shut(Space s) async {
    s._flush?.cancel();
    s._sort?.cancel();
    s._again2?.cancel();
    s._again2 = null;
    final pool = s._pool;
    s._pool = null;
    await pool?.close();
  }

  // ---------- Участник ----------

  Future<void> _fromOwner(Space s, NostrEvent e) async {
    if (e.pub != s.id || _leaving.contains(s)) return;
    if (e.tag('d') == 's') return _readDoc(s, e);
    final k = await NostrCrypto.instance.shared(s.secretKey, s.id);
    final g = await unseal(k, e.content, 'grant ${s.id} ${s.me}');
    // Ретранслятор может показать старое решение: принимается только более новое.
    if (g is! Map<String, dynamic> || e.at < s._at) return;
    s._at = e.at;
    final was = s.status;
    s.status = clip(g['status'], 20, 'removed');
    for (final MapEntry(:key, :value) in (g['answers'] as Map? ?? const {}).entries) {
      final what = s.waiting.remove(key);
      if (what != null && value != 'ok' && value != 'wait' && what != 'join') notes.add(answerText('$value'));
    }
    if (s.status == 'ok' && g['key'] is String && g['epoch'] is int) {
      final fresh = g['epoch'] != s._epoch || s._key == null;
      s
        .._key = base64Decode(g['key'] as String)
        .._epoch = g['epoch'] as int
        .._staff = g['staff'] as Map<String, dynamic>?
        ..invite = null;
      if (fresh) {
        final wait = s._wrapped;
        s._wrapped = null;
        if (wait != null) await _readDoc(s, wait);
        _watchLive(s);
      }
      s._doc = s._doc == null ? null : OwnerDesk.withNames(s._doc!, s._staff?['names']);
    } else if (s.status != 'wait') {
      s
        .._key = null
        .._staff = null
        ..live.clear();
      s._pool?.unsubscribe('live');
    }
    if (was != s.status && {'removed', 'banned'}.contains(s.status)) {
      notes.add('${s.name}: ${answerText(s.status)}');
    }
    _changed(s);
  }

  Future<void> _readDoc(Space s, NostrEvent e) async {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(e.content) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    if (s._key == null || j['e'] != s._epoch) {
      if (s._wrapped == null || s._wrapped!.at < e.at) s._wrapped = e;
      _askKey(s);
      return;
    }
    final d = SpaceDoc.parse(await unseal(s._key!, '${j['c']}', 'doc ${s.id} ${j['e']}'));
    if (d == null || d.rev < (s._doc?.rev ?? 0)) return;
    s._doc = OwnerDesk.withNames(d, s._staff?['names']);
    if (d.gone) {
      notes.add(tr('Сервер «{0}» удалён владельцем.', [d.name]));
      s.live.clear();
      unawaited(_shut(s));
    }
    _changed(s);
  }

  /// Ключ сменился, а новый до нас не дошёл: просим владельца прислать ещё раз.
  void _askKey(Space s) {
    if (s.status != 'ok') return;
    final h = s._hello;
    if (h != null && DateTime.now().difference(h).inMinutes < 30) return;
    s._hello = DateTime.now();
    Timer(const Duration(seconds: 6), () {
      if (!_disposed && s._wrapped != null) unawaited(_send(s, {'t': 'hello'}));
    });
  }

  Future<bool> _send(Space s, Map<String, Object?> m) async {
    final id = randomHex(8), now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    // Каждая просьба моложе прежней: сделанные в одну секунду иначе перепутались бы.
    final at = s._sentAt = max(now, s._sentAt + 1);
    final k = await NostrCrypto.instance.shared(s.secretKey, s.id);
    final body = await seal(k, {...m, 'id': id}, 'cmd ${s.me} ${s.id}');
    if (m['t'] != 'hello') s.waiting[id] = '${m['t']}';
    _changed(s);
    // Номер решения владельца сверяется со временем: своё время команд его не двигает.
    final e = await NostrCrypto.instance.sign(
      s.secretKey,
      s.me,
      _stored,
      [
        ['d', 'c:$id'],
        ['p', s.id],
        ['expiration', '${now + 14 * _day}'],
      ],
      body,
      at: at,
    );
    return s._pool == null ? false : s._pool!.publish(e);
  }

  // ---------- Действия ----------

  Future<Space> create({
    required String name,
    required String myName,
    String about = '',
    String lang = 'ru',
    Uint8List? image,
    Access access = Access.invite,
    int limit = 20,
    bool showMembers = true,
    bool chat = true,
    List<String>? relays,
  }) async {
    await load();
    final sk = randomHex(32), id = await NostrCrypto.instance.publicKey(sk);
    final s = Space(
      id: id,
      secretKey: sk,
      me: id,
      relays: relays ?? [...defaultRelays],
      desk: OwnerDesk.create(
        id,
        myName,
        SpaceDoc(
          name: name,
          about: about,
          lang: lang,
          image: image,
          access: access,
          limit: limit,
          showMembers: showMembers,
          chat: chat,
        ),
      ),
    )..status = 'ok';
    s.desk!.command(id, {'t': 'room', 'title': tr('Общая комната'), 'k': 'read', 'l': 8, 'c': chat});
    spaces.add(s);
    s.dirty = true;
    _open(s);
    await _save();
    return s;
  }

  /// Выполнить действие: у себя сразу, на чужом сервере — просьбой владельцу.
  Future<void> act(Space s, Map<String, Object?> m) async {
    if (s.mine) {
      final r = s.desk!.command(s.id, jsonDecode(jsonEncode(m)) as Map<String, dynamic>);
      if (r != 'ok') throw AppError(answerText(r));
      if (m['pub'] is String) s._regrant.add(m['pub']! as String);
      if (m['t'] == 'role') s._roleAt['${m['pub']}'] = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      _later(s);
      return;
    }
    if (!await _send(s, m)) {
      throw AppError(tr('Нет связи. Просьба отправится, когда появится интернет.'));
    }
  }

  /// Новая ссылка: сколько действует и сколько человек пустит.
  Future<SpaceLink> invite(
    Space s, {
    Duration? life,
    int? uses,
    Role role = Role.member,
    String? room,
  }) async {
    final secret = randomHex(16);
    await act(s, {
      't': 'invite',
      's': secret,
      'u': life == null ? null : DateTime.now().add(life).millisecondsSinceEpoch,
      'm': uses,
      'r': role.name,
    });
    return link(s, secret, room: room);
  }

  SpaceLink link(Space s, String secret, {String? room}) => SpaceLink(s.id, secret, s.relays, room: room);

  Future<Space> join(SpaceLink l, String name) async {
    await load();
    var s = byId(l.space);
    if (s != null && (s.mine || s.active)) return s;
    if (s == null) {
      final sk = randomHex(32);
      s = Space(id: l.space, secretKey: sk, me: await NostrCrypto.instance.publicKey(sk), relays: l.relays);
      spaces.add(s);
    }
    s
      ..status = 'asked'
      ..invite = l.secret
      ..myName = name;
    _open(s);
    await _send(s, {'t': 'join', 's': l.secret, 'name': name});
    return s;
  }

  /// Убрать сервер с этого устройства. Свой перед этим удаляется для всех.
  Future<void> forget(Space s) async {
    final tell = !s.mine && (s.active || {'asked', 'wait'}.contains(s.status));
    spaces.remove(s);
    if (tell) _leaving.add(s);
    notifyListeners();
    await _save();
    if (tell) return _bye(s).timeout(const Duration(seconds: 5), onTimeout: () {});
    await _shut(s);
  }

  /// Сообщает владельцу об уходе. Нет связи — повторяем, пока не дойдёт.
  Future<void> _bye(Space s) async {
    if (_disposed || !_leaving.contains(s)) return;
    if (!await _send(s, {'t': 'leave'})) {
      if (!_disposed && _leaving.contains(s)) {
        s._flush = Timer(const Duration(seconds: 30), () => unawaited(_bye(s)));
      }
      return;
    }
    _leaving.remove(s);
    await _shut(s);
    if (!_disposed) await _save();
  }

  // ---------- Перенос своего сервера ----------

  static const _magic = 'koeshelf-server-1';

  /// Файл с ключом владельца под паролем: без него новое устройство не станет владельцем.
  Future<String> exportServer(Space s, String password) async {
    final salt = randomBytes(16);
    final key = await _stretch(password, salt);
    return jsonEncode({
      'format': _magic,
      'salt': base64Encode(salt),
      'data': await seal(key, s.toJson(), _magic), //
    });
  }

  Future<Space> importServer(String text, String password) async {
    await load();
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(text) as Map<String, dynamic>;
      if (j['format'] != _magic) throw const FormatException();
    } catch (_) {
      throw AppError(tr('Это не файл сервера KoeShelf.'));
    }
    final key = await _stretch(password, base64Decode(j['salt'] as String));
    final data = await unseal(key, '${j['data']}', _magic);
    if (data == null) throw AppError(tr('Пароль не подошёл или файл повреждён.'));
    final s = Space.parse(data);
    if (s == null || !s.mine) throw AppError(tr('Это не файл сервера KoeShelf.'));
    if (byId(s.id) case final old?) {
      if ((old.doc?.rev ?? 0) >= s.doc!.rev) return old;
      await _shut(old);
      spaces.remove(old);
    }
    await _catchUp(s);
    spaces.add(s);
    _open(s);
    _later(s);
    await _save();
    return s;
  }

  /// Файл мог устареть: после него кого-то исключили или сменили ключ. Последнее состояние читаем у
  /// ретрансляторов — ответы участникам владелец может открыть своим ключом, — и начинаем с нового ключа.
  Future<void> _catchUp(Space s) async {
    final desk = s.desk!, got = <String, NostrEvent>{};
    var heard = DateTime.now();
    final pool = RelayPool(s.relays, onChange: () => heard = DateTime.now());
    pool.subscribe(
      'last',
      [
        {
          'kinds': [_stored],
          'authors': [s.id],
        },
      ],
      (e) {
        heard = DateTime.now();
        final d = e.tag('d') ?? '';
        if (got[d] == null || got[d]!.at < e.at) got[d] = e;
      },
    );
    pool.start();
    final from = DateTime.now();
    while (DateTime.now().difference(from).inSeconds < 12 &&
        (pool.connected == 0 || DateTime.now().difference(heard).inMilliseconds < 1500)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final online = pool.connected > 0;
    await pool.close();
    if (!online) {
      throw AppError(
        tr('Нужен интернет: приложение проверит, что изменилось на сервере после сохранения файла.'),
      );
    }
    final keys = {desk.epoch: desk.key};
    Map<String, dynamic>? staff;
    var staffAt = 0, epoch = desk.epoch;
    final out = <String, String>{};
    for (final MapEntry(key: d, value: e) in got.entries) {
      s._at = max(s._at, e.at);
      if (!d.startsWith('g:') || !isHex(d.substring(2), 32)) continue;
      final pub = d.substring(2);
      final k = await NostrCrypto.instance.shared(s.secretKey, pub);
      final g = await unseal(k, e.content, 'grant ${s.id} $pub');
      if (g is! Map<String, dynamic>) continue;
      out[pub] = '${g['status']}';
      if (g['epoch'] is int && g['key'] is String) {
        keys[g['epoch'] as int] = base64Decode(g['key'] as String);
        epoch = max(epoch, g['epoch'] as int);
      }
      if (g['staff'] is Map<String, dynamic> && e.at > staffAt) {
        staff = g['staff'] as Map<String, dynamic>;
        staffAt = e.at;
      }
    }
    final names = {for (final m in desk.doc.members) m.pub: m.name, ...?staff?['names'] as Map?};
    var blind = false;
    if (got['s'] case final e?) {
      final j = jsonDecode(e.content) as Map<String, dynamic>, at = j['e'] as int;
      epoch = max(epoch, at);
      final k = keys[at];
      final d = k == null ? null : SpaceDoc.parse(await unseal(k, '${j['c']}', 'doc ${s.id} $at'));
      if (d != null && d.rev > desk.doc.rev) {
        desk.doc = OwnerDesk.withNames(d, names);
        if (staff != null) desk.readStaff(staff);
      }
      blind = d == null;
    }
    // Приглашение могли отозвать уже после сохранения файла: прежние ссылки больше не действуют.
    desk.invites.clear();
    for (final MapEntry(key: pub, value: status) in out.entries) {
      if (status == 'banned') desk.banned[pub] = '${names[pub] ?? '—'}';
    }
    desk
      ..doc = desk.doc.copy({
        'rev': desk.doc.rev + 1000,
        'members': [
          for (final m in desk.doc.members)
            // Документ новее, а ключа к нему нет: остаются только те, кому владелец ответил «да».
            if (m.pub == s.id || (blind ? out[m.pub] == 'ok' : !{'banned', 'removed'}.contains(out[m.pub])))
              m.toJson(),
        ],
      })
      ..key = randomBytes(32)
      ..epoch = epoch + 1
      ..rekeyed = true;
    // Просьбы, которые уже выполнило прежнее устройство, второй раз не выполняются.
    s._from = max(s._from, s._at);
  }

  static Future<List<int>> _stretch(String password, List<int> salt) => Isolate.run(() async {
    final k = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 200000,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
    return k.extractBytes();
  });

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    for (final s in [...spaces, ..._leaving]) {
      unawaited(_shut(s));
    }
    unawaited(notes.close());
    super.dispose();
  }
}

String answerText(String code) => switch (code) {
  'ok' => tr('Готово'),
  'asked' => tr('Заявка отправлена. Владелец получит её, когда откроет приложение.'),
  'wait' => tr('Заявка получена. Ждите решения владельца или модератора.'),
  'expired' => tr('Срок приглашения вышел. Попросите новую ссылку.'),
  'used' => tr('По этой ссылке уже вошло столько людей, сколько было разрешено. Попросите новую.'),
  'revoked' => tr('Приглашение отозвано. Попросите новую ссылку.'),
  'closed' => tr('Сервер закрыт: новых участников не принимают.'),
  'banned' => tr('Доступ на этот сервер для вас закрыт.'),
  'refused' || 'removed' => tr('Вас нет среди участников этого сервера.'),
  'full' => tr('Мест больше нет.'),
  'gone' => tr('Сервер удалён владельцем.'),
  'denied' => tr('На это у вас нет прав.'),
  _ => tr('Не получилось: {0}', [code]),
};
