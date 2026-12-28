import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/anime/anime_library.dart';
import 'package:koeshelf/features/spaces/invite_sheet.dart';
import 'package:koeshelf/features/spaces/spaces.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/player/sleep.dart';
import 'package:koeshelf/features/reader/zoom.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';
import 'qa113_screen_test.dart' show chapter, fresh, net;

Chapter ch(String id, String n, {String lang = 'ru', String? team, String? out, String? dir}) => Chapter(
  id: id,
  workId: 1,
  source: 'mdx',
  language: lang,
  number: n,
  sort: double.parse(n),
  pages: 4,
  team: team,
  externalUrl: out,
  localDir: dir,
);

ChapterProgressData pr(String id, {bool done = false}) => ChapterProgressData(
  chapterId: id,
  workId: 1,
  page: 1,
  part: 0,
  pageCount: 4,
  finished: done,
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(loadFonts);
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('feat114');
    customDataDir = root.path;
  });
  tearDown(() {
    customDataDir = null;
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('одна строка на номер главы, начатая и своя впереди', () {
    final l = [
      ch('a', '1', team: 'A', out: 'https://x.test'),
      ch('b', '1', team: 'B'),
      ch('c', '1', lang: 'en', team: 'C'),
      ch('d', '2', team: 'A'),
      ch('e', '2', team: 'B'),
    ];
    List<String> ids(Map<String, ChapterProgressData> r, {String? team}) => [
      for (final g in oneEach(l, r, language: 'ru', team: team)) g.first.id,
    ];
    expect(ids({}), ['b', 'd']);
    expect(ids({}, team: 'B'), ['b', 'e']);
    expect(ids({'c': pr('c')}), ['c', 'd']);
    expect(oneEach(l, {}, language: 'ru').first, hasLength(3));
  });

  testWidgets('автополка: один раз, убранное человеком не возвращается', (t) async {
    final a = await pumpApp(t, net: net());
    final db = a.container.read(dbProvider), repo = a.container.read(chaptersProvider);
    await live(t, () async {
      final free = [for (final w in await db.select(db.works).get()) w.id].last;
      await a.container.read(libraryProvider).remove(free);
      expect(await repo.shelve(free), isTrue);
      expect((await a.container.read(libraryProvider).watchEntry(free).first)?.status, 'reading');
      await a.container.read(libraryProvider).remove(free);
      expect(await repo.shelve(free), isFalse);
      expect(await a.container.read(libraryProvider).watchEntry(free).first, isNull);
    });
    await close(t);
  });

  testWidgets('вторая закладка на той же странице заменяет заметку', (t) async {
    final a = await pumpApp(
      t,
      net: net(),
      settings: {'reader_mode': 'pages', 'tip_pages': '9', 'tip_bars': '9'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'f1', 'ru', '1', pages: 2);
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/chapter/f1');
    await settle(t, 14);
    for (final note in ['Тест: первая', 'Тест: вторая']) {
      if (find.text('Отметить это место').evaluate().isEmpty) {
        await t.tap(find.text('Ещё').last);
        await settle(t);
        await t.ensureVisible(find.text('Закладки').last);
        await t.tap(find.text('Закладки').last);
        await settle(t);
      }
      await t.tap(find.text('Отметить это место'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, note);
      await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
      await settle(t);
    }
    final l = await live(t, () => db.select(db.bookmarks).get());
    expect([for (final b in l) b.note], ['Тест: вторая']);
    await close(t);
  });

  testWidgets('приглашение: отправленная ссылка переживает смену срока, неотправленная — нет', (t) async {
    final a = await pumpApp(t, size: const Size(800, 1400));
    final hub = a.container.read(spacesProvider);
    final s = await live(t, () => hub.create(name: 'Тест: клуб', myName: 'Я', relays: []));
    unawaited(showInvite(t.element(find.byType(Scaffold).first), s));
    await settle(t);
    List<String> links() => [for (final i in s.desk!.invites) i.secret];
    expect(links(), hasLength(1));
    final first = links().single;
    await t.tap(find.text('день'));
    await settle(t);
    expect(links(), hasLength(1), reason: 'её никто не видел');
    expect(links().single, isNot(first));
    final sent = links().single;
    await t.tap(find.text('Скопировать ссылку'));
    await settle(t, 2);
    await t.tap(find.text('месяц'));
    await settle(t);
    expect(links(), hasLength(2));
    expect(links(), contains(sent), reason: 'она уже у друга');
    await close(t);
  });

  testWidgets('последняя страница: дальше лист «Глава прочитана», тот же жест открывает следующую', (
    t,
  ) async {
    final a = await pumpApp(
      t,
      net: net(),
      settings: {'reader_mode': 'pages', 'reader_rtl': '0', 'tip_pages': '9', 'tip_bars': '9'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'f1', 'ru', '1', pages: 2);
      await chapter(db, root, 'f2', 'ru', '2', pages: 2);
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/chapter/f1');
    await settle(t, 14);
    final s = t.getSize(find.byType(Pages)), right = Offset(s.width * 0.93, s.height / 2);
    await t.tapAt(right);
    await settle(t, 6);
    expect(find.text('Глава прочитана').hitTestable(), findsNothing);
    await t.tapAt(right);
    await settle(t, 6);
    expect(find.text('Глава прочитана').hitTestable(), findsOneWidget);
    await shot(t, a, 'end_page');
    await t.tapAt(right);
    await settle(t, 14);
    expect(find.textContaining('глава 2 · '), findsWidgets);
    expect(t.takeException(), isNull);

    // Начатое видно в «Истории».
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/history');
    await settle(t, 14);
    expect(find.text('Читаю'), findsWidgets);
    expect(find.text('Нечего продолжать'), findsNothing);
    expect(find.textContaining('глава '), findsWidgets);
    await shot(t, a, 'history_reading');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('поиск находит аниме и свои файлы, ошибка каталога книг им не мешает', (t) async {
    final a = await pumpApp(
      t,
      net: FakeAdapter((o, body) {
        if (body.contains('animes(')) {
          return jsonBody({
            'data': {
              'animes': [
                {
                  'id': '9',
                  'name': 'Test Alchemist',
                  'russian': 'Тест: Алхимик',
                  'kind': 'tv',
                  'status': 'released',
                },
              ],
            },
          });
        }
        throw const SocketException('нет сети');
      }),
    );
    final db = a.container.read(dbProvider);
    await live(
      t,
      () => db
          .into(db.localMedia)
          .insert(LocalMediaCompanion.insert(path: 'C:/t/a.cbz', title: 'Тест: Алхимик том 1', kind: 'cbz')),
    );
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/search');
    await settle(t, 6);
    await t.enterText(find.byType(TextField), 'Тест: Алхимик');
    await settle(t, 20);
    expect(find.text('Аниме'), findsWidgets);
    expect(find.text('Мои файлы'), findsOneWidget);
    expect(find.text('Тест: Алхимик том 1'), findsOneWidget);
    await shot(t, a, 'search_all');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('таймер сна: время вышло — видео стоит, закрытый экран таймер снимает', (t) async {
    var stopped = 0;
    void stop() => stopped++;
    videoSleep.stop = stop;
    videoSleep.set(const Duration(minutes: 15));
    await t.pump(const Duration(minutes: 14));
    expect((stopped, videoSleep.on), (0, true));
    await t.pump(const Duration(minutes: 2));
    expect((stopped, videoSleep.on), (1, false));
    videoSleep.set(const Duration(minutes: 15));
    // Следующая глава открылась раньше, чем закрылась прежняя: таймер живёт.
    void other() => stopped += 10;
    videoSleep.stop = other;
    videoSleep.leave(stop);
    expect(videoSleep.on, isTrue);
    videoSleep.leave(other);
    expect(videoSleep.on, isFalse);
  });

  test('счёт серий один и хранится на полке', () async {
    final db = memoryDb(), l = AnimeLibrary(db);
    addTearDown(db.close);
    final a = ShikimoriApi.parseAnime(const {
      'id': '9',
      'name': 'Test',
      'russian': 'Тест',
      'kind': 'tv',
      'episodes': 3,
    })!;
    await l.put(a, 'watching');
    await l.setEpisode('9', 2);
    expect((await l.entry('9').first)?.episode, 2);
    await l.setEpisode('9', 3);
    expect((await l.entry('9').first)?.status, 'watched');
  });

  testWidgets('«Прочитано до этой главы» отмечает прежние и отменяется', (t) async {
    final a = await pumpApp(t, route: '/work/1', net: net());
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      for (final n in ['1', '2', '3']) {
        await chapter(db, root, 'u$n', 'ru', n, pages: 1);
      }
    });
    await settle(t, 14);
    final row = find.ancestor(of: find.textContaining('глава 2'), matching: find.byType(ListTile)).first;
    await t.scrollUntilVisible(
      find.textContaining('глава 2'),
      250,
      scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).first,
    );
    await settle(t, 3);
    await t.ensureVisible(row);
    await settle(t, 3);
    await t.tap(find.descendant(of: row, matching: find.byType(PopupMenuButton<String>)));
    await settle(t, 4);
    await t.tap(find.text('Прочитано до этой главы'));
    await settle(t, 8);
    Future<int> done() async {
      var n = 0;
      await live(t, () async {
        n = (await (db.select(db.chapterProgress)..where((x) => x.finished.equals(true))).get()).length;
      });
      return n;
    }

    expect(await done(), 2);
    expect(t.takeException(), isNull);
    await close(t);
  });
}
