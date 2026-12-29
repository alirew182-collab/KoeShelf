import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/remote_work.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/player/watch_screen.dart';
import 'package:koeshelf/features/works/work_screen.dart';
import 'package:koeshelf/features/youtube/video_tile.dart';

import '../helpers.dart';

Map<String, Object?> anime(
  String id, {
  String kind = 'tv',
  String status = 'ongoing',
  int aired = 3,
  int year = 2025,
}) => {
  'id': id,
  'name': 'Test $id',
  'english': '',
  'russian': 'Тест: Аниме $id',
  'kind': kind,
  'status': status,
  'episodes': 12,
  'episodesAired': aired,
  'nextEpisodeAt': null,
  'airedOn': {'year': year},
  'poster': null,
};

void main() {
  setUpAll(() => initializeDateFormatting('ru'));

  test('подробности: только YouTube, только площадки с правами, сезоны по годам', () {
    final d = AnimeDetails.parse({
      ...anime('1'),
      'description': 'Тест [i]описания[/i]',
      'videos': [
        {'name': 'Опенинг', 'kind': 'op', 'url': 'https://youtu.be/aaaaaaaaaaa'},
        {'name': '', 'kind': 'pv', 'url': 'https://youtu.be/bbbbbbbbbbb'},
        {'name': 'Другое', 'kind': 'pv', 'url': 'https://vk.com/video1'},
      ],
      'externalLinks': [
        {'kind': 'kinopoisk_hd', 'url': 'https://hd.kinopoisk.ru/film/test'},
        {'kind': 'smotret_anime', 'url': 'https://example.com'},
      ],
      'related': [
        {'relationKind': 'sequel', 'anime': anime('3', year: 2026)},
        {'relationKind': 'prequel', 'anime': anime('2', year: 2023)},
        {'relationKind': 'sequel', 'anime': anime('4', kind: 'pv')},
        {'relationKind': 'adaptation', 'anime': null},
      ],
    })!;
    expect(d.videos.map((v) => (v.id, v.title)), [('bbbbbbbbbbb', 'Трейлер'), ('aaaaaaaaaaa', 'Опенинг')]);
    expect(d.services.single.name, 'Кинопоиск');
    expect(d.seasons.map((s) => s.id), ['2', '3']);
  });

  test('возраст: берётся только из каталога, фильтр уходит в запрос', () async {
    int? age(String? r) => ShikimoriApi.parseAnime({...anime('1'), 'rating': r})?.age;
    expect([age('g'), age('pg_13'), age('r'), age('rx')], [0, 13, 17, 18]);
    // Каталог не знает — и мы не придумываем.
    expect([age('none'), age(null)], [null, null]);
    final asked = <String>[];
    final api = ShikimoriApi(
      fakeDio(
        FakeAdapter((_, body) {
          asked.add(body);
          return jsonBody({
            'data': {'animes': <Object>[]},
          });
        }),
      ),
    );
    await api.animes();
    await api.animes(mild: true);
    expect(asked.first, isNot(contains('!r_plus')));
    expect(asked.last, contains('!r,!r_plus,!rx'));
  });

  test('статус серий', () {
    expect(animeProgress(status: 'ongoing', episodes: 12, aired: 5), 'Выходит · вышло 5 из 12');
    expect(animeProgress(status: 'released', episodes: 12, aired: 12), 'Завершено · 12 серий');
    final soon = DateTime.now().add(const Duration(days: 2));
    expect(animeProgress(status: 'ongoing', aired: 5, nextAt: soon), contains('следующая'));
  });

  test('новая серия замечается один раз и только у отслеживаемого', () async {
    final db = memoryDb();
    addTearDown(db.close);
    var aired = 3;
    Map<String, Object?> manga(String id) => {
      'id': id,
      'name': 'Work $id',
      'russian': 'Тест: Манга $id',
      'kind': 'manga', //
      'related': [
        {'relationKind': 'adaptation', 'anime': anime('9$id', aired: aired)},
        {'relationKind': 'other', 'anime': anime('8$id')},
      ],
    };
    final net = FakeAdapter((o, b) {
      final ids = ((jsonDecode(b) as Map)['variables'] as Map)['i'] as String;
      return jsonBody({
        'data': {
          'mangas': [for (final i in ids.split(',')) manga(i)],
        },
      });
    });
    final dio = fakeDio(net);
    final works = WorksRepository(
      db,
      ShikimoriApi(dio, interval: Duration.zero),
      MangaDexApi(dio),
      () => const AppSettings({}),
    );
    final a = await works.upsert(ShikimoriApi.parse(manga('1').cast<String, dynamic>()));
    await works.upsert(ShikimoriApi.parse(manga('2').cast<String, dynamic>()));
    expect((await db.select(db.workAnime).get()).length, 2, reason: 'берутся только экранизации');
    await LibraryRepository(db).save(a, const LibraryEntriesCompanion(status: Value('watching')));

    expect(await works.refreshTracked(), isEmpty);
    expect(net.requests, isEmpty, reason: 'свежие данные не запрашиваются');

    Future<void> age() => db
        .update(db.works)
        .write(WorksCompanion(updatedAt: Value(DateTime.now().subtract(const Duration(days: 1)))));
    aired = 4;
    await age();
    final e = await works.refreshTracked();
    expect(e.map((x) => (x.animeId, x.aired)), [('91', 4)]);
    expect(net.requests.length, 1, reason: 'обе карточки обновлены одним запросом');
    // В английском режиме уведомление называет аниме по-английски.
    setLang('en', '{}');
    addTearDown(() => setLang('ru'));
    aired = 5;
    await age();
    final en = (await works.refreshTracked()).single,
        row = await (db.select(db.workAnime)..where((t) => t.animeId.equals('91'))).getSingle();
    expect(row.titleEn, isNot(row.title), reason: 'заготовка теста');
    expect((e.single.title, en.title), (row.title, row.titleEn));
    setLang('ru');
    await age();
    expect(await works.refreshTracked(), isEmpty);
  });

  test('статус озвучки', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final now = DateTime(2026, 6);
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'UCt', title: 'Тест'));
    final c = await db.select(db.channels).getSingle();
    Future<VideoItem> v(String id, double to, DateTime at, {int? season}) async {
      await db
          .into(db.videos)
          .insert(
            VideosCompanion.insert(
              id: id,
              channelId: 'UCt',
              title: 'Тест',
              chapterTo: Value(to),
              season: Value(season),
              publishedAt: Value(at),
            ),
          );
      return VideoItem((await (db.select(db.videos)..where((t) => t.id.equals(id))).getSingle()), c);
    }

    final id = await db
        .into(db.works)
        .insert(
          WorksCompanion.insert(title: 'Тест', status: const Value('released'), chapters: const Value(100)),
        );
    final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingle();
    final fresh = await v('a', 40, DateTime(2026, 5, 25)), old = await v('b', 100, DateTime(2025));
    expect(dubProgress(w, [fresh], now: now), 'Озвучено до главы 40 из 100 · озвучка продолжается');
    expect(dubProgress(w, [fresh, old], now: now), 'Озвучено полностью: 100 глав');
    final s2 = await v('c', 10, DateTime(2025, 1, 2), season: 2);
    expect(dubProgress(w, [s2], now: now), 'Сезонов с озвучкой: 1 · новых видео нет с 02.01.2025');
  });

  test('ссылки автора из описания', () {
    final l = authorLinks(
      'Тг: https://t.me/test, ещё https://t.me/two\nhttps://boosty.to/test. https://evil.example/x',
    );
    expect(l.map((x) => (x.name, x.url)), [
      ('Telegram', 'https://t.me/test'),
      ('Boosty', 'https://boosty.to/test'),
    ]);
  });

  test('база первой версии обновляется без потери данных', () async {
    final dir = Directory.systemTemp.createTempSync('koeshelf_mig');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(f));
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест: старая запись'));
    await db.customStatement('DROP TABLE work_anime');
    for (final t in [
      'anime_videos',
      'web_places',
      'chapters',
      'chapter_progress',
      'bookmarks',
      'web_history',
      'dub_projects',
      'anime_entries',
    ]) {
      await db.customStatement('DROP TABLE $t');
    }
    await db.customStatement('ALTER TABLE works DROP COLUMN description_en');
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();
    db = AppDatabase(NativeDatabase(f));
    expect((await db.select(db.works).getSingle()).title, 'Тест: старая запись');
    expect(await db.select(db.workAnime).get(), isEmpty);
    expect(await db.select(db.animeVideos).get(), isEmpty);
    await db.close();
  });
}
