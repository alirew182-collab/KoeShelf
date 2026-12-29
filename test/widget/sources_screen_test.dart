// Экран «Источники» и чтение из подключённого источника. Данные: Тест.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import 'harness.dart';

void main() {
  setUp(() => provenInTest = (pkg) => pkg.startsWith('test.'));
  tearDown(() => provenInTest = (_) => false);

  for (final size in [phone, const Size(1280, 800)]) {
    testWidgets(
      'ссылка репозитория → предупреждение → установка → каталог → карточка с главами ${size.width}',
      (t) async {
        final e = FakeEngine();
        final a = await pumpApp(
          t,
          size: size,
          engine: e,
          route:
              '/sources?add=${Uri.encodeQueryComponent('tachiyomi://add-repo?url=https://a.test/index.min.json')}',
        );
        await settle(t);
        expect(find.text('Подключить a.test?'), findsOneWidget);
        expect(find.textContaining('Мы этот репозиторий не проверяли'), findsOneWidget);
        // Готовый список подключён сам, чужой — только после согласия.
        expect(e.repoList.map((r) => r.url), [defaultRepo]);
        await t.tap(find.widgetWithText(FilledButton, 'Подключить').last);
        await settle(t);
        expect(e.repoList.last.url, 'https://a.test/index.min.json');
        await shot(t, a, 'sources_${size.width.round()}');
        await t.ensureVisible(find.text('Подключить'));
        await t.tap(find.text('Подключить'));
        await settle(t);
        expect(e.installed, {'11'});
        final row = find.widgetWithText(ListTile, 'Тест источник').first;
        await t.ensureVisible(row);
        await settle(t, 2);
        await t.tap(row);
        await settle(t);
        expect(find.text('Тест манга 1'), findsWidgets);
        await shot(t, a, 'source_${size.width.round()}');
        await t.tap(find.text('Тест манга 1').first);
        await settle(t, 14);
        await t.scrollUntilVisible(
          find.textContaining('глава 1'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('глава 1'), findsWidgets);
        expect(t.takeException(), isNull);
        await close(t);
      },
    );
  }

  testWidgets('сайт отказал при включённом «Доступе»: причина названа, дорога к нему есть', (t) async {
    final e = FakeEngine()..installed.add('11');
    final a = await pumpApp(t, engine: e, route: '/', settings: {'access_on': '1'});
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    e.trouble['list'] = ('source', 'HTTP error 403');
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/source/11');
    await settle(t);
    expect(find.text('Сайт не пускает через «Доступ»'), findsOneWidget);
    expect(find.text('Открыть «Доступ»'), findsOneWidget);
    await close(t);
  });

  testWidgets('источник не отвечает: причина и «Повторить»', (t) async {
    final e = FakeEngine();
    e.installed.add('11');
    final a = await pumpApp(t, engine: e, route: '/');
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    e.down.add('11');
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/source/11');
    await settle(t);
    expect(find.text('Сайт не ответил'), findsOneWidget);
    expect(find.textContaining('сейчас не отвечает'), findsOneWidget);
    // Молчать сайт может из-за провайдера: дорога к «Доступу» под рукой.
    expect(find.text('Включить «Доступ»'), findsOneWidget);
    e.down.clear();
    await t.tap(find.text('Повторить'));
    await settle(t);
    expect(find.text('Тест манга 1'), findsWidgets);
    await close(t);
  });

  testWidgets('общий поиск показывает найденное в источниках, кроме взрослых', (t) async {
    final e = FakeEngine(
      sources: const [
        ExtSource('11', 'Тест источник', 'ru'),
        ExtSource('12', 'Тест взрослый', 'ru', adult: true),
      ],
    );
    e.installed.addAll(['11', '12']);
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    GoRouter.of(t.element(find.byType(Scaffold).first))
        .go('/search?q=${Uri.encodeQueryComponent('Тест манга')}');
    await settle(t, 14);
    expect(find.text('На сайте «Тест источник»'), findsOneWidget);
    expect(find.textContaining('Тест взрослый'), findsNothing);
    await close(t);
  });
}
