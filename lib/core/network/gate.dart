import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

/// Куда шлюз отдаёт соединения.
enum Way {
  /// Напрямую: «Доступ» выключен.
  direct,

  /// Никуда. Так шлюз стоит, пока выбранный режим подключается или оборвался.
  closed,
  socks,
  http,
}

/// Следующее звено за шлюзом. [resolve] — имена сайтов узнаём сами через это же звено, а не у провайдера:
/// так нужно ByeDPI, который иначе спросил бы систему.
class Hop {
  const Hop(this.way, {this.host = '', this.port = 0, this.user = '', this.pass = '', this.resolve = false});
  static const direct = Hop(Way.direct), closed = Hop(Way.closed);
  final Way way;
  final String host, user, pass;
  final int port;
  final bool resolve;
}

/// Причина, по которой шлюз не выпустил запрос.
class GateException implements IOException {
  const GateException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Свой компьютер и домашняя сеть: они не видны из интернета, и вести к ним через обход некуда.
bool isHome(String host) {
  final h = host.toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '');
  if (h == 'localhost' || h.endsWith('.localhost') || h.endsWith('.local')) return true;
  final a = InternetAddress.tryParse(h);
  if (a == null) return false;
  final b = a.rawAddress;
  if (a.type == InternetAddressType.IPv6) {
    if (a.isLoopback || a.isLinkLocal || b[0] & 0xfe == 0xfc) return true;
    // ::ffff:192.168.0.1 — тот же домашний адрес, записанный иначе.
    final v4 = b.take(10).every((x) => x == 0) && b[10] == 0xff && b[11] == 0xff;
    return v4 && isHome(b.skip(12).join('.'));
  }
  return b[0] == 127 ||
      b[0] == 0 ||
      b[0] == 100 && b[1] >= 64 && b[1] < 128 ||
      b[0] == 10 ||
      b[0] == 192 && b[1] == 168 ||
      b[0] == 172 && b[1] >= 16 && b[1] < 32 ||
      b[0] == 169 && b[1] == 254;
}

/// Сокет, из которого можно сначала прочитать приветствие, а потом пустить остальное потоком.
class _Link {
  _Link(this.socket) {
    socket.setOption(SocketOption.tcpNoDelay, true);
    _sub = socket.listen(
      (d) {
        if (_out != null) return _out!.add(d);
        _had.add(d);
        _wake();
      },
      onError: (Object _) => _finish(),
      onDone: _finish,
    );
    // Ошибка записи приходит сюда; без обработчика она закрыла бы весь шлюз.
    socket.done.then((_) {}, onError: (Object _) {});
  }
  final Socket socket;
  late final StreamSubscription<Uint8List> _sub;
  final _had = BytesBuilder(copy: false);
  StreamController<List<int>>? _out;
  Completer<void>? _more;
  bool ended = false;

  void _wake() {
    final m = _more;
    _more = null;
    m?.complete();
  }

  void _finish() {
    ended = true;
    _wake();
    unawaited(_out?.close());
  }

  Future<void> _wait() {
    if (ended) throw const GateException('соединение закрыто');
    return (_more ??= Completer()).future;
  }

  Future<Uint8List> read(int n) async {
    while (_had.length < n) {
      await _wait();
    }
    final all = _had.takeBytes();
    if (all.length > n) _had.add(Uint8List.sublistView(all, n));
    return Uint8List.sublistView(all, 0, n);
  }

  /// Заголовок запроса или ответа вместе с пустой строкой.
  Future<String> head() async {
    while (true) {
      final all = _had.toBytes();
      for (var i = 3; i < all.length; i++) {
        if (all[i] == 10 && all[i - 1] == 13 && all[i - 2] == 10 && all[i - 3] == 13) {
          return latin1.decode(await read(i + 1));
        }
      }
      if (all.length > 65536) throw const GateException('слишком длинный заголовок');
      await _wait();
    }
  }

  /// Всё прочитанное и дальнейшее. Медленный получатель притормаживает отправителя.
  Stream<List<int>> rest() {
    final c = _out = StreamController<List<int>>(
      sync: true,
      onPause: _sub.pause,
      onResume: _sub.resume,
      onCancel: _sub.cancel,
    );
    if (_had.isNotEmpty) c.add(_had.takeBytes());
    if (ended) unawaited(c.close());
    return c.stream;
  }

  void kill() {
    ended = true;
    _wake();
    socket.destroy();
  }
}

/// Локальный прокси приложения. Принимает только этот компьютер или телефон.
class GateServer {
  GateServer({this.patience = const Duration(seconds: 25)});
  final Duration patience;
  late ServerSocket _server;
  int get port => _server.port;
  Hop _hop = Hop.closed;
  final _live = <_Link>{};
  int up = 0, down = 0;

  Future<void> start({int port = 0, Hop hop = Hop.closed}) async {
    _hop = hop;
    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    _server.listen(_serve, onError: (Object _) {});
  }

  Hop get hop => _hop;

  /// Меняет звено и обрывает всё, что шло по-старому: прежнее соединение не должно дожить мимо обхода.
  set hop(Hop h) {
    _hop = h;
    _names.clear();
    for (final l in _live.toList()) {
      l.kill();
    }
    _live.clear();
  }

  Future<void> stop() async {
    await _server.close();
    hop = Hop.closed;
    _dns?.close(force: true);
  }

  _Link _keep(_Link l) {
    _live.add(l);
    return l;
  }

  Future<void> _serve(Socket s) async {
    final client = _keep(_Link(s)), by = _hop;
    _Link? far;
    try {
      final head = await client.head().timeout(const Duration(seconds: 30));
      final lines = head.split('\r\n'), first = lines.first.split(' ');
      if (first.length < 3) throw const GateException('непонятный запрос');
      final connect = first[0] == 'CONNECT';
      final uri = Uri.parse(connect ? 'x://${first[1]}' : first[1]);
      if (uri.host.isEmpty) throw const GateException('непонятный адрес');
      final port = uri.hasPort ? uri.port : (connect ? 443 : 80);
      if (by.way == Way.closed && !isHome(uri.host)) throw const GateException('закрыто');
      final plainHttp = !connect && by.way == Way.http && !isHome(uri.host);
      far = plainHttp
          ? await _open(by.host, by.port)
          : await _dial(isHome(uri.host) ? Hop.direct : by, uri.host, port);
      // Пока соединялись, режим сменился: такое соединение уже никому нельзя отдавать.
      if (!identical(by, _hop)) throw const GateException('режим сменился');
      if (connect) {
        client.socket.write('HTTP/1.1 200 OK\r\n\r\n');
      } else {
        far.socket.add(latin1.encode(_forward(first, lines, uri, by, whole: plainHttp)));
      }
      await Future.wait([_pour(client, far, true), _pour(far, client, false)]);
    } catch (e) {
      try {
        final closed = e is GateException && e.message == 'закрыто';
        s.write(
          'HTTP/1.1 502 ${closed ? 'Access closed' : 'Access failed'}\r\nContent-Length: 0\r\nConnection: close\r\n\r\n',
        );
        await s.flush();
      } catch (_) {
        // Клиент уже ушёл.
      }
    } finally {
      _live.remove(client);
      client.kill();
      if (far != null) {
        _live.remove(far);
        far.kill();
      }
    }
  }

  /// Запрос без шифрования: убираем служебное и просим одно соединение на один ответ.
  static String _forward(List<String> first, List<String> lines, Uri uri, Hop by, {required bool whole}) {
    final path = '${uri.path.isEmpty ? '/' : uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
    final socket = lines.any((l) => l.toLowerCase().startsWith('upgrade:'));
    return [
      '${first[0]} ${whole ? first[1] : path} ${first[2]}',
      for (final l in lines.skip(1))
        if (l.isNotEmpty &&
            !RegExp(r'^proxy-', caseSensitive: false).hasMatch(l) &&
            (socket || !RegExp(r'^connection:', caseSensitive: false).hasMatch(l)))
          l,
      if (!socket) 'Connection: close',
      if (whole && by.user.isNotEmpty) _basic(by),
      '',
      '',
    ].join('\r\n');
  }

  static String _basic(Hop h) =>
      'Proxy-Authorization: Basic ${base64Encode(utf8.encode('${h.user}:${h.pass}'))}';

  Future<void> _pour(_Link from, _Link to, bool out) async {
    try {
      await to.socket.addStream(
        from.rest().map((d) {
          out ? up += d.length : down += d.length;
          return d;
        }),
      );
      await to.socket.close();
    } catch (_) {
      to.kill();
    }
  }

  Future<_Link> _open(String host, int port) async =>
      _keep(_Link(await Socket.connect(host, port, timeout: patience)));

  Future<_Link> _dial(Hop h, String host, int port) async {
    final target = h.resolve && InternetAddress.tryParse(host) == null ? await _name(host) : host;
    switch (h.way) {
      case Way.closed:
        throw const GateException('закрыто');
      case Way.direct:
        return _open(host, port);
      case Way.socks:
        final l = await _open(h.host, h.port);
        try {
          await _socks(l, h, target, port).timeout(patience);
          return l;
        } catch (_) {
          _live.remove(l);
          l.kill();
          rethrow;
        }
      case Way.http:
        final l = await _open(h.host, h.port),
            to = target.contains(':') ? '[$target]:$port' : '$target:$port';
        try {
          l.socket.write(
            'CONNECT $to HTTP/1.1\r\nHost: $to\r\n${h.user.isEmpty ? '' : '${_basic(h)}\r\n'}\r\n',
          );
          final r = await l.head().timeout(patience);
          if (!RegExp(r'^HTTP/1\.\d 2').hasMatch(r)) throw const GateException('прокси отказал');
          return l;
        } catch (_) {
          _live.remove(l);
          l.kill();
          rethrow;
        }
    }
  }

  static Future<void> _socks(_Link l, Hop h, String host, int port) async {
    final auth = h.user.isNotEmpty;
    l.socket.add([5, auth ? 2 : 1, 0, if (auth) 2]);
    final m = await l.read(2);
    if (m[0] != 5 || m[1] == 0xff) throw const GateException('прокси отказал');
    if (m[1] == 2) {
      final u = utf8.encode(h.user), p = utf8.encode(h.pass);
      l.socket.add([1, u.length, ...u, p.length, ...p]);
      if ((await l.read(2))[1] != 0) throw const GateException('прокси не принял имя или пароль');
    }
    final a = InternetAddress.tryParse(host);
    final name = utf8.encode(host);
    if (a == null && name.length > 255) throw const GateException('непонятный адрес');
    l.socket.add([
      5, 1, 0, //
      ...a == null
          ? [3, name.length, ...name]
          : [a.type == InternetAddressType.IPv4 ? 1 : 4, ...a.rawAddress],
      port >> 8, port & 255,
    ]);
    final r = await l.read(4);
    if (r[1] != 0) throw const GateException('сайт не ответил через обход');
    final size = switch (r[3]) {
      1 => 4,
      4 => 16,
      _ => (await l.read(1))[0],
    };
    await l.read(size + 2);
  }

  // ---------- Имена сайтов через то же звено ----------

  final _names = <String, (List<String>, DateTime)>{};
  HttpClient? _dns;
  final _rnd = Random();

  Future<String> _name(String host) async {
    final had = _names[host];
    if (had != null && had.$2.isAfter(DateTime.now())) return had.$1[_rnd.nextInt(had.$1.length)];
    // Обращаемся к себе же, но по числовому адресу: так имя сервера спрашивать не нужно.
    final c = _dns ??= HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..findProxy = (_) => 'PROXY 127.0.0.1:$port';
    for (final server in ['1.1.1.1/dns-query', '8.8.8.8/resolve', '1.0.0.1/dns-query']) {
      try {
        final (list, ttl) = await () async {
          final q = await c.getUrl(
            Uri.parse('https://$server?name=${Uri.encodeQueryComponent(host)}&type=A'),
          );
          q.headers.set('accept', 'application/dns-json');
          final r = await q.close(), text = await utf8.decodeStream(r);
          final l = [
            for (final x in (jsonDecode(text) as Map)['Answer'] as List? ?? const [])
              // Имя чужого сайта не должно вести в домашнюю сеть.
              if ((x as Map)['type'] == 1 && !isHome('${x['data']}')) x,
          ];
          return (
            [for (final x in l) '${x['data']}'],
            l.fold(3600, (a, x) => min(a, (x['TTL'] as num? ?? 60).toInt())),
          );
        }().timeout(const Duration(seconds: 10));
        if (list.isEmpty) continue;
        _names[host] = (list, DateTime.now().add(Duration(seconds: max(60, ttl))));
        return list[_rnd.nextInt(list.length)];
      } catch (_) {
        continue;
      }
    }
    throw const GateException('не удалось узнать адрес сайта');
  }
}

/// Шлюз в отдельном потоке: загрузка видео не тормозит экран, а занятый экран — загрузку.
class Gate {
  Gate._(this.port, this._to, this._from, this._isolate);
  final int port;
  final SendPort _to;
  final Stream<Object?> _from;
  final Isolate _isolate;

  /// Сколько отправлено и получено с начала работы.
  Stream<(int, int)> get traffic => _from.where((m) => m is (int, int)).cast();

  static Future<Gate> open([Hop hop = Hop.closed]) async {
    final p = ReceivePort(), all = p.asBroadcastStream();
    final first = all.first;
    final i = await Isolate.spawn(_run, (p.sendPort, hop), errorsAreFatal: false, debugName: 'gate');
    final (port, to) = await first as (int, SendPort);
    return Gate._(port, to, all, i);
  }

  int _n = 0;

  /// Возвращается, когда шлюз уже работает по-новому.
  Future<void> use(Hop h) async {
    final id = ++_n, ok = _from.firstWhere((m) => m == id);
    _to.send((id, h));
    await ok;
  }

  void close() => _isolate.kill(priority: Isolate.immediate);

  static Future<void> _run((SendPort, Hop) a) async {
    final (out, hop) = a;
    final s = GateServer(), orders = ReceivePort();
    await s.start(hop: hop);
    orders.listen((m) {
      final (int id, Hop h) = m as (int, Hop);
      s.hop = h;
      out.send(id);
    });
    out.send((s.port, orders.sendPort));
    var last = (-1, -1);
    Timer.periodic(const Duration(seconds: 1), (_) {
      final now = (s.up, s.down);
      if (now != last) out.send(last = now);
    });
  }
}
