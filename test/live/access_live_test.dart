// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/network/route.dart';
import 'package:koeshelf/features/access/access.dart';
import 'package:koeshelf/features/access/config.dart';
import 'package:koeshelf/features/access/engine.dart';
import 'package:koeshelf/features/access/vault.dart';

/// Живая проверка: KOESHELF_LIVE=1, MODE=bye|tor|auto, BRIDGE=none|obfs4|meek|snowflake.
/// Программы берутся из windows/access.
void main() {
  final env = Platform.environment;
  test(
    'режим подключается и сайты видят другой путь',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = RouteOverrides();
      final mode = env['MODE'] ?? 'bye', bridge = env['BRIDGE'] ?? 'none';
      // Пробел и русские буквы: у людей такие имена папок.
      final d = await Directory('${Directory.systemTemp.path}/Тест доступа $mode $bridge').create();
      customDataDir = d.path;
      final db = AppDatabase(NativeDatabase.memory());
      final c = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
          settingsProvider.overrideWith(
            () => SettingsNotifier({
              'access_mode': mode,
              'access_bridge': bridge,
              'access_profile': ?env['PROFILE'],
            }),
          ),
        ],
      );
      final a = Access(
        c,
        launcher: Launcher(folder: env['ACCESS_DIR']),
        vault: Vault('access'),
      );
      await a.open();
      await a.start();
      final t = Stopwatch()..start();
      await a.connect();
      for (final e in a.log) {
        print(e.$2);
      }
      print('ИТОГ $mode $bridge: ${a.status.name} за ${t.elapsed.inSeconds} с, страна ${a.last.country}');
      if (a.status == AccessStatus.on) {
        final h = HttpClient();
        final r = await (await h.getUrl(Uri.parse('https://check.torproject.org/api/ip'))).close();
        final tor = (jsonDecode(await utf8.decodeStream(r)) as Map)['IsTor'];
        print('через Tor: $tor');
        if (mode == 'tor') expect(tor, isTrue);
        if (mode == 'bye') expect(tor, isFalse);
        await a.measure().catchError((Object e) => print('скорость: $e'));
        print('скорость ${a.speed?.toStringAsFixed(1)} Мбит/с, получено ${a.totalDown}');
      }
      final on = a.status == AccessStatus.on;
      await a.disconnect();
      await a.close();
      await db.close();
      if (on) expect(NetRoute.port, isNull);
      expect(on, isTrue);
    },
    skip: env['KOESHELF_LIVE'] != '1' || env['MODE'] == 'vpn',
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test('VPN: свой сервер WireGuard на этом же компьютере', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = RouteOverrides();
    customDataDir = (await Directory.systemTemp.createTemp('Тест vpn')).path;
    final site = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    site.listen((r) => (r.response..write('loc=TT\n')).close());
    Future<(String, String)> keys() async {
      final k = await X25519().newKeyPair();
      return (
        base64Encode(await k.extractPrivateKeyBytes()),
        base64Encode((await k.extractPublicKey()).bytes),
      );
    }

    final (a1, a2) = await keys();
    final (b1, b2) = await keys();
    final server = await Process.start('${env['ACCESS_DIR']}/koewg.exe', []);
    server.stdin.write(
      '[Interface]\nPrivateKey = $a1\nAddress = 203.0.113.1/32\nDNS = 203.0.113.1\nListenPort = 51899\n'
      '[Peer]\nPublicKey = $b2\nAllowedIPs = 10.9.0.2/32\n'
      '[TCPServerTunnel]\nListenPort = 80\nTarget = 127.0.0.1:${site.port}\n#end\n',
    );
    await server.stdout.first;
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({'access_mode': 'vpn'})),
      ],
    );
    final a = Access(
      c,
      launcher: Launcher(folder: env['ACCESS_DIR']),
      sites: const ['http://203.0.113.1/trace'],
    );
    await a.open();
    await a.start();
    await a.saveSecrets(
      AccessSecrets(
        vpns: [
          WgConfig.parse(
            '[Interface]\nPrivateKey = $b1\nAddress = 10.9.0.2/32\n[Peer]\nPublicKey = $a2\nAllowedIPs = 0.0.0.0/0\nEndpoint = 127.0.0.1:51899',
            name: 'Тест',
          ),
        ],
      ),
    );
    expect((await a.check(vpn: a.secrets.vpns.single)).ok, isTrue);
    await a.connect();
    print(a.log.map((e) => e.$2).join(' | '));
    expect((a.status, a.last.country), (AccessStatus.on, 'TT'));
    expect(a.log.map((e) => e.$2).join(), isNot(contains(b1)));
    await a.disconnect();
    await a.close();
    server.kill();
    await site.close(force: true);
    await db.close();
  }, skip: env['KOESHELF_LIVE'] != '1' || env['MODE'] != 'vpn');
}
