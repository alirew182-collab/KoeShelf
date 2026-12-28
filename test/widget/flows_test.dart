import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('пустой каталог без сети показывает причину и повтор', (t) async {
    final a = await pumpApp(t, route: '/catalog', seeded: false);
    expect(find.text('Каталог не загрузился'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    await shot(t, a, 'x-offline-catalog');
    await close(t);
  });

  testWidgets('без сети поиск находит сохранённое и говорит об этом', (t) async {
    await pumpApp(t, route: '/search');
    await t.enterText(find.byType(TextField), 'башня');
    await t.pump(const Duration(milliseconds: 300));
    await settle(t, 12);
    expect(find.text('Тест: Башня тысячи дверей'), findsWidgets);
    expect(find.textContaining('Показано сохранённое'), findsOneWidget);
    await close(t);
  });

  testWidgets('пустые экраны предлагают следующий шаг', (t) async {
    for (final (route, text) in [
      ('/library', 'Полка пока пустая'),
      ('/channels', 'Вы пока ни на кого не подписаны'),
      ('/downloads', 'Файлов пока нет'),
      ('/notifications', 'Новостей пока нет'),
      ('/subscriptions', 'Новых видео пока нет'),
      ('/history', 'Нечего продолжать'),
    ]) {
      await pumpApp(t, route: route, seeded: false);
      expect(find.text(text), findsOneWidget, reason: route);
      await close(t);
    }
  });

  testWidgets('добавление на полку со страницы произведения', (t) async {
    final a = await pumpApp(t, route: '/catalog', size: desktop);
    await t.tap(find.text('Тест: Академия теней').last);
    await settle(t);
    await t.tap(find.text('На полку'));
    await settle(t, 4);
    await t.tap(find.text('В планах').last);
    await settle(t);
    final db = a.container.read(dbProvider);
    final l = await t.runAsync(() => db.select(db.libraryEntries).get());
    expect(l!.map((e) => e.status), contains('planned'));
    await close(t);
  });

  testWidgets('страница произведения: пропуск глав и продолжение', (t) async {
    await pumpApp(t, route: '/work/{id}', size: const Size(1280, 2000));
    expect(find.textContaining('51–60'), findsOneWidget);
    expect(find.textContaining('Слушать с 40:00'), findsOneWidget);
    await close(t);
  });

  testWidgets('смена темы сохраняется в базе', (t) async {
    final a = await pumpApp(t, route: '/settings');
    await t.ensureVisible(find.text('Тёмная'));
    await t.tap(find.text('Тёмная'));
    await settle(t, 4);
    await t.tap(find.text('Светлая').last);
    await settle(t);
    final db = a.container.read(dbProvider);
    final s = await t.runAsync(() => db.select(db.settingsTable).get());
    expect(s!.firstWhere((e) => e.key == 'theme').value, 'light');
    expect(Theme.of(t.element(find.text('Тема'))).brightness, Brightness.light);
    await shot(t, a, 'x-settings-light');
    await close(t);
  });

  testWidgets('фильтры каталога: исключение жанра', (t) async {
    final a = await pumpApp(t, route: '/catalog', size: desktop);
    await t.tap(find.byTooltip('Фильтры'));
    await settle(t);
    await shot(t, a, 'x-filters');
    final chip = find.widgetWithText(FilterChip, 'Фэнтези');
    await t.ensureVisible(chip);
    await settle(t, 2);
    await t.tap(chip);
    await t.pump();
    await t.tap(chip);
    await t.pump();
    await t.tap(find.text('Показать'));
    await settle(t);
    expect(find.text('Тест: Башня тысячи дверей'), findsNothing);
    expect(find.text('Тест: Возвращение мечника в Мурим'), findsWidgets);
    await close(t);
  });

  testWidgets('первый запуск: одно нажатие до главной', (t) async {
    final a = await pumpApp(t, settings: {'onboarded': '0', 'locale': 'ru'}, seeded: false);
    await t.runAsync(() => a.container.read(channelsProvider).seedSuggestions());
    await settle(t);
    await shot(t, a, 'x-welcome');
    expect(find.text('С чего начнём?'), findsOneWidget);
    await t.tap(find.text('Просто посмотреть'));
    await settle(t);
    expect(find.text('Главная'), findsWidgets);
    final db = a.container.read(dbProvider);
    final l = await t.runAsync(() => (db.select(db.channels)..where((c) => c.state.equals('tracked'))).get());
    expect(l, isNotEmpty, reason: 'каналы подключены без вопросов');
    expect(l!.where((c) => c.notify), isEmpty, reason: 'человек их не выбирал: уведомлений нет');
    await close(t);
  });

  testWidgets('каталог загружается из сети', (t) async {
    final net = FakeAdapter(
      (o, _) => jsonBody({
        'data': {
          'mangas': [
            {
              'id': '77',
              'name': 'Test Net',
              'russian': 'Тест: Из сети',
              'kind': 'manhwa',
              'score': 8.1, //
              'status': 'ongoing',
              'synonyms': <String>[],
              'genres': <Object>[],
              'externalLinks': <Object>[],
              'personRoles': <Object>[], 'volumes': 0, 'chapters': 0,
            },
          ],
        },
      }),
    );
    await pumpApp(t, route: '/catalog', seeded: false, net: net);
    expect(find.text('Тест: Из сети'), findsWidgets);
    await close(t);
  });

  testWidgets('без озвучки: аниме, а если его нет — совет почитать', (t) async {
    final a = await pumpApp(t, size: tablet, route: '/work/{id}');
    final db = a.container.read(dbProvider);
    await live(t, () => db.delete(db.videos).go());
    await settle(t);
    expect(find.text('Смотреть аниме'), findsOneWidget);
    await shot(t, a, 'work-anime');
    await t.dragUntilVisible(
      find.textContaining('вышло 5 из 12'),
      find.byType(CustomScrollView),
      const Offset(0, -200),
    );
    await live(t, () => db.delete(db.workAnime).go());
    await settle(t);
    await t.dragUntilVisible(
      find.textContaining('лучше почитать, чем смотреть'),
      find.byType(CustomScrollView),
      const Offset(0, 200),
    );
    expect(find.textContaining('лучше почитать, чем смотреть'), findsOneWidget);
    await shot(t, a, 'work-read');
    expect(t.takeException(), isNull);
    await close(t);
  });
}
