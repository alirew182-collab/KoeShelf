import 'dart:async';
import 'dart:convert';

import 'package:koeshelf_rooms/rooms.dart';

import '../rooms/room_pipe.dart';
import 'nostr.dart';
import 'space.dart';
import 'spaces.dart';

/// Живые сообщения комнаты: мимолётные, ретрансляторы их не хранят.
const _cast = 24078;
const _beat = Duration(seconds: 15), _dead = Duration(seconds: 50);

/// Повтор и подмена порядка: номер каждого сообщения принимается один раз.
class _Window {
  int top = -1;
  final _seen = <int>{};
  bool take(int n) {
    if (n <= top - 256 || !_seen.add(n)) return false;
    if (n > top) top = n;
    _seen.removeWhere((x) => x <= top - 256);
    return true;
  }
}

class _Guest extends RoomLink {
  _Guest(this.host, this.pub);
  final SpaceRoomHost host;
  final String pub;
  late final window = host._windows.putIfAbsent(pub, _Window.new);
  DateTime heard = DateTime.now();
  late final RoomSeat seat;
  SpaceMember? get member => host.space.doc?.member(pub);
  @override
  String get address => pub;
  @override
  String get identity => pub;
  @override
  String? get name => member?.name.isEmpty ?? true ? null : member!.name;
  @override
  bool get power => (member?.role ?? Role.guest).index >= Role.mod.index;
  @override
  int get rank => (member?.role ?? Role.guest).index;

  /// Получил ключ рассылки: его уход требует нового ключа.
  bool keyed = false;
  @override
  bool get voice => can(member?.role ?? Role.guest, 'chat');
  @override
  void put(String s) => host._put(this, s);
  @override
  void close(int code) => host._drop(this);
}

/// Своё место в комнате, которую держит это же устройство: без сети.
class _Local extends RoomLink implements RoomPipe {
  _Local(this.space, this.host);
  final Space space;
  final SpaceRoomHost host;
  final _in = StreamController<String>();
  late final RoomSeat seat;
  @override
  String get address => '127.0.0.1';
  @override
  String get identity => space.me;
  @override
  String? get name => space.doc?.member(space.me)?.name;
  @override
  bool get power => true;
  @override
  int get rank => space.role.index;
  @override
  void put(String s) => _in.isClosed ? null : _in.add(s);
  @override
  Stream<String> get incoming => _in.stream;
  @override
  bool get open => !_in.isClosed;
  @override
  void add(String s) => host.hub.message(seat, s);
  @override
  Future<void> close([int code = 1000]) async {
    if (!_in.isClosed) unawaited(_in.close());
  }
}

/// Комната живёт на этом устройстве, участники приходят через ретрансляторы.
class SpaceRoomHost {
  SpaceRoomHost(this.hub_, this.space, this.room) : topic = randomHex(16);
  final SpacesHub hub_;
  final Space space;
  final SpaceRoom room;
  final String topic;
  final RoomHub hub = RoomHub(const RoomLimits(creates: 100))..ownOnly = true;
  final _guests = <String, _Guest>{};
  final int since = DateTime.now().millisecondsSinceEpoch;
  List<int> _key = randomBytes(32);
  int _epoch = 1, _n = DateTime.now().millisecondsSinceEpoch;

  /// Живут дольше гостя: иначе после его ухода посторонний повторил бы старые подписанные события.
  final _windows = <String, _Window>{};
  Timer? _timer, _announce;
  late final _Local local;

  /// Что сейчас открыто и код комнаты: из них складывается объявление и вход.
  String title = '', code = '';
  int people = 1;

  RoomPipe start() {
    local = _Local(space, this);
    local.seat = hub.connect(local);
    space.pool!.subscribe('host', [
      {
        'kinds': [_cast],
        '#t': [topic],
        '#p': [space.me],
      },
    ], _receive);
    _timer = Timer.periodic(_beat, (_) => _pulse());
    _announce = Timer.periodic(const Duration(seconds: 60), (_) => announce());
    hub_.addListener(_members);
    return local;
  }

  void announce() => unawaited(hub_.announce(space, room.id, topic, people, title, since));

  /// Кого убрали с сервера, того убираем и отсюда.
  void _members() {
    for (final g in [..._guests.values]) {
      if (g.member == null) {
        hub.expel(g.pub);
        _drop(g);
      }
    }
  }

  void _pulse() {
    final now = DateTime.now();
    for (final g in [..._guests.values]) {
      if (now.difference(g.heard) > _dead) _lost(g);
    }
    if (_guests.isNotEmpty) unawaited(_broadcast('{"t":"beat"}', _key, _epoch));
  }

  /// Пропавший тоже помнит ключ, а о его исключении комната может не узнать: ключ меняется и здесь.
  void _lost(_Guest g) => _drop(g);

  void _drop(_Guest g) {
    if (_guests[g.pub] != g) return;
    _guests.remove(g.pub);
    hub.lost(g.seat);
    // Не вошёл — ключа не видел, и менять его незачем.
    if (!g.keyed) return;
    // Исключённый знает ключ рассылки, поэтому остальные переходят на новый.
    _key = randomBytes(32);
    _epoch++;
    for (final x in _guests.values) {
      if (x.keyed) _giveKey(x);
    }
  }

  /// Ключ встаёт в общую очередь: он должен прийти раньше сообщений, которые им закрыты.
  Future<void> _giveKey(_Guest g) {
    g.keyed = true;
    final m = {'k': base64Encode(_key), 'e': _epoch};
    return _chain = _chain.then((_) => _whisper(g.pub, m));
  }

  Future<void> _receive(NostrEvent e) async {
    final m = space.doc?.member(e.pub);
    if (m == null || e.pub == space.me) return;
    final k = await NostrCrypto.instance.shared(space.secretKey, e.pub);
    final j = await unseal(k, e.content, '$topic ${e.pub} ${space.me}');
    if (j is! Map<String, dynamic> || j['n'] is! int || j['m'] is! String) return;
    var g = _guests[e.pub];
    final raw = j['m'] as String;
    if (raw.length > 17000) return;
    // Новое соединение того же участника начинается со входа.
    final hello = raw.startsWith('{"t":"join"');
    if (g == null) {
      if (!hello || _guests.length >= 25) return;
      g = _guests[e.pub] = _Guest(this, e.pub);
      g.seat = hub.connect(g);
    }
    if (!g.window.take(j['n'] as int)) return;
    g.heard = DateTime.now();
    if (raw == '{"t":"beat"}') return;
    if (raw == '{"t":"lost"}') {
      if (g.seat.inside) unawaited(_giveKey(g).then((_) => hub.refresh(g!.seat)));
      return;
    }
    if (hello) {
      if (g.seat.inside) return hub.refresh(g.seat, again: true);
      // Право войти даёт членство на сервере, поэтому код подставляется сам.
      final v = jsonDecode(raw) as Map<String, dynamic>;
      hub.message(g.seat, jsonEncode({...v, 'code': code}));
      // Ключ только тому, кого впустили. Остальным уходит лишь отказ.
      g.seat.inside ? unawaited(_giveKey(g)) : _drop(g);
      return;
    }
    hub.message(g.seat, raw);
  }

  /// Ключ запоминается вместе с сообщением: пока оно ждёт отправки, ключ мог смениться.
  final _same = <String, ({List<_Guest> to, List<int> key, int epoch})>{};
  void _put(_Guest g, String s) {
    if (_same.isEmpty) scheduleMicrotask(_send);
    (_same[s] ??= (to: [], key: _key, epoch: _epoch)).to.add(g);
    // Исключённому из комнаты больше ничего не уходит, ключ меняется.
    if (s == '{"t":"kicked"}') Timer.run(() => _drop(g));
  }

  /// Одно и то же для всех уходит одним событием, а не двадцатью.
  void _send() {
    final l = {..._same};
    _same.clear();
    _chain = _chain.then((_) async {
      for (final MapEntry(:key, :value) in l.entries) {
        if (value.to.length > 1) {
          await _broadcast(key, value.key, value.epoch);
        } else {
          await _whisper(value.to.single.pub, {'m': key});
        }
      }
    });
  }

  Future<void> _chain = Future.value();

  Future<void> _broadcast(String m, List<int> key, int e) async {
    final n = _n++;
    final body = await seal(key, {'m': m, 'n': n}, '$topic ${space.me} $e');
    _cast_([
      ['t', topic],
      ['e_', '$e'],
    ], body);
  }

  Future<void> _whisper(String to, Map<String, Object?> m) async {
    final n = _n++;
    final k = await NostrCrypto.instance.shared(space.secretKey, to);
    await _cast_([
      ['t', topic],
      ['p', to],
    ], await seal(k, {...m, 'n': n}, '$topic ${space.me} $to'));
  }

  Future<void> _cast_(List<List<String>> tags, String body) async =>
      space.pool?.cast(await NostrCrypto.instance.sign(space.secretKey, space.me, _cast, tags, body));

  Future<void> stop() async {
    _timer?.cancel();
    _announce?.cancel();
    hub_.removeListener(_members);
    await hub.stop();
    await Future<void>.delayed(Duration.zero);
    await _chain;
    space.pool?.unsubscribe('host');
    await hub_
        .announce(space, room.id, topic, 0, '', since, end: true)
        .timeout(const Duration(seconds: 4), onTimeout: () {});
  }
}

/// Соединение участника с устройством, на котором открыта комната.
class SpaceRoomPipe implements RoomPipe {
  SpaceRoomPipe(this.space, this.live) {
    _sub = 'room${randomHex(4)}';
    space.pool!.subscribe(_sub, [
      {
        'kinds': [_cast],
        'authors': [live.host],
        '#t': [live.topic],
      },
    ], _receive);
    _timer = Timer.periodic(_beat, (_) {
      if (DateTime.now().difference(_heard) > _dead) unawaited(close());
      if (open) add('{"t":"beat"}');
    });
  }
  final Space space;
  final LiveRoom live;
  late final String _sub;
  late final Timer _timer;
  final _in = StreamController<String>();
  final _window = _Window();
  final _keys = <int, List<int>>{};
  DateTime _heard = DateTime.now();
  int _n = DateTime.now().millisecondsSinceEpoch, _last = -1;
  bool _asked = false;

  Future<void> _receive(NostrEvent e) async {
    if (!open) return;
    final to = e.tag('p');
    final Object? j;
    if (to == null) {
      final epoch = int.tryParse(e.tag('e_') ?? '') ?? 0, k = _keys[epoch];
      if (k == null) return _resync();
      j = await unseal(k, e.content, '${live.topic} ${live.host} $epoch');
    } else {
      if (to != space.me) return;
      final k = await NostrCrypto.instance.shared(space.secretKey, live.host);
      j = await unseal(k, e.content, '${live.topic} ${live.host} ${space.me}');
    }
    if (j is! Map<String, dynamic> || j['n'] is! int || !_window.take(j['n'] as int) || !open) return;
    _heard = DateTime.now();
    if (j['k'] is String && j['e'] is int) {
      _keys[j['e'] as int] = base64Decode(j['k'] as String);
      _asked = false;
      return;
    }
    final m = j['m'], n = j['n'] as int;
    if (m is! String || m == '{"t":"beat"}') return;
    // Место и состав имеют смысл только самые свежие.
    final whole = m.startsWith('{"t":"pos"') || m.startsWith('{"t":"room"');
    if (whole && n < _last) return;
    if (whole) _last = n;
    _in.add(m);
  }

  void _resync() {
    if (_asked) return;
    _asked = true;
    add('{"t":"lost"}');
    Timer(const Duration(seconds: 5), () => _asked = false);
  }

  Future<void> _out = Future.value();

  @override
  Stream<String> get incoming => _in.stream;
  @override
  bool get open => !_in.isClosed;

  @override
  void add(String s) {
    final n = _n++;
    // Очередь сохраняет порядок: шифрование короткого сообщения может закончиться раньше длинного.
    _out = _out.then((_) async {
      final k = await NostrCrypto.instance.shared(space.secretKey, live.host);
      final body = await seal(k, {'m': s, 'n': n}, '${live.topic} ${space.me} ${live.host}');
      space.pool?.cast(
        await NostrCrypto.instance.sign(space.secretKey, space.me, _cast, [
          ['t', live.topic],
          ['p', live.host],
        ], body),
      );
    });
  }

  @override
  Future<void> close([int code = 1000]) async {
    if (!open) return;
    _timer.cancel();
    unawaited(_in.close());
    await _out;
    space.pool?.unsubscribe(_sub);
  }
}
