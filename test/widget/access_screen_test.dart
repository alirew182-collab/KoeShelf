import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/features/access/access.dart';
import 'package:koeshelf/features/access/config.dart';
import 'package:koeshelf/features/access/probe.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  for (final lang in ['ru', 'en']) {
    for (final m in AccessMode.values) {
      testWidgets('режим ${m.name} · $lang · узкий экран и крупный шрифт', (t) async {
        await t.runAsync(() => loadLanguage(lang));
        addTearDown(() => loadLanguage('ru'));
        t.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final a = await pumpApp(
          t,
          size: const Size(360, 780),
          route: '/access',
          settings: {'locale': lang, 'access_mode': m.name},
        );
        a.container.read(accessProvider).secrets = const AccessSecrets(
          vpns: [
            WgConfig('Тест', {'Endpoint': '192.0.2.1:51820'}),
          ],
          proxies: [ProxyEntry('192.0.2.1', 1080, user: 'u', pass: 'тайна')],
        );
        await t.pump(const Duration(seconds: 1));
        await t.drag(find.byType(SingleChildScrollView).last, const Offset(0, -500));
        await t.pump(const Duration(seconds: 1));
        expect(t.takeException(), isNull);
        expect(find.textContaining('тайна'), findsNothing);
        await shot(t, a, 'access-${m.name}-$lang');
        await close(t);
      });
    }
  }

  testWidgets('подключено и обрыв: состояние видно, решение за человеком', (t) async {
    final c = await pumpApp(t, route: '/access'), a = c.container.read(accessProvider);
    a
      ..working = 'ByeDPI, приём 4'
      ..last = const Probe(3, 3, 210, 'KZ')
      ..totalDown = 15000000
      ..down = 420000
      ..progress = 1
      ..speed = 98.6
      ..status = AccessStatus.on;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    a.notifyListeners();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Подключено'), findsOneWidget);
    expect(find.text('Отключить'), findsOneWidget);
    expect(find.text('210 мс'), findsOneWidget);
    await shot(t, c, 'access-on');
    a
      ..status = AccessStatus.lost
      ..error = 'Связь через «Доступ» оборвалась.';
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    a.notifyListeners();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Повторить'), findsOneWidget);
    expect(find.text('Выключить и идти напрямую'), findsOneWidget);
    await shot(t, c, 'access-lost');
    // На других вкладках об этом напоминает полоса.
    await t.tap(find.text('Главная').last);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Запросы остановлены'), findsOneWidget);
    await shot(t, c, 'access-bar');
    await close(t);
  });
}
