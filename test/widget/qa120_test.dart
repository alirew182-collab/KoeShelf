import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/player/youtube_view.dart';
import 'package:koeshelf/features/search/search_screen.dart';
import 'package:koeshelf/features/speech/read_aloud_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// Находки полной проверки 1.2.0. Все данные выдуманы и помечены словом «Тест».
void main() {
  testWidgets('аниме: вторая серия открывается в новом плеере', (t) async {
    final a = await pumpApp(t, size: const Size(1280, 1600));
    final db = a.container.read(dbProvider);
    await t.runAsync(
      () => db
          .into(db.animeVideos)
          .insert(
            AnimeVideosCompanion.insert(animeId: 'testanime', videoId: 'testepisod2', title: 'Тест: серия 2'),
          ),
    );
    go(t, '/anime/testanime?play=testepisod1');
    final first = await _player(t, 'testepisod1');
    await t.ensureVisible(find.text('Тест: серия 2'));
    await t.tap(find.text('Тест: серия 2'));
    final second = await _player(t, 'testepisod2');
    expect(second.key, isNot(same(first.key)), reason: 'с прежним ключом играла бы прежняя страница');
    await close(t);
  });

  testWidgets('поиск видео не различает большие и маленькие русские буквы', (t) async {
    await pumpApp(t, route: '/search', size: const Size(800, 2400));
    await t.enterText(
      find.descendant(of: find.byType(SearchScreen), matching: find.byType(TextField)),
      'неизвестная ИСТОРИЯ',
    );
    await settle(t, 14);
    expect(find.textContaining('Неизвестная история глава 5'), findsWidgets);
    await close(t);
  });

  testWidgets('скачанная глава источника открывается из загрузок', (t) async {
    final a = await pumpApp(t, size: const Size(800, 1200));
    final db = a.container.read(dbProvider);
    await t.runAsync(
      () => db
          .into(db.chapters)
          .insert(
            ChaptersCompanion.insert(
              id: 'ext:1:/manga/test/1?a=b',
              workId: a.workId,
              source: 'ext:1',
              language: 'ru',
              number: const Value('77'),
              sort: const Value(77),
              pages: const Value(2),
              localDir: const Value('нет такой папки'),
            ),
          ),
    );
    go(t, '/downloads');
    await settle(t);
    await t.tap(find.text('Главы: 1'));
    await settle(t);
    final row = find.textContaining('77');
    expect(row, findsWidgets);
    await t.tap(row.first);
    await settle(t);
    expect(find.text('Такой страницы нет'), findsNothing);
    expect(find.text('Загрузки'), findsNothing, reason: 'глава открылась');
    await close(t);
  });

  testWidgets('чтение вслух: целая книга не строится сразу', (t) async {
    final text = [for (var i = 0; i < 6000; i++) 'Тест, абзац номер $i. Немного текста.'].join('\n');
    final a = await pumpApp(t);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(home: ReadAloudScreen(initial: text)),
      ),
    );
    await settle(t, 3);
    expect(find.byIcon(Icons.play_arrow_rounded).evaluate().length, lessThan(60));
    await close(t);
  });
}

/// В тестах нет WebView, и плеер быстро сменяется объяснением: ловим его, пока он открывается.
Future<YoutubeView> _player(WidgetTester t, String id) async {
  final f = find.byWidgetPredicate((w) => w is YoutubeView && w.id == id, skipOffstage: false);
  for (var i = 0; i < 400; i++) {
    if (f.evaluate().firstOrNull case final e?) {
      final w = e.widget as YoutubeView;
      await settle(t);
      return w;
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
    await t.pump(const Duration(milliseconds: 1));
  }
  fail('Плеер для $id не открылся');
}

void go(WidgetTester t, String to) => GoRouter.of(t.element(find.byType(Scaffold).first)).push(to);
