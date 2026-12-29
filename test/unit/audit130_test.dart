// Находки независимых проверок версии 1.3.0. Данные: Тест.
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show ResponseBody;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/device.dart';
import 'package:koeshelf/core/network/route.dart';
import 'package:koeshelf/core/network/safe_image.dart';
import 'package:koeshelf/features/access/access.dart';
import 'package:koeshelf/features/access/config.dart';
import 'package:koeshelf/features/access/vault.dart';

import '../fake_engine.dart';
import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('с «Доступом» имя сервера картинок у системы не спрашивается', () async {
    final asked = <String>[];
    final was = lookupHost;
    lookupHost = (h) async {
      asked.add(h);
      return [InternetAddress('93.184.216.34')];
    };
    addTearDown(() {
      lookupHost = was;
      NetRoute.port = null;
    });
    final dio = fakeDio(FakeAdapter((_, _) => ResponseBody.fromBytes(FakeEngine.png, 200)));
    expect(await loadPageImage(dio, 'https://cdn.test/1.png', 'https://a.test/1'), isA<Uint8List>());
    expect(asked, ['cdn.test']);
    NetRoute.port = 9;
    await loadPageImage(dio, 'https://cdn.test/1.png', 'https://a.test/1');
    expect(asked, ['cdn.test'], reason: 'второй раз имя не ушло мимо «Доступа»');
    await expectLater(loadPageImage(dio, 'http://192.168.0.1/1.png', 'https://a.test/1'), throwsA(anything));
  });

  test('«Удалить всё» стирает ключи VPN и прокси', () async {
    final root = Directory.systemTemp.createTempSync('wipe_access');
    customDataDir = root.path;
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
      customDataDir = null;
      root.deleteSync(recursive: true);
    });
    final a = c.read(accessProvider);
    await a.saveSecrets(AccessSecrets(proxies: [ProxyEntry.parse('192.0.2.1:1080:тест:тест')]));
    expect(await Vault('access').read(), isNotNull);
    await a.wipe();
    expect(await Vault('access').read(), isNull);
    expect(a.secrets.proxies, isEmpty);
  }, skip: !Platform.isWindows);

  test('программы Windows запускаются по полному пути', () {
    for (final n in ['reg', 'explorer']) {
      expect(File(systemExe(n)).isAbsolute && File(systemExe(n)).existsSync(), isTrue, reason: n);
    }
  }, skip: !Platform.isWindows);
}
