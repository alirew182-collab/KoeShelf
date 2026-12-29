import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:bip340/bip340.dart' as bip340;
import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:cryptography/cryptography.dart' show Mac, SecretBox, SecretKey, Xchacha20;
import 'package:pointycastle/ecc/api.dart' show ECPoint;
import 'package:pointycastle/ecc/curves/secp256k1.dart';

import '../../core/network/route.dart';

/// Доставка через открытые ретрансляторы (протокол Nostr, NIP-01). Ретранслятору не верим:
/// подпись каждого события проверяется здесь, а содержимое всегда зашифровано.

final _rnd = Random.secure();
Uint8List randomBytes(int n) => Uint8List.fromList([for (var i = 0; i < n; i++) _rnd.nextInt(256)]);
String toHex(List<int> b) => [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
Uint8List fromHex(String s) => Uint8List.fromList([
  for (var i = 0; i + 1 < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);
String randomHex(int bytes) => toHex(randomBytes(bytes));
bool isHex(Object? s, int bytes) =>
    s is String && s.length == bytes * 2 && RegExp(r'^[0-9a-f]+$').hasMatch(s);
String hashHex(String s) => sha256.convert(utf8.encode(s)).toString();
String hmacHex(List<int> key, String s) => Hmac(sha256, key).convert(utf8.encode(s)).toString();

class NostrEvent {
  const NostrEvent(this.id, this.pub, this.at, this.kind, this.tags, this.content, this.sig);
  final String id, pub, content, sig;
  final int at, kind;
  final List<List<String>> tags;

  String? tag(String name) => tags.where((t) => t.length > 1 && t[0] == name).map((t) => t[1]).firstOrNull;
  Map<String, Object?> toJson() => {
    'id': id,
    'pubkey': pub,
    'created_at': at,
    'kind': kind,
    'tags': tags,
    'content': content,
    'sig': sig, //
  };

  static String hash(String pub, int at, int kind, List<List<String>> tags, String content) =>
      hashHex(jsonEncode([0, pub, at, kind, tags, content]));

  /// null — событие составлено неверно: номер не совпал с содержимым или поля не того вида.
  static NostrEvent? parse(Object? j) {
    if (j is! Map) return null;
    final at = j['created_at'], kind = j['kind'], tags = j['tags'], content = j['content'];
    if (!isHex(j['pubkey'], 32) || !isHex(j['id'], 32) || !isHex(j['sig'], 64)) return null;
    if (at is! int || kind is! int || content is! String || tags is! List || tags.length > 20) return null;
    final t = <List<String>>[];
    for (final x in tags) {
      if (x is! List || x.any((v) => v is! String)) return null;
      t.add(x.cast<String>());
    }
    final e = NostrEvent(j['id'] as String, j['pubkey'] as String, at, kind, t, content, j['sig'] as String);
    return hash(e.pub, at, kind, t, content) == e.id ? e : null;
  }

  bool matches(Map<String, Object?> f) {
    if (f['kinds'] case final List<int> k when !k.contains(kind)) return false;
    if (f['authors'] case final List<String> a when !a.contains(pub)) return false;
    for (final MapEntry(:key, :value) in f.entries) {
      if (!key.startsWith('#')) continue;
      final want = value! as List<String>;
      if (!tags.any((t) => t.length > 1 && t[0] == key.substring(1) && want.contains(t[1]))) return false;
    }
    return true;
  }
}

/// Подписи и общие ключи считаются в отдельном изоляте: одна проверка занимает десятки миллисекунд.
class NostrCrypto {
  NostrCrypto._();
  static final instance = NostrCrypto._();
  Future<SendPort>? _port;
  final _wait = <int, Completer<Object?>>{};
  final _shared = <String, Uint8List>{};
  int _next = 0;

  Future<SendPort> _start() async {
    final from = ReceivePort(), ready = Completer<SendPort>();
    from.listen((m) {
      if (m is SendPort) return ready.complete(m);
      final [id as int, ok as bool, v] = m as List;
      final c = _wait.remove(id);
      ok ? c?.complete(v) : c?.completeError(StateError('crypto: $v'));
    });
    await Isolate.spawn(_work, from.sendPort, debugName: 'nostr-crypto');
    return ready.future;
  }

  Future<T> _ask<T>(String op, List<String> a) async {
    final port = await (_port ??= _start());
    final c = Completer<Object?>(), id = _next++;
    _wait[id] = c;
    port.send([id, op, ...a]);
    return await c.future as T;
  }

  Future<String> publicKey(String secret) => _ask('pub', [secret]);
  Future<bool> verify(NostrEvent e) => _ask('verify', [e.pub, e.id, e.sig]);

  Future<NostrEvent> sign(
    String secret,
    String pub,
    int kind,
    List<List<String>> tags,
    String content, {
    int? at,
  }) async {
    final t = at ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final id = NostrEvent.hash(pub, t, kind, tags, content);
    return NostrEvent(id, pub, t, kind, tags, content, await _ask('sign', [secret, id]));
  }

  /// Ключ, общий для двух сторон (ECDH, вывод как в NIP-44).
  Future<Uint8List> shared(String secret, String pub) async {
    final k = hashHex('$secret$pub');
    if (_shared[k] case final v?) return v;
    final v = await _ask<Uint8List>('ecdh', [secret, pub]);
    if (_shared.length > 300) _shared.remove(_shared.keys.first);
    return _shared[k] = v;
  }

  static void _work(SendPort to) {
    final from = ReceivePort();
    to.send(from.sendPort);
    from.listen((m) {
      final [id as int, op as String, a as String, ...] = m as List;
      try {
        to.send([
          id,
          true,
          switch (op) {
            'pub' => bip340.getPublicKey(a),
            'sign' => bip340.sign(a, m[3] as String, randomHex(32)),
            'verify' => bip340.verify(a, m[3] as String, m[4] as String),
            _ => _ecdh(a, m[3] as String),
          },
        ]);
      } catch (e) {
        op == 'verify' ? to.send([id, true, false]) : to.send([id, false, '$e']);
      }
    });
  }

  static Uint8List _ecdh(String secret, String pub) {
    final c = ECCurve_secp256k1();
    final ECPoint p = c.curve.decodePoint([2, ...fromHex(pub)])!;
    final x = (p * BigInt.parse(secret, radix: 16))!.x!.toBigInteger()!;
    return Uint8List.fromList(
      Hmac(sha256, utf8.encode('nip44-v2')).convert(fromHex(x.toRadixString(16).padLeft(64, '0'))).bytes,
    );
  }
}

final _aead = Xchacha20.poly1305Aead();

/// Шифрует JSON. [bind] — от кого, кому и зачем: перенесённое в другое место сообщение не откроется.
Future<String> seal(List<int> key, Object? json, String bind) async {
  final box = await _aead.encrypt(
    utf8.encode(jsonEncode(json)),
    secretKey: SecretKey(key),
    nonce: randomBytes(24),
    aad: utf8.encode(bind),
  );
  return base64Encode(box.concatenation());
}

/// null — ключ не подошёл или сообщение подменили.
Future<Object?> unseal(List<int> key, String text, String bind) async {
  try {
    final b = base64Decode(text);
    if (b.length < 40) return null;
    final box = SecretBox(
      b.sublist(24, b.length - 16),
      nonce: b.sublist(0, 24),
      mac: Mac(b.sublist(b.length - 16)),
    );
    return jsonDecode(
      utf8.decode(await _aead.decrypt(box, secretKey: SecretKey(key), aad: utf8.encode(bind))),
    );
  } catch (_) {
    return null;
  }
}

class _Sub {
  _Sub(this.filters, this.on);
  final List<Map<String, Object?>> filters;
  final FutureOr<void> Function(NostrEvent e) on;
  final seen = <String>{};
}

/// Несколько ретрансляторов сразу: отказ одного незаметен. Сам переподключается.
class RelayPool {
  RelayPool(this.urls, {required this.onChange});
  final List<String> urls;
  final void Function() onChange;
  final _live = <String, WebSocket>{};
  final _subs = <String, _Sub>{};
  final _acks = <String, void Function(bool ok)>{};
  final _outbox = <NostrEvent>[];
  final _timers = <String, Timer>{};
  final _falls = <String, int>{};
  final _bad = <String>{};
  bool _closed = false, _started = false;
  int _checking = 0;

  int get connected => _live.length;

  /// Обычный ws:// — только для проверок на этом же компьютере, в программе он выключен.
  static bool local = Platform.environment.containsKey('FLUTTER_TEST');
  static bool allowed(String url) {
    final u = Uri.tryParse(url);
    return u != null &&
        u.host.isNotEmpty &&
        url.length <= 100 &&
        (u.isScheme('wss') || local && u.isScheme('ws') && {'127.0.0.1', 'localhost'}.contains(u.host));
  }

  void start() {
    if (_started) return;
    _started = true;
    NetRoute.opened.addListener(_hurry);
    for (final u in urls.where(allowed)) {
      unawaited(_dial(u, 0));
    }
  }

  /// «Доступ» подключился или выключен: ждать следующей попытки до минуты незачем.
  void _hurry() {
    for (final MapEntry(key: url, value: t) in _timers.entries.toList()) {
      if (!t.isActive || _live.containsKey(url)) continue;
      t.cancel();
      unawaited(_dial(url, 0));
    }
  }

  Future<void> _dial(String url, int tries) async {
    if (_closed) return;
    WebSocket? ws;
    try {
      ws = await WebSocket.connect(
        url,
        compression: CompressionOptions.compressionOff,
      ).timeout(const Duration(seconds: 10));
    } catch (_) {
      // Сеть недоступна или ретранслятор отказал: пробуем позже.
    }
    if (_closed) {
      unawaited(ws?.close());
      return;
    }
    if (ws == null) {
      _timers[url] = Timer(Duration(seconds: min(60, 2 << min(tries, 5))), () => _dial(url, tries + 1));
      return;
    }
    ws.pingInterval = const Duration(seconds: 20);
    _live[url] = ws;
    final since = DateTime.now();
    ws.listen(
      (m) {
        if (m is String && m.length < 300000) return _message(m);
        // Такого большого сообщения у нас не бывает: до перезапуска этому ретранслятору не верим.
        _bad.add(url);
        unawaited(ws!.close(1009));
      },
      onDone: () => _gone(url, ws!, since),
      onError: (Object _) => _gone(url, ws!, since),
    );
    for (final MapEntry(:key, :value) in _subs.entries) {
      _put(ws, ['REQ', key, ...value.filters]);
    }
    for (final e in _outbox) {
      _put(ws, ['EVENT', e.toJson()]);
    }
    onChange();
  }

  void _gone(String url, WebSocket ws, DateTime since) {
    if (_live[url] != ws) return;
    _live.remove(url);
    onChange();
    // Рвёт связь снова и снова — ждём дольше, случайный обрыв лечится сразу.
    final n = _falls[url] = DateTime.now().difference(since).inSeconds < 20 ? (_falls[url] ?? 0) + 1 : 0;
    if (!_closed && !_bad.contains(url))
      _timers[url] = Timer(Duration(seconds: min(60, 1 << min(n, 6))), () => _dial(url, 0));
  }

  void _put(WebSocket ws, Object? m) {
    try {
      if (ws.readyState == WebSocket.open) ws.add(jsonEncode(m));
    } on StateError {
      // Соединение уже закрывается.
    }
  }

  void _message(String raw) {
    final Object? m;
    try {
      m = jsonDecode(raw);
    } catch (_) {
      return;
    }
    if (m is! List || m.length < 3) return;
    if (m[0] == 'OK') return _acks[m[1]]?.call(m[2] == true);
    if (m[0] != 'EVENT') return;
    final sub = _subs[m[1]];
    if (sub != null) unawaited(_event(sub, m[2]));
  }

  Future<void> _event(_Sub sub, Object? raw) async {
    final e = NostrEvent.parse(raw);
    // Номер вместе с подписью: подделка с тем же номером не вытеснит настоящее событие.
    // Проверка подписи дорогая: поток мусора не должен отодвинуть всё остальное на минуты.
    if (e == null || _checking > 1500 || !sub.filters.any(e.matches)) return;
    if (!sub.seen.add('${e.id}${e.sig}')) return;
    if (sub.seen.length > 5000) sub.seen.remove(sub.seen.first);
    _checking++;
    final bool good;
    try {
      good = await NostrCrypto.instance.verify(e);
    } finally {
      _checking--;
    }
    if (!good || _closed || !_subs.containsValue(sub)) return;
    await sub.on(e);
  }

  void subscribe(String id, List<Map<String, Object?>> filters, FutureOr<void> Function(NostrEvent e) on) {
    if (_subs.containsKey(id)) unsubscribe(id);
    _subs[id] = _Sub(filters, on);
    for (final ws in _live.values) {
      _put(ws, ['REQ', id, ...filters]);
    }
  }

  void unsubscribe(String id) {
    if (_subs.remove(id) == null) return;
    for (final ws in _live.values) {
      _put(ws, ['CLOSE', id]);
    }
  }

  /// Мимолётное сообщение: не хранится и не ждёт ответа.
  void cast(NostrEvent e) {
    for (final ws in _live.values) {
      _put(ws, ['EVENT', e.toJson()]);
    }
  }

  /// Сохраняемое событие. true — принял хотя бы один ретранслятор. Без сети отправится при подключении.
  Future<bool> publish(NostrEvent e, {Duration wait = const Duration(seconds: 10)}) async {
    final done = Completer<bool>();
    var refused = 0;
    _outbox.removeWhere((x) => x.pub == e.pub && x.kind == e.kind && x.tag('d') == e.tag('d'));
    _outbox.add(e);
    if (_outbox.length > 200) _outbox.removeAt(0);
    _acks[e.id] = (ok) {
      if (ok) _outbox.remove(e);
      if (!done.isCompleted && (ok || ++refused >= max(1, _live.length))) done.complete(ok);
    };
    cast(e);
    final ok = await done.future.timeout(wait, onTimeout: () => false);
    if (ok) Timer(const Duration(seconds: 20), () => _acks.remove(e.id));
    return ok;
  }

  Future<void> close() async {
    _closed = true;
    NetRoute.opened.removeListener(_hurry);
    for (final t in _timers.values) {
      t.cancel();
    }
    final l = [..._live.values];
    _live.clear();
    _subs.clear();
    await Future.wait([for (final ws in l) ws.close().then((_) {}, onError: (Object _) {})]);
  }
}
