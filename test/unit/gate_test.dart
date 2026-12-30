import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/network/gate.dart';

/// Тест: маленький SOCKS5-сервер. Запоминает, куда просили соединить, и всё ведёт на [to].
Future<(ServerSocket, List<String>)> socks(int to, {String? user}) async {
  final asked = <String>[], s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  s.listen((c) async {
    final got = <int>[];
    Socket? far;
    var step = 0;
    c.listen(
      (d) async {
        if (far != null) return far!.add(d);
        got.addAll(d);
        if (step == 0 && got.length >= 2 + got[1]) {
          got.removeRange(0, 2 + got[1]);
          step = user == null ? 2 : 1;
          c.add([5, user == null ? 0 : 2]);
        }
        if (step == 1 && got.length > 2) {
          final n = got[1], name = utf8.decode(got.sublist(2, 2 + n));
          got.clear();
          step = 2;
          c.add([1, name == user ? 0 : 1]);
          return;
        }
        if (step == 2 && got.length > 6 && got[3] == 3 && got.length >= 7 + got[4]) {
          asked.add(utf8.decode(got.sublist(5, 5 + got[4])));
          final f = await Socket.connect('127.0.0.1', to);
          // Именно close: destroy выбросил бы ещё не отправленный хвост.
          f.listen(c.add, onDone: c.close, onError: (Object _) {});
          far = f;
          c.add([5, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
        }
      },
      onDone: () => far?.destroy(),
      onError: (Object _) {},
    );
  });
  return (s, asked);
}

void main() {
  late HttpServer site;
  final big = Uint8List.fromList(List.generate(3000000, (i) => i * 7 & 255));
  setUp(() async {
    site = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    site.listen((r) async {
      if (WebSocketTransformer.isUpgradeRequest(r)) {
        final w = await WebSocketTransformer.upgrade(r);
        w.listen((m) => w.add('Тест $m'));
        return;
      }
      if (r.uri.path == '/big') {
        r.response.add(big);
      } else {
        r.response.write('Тест ${r.method} ${r.uri} ${await utf8.decodeStream(r)}');
      }
      await r.response.close();
    });
  });
  tearDown(() => site.close(force: true));

  HttpClient through(int port) => HttpClient()..findProxy = (_) => 'PROXY 127.0.0.1:$port';
  Future<String> get(HttpClient c, String url, {String? body}) async {
    final q = await c.openUrl(body == null ? 'GET' : 'POST', Uri.parse(url));
    if (body != null) q.add(utf8.encode(body));
    final r = await q.close();
    if (r.statusCode != 200) throw HttpException('${r.statusCode} ${r.reasonPhrase}');
    return utf8.decodeStream(r);
  }

  test('закрытый шлюз не выпускает ничего', () async {
    final g = GateServer();
    await g.start();
    final (s, asked) = await socks(site.port);
    await expectLater(get(through(g.port), 'http://site.test/a'), throwsA(isA<HttpException>()));
    await expectLater(get(through(g.port), 'https://site.test/a'), throwsA(isA<HttpException>()));
    expect(asked, isEmpty);
    await g.stop();
    await s.close();
  });

  test('через SOCKS5 уходит имя сайта, а не его адрес; пароль проверяется', () async {
    final (s, asked) = await socks(site.port, user: 'тест');
    final g = GateServer();
    await g.start(
      hop: Hop(Way.socks, host: '127.0.0.1', port: s.port, user: 'тест', pass: 'x'),
    );
    final c = through(g.port);
    expect(await get(c, 'http://site.test/a?b=1'), 'Тест GET /a?b=1 ');
    expect(await get(c, 'http://site.test/p', body: 'тело'), 'Тест POST /p тело');
    expect(asked, ['site.test', 'site.test']);
    g.hop = Hop(Way.socks, host: '127.0.0.1', port: s.port, user: 'чужой', pass: 'x');
    await expectLater(get(c, 'http://site.test/a'), throwsA(isA<HttpException>()));
    await g.stop();
    await s.close();
  });

  test('большой файл цел, счётчики растут, комнаты работают через шлюз', () async {
    final (s, _) = await socks(site.port);
    final g = await Gate.open(Hop(Way.socks, host: '127.0.0.1', port: s.port));
    final c = through(g.port), traffic = <(int, int)>[];
    final sub = g.traffic.listen(traffic.add);
    final r = await (await c.getUrl(Uri.parse('http://site.test/big'))).close();
    final all = BytesBuilder();
    await r.forEach(all.add);
    expect(all.takeBytes(), big);
    final w = await WebSocket.connect('ws://room.test/ws', customClient: c);
    w.add('привет');
    expect(await w.first, 'Тест привет');
    await w.close();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(traffic.last.$2, greaterThan(big.length));
    await sub.cancel();
    g.close();
    await s.close();
  });

  test('смена режима обрывает прежние соединения', () async {
    final (s, _) = await socks(site.port);
    final g = GateServer();
    await g.start(
      hop: Hop(Way.socks, host: '127.0.0.1', port: s.port),
    );
    final w = await WebSocket.connect('ws://room.test/ws', customClient: through(g.port));
    final ended = w.drain<void>().then((_) => true, onError: (Object _) => true);
    g.hop = Hop.closed;
    expect(await ended.timeout(const Duration(seconds: 3)), isTrue);
    await g.stop();
    await s.close();
  });

  test('HTTP-прокси: пароль и отказ', () async {
    final heads = <String>[];
    final p = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    p.listen(
      (c) => c.listen((d) {
        heads.add(latin1.decode(d));
        c.write('HTTP/1.1 407 No\r\nContent-Length: 0\r\n\r\n');
      }, onError: (Object _) {}),
    );
    final g = GateServer();
    await g.start(
      hop: Hop(Way.http, host: '127.0.0.1', port: p.port, user: 'u', pass: 'p'),
    );
    await expectLater(get(through(g.port), 'https://site.test/'), throwsA(isA<HttpException>()));
    expect(heads.single, startsWith('CONNECT site.test:443 HTTP/1.1'));
    expect(heads.single, contains('Proxy-Authorization: Basic ${base64Encode(utf8.encode('u:p'))}'));
    await g.stop();
    await p.close();
  });

  test('домашние адреса отличаются от адресов интернета', () {
    for (final h in [
      'localhost',
      '127.0.0.1',
      '192.168.1.5',
      '10.0.0.1',
      '172.20.1.1',
      '[::1]',
      'fe80::1',
      'tv.local',
      '::ffff:192.168.0.1',
    ]) {
      expect(isHome(h), isTrue, reason: h);
    }
    for (final h in ['172.32.0.1', '8.8.8.8', 'localhost.example.com', '2606:4700::1111', '10.example.com']) {
      expect(isHome(h), isFalse, reason: h);
    }
  });
}
