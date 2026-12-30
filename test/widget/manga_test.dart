// «Читать» отдельно от остального: сначала подключают сайт, потом читают с него. Данные: Тест.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/manga_card_screen.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/extensions/tag_rules.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import 'harness.dart';

const ru = ExtSource('11', 'Тест сайт', 'ru', latest: true),
    en = ExtSource('12', 'Тест English', 'en'),
    grown = ExtSource('13', 'Тест взрослый', 'ru', adult: true),
    part = ExtSource('14', 'Тест разный', 'ru', mixed: true);

void go(WidgetTester t, String to) => GoRouter.of(t.element(find.byType(Scaffold).first)).go(to);

void main() {
  setUpAll(loadFonts);
  setUp(() => provenInTest = (pkg) => pkg.startsWith('test.'));
  tearDown(() {
    provenInTest = (_) => false;
    TagMemory.clear();
  });

  testWidgets('сайт, который у нас не открылся, спрятан под кнопкой и находится по названию', (t) async {
    provenInTest = (pkg) => pkg == 'test.11';
    final a = await pumpApp(
      t,
      engine: FakeEngine(sources: const [ru, part]),
      route: '/sources',
    );
    await settle(t);
    expect(find.text('Тест сайт'), findsOneWidget);
    expect(find.text('Тест разный'), findsNothing);
    await t.enterText(find.byType(TextField), 'разный');
    await settle(t);
    expect(find.text('Тест разный'), findsOneWidget);
    expect(find.textContaining('у нас не открылся'), findsOneWidget);
    await t.enterText(find.byType(TextField), '');
    await settle(t);
    await t.tap(find.text('Показать сайты, которые у нас не открылись: 1'));
    await settle(t);
    expect(find.text('Тест разный'), findsOneWidget);
    await shot(t, a, 'manga_connect_all');
    await close(t);
  });

  testWidgets('пусто → сайт из готового списка → манга с него → глава', (t) async {
    final e = FakeEngine(sources: const [ru, grown, en]);
    final a = await pumpApp(t, engine: e, route: '/manga');
    await settle(t);
    expect(find.text('Откуда будете читать?'), findsOneWidget);
    // Каталога и чужих карточек здесь нет.
    expect(find.textContaining('Башня'), findsNothing);
    expect(e.asked, isEmpty);
    await shot(t, a, 'manga_empty');
    await t.tap(find.text('Подключить сайт'));
    await settle(t);
    expect(e.repoList.single.url, defaultRepo);
    expect(find.text('Тест сайт'), findsOneWidget);
    // Сайты 18+ и на чужом языке — только по отдельной просьбе.
    expect(find.text('Тест взрослый'), findsNothing);
    expect(find.text('Тест English'), findsNothing);
    expect(find.text('Показать сайты 18+: 1'), findsOneWidget);
    await shot(t, a, 'manga_connect');
    await t.tap(find.widgetWithText(FilledButton, 'Подключить'));
    await settle(t);
    expect(e.installed, {'11'});
    // Кнопка ведёт на только что подключённый сайт.
    await t.tap(find.widgetWithText(FilledButton, 'Читать на «Тест сайт»'));
    await settle(t);
    expect(find.widgetWithText(ChoiceChip, 'Тест сайт'), findsOneWidget);
    expect(find.text('Тест манга 1'), findsWidgets);
    await shot(t, a, 'manga_home');
    await t.tap(find.text('Тест манга 1').first);
    await settle(t, 14);
    expect(find.textContaining('глава 1'), findsWidgets);
    expect(find.text('Язык глав'), findsNothing);
    await shot(t, a, 'manga_card');
    await t.tap(find.widgetWithText(FilledButton, 'Читать'));
    await settle(t, 14);
    expect(t.widget<ReaderScreen>(find.byType(ReaderScreen)).plain, isTrue);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('сайты 18+: возраст спрашивают один раз, потом подключение в одно нажатие', (t) async {
    final e = FakeEngine(sources: const [ru, grown, ExtSource('14', 'Тест второй 18', 'ru', adult: true)]);
    final a = await pumpApp(t, engine: e, route: '/sources');
    await settle(t);
    await t.tap(find.text('Показать сайты 18+: 2'));
    await settle(t);
    await t.tap(find.text('Отмена'));
    await settle(t);
    expect(find.text('Тест взрослый'), findsNothing, reason: 'без ответа ничего не показано');
    await t.tap(find.text('Показать сайты 18+: 2'));
    await settle(t);
    await t.tap(find.text('Мне есть 18'));
    await settle(t);
    final row = find.widgetWithText(ListTile, 'Тест взрослый');
    await t.ensureVisible(row);
    await t.tap(find.descendant(of: row, matching: find.text('Подключить')));
    await settle(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(e.installed, {'13'});
    expect(find.textContaining('Работает'), findsOneWidget);
    expect(a.container.read(settingsProvider).raw['adult_ok'], '1');
    await close(t);
  });

  testWidgets('сайты 18+ не теряются под сотней обычных, длинный список раскрывается весь', (t) async {
    final e = FakeEngine(
      sources: [
        for (var i = 100; i < 200; i++) ExtSource('$i', 'Тест обычный $i', 'ru'),
        for (var i = 200; i < 290; i++) ExtSource('$i', 'Тест взрослый $i', 'ru', adult: true),
      ],
    );
    await pumpApp(t, engine: e, route: '/sources', settings: {'adult_ok': '1'});
    await settle(t);
    final list = find.byType(Scrollable).first;
    Future<void> press(String s) async {
      await t.scrollUntilVisible(find.text(s), 600, scrollable: list, maxScrolls: 200);
      await t.ensureVisible(find.text(s));
      await settle(t, 2);
      await t.tap(find.text(s));
      await settle(t);
    }

    await press('Показать ещё: 20');
    await press('Показать сайты 18+: 90');
    await t.scrollUntilVisible(find.text('Только 18+'), -600, scrollable: list, maxScrolls: 200);
    await t.scrollUntilVisible(find.text('Тест взрослый 200'), 100, scrollable: list);
    expect(find.textContaining('Тест обычный'), findsNothing);
    await press('Показать ещё: 10');
    await t.scrollUntilVisible(find.text('Тест взрослый 289'), 600, scrollable: list, maxScrolls: 200);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('сайт не умеет исключать: программа сама убирает жанры, тип и слова и помнит это', (t) async {
    final e = FakeEngine(sources: const [ru])
      ..filterList = () => [
        ExtFilter('select', 'Genre', value: 0, values: ['All', 'Action (12)', 'Drama']),
        ExtFilter('group', 'Tags', items: [ExtFilter('check', 'Harem', value: false)]),
        ExtFilter('select', 'Order by', value: 0, values: ['Popular', 'A-Z', 'New']),
      ];
    final l = e.catalog.take(3).toList();
    e.tags = {
      l[0].url: ['Боевик'],
      l[1].url: ['Комедия'],
      if (l.length > 2) l[2].url: [],
    };
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    expect(find.text(l[0].title), findsWidgets);
    expect(
      e.asked.where((x) => x.contains('details')),
      isEmpty,
      reason: 'без исключений карточки не спрашиваем',
    );
    await t.tap(find.text('Фильтры'));
    await settle(t);
    await t.tap(find.text('Жанры'));
    await settle(t);
    final chip = find.widgetWithText(FilterChip, 'Боевик (12)');
    await t.tap(chip);
    await settle(t);
    await t.tap(chip);
    await settle(t);
    // «Порядок» остаётся обычным списком: исключать там нечего.
    expect(find.text('Порядок'), findsWidgets);
    await t.tap(find.text('Показать'));
    await settle(t);
    expect(find.text(l[0].title), findsNothing);
    expect(find.text(l[1].title), findsWidgets);
    expect(find.textContaining('Скрыто: 1.'), findsOneWidget);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    // Другой вход на тот же сайт: исключение на месте.
    go(t, '/');
    await settle(t);
    go(t, '/source/11');
    await settle(t);
    expect(find.text(l[0].title), findsNothing);
    await t.tap(find.text('Сбросить'));
    await settle(t);
    expect(find.text(l[0].title), findsWidgets);
    expect(a.container.read(settingsProvider).raw['site_hide'], isNull);
    await close(t);
  });

  testWidgets('метки разложены по буквам: второй раз — исключить, счётчик виден снаружи', (t) async {
    final e = FakeEngine(sources: const [ru])
      ..filterList = () => [
        ExtFilter(
          'group',
          'Tags',
          items: [
            ExtFilter('group', 'D', items: [ExtFilter('check', 'Drama', value: false)]),
          ],
        ),
      ];
    final l = e.catalog.toList();
    e.tags = {
      for (final m in l) m.url: [m == l[0] ? 'Drama' : 'Comedy'],
    };
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    await t.tap(find.text('Фильтры'));
    await settle(t);
    await t.tap(find.text('Метки'));
    await settle(t);
    await t.tap(find.text('D'));
    await settle(t);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.widgetWithText(FilterChip, 'Драма'));
      await settle(t);
    }
    expect(find.text('Метки: 1'), findsOneWidget);
    await t.tap(find.text('Показать'));
    await settle(t);
    expect(find.text(l[0].title), findsNothing);
    expect(find.text(l[1].title), findsWidgets);
    await close(t);
  });

  testWidgets('сайт 18+: запретное не показывается и без фильтров, непроверенное тоже', (t) async {
    const site = ExtSource('11', 'Тест 18', 'ru', adult: true);
    final e = FakeEngine(sources: const [site]);
    final l = e.catalog.toList();
    e.tags = {
      l[0].url: ['lolicon'],
      l[1].url: ['Комедия'],
      l[2].url: ['Комедия'],
    };
    final a = await pumpApp(t, engine: e, settings: {'adult_ok': '1'});
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    expect(find.text(l[0].title), findsNothing);
    expect(find.text(l[1].title), findsWidgets);
    expect(find.textContaining('Скрыто'), findsNothing);
    TagMemory.clear();
    e.tagsFail = true;
    await t.tap(find.text('Популярное'));
    await settle(t);
    expect(find.text(l[1].title), findsNothing);
    expect(find.text('Не удалось проверить, поэтому не показано: 3.'), findsOneWidget);
    await close(t);
  });

  testWidgets('карточка раздел не называет: вычитается список раздела; непонятый фильтр не прячет лишнего', (
    t,
  ) async {
    final e = FakeEngine(sources: const [ru])
      ..filterList = () => [
        ExtFilter('group', 'Categories', items: [ExtFilter('check', 'Drama', value: false)]),
      ];
    final l = e.catalog.toList();
    e.tags = {
      for (final m in l) m.url: ['Цветное'],
    };
    e.only = (f) => f.single.items.single.value == true ? [l[0]] : null;
    final a = await pumpApp(t, engine: e, settings: {'site_hide': '{"11":{"t":["Drama"],"w":[]}}'});
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    expect(find.text(l[0].title), findsNothing);
    expect(find.text(l[1].title), findsWidgets);
    // Сайт пункта не понял: на просьбу пришло то же, что и без неё.
    e.only = null;
    await t.tap(find.text('Популярное'));
    await settle(t);
    expect(find.text(l[0].title), findsWidgets);
    await close(t);
  });

  testWidgets('сайт обещал исключить, но не исключил: программа замечает и убирает сама', (t) async {
    final e = FakeEngine(sources: const [ru])
      ..filterList = () => [
        ExtFilter(
          'group',
          'Жанры',
          items: [ExtFilter('tri', 'Драма', value: 0), ExtFilter('tri', 'Боевик', value: 0)],
        ),
      ];
    final l = e.catalog.toList();
    e.tags = {
      l[0].url: ['Драма'],
      l[1].url: ['Комедия'],
      l[2].url: ['Комедия'],
    };
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    await t.tap(find.text('Фильтры'));
    await settle(t);
    await t.tap(find.text('Жанры'));
    await settle(t);
    final chip = find.widgetWithText(FilterChip, 'Драма');
    await t.tap(chip);
    await settle(t);
    await t.tap(chip);
    await settle(t);
    await t.tap(find.text('Показать'));
    await settle(t);
    expect(e.sentAll.first.single.items.first.value, 2);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    expect(find.text(l[0].title), findsNothing, reason: 'сайт прислал исключённое');
    expect(find.text(l[1].title), findsWidgets);
    expect(find.text('Скрыто: 1.'), findsOneWidget);
    await t.tap(find.text('Популярное'));
    await settle(t);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    expect(find.text(l[0].title), findsNothing);
    expect(find.text(l[1].title), findsWidgets);
    await close(t);
  });

  testWidgets('всё исключено: сказано почему, а не «Ничего не нашлось»; сбой проверки назван сбоем', (
    t,
  ) async {
    final e = FakeEngine(sources: const [ru]);
    e.tags = {
      for (final m in e.catalog) m.url: ['Драма'],
    };
    final a = await pumpApp(t, engine: e, settings: {'site_hide': '{"11":{"t":[],"w":["драма"]}}'});
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    expect(find.text('Всё найденное скрыто вашими фильтрами'), findsOneWidget);
    TagMemory.clear();
    e.tagsFail = true;
    await t.tap(find.text('Популярное'));
    await settle(t);
    expect(find.text('Не удалось проверить, показано как есть: 3.'), findsOneWidget);
    expect(find.text(e.catalog.first.title), findsWidgets);
    await close(t);
  });

  testWidgets('жанры, которых сразу нет, приходят сами; выбор не сбивается; в длинном списке есть поиск', (
    t,
  ) async {
    ExtFilter kind() => ExtFilter('select', 'Тест тип', value: 0, values: ['Все', 'Манга', 'Манхва']);
    var late = false, moved = false;
    final e = FakeEngine(sources: const [ru])
      ..filterList = () => [
        if (moved) ExtFilter('check', 'Тест новое', value: false),
        kind(),
        if (late)
          ExtFilter(
            'group',
            'Тест жанры',
            items: [
              for (var i = 1; i <= 300; i++) ExtFilter('tri', 'Метка $i', value: 0),
              ExtFilter('tri', 'lolicon', value: 0),
            ],
          )
        else
          ExtFilter('header', 'Нажмите «Сбросить», чтобы загрузить жанры'),
      ];
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    await t.tap(find.text('Фильтры'));
    await settle(t);
    expect(find.text('Жанры загружаются с сайта…'), findsOneWidget);
    expect(find.textContaining('Нажмите «Сбросить»'), findsNothing);
    await t.tap(find.text('Тест тип'));
    await settle(t);
    await t.tap(find.widgetWithText(FilterChip, 'Манхва'));
    await settle(t);
    late = true;
    for (var i = 0; i < 6 && find.text('Тест жанры').evaluate().isEmpty; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await settle(t);
    expect(find.text('Тест тип: 1'), findsOneWidget, reason: 'выбранное до прихода жанров на месте');
    await t.tap(find.text('Тест жанры'));
    await settle(t);
    expect(find.text('Метка 250'), findsNothing);
    expect(find.text('Ещё 240: найдите по названию.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Найти в списке'), 'loli');
    await settle(t);
    expect(find.text('lolicon'), findsNothing);
    await t.enterText(find.widgetWithText(TextField, 'loli'), 'метка 250');
    await settle(t);
    await t.tap(find.text('Метка 250'));
    await settle(t);
    // Сайт успел вставить ещё один пункт сверху: номера сдвинулись.
    moved = true;
    await t.tap(find.text('Показать'));
    await settle(t);
    final sent = e.sent!;
    expect(sent.map((f) => f.name), ['Тест новое', 'Тест тип', 'Тест жанры']);
    expect(sent[0].value, isFalse);
    expect(sent[1].value, 2);
    expect(sent[2].items.where((x) => x.value == 1).single.name, 'Метка 250');
    expect(find.text('Фильтры: 2'), findsOneWidget);
    await close(t);
  });

  testWidgets('запрещённый сборник не появляется и после «Обновить», поставить его нельзя', (t) async {
    final e = FakeEngine(sources: const [ru, ExtSource('19', 'Тест lolicon', 'ru', adult: true)]);
    final a = await pumpApp(t, engine: e, route: '/sources', settings: {'adult_ok': '1'});
    await settle(t);
    final r = a.container.read(extensionsProvider);
    expect((await live(t, r.offers)).map((x) => x.pkg), ['test.11']);
    await t.tap(find.byTooltip('Обновить'));
    await settle(t);
    expect(find.textContaining('lolicon'), findsNothing);
    expect(find.textContaining('Показать сайты 18+'), findsNothing);
    Object? error;
    await live(t, () async {
      try {
        await r.install('test.19');
      } catch (x) {
        error = x;
      }
    });
    expect(error, isNotNull);
    expect(e.installed, isEmpty);
    await close(t);
  });

  test('сборники про несовершеннолетних не предлагаются', () {
    expect(neverOffered('eu.kanade.tachiyomi.extension.en.lolitest', 'Тест'), isTrue);
    expect(neverOffered('eu.kanade.tachiyomi.extension.all.ahrigallery', 'Тест'), isTrue);
    expect(neverOffered('eu.kanade.tachiyomi.extension.en.mangadex', 'MangaDex'), isFalse);
  });

  testWidgets('«Назад» с любой вкладки ведёт на Главную, программа не закрывается', (t) async {
    final a = await pumpApp(t, engine: FakeEngine());
    go(t, '/manga');
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.path, '/');
    expect(a.container, isNotNull);
    await close(t);
  });

  testWidgets('крестик стирает слова, а фильтры остаются', (t) async {
    final e = FakeEngine(sources: const [ru]);
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/source/11');
    await settle(t);
    expect(find.byTooltip('Очистить'), findsNothing);
    await t.tap(find.text('Фильтры'));
    await settle(t);
    await t.tap(find.text('Тест завершено'));
    await settle(t);
    await t.tap(find.text('Показать'));
    await settle(t);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'манга');
    await t.pump();
    await t.tap(find.byTooltip('Очистить'));
    await settle(t);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    expect(find.byTooltip('Очистить'), findsNothing);
    await close(t);
  });

  testWidgets('платная глава: причина в читалке и дорога к списку глав', (t) async {
    final e = FakeEngine(sources: const [ru])
      ..chapterList = [const ExtChapter('/ch/1', '🔒 Глава 1', number: 1)]
      ..paid = true;
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    final id = await live(t, () async => r.open((await e.list('11', ExtList.popular)).items.first));
    go(t, '/manga/$id?source=11');
    await settle(t, 14);
    await t.tap(find.widgetWithText(FilledButton, 'Читать'));
    await settle(t, 14);
    expect(find.text('Глава закрыта на сайте'), findsOneWidget);
    await t.tap(find.text('К списку глав'));
    await settle(t);
    expect(find.byType(ReaderScreen), findsNothing);
    expect(find.byType(MangaCardScreen), findsOneWidget);
    await close(t);
  });

  testWidgets('скачанное читается без интернета: кнопка, раздел «Скачано», выход из ошибки', (t) async {
    final a = await pumpApp(t, engine: FakeEngine(sources: const [ru]));
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    go(t, '/manga');
    await settle(t, 14);
    await t.tap(find.text('Тест манга 1').first);
    await settle(t, 14);
    expect(find.widgetWithText(Chip, 'Скачать'), findsOneWidget);
    expect(find.textContaining('Только скачанные'), findsNothing);
    await t.ensureVisible(find.widgetWithText(Chip, 'Скачать'));
    await t.tap(find.widgetWithText(Chip, 'Скачать'));
    await settle(t);
    expect(find.textContaining('Все непрочитанные'), findsOneWidget);
    await shot(t, a, 'manga_save');
    await t.tapAt(const Offset(5, 5));
    await settle(t);
    // Ход виден и меняется сразу, «Остановить» возвращает кнопку.
    final repo = a.container.read(chaptersProvider);
    repo.waiting = null;
    await live(t, () async => repo.loading['ext:11:нет'] = 0);
    final queued = await live(
      t,
      () async => (await a.container.read(dbProvider).select(a.container.read(dbProvider).chapters).get())
          .firstWhere((c) => c.source == 'ext:11'),
    );
    repo.loading[queued.id] = 0;
    repo.cancel('ext:11:нет');
    await settle(t);
    expect(find.text('Осталось скачать: 1'), findsOneWidget);
    await t.tap(find.byTooltip('Остановить загрузку'));
    await settle(t);
    expect(find.widgetWithText(Chip, 'Скачать'), findsOneWidget);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      final c = (await db.select(db.chapters).get()).firstWhere((c) => c.source == 'ext:11');
      await (db.update(
        db.chapters,
      )..where((x) => x.id.equals(c.id))).write(const ChaptersCompanion(localDir: Value('тест')));
    });
    await settle(t);
    expect(find.text('Только скачанные: 1'), findsOneWidget);
    go(t, '/manga');
    await settle(t, 14);
    expect(find.text('Скачано: читается без интернета'), findsOneWidget);
    await shot(t, a, 'manga_saved');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('русский сайт при подключении показывает русские названия, выбор человека не трогаем', (
    t,
  ) async {
    const names = ExtPref(
      'list',
      'Выбор языка на обложке',
      value: 'eng',
      names: ['Английский', 'Русский'],
      values: ['eng', 'rus'],
    );
    final e = FakeEngine(sources: const [ru, en])..prefList = const [names];
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.12'));
    expect(e.prefList.single.value, 'eng');
    await live(t, () => r.install('test.11'));
    expect(e.prefList.single.value, 'rus');
    await live(t, () => e.setPref('11', 0, 'list', 'eng'));
    await live(t, () => r.install('test.11'));
    expect(e.prefList.single.value, 'eng');
    await close(t);
  });

  testWidgets('языки выбирает человек: и в списке сайтов, и среди подключённых', (t) async {
    final e = FakeEngine(sources: const [ru, en]);
    final a = await pumpApp(t, engine: e, route: '/sources');
    await settle(t);
    expect(find.text('Тест English'), findsNothing);
    await t.tap(find.widgetWithText(FilterChip, 'Английский · 1'));
    await settle(t);
    expect(find.text('Тест English'), findsOneWidget);
    expect(find.text('Тест сайт'), findsOneWidget);
    await t.tap(find.widgetWithText(FilterChip, 'Русский · 1'));
    await settle(t);
    expect(find.text('Тест сайт'), findsNothing);
    await shot(t, a, 'manga_langs');
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    await live(t, () => r.install('test.12'));
    go(t, '/manga');
    await settle(t);
    expect(find.widgetWithText(ChoiceChip, 'Тест English'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Тест сайт'), findsNothing);
    await t.tap(find.text('Другие языки'));
    await settle(t);
    await t.tap(find.widgetWithText(CheckboxListTile, 'Любой язык'));
    await settle(t, 2);
    await t.tap(find.widgetWithText(FilledButton, 'Показать'));
    await settle(t);
    expect(find.widgetWithText(ChoiceChip, 'Тест сайт'), findsOneWidget);
    await close(t);
  });

  testWidgets('сайт сверху → его тайтлы → фильтры → сброс; выбор сайта запоминается', (t) async {
    final e = FakeEngine(sources: const [ru, part]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    await live(t, () => r.install('test.14'));
    go(t, '/manga');
    await settle(t);
    e.asked.clear();
    await t.tap(find.widgetWithText(ChoiceChip, 'Тест разный'));
    await settle(t);
    expect(e.asked.toSet(), {'list 14'});
    expect(find.text('Тест манга 3'), findsWidgets);
    await shot(t, a, 'manga_site');
    await t.tap(find.text('Фильтры'));
    await settle(t);
    await t.tap(find.text('Тест завершено'));
    await settle(t, 2);
    await shot(t, a, 'manga_filters');
    await t.tap(find.widgetWithText(FilledButton, 'Показать'));
    await settle(t);
    expect(find.text('Фильтры: 1'), findsOneWidget);
    expect(find.text('Найденное'), findsOneWidget);
    await t.tap(find.text('Сбросить'));
    await settle(t);
    expect(find.text('Фильтры'), findsOneWidget);
    go(t, '/');
    await settle(t);
    go(t, '/manga');
    await settle(t);
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Тест разный')).selected, isTrue);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('манга закрыта входом: «Войти» → логин и пароль → главы появились', (t) async {
    final e = FakeEngine(sources: const [ru]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    e.trouble['chapters'] = ('net', 'Для просмотра контента необходима авторизация через WebView');
    e.prefList = const [
      ExtPref('text', 'Домен', key: 'base', value: 'https://a.test'),
      ExtPref('check', 'Автоматическая авторизация', key: 'auto_authorization', value: false),
      ExtPref('text', 'Логин для авторизации', key: 'l', value: ''),
      ExtPref('text', 'Пароль для авторизации', key: 'p', value: ''),
    ];
    final id = await live(t, () async => r.open((await e.list('11', ExtList.popular)).items.first));
    go(t, '/manga/$id?source=11');
    await settle(t);
    expect(find.text('Нужно войти на сайт'), findsOneWidget);
    expect(find.text('Найти на другом сайте'), findsOneWidget);
    // Одна закрытая манга не делает сломанным весь сайт.
    expect(r.problems, isEmpty);
    await shot(t, a, 'site_login_need');
    await t.ensureVisible(find.widgetWithText(FilledButton, 'Войти в аккаунт'));
    await settle(t, 2);
    await t.tap(find.widgetWithText(FilledButton, 'Войти в аккаунт'));
    await settle(t);
    await shot(t, a, 'site_login');
    await t.enterText(find.widgetWithText(TextField, 'Логин или почта'), 'Тест');
    await t.enterText(find.widgetWithText(TextField, 'Пароль'), 'Тест-пароль');
    e.trouble.clear();
    await t.tap(find.widgetWithText(FilledButton, 'Войти в аккаунт'));
    await settle(t);
    expect(e.asked, containsAllInOrder(['set 2 Тест', 'set 3 Тест-пароль', 'set 1 true']));
    expect(find.text('Нужно войти на сайт'), findsNothing);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('после подключения сайт сразу проверяется: работает или понятно почему нет', (t) async {
    final e = FakeEngine(sources: const [ru, part]);
    final a = await pumpApp(t, engine: e, route: '/sources');
    await settle(t);
    await t.tap(find.text('Подключить').first);
    await settle(t);
    expect(find.textContaining('Работает'), findsOneWidget);
    e.trouble['list'] = ('net', 'Open in WebView to bypass site protection');
    await t.ensureVisible(find.text('Подключить').first);
    await settle(t, 2);
    await t.tap(find.text('Подключить').first);
    await settle(t);
    expect(find.textContaining('только в браузере'), findsOneWidget);
    await shot(t, a, 'site_checked');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('настройки сайта: «Отключить сайт» убирает его', (t) async {
    final e = FakeEngine(sources: const [ru]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    go(t, '/source/11/settings');
    await settle(t);
    expect(find.text('Других настроек у этого сайта нет.'), findsOneWidget);
    await t.tap(find.text('Отключить сайт'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Отключить'));
    await settle(t);
    expect(r.sources, isEmpty);
    expect(find.text('Откуда будете читать?'), findsOneWidget);
    await close(t);
  });

  testWidgets('«К списку глав» ведёт в карточку сайта, главы многоязычного сайта видны на любом языке', (
    t,
  ) async {
    const many = ExtSource('11', 'Тест много', 'all');
    final e = FakeEngine(sources: const [many]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.11'));
    final id = await live(t, () async => r.open((await e.list('11', ExtList.popular)).items.first));
    go(t, '/manga/$id?source=11');
    await settle(t);
    expect(find.text('Читать'), findsWidgets);
    go(t, '/');
    await settle(t);
    // Сети нет, язык чтения другой: показываем то, что уже загружено.
    e.down.add('11');
    await live(t, () => a.container.read(settingsProvider.notifier).set('content_language', 'en'));
    go(t, '/work/$id?list=1');
    await settle(t);
    expect(find.byType(MangaCardScreen), findsOneWidget);
    expect(find.textContaining('глава 1'), findsWidgets);
    await close(t);
  });

  testWidgets('поиск: сайт не ответил — это не «ничего не нашлось»', (t) async {
    final e = FakeEngine(sources: const [ru]);
    final a = await pumpApp(t, engine: e);
    await live(t, () => a.container.read(extensionsProvider).install('test.11'));
    e.down.add('11');
    go(t, '/manga');
    await settle(t);
    await t.enterText(find.byType(TextField).first, 'Тест');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    expect(find.text('Сайты не ответили'), findsOneWidget);
    expect(find.text('Ничего не нашлось'), findsNothing);
    await close(t);
  });

  testWidgets('список не достать: причина видна, свой адрес добавить можно', (t) async {
    final e = FakeEngine()..offline = true;
    await pumpApp(t, engine: e, route: '/sources');
    await settle(t);
    expect(find.textContaining('Проверьте интернет'), findsOneWidget);
    e.offline = false;
    await t.tap(find.byTooltip('Обновить'));
    await settle(t);
    expect(find.text('Тест источник'), findsOneWidget);
    await close(t);
  });

  testWidgets('до первой загрузки на компьютере: объяснение и размер', (t) async {
    final e = FakeEngine(prepared: false);
    final a = await pumpApp(t, engine: e, route: '/sources');
    await settle(t);
    expect(find.text('Один раз подготовим чтение'), findsOneWidget);
    expect(e.repoList, isEmpty);
    await shot(t, a, 'manga_prepare');
    await t.tap(find.textContaining('Скачать'));
    await settle(t);
    expect(find.text('Тест источник'), findsOneWidget);
    await close(t);
  });

  testWidgets('подменённый список не подключается, убранный не возвращается', (t) async {
    final e = FakeEngine()..key = 'ff';
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => expectLater(r.ensureDefault(), throwsA(anything)));
    expect(e.repoList, isEmpty);
    e.key = defaultRepoKey;
    await live(t, r.ensureDefault);
    await live(t, () => r.removeRepo(defaultRepo));
    await live(t, r.ensureDefault);
    expect(e.repoList, isEmpty);
    await close(t);
  });

  testWidgets('поиск по сайтам: разделы 18+ участвуют, взрослый сайт — нет; каталог не смешивается', (
    t,
  ) async {
    final e = FakeEngine(sources: const [ru, part, grown]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    for (final s in ['11', '14', '13']) {
      await live(t, () => r.install('test.$s'));
    }
    go(t, '/manga');
    await settle(t);
    expect(find.text('Тест взрослый · 18+'), findsOneWidget);
    e.asked.clear();
    await shot(t, a, 'manga_all');
    await t.enterText(find.byType(TextField), 'манга 2');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    expect(e.asked.toSet(), containsAll(['list 11', 'list 14']));
    expect(e.asked, isNot(contains('list 13')));
    expect(find.text('Тест манга 2'), findsWidgets);
    final id = await live(t, () => r.open(e.catalog[1]));
    final l = await live(t, () => a.container.read(worksProvider).query(const CatalogFilter(), limit: 200));
    expect(l.map((c) => c.work.id), isNot(contains(id)));
    await close(t);
  });

  testWidgets('сайт на английском: глава открывается без вопроса о переводе, соседние — с того же сайта', (
    t,
  ) async {
    final e = FakeEngine(sources: const [en, ru]);
    final a = await pumpApp(t, engine: e);
    final r = a.container.read(extensionsProvider);
    await live(t, () => r.install('test.12'));
    await live(t, () => r.install('test.11'));
    const m = ExtManga('12', '/manga/1', 'Тест манга 1');
    final id = await live(t, () => r.open(m));
    await live(t, () => r.link(id, const ExtManga('11', '/manga/1', 'Тест манга 1')));
    go(t, '/manga/$id?source=12');
    await settle(t, 14);
    await t.tap(find.widgetWithText(FilledButton, 'Читать'));
    await settle(t, 14);
    expect(find.byType(AlertDialog), findsNothing);
    final db = a.container.read(dbProvider);
    final all = await live(t, () => db.select(db.chapters).get());
    expect(all.map((c) => c.source).toSet(), {'ext:12'});
    expect(t.takeException(), isNull);
    await close(t);
  });
}
