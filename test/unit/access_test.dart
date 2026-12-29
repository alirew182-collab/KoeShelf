import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/gate.dart';
import 'package:koeshelf/core/network/route.dart';
import 'package:koeshelf/features/access/access.dart';
import 'package:koeshelf/features/access/config.dart';
import 'package:koeshelf/features/access/system_proxy.dart';
import 'package:koeshelf/features/access/vault.dart';

final _key = base64Encode(List.filled(32, 7));

String conf({String extra = '', String dns = 'DNS = 10.2.0.1', String end = 'Endpoint = 192.0.2.1:51820'}) =>
    '[Interface]\n# Тест\nPrivateKey = $_key\nAddress = 10.2.0.2/32\n$dns\n$extra\n\n[Peer]\nPublicKey = $_key\nAllowedIPs = 0.0.0.0/0\n$end\n';

/// Тест: HTTP-прокси, который на любой CONNECT отвечает сам. Считает, сколько раз его просили.
class FakeProxy {
  late HttpServer site;
  late ServerSocket server;
  int asked = 0;
  final open = <Socket>[];
  Future<void> start([int port = 0]) async {
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    server.listen((s) {
      open.add(s);
      s.listen((_) {
        asked++;
        s.write('HTTP/1.1 200 OK\r\nContent-Length: 8\r\nConnection: close\r\n\r\nloc=KZ\n\n');
      }, onError: (Object _) {});
    });
  }

  Future<void> stop() async {
    await server.close();
    for (final s in open) {
      s.destroy();
    }
  }
}

void main() {
  test('WireGuard: берём только известные поля, команды из файла не выполняются', () {
    final c = WgConfig.parse(
      conf(extra: 'PostUp = calc.exe\nWGConfig = C:/secret\nMTU = 1420'),
      name: 'Тест',
    );
    final s = c.script('192.0.2.1:51820', 1080);
    expect(s, isNot(contains('calc')));
    expect(s, isNot(contains('WGConfig')));
    expect(s, contains('MTU = 1420'));
    expect(s, contains('DNS = 10.2.0.1'));
    expect(s, contains('BindAddress = 127.0.0.1:1080'));
    expect(WgConfig.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>).fields, c.fields);
  });

  test('WireGuard: без DNS имена не уходят в систему, плохой файл объясняет причину', () {
    expect(WgConfig.parse(conf(dns: '')).fields['DNS'], '1.1.1.1');
    expect(WgConfig.parse(conf(end: 'Endpoint = [2001:db8::1]:51820')).endpoint, '[2001:db8::1]:51820');
    for (final bad in ['привет', conf().replaceFirst(_key, 'xx'), conf(end: '')]) {
      expect(() => WgConfig.parse(bad), throwsA(isA<AppError>()));
    }
  });

  test('прокси во всех привычных видах', () {
    final a = ProxyEntry.parse('socks5://us%40er:p:ss@192.0.2.1:1080');
    expect((a.host, a.port, a.user, a.pass, a.http), ('192.0.2.1', 1080, 'us@er', 'p:ss', false));
    final b = ProxyEntry.parse('192.0.2.1:8080:имя:пароль');
    expect((b.user, b.pass), ('имя', 'пароль'));
    expect(ProxyEntry.parse('http://192.0.2.1:3128').http, isTrue);
    expect(ProxyEntry.parse('https://t.me/socks?server=192.0.2.1&port=443&user=u&pass=p').user, 'u');
    expect(a.label, isNot(contains('ss@')));
    for (final bad in ['', 'просто текст', 'ftp://192.0.2.1:1', '192.0.2.1:99999', 'socks5://192.0.2.1']) {
      expect(() => ProxyEntry.parse(bad), throwsA(isA<AppError>()), reason: bad);
    }
  });

  test('свои мосты: лишняя строка не попадёт в настройки программы', () {
    expect(parseBridges('Bridge obfs4 192.0.2.1:443 AAAA cert=x iat-mode=0\n\n192.0.2.2:9001'), hasLength(2));
    expect(() => parseBridges('obfs4 192.0.2.1:443\nLog debug file C:/x'), throwsA(isA<AppError>()));
  });

  test('прокси Windows читается во всех видах', () {
    Hop h(String s) => parseSystemProxy(s);
    expect((h('127.0.0.1:7890').way, h('127.0.0.1:7890').port), (Way.http, 7890));
    expect(h('http=a:1;https=b:2').host, 'b');
    expect(h('socks=127.0.0.1:1080').way, Way.socks);
    expect(h('').way, Way.direct);
  });

  test('ключи на диске закрыты и открываются обратно', () async {
    final d = await Directory.systemTemp.createTemp('koe_vault');
    final v = Vault('access', dir: () async => d);
    expect(await v.read(), isNull);
    await v.write(
      AccessSecrets(
        vpns: [WgConfig.parse(conf(), name: 'Тест')],
        bridges: 'б',
      ).encode(),
    );
    final raw = latin1.decode(await File('${d.path}/access.sealed').readAsBytes());
    expect(raw, isNot(contains(_key)));
    final back = AccessSecrets.decode((await v.read())!);
    expect(back.vpns.single.name, 'Тест');
    await File('${d.path}/access.sealed').writeAsString('мусор');
    expect(await v.read(), isNull);
    await d.delete(recursive: true);
  }, skip: !Platform.isWindows);

  group('Доступ', () {
    late AppDatabase db;
    late ProviderContainer c;
    late Access a;
    late FakeProxy p;
    late Directory d;
    Future<void> make(Map<String, String> settings) async {
      c = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
          settingsProvider.overrideWith(() => SettingsNotifier(settings)),
        ],
      );
      a = Access(
        c,
        vault: Vault('access', dir: () async => d),
        sites: const ['http://site.test/trace'],
        watchEvery: const Duration(milliseconds: 300),
      );
    }

    Future<void> until(bool Function() ok) async {
      for (var i = 0; i < 100 && !ok(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(ok(), isTrue);
    }

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = RouteOverrides();
      d = await Directory.systemTemp.createTemp('koe_access');
      db = AppDatabase(NativeDatabase.memory());
      p = FakeProxy();
      await p.start();
    });
    tearDown(() async {
      await a.close();
      c.dispose();
      await db.close();
      await p.stop();
      NetRoute.port = null;
      NetRoute.closed = false;
      await d.delete(recursive: true);
    });

    test('подключается, при обрыве закрывает сеть и сам возвращается', () async {
      await make({'access_mode': 'proxy'});
      await a.open();
      await a.start();
      expect((a.status, NetRoute.port), (AccessStatus.off, null));
      await a.saveSecrets(
        AccessSecrets(
          proxies: [ProxyEntry('127.0.0.1', p.server.port, http: true, user: 'u', pass: 'тайна')],
        ),
      );
      await a.connect();
      expect(a.status, AccessStatus.on);
      expect(a.last.country, 'KZ');
      expect((NetRoute.port, NetRoute.closed), (a.port, false));

      final port = p.server.port;
      await p.stop();
      await until(() => a.status != AccessStatus.on);
      expect(NetRoute.closed, isTrue);
      expect(NetRoute.port, a.port, reason: 'напрямую без решения человека нельзя');
      final q = HttpClient();
      final r = await (await q.getUrl(Uri.parse('http://site.test/x'))).close();
      expect(r.statusCode, 502);
      expect(errorText(const SocketException('x')), contains('Доступ'));

      await p.start(port);
      await until(() => a.status == AccessStatus.on);
      await a.disconnect();
      expect((a.status, NetRoute.port, NetRoute.closed), (AccessStatus.off, null, false));
      expect(a.log.map((e) => e.$2).join(), isNot(contains('тайна')));
    });

    test('после перезапуска сеть закрыта, пока режим не заработал', () async {
      await make({'access_mode': 'proxy', 'access_on': '1'});
      await a.open();
      expect((NetRoute.port, NetRoute.closed, a.status), (a.port, true, AccessStatus.connecting));
      await a.start();
      expect(a.status, AccessStatus.lost);
      expect(a.error, contains('добавьте прокси'));
      expect(NetRoute.closed, isTrue);
    });

    test('отмена во время подключения не оставляет режим включённым', () async {
      await make({'access_mode': 'proxy'});
      await a.open();
      await a.start();
      // Никто не отвечает: TEST-NET.
      await a.saveSecrets(const AccessSecrets(proxies: [ProxyEntry('192.0.2.1', 9)]));
      final f = a.connect();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(NetRoute.closed, isTrue);
      await a.disconnect();
      await f;
      expect((a.status, NetRoute.port, a.wanted), (AccessStatus.off, null, false));
    });

    test('соединения, открытые до включения, обрываются', () async {
      final s = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      s.listen((r) async => WebSocketTransformer.upgrade(r));
      final me = [
        for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
          for (final x in i.addresses) x,
      ].firstOrNull;
      await make({'access_mode': 'proxy'});
      await a.open();
      await a.start();
      // Домашние адреса «Доступ» не трогает: соединение должно остаться.
      final home = await WebSocket.connect('ws://${me?.address ?? '127.0.0.1'}:${s.port}');
      await a.saveSecrets(AccessSecrets(proxies: [ProxyEntry('127.0.0.1', p.server.port, http: true)]));
      await a.connect();
      expect(home.readyState, WebSocket.open);
      await home.close();
      await s.close(force: true);
    });
  });
}
