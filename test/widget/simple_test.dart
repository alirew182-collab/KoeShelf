import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/features/voices/voice_pack.dart';
import 'package:koeshelf/features/voices/voices_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// Приложение должно быть понятно за минуту: проверки критика из docs/SIMPLE_PLAN.md, экран 360×740.
void main() {
  const small = Size(360, 740);
  Rect box(WidgetTester t, Finder f) => t.getRect(f.first);

  for (final (name, scale) in [('обычный текст', '1'), ('очень крупный текст', '1.5')]) {
    testWidgets('первый экран: поиск, четыре дела и пять разделов, $name', (t) async {
      final a = await pumpApp(t, seeded: false, size: small, settings: {'text_scale': scale});
      for (final s in ['Найти мангу, аниме или книгу', 'Читать', 'Смотреть', 'Вместе', 'Озвучить', 'Моё']) {
        expect(find.text(s), findsWidgets, reason: s);
        if (scale == '1') expect(box(t, find.text(s)).bottom, lessThanOrEqualTo(small.height), reason: s);
      }
      expect(t.takeException(), isNull);
      await shot(t, a, 'simple-home-$scale');
      await close(t);
    });
  }

  testWidgets('карточка: главная кнопка видна без прокрутки', (t) async {
    final a = await pumpApp(t, route: '/work/{id}', size: small);
    final b = find.byWidgetPredicate((w) => w is FilledButton && w.onPressed != null);
    expect(b, findsWidgets);
    expect(box(t, b).bottom, lessThan(small.height - 64), reason: 'не под нижним меню');
    expect(t.takeException(), isNull);
    await shot(t, a, 'simple-work');
    await close(t);
  });

  testWidgets('с карточки можно сразу начать читать вместе', (t) async {
    await pumpApp(t, route: '/work/{id}', size: small);
    await t.tap(find.byType(PopupMenuButton<String>).first);
    await settle(t, 6);
    await t.tap(find.text('Читать и смотреть вместе'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle(t, 6);
    // Своего сервера ещё нет: сразу предлагают его создать, а не отправляют искать раздел.
    expect(find.text('Создать и позвать друга'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('настройки: главное сверху, остальное спрятано', (t) async {
    final a = await pumpApp(t, route: '/settings', size: small);
    expect(find.text('Размер текста'), findsOneWidget);
    expect(find.text('Предел скорости'), findsNothing);
    await t.tap(find.text('Крупный'));
    await settle(t, 6);
    expect(MediaQuery.textScalerOf(t.element(find.text('Размер текста'))).scale(10), closeTo(12.5, 0.01));
    expect(t.takeException(), isNull);
    await shot(t, a, 'simple-settings');
    await close(t);
  });

  for (final l in ['ru', 'en']) {
    testWidgets('голос: одна карточка с одной кнопкой, $l', (t) async {
      if (l == 'en') {
        await t.runAsync(() => loadLanguage('en'));
        addTearDown(() => loadLanguage('ru'));
      }
      final a = await pumpApp(t, route: '/voices', size: small, settings: {'locale': l});
      expect(find.text(tr('Приложение может читать вслух')), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(box(t, find.byType(FilledButton)).bottom, lessThan(small.height));
      expect(find.byType(VoicesScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      await shot(t, a, 'simple-voices-$l');
      await close(t);
    });
  }

  test('набор голосов: по десять на язык, есть и женские, и мужские', () {
    for (final l in ['ru', 'en']) {
      final v = packVoices.where((v) => v.lang == l).toList();
      expect((v.length, v.where((x) => x.female!).length), (10, 5));
      expect({for (final x in v) x.name}.length, 10);
    }
    expect(ReaderScreen, isNotNull);
  });
}
