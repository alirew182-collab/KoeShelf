import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/player/watch_screen.dart';
import 'package:koeshelf/features/sources/sources.dart';
import 'package:koeshelf/features/youtube/video_tile.dart';
import 'package:koeshelf/features/youtube/videos_query.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

Map<String, Object?> _anime(int i, {String status = 'ongoing'}) => {
  'id': '$i',
  'name': 'Test $i',
  'russian': 'Тест: аниме $i',
  'kind': 'tv',
  'status': status, //
  'episodes': 100,
  'episodesAired': 70,
  'score': 8.4,
  'airedOn': {'year': 2025},
  'poster': null,
  'description': 'Тестовое описание.',
  'videos': <Object>[],
  'externalLinks': <Object>[],
  'related': <Object>[],
};

final _net = FakeAdapter(
  (_, body) => jsonBody({
    'data': {
      'animes': body.contains('"s":"нет такого"') ? <Object>[] : [for (var i = 1; i <= 8; i++) _anime(i)],
      'mangas': <Object>[],
    },
  }),
);

Future<void> _second(AppDatabase db, int work) async {
  await db
      .into(db.channels)
      .insert(
        ChannelsCompanion.insert(
          id: 'UCtestchannel00000000001',
          title: 'Тест: второй голос',
          state: const Value('tracked'),
          language: const Value('ru'),
        ),
      );
  for (final (i, r) in const [(1.0, 30.0), (31.0, 60.0)].indexed) {
    await db
        .into(db.videos)
        .insert(
          VideosCompanion.insert(
            id: 'testsecond$i',
            channelId: 'UCtestchannel00000000001',
            title: 'Тест: второй голос ${i + 1}',
            chapterFrom: Value(r.$1),
            chapterTo: Value(r.$2),
            workId: Value(work),
            publishedAt: Value(DateTime.now()),
          ),
        );
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('озвучки: выбор типа и канала', (t) async {
    final a = await pumpApp(t, route: '/dubs', size: desktop);
    final db = a.container.read(dbProvider);
    await live(t, () => _second(db, a.workId));
    await settle(t);
    expect(find.byType(VideoCard), findsNWidgets(6));
    await t.tap(find.text('Тест: второй голос').first);
    await settle(t, 3);
    expect(find.byType(VideoCard), findsNWidgets(2));
    await shot(t, a, 'x-dubs-voice');
    await t.tap(find.text('Все'));
    await t.tap(find.widgetWithText(ChoiceChip, 'Манхва'));
    await settle(t, 3);
    expect(find.byType(VideoCard), findsNWidgets(5), reason: 'видео без типа скрыто');
    await t.tap(find.widgetWithText(ChoiceChip, 'Маньхуа'));
    await settle(t, 3);
    expect(find.text('Ничего не нашлось'), findsOneWidget);
    await close(t);
  });

  testWidgets('смена канала в плеере включает ту же главу', (t) async {
    final a = await pumpApp(t, route: '/watch/testvideo01', size: desktop);
    final db = a.container.read(dbProvider);
    await live(t, () => _second(db, a.workId));
    await settle(t);
    expect(find.text('Кто озвучивает'), findsOneWidget);
    await shot(t, a, 'x-watch-voices');
    final all = await live(t, () => watchVideos(db).first);
    final now = all.firstWhere((x) => x.video.id == 'testvideo01').video; // главы 26–50
    final other = all.where((x) => x.channel.title == 'Тест: второй голос').toList();
    expect(sameChapter(other, now).video.id, 'testsecond0');
    await t.tap(find.widgetWithText(ListTile, 'Тест: второй голос').first);
    await settle(t);
    expect(find.text('Тест: второй голос 1'), findsWidgets);
    await close(t);
  });

  testWidgets('аниме: витрина, поиск и страница с сериями', (t) async {
    for (final size in [phone, desktop]) {
      final a = await pumpApp(t, route: '/anime', size: size, net: _net);
      await settle(t, 40);
      expect(find.text('Смотреть'), findsWidgets);
      await shot(t, a, 'x-animes-${size.width.toInt()}');
      await t.enterText(find.byType(TextField), 'нет такого');
      await t.pump(const Duration(milliseconds: 500));
      await settle(t, 12);
      expect(find.text('Ничего не нашлось'), findsOneWidget);
      await close(t);
      final b = await pumpApp(t, route: '/anime/1', size: size, net: _net);
      await settle(t, 20);
      expect(find.text('Серии · 70'), findsOneWidget);
      expect(find.text('61–70'), findsOneWidget);
      expect(find.text('RuTube'), findsOneWidget);
      await shot(t, b, 'x-anime-${size.width.toInt()}');
      await t.tap(find.text('RuTube'));
      await settle(t, 3);
      expect(currentSource(b.container.read(settingsProvider)).id, 'rutube', reason: 'выбор запоминается');
      await close(t);
    }
  });

  test('адрес источника', () {
    expect(builtInSources[1].url('Берсерк 1'), contains('query=%D0%91'));
    expect(checkTemplate(' https://site.ru/s?q={q} '), 'https://site.ru/s?q={q}');
    expect(() => checkTemplate('javascript:alert(1)'), throwsA(isA<AppError>()));
    expect(() => checkTemplate('site'), throwsA(isA<AppError>()));
    final s = AppSettings({
      'custom_sources': '[{"name":"Тест","url":"https://t.ru/{q}"}]',
      'watch_source': 'https://t.ru/{q}',
    });
    expect(currentSource(s).name, 'Тест');
    expect(AppSettings({'custom_sources': 'мусор'}).customSources, isEmpty);
  });

  testWidgets('пустая установка получает каналы один раз', (t) async {
    final a = await pumpApp(t, seeded: false);
    final r = a.container.read(channelsProvider);
    final got = await live(t, () async {
      await r.seedSuggestions();
      return [await r.trackSuggestions(), await r.trackSuggestions()];
    });
    expect(got, [true, false]);
    await close(t);
  });
}
