import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/player/resume.dart';
import 'package:koeshelf/features/recommendations/recommender.dart';

import '../helpers.dart';

Future<int> addWork(AppDatabase db, String title, {String? ext}) async {
  final id = await db.into(db.works).insert(WorksCompanion.insert(title: title));
  await db
      .into(db.workTitles)
      .insert(WorkTitlesCompanion.insert(workId: id, value: title, norm: title.toLowerCase()));
  if (ext != null) {
    await db
        .into(db.workExternalIds)
        .insert(WorkExternalIdsCompanion.insert(source: 'shikimori', externalId: ext, workId: id));
  }
  return id;
}

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDb());
  tearDown(() => db.close());

  group('прогресс', () {
    test('досмотр отмечает главу и не уменьшает её', () async {
      final lib = LibraryRepository(db);
      final w = await addWork(db, 'тест');
      await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'c', title: 'c'));
      for (final (id, to) in [('a', 20.0), ('b', 10.0)]) {
        await db
            .into(db.videos)
            .insert(
              VideosCompanion.insert(
                id: id,
                channelId: 'c',
                title: id,
                workId: Value(w),
                chapterFrom: const Value(1),
                chapterTo: Value(to),
              ),
            );
      }
      await lib.saveProgress('yt:a', 50, 100, watched: 10);
      expect(await watchResume(db).first, hasLength(1));
      expect(await lib.watchEntry(w).first, isNull);
      await lib.saveProgress('yt:a', 99, 100, watched: 10);
      await lib.saveProgress('yt:b', 100, 100, watched: 10);
      final e = await lib.watchEntry(w).first;
      expect((e!.chapterWatched, e.chapterRead, e.status), (20, null, 'watching'));
      expect(await watchResume(db).first, isEmpty);
      final h = await db.select(db.watchHistory).get();
      expect(h.firstWhere((x) => x.mediaKey == 'yt:a').seconds, 20);
    });
  });

  test('«Продолжить» собирает озвучки, аниме, сайты и свои файлы, новое первым', () async {
    final lib = LibraryRepository(db);
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'c', title: 'Тест канал'));
    await db.into(db.videos).insert(VideosCompanion.insert(id: 'a', channelId: 'c', title: 'Тест озвучка'));
    // Одна серия в двух аниме не должна появиться дважды.
    for (final anime in ['7', '8']) {
      await db
          .into(db.animeVideos)
          .insert(AnimeVideosCompanion.insert(animeId: anime, videoId: 'e', title: 'Тест серия'));
    }
    final file = await db
        .into(db.localMedia)
        .insert(LocalMediaCompanion.insert(path: 'C:/t.mp4', title: 'Тест файл', kind: 'video'));
    await db
        .into(db.webPlaces)
        .insert(
          WebPlacesCompanion.insert(
            key: 'web:site.ru/1',
            url: 'https://site.ru/1',
            title: 'Тест сайт',
            query: 'тест',
            source: 'rutube',
          ),
        );
    final keys = ['yt:a', 'yt:e', 'file:$file', 'web:site.ru/1', 'yt:unknown'];
    for (final (i, k) in keys.indexed) {
      await lib.saveProgress(k, 125, 1440, history: false);
      await (db.update(db.playbackProgress)..where((t) => t.mediaKey.equals(k))).write(
        PlaybackProgressCompanion(updatedAt: Value(DateTime(2026, 1, 1, i))),
      );
    }
    final l = await watchResume(db).first;
    expect([for (final x in l) x.title], ['Тест сайт', 'Тест файл', 'Тест серия', 'Тест озвучка']);
    expect(l.last.route, '/watch/a');
    expect(l[2].route, contains('play=e'));
    expect(l.first.left, 'с 2:05, осталось 21:55');
    await forgetResume(db, 'web:site.ru/1');
    expect(await watchResume(db).first, hasLength(3));
    expect(await db.select(db.webPlaces).get(), isEmpty);
  });

  test('удаление произведения убирает связи, видео остаётся', () async {
    final w = await addWork(db, 'тест');
    await LibraryRepository(db).save(w, const LibraryEntriesCompanion(rating: Value(9)));
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'c', title: 'c'));
    await db
        .into(db.videos)
        .insert(VideosCompanion.insert(id: 'a', channelId: 'c', title: 'a', workId: Value(w)));
    await (db.delete(db.works)..where((t) => t.id.equals(w))).go();
    expect(await db.select(db.libraryEntries).get(), isEmpty);
    expect((await db.select(db.videos).getSingle()).workId, isNull);
  });

  group('резервная копия', () {
    Future<String> sample() async {
      final lib = LibraryRepository(db);
      final a = await addWork(db, 'альфа', ext: '1'), b = await addWork(db, 'бета');
      await lib.save(
        a,
        const LibraryEntriesCompanion(status: Value('watching'), rating: Value(8), notes: Value('заметка')),
      );
      await lib.setInCollection(await lib.createCollection('Моё'), b, true);
      await lib.subscribe('work', '$a', true);
      await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'UC1', title: 'Канал'));
      await db
          .into(db.settingsTable)
          .insert(SettingsTableCompanion.insert(key: 'youtube_key', value: 'СЕКРЕТ'));
      await db.into(db.settingsTable).insert(SettingsTableCompanion.insert(key: 'theme', value: 'light'));
      return BackupService(db).export();
    }

    test('перенос на другое устройство и повторный импорт без дублей', () async {
      final json = await sample();
      expect(json, isNot(contains('СЕКРЕТ')));
      final other = memoryDb();
      addTearDown(other.close);
      await addWork(other, 'своё');
      final s = BackupService(other);
      for (var i = 0; i < 2; i++) {
        final p = await s.preview(json);
        expect(p.newWorks, i == 0 ? 2 : 0);
        await s.apply(p, settings: true);
      }
      expect(await other.select(other.works).get(), hasLength(3));
      final l = await other.select(other.libraryEntries).getSingle();
      expect((l.rating, l.notes), (8, 'заметка'));
      final sub = await other.select(other.subscriptions).getSingle();
      expect(sub.target, '${l.workId}');
      expect(await other.select(other.collectionEntries).get(), hasLength(1));
      expect((await other.select(other.settingsTable).getSingle()).value, 'light');
    });

    test('конфликты: моё, из файла, новее', () async {
      final json = await sample();
      final w = (await db.select(db.libraryEntries).getSingle()).workId;
      await (db.update(db.libraryEntries)).write(
        LibraryEntriesCompanion(
          rating: const Value(3),
          updatedAt: Value(DateTime.now().add(const Duration(hours: 1))),
        ),
      );
      final s = BackupService(db);
      final p = await s.preview(json);
      expect(p.conflicts, 1);
      Future<int?> rating() async =>
          (await (db.select(db.libraryEntries)..where((t) => t.workId.equals(w))).getSingle()).rating;
      await s.apply(p);
      expect(await rating(), 3);
      await s.apply(p, policy: ConflictPolicy.takeFile);
      expect(await rating(), 8);
    });

    test('повреждённый файл не меняет базу', () async {
      final s = BackupService(db);
      for (final bad in ['{', '[]', '{"format":"x"}', '{"format":"koeshelf-backup","version":99}']) {
        await expectLater(s.preview(bad), throwsA(isA<AppError>()));
      }
      final broken = jsonEncode({
        'format': 'koeshelf-backup',
        'version': 1,
        'works': [
          {'ref': 1, 'title': 'x', 'kind': 'manga'},
        ],
        'library': [
          {'work': 1, 'status': null},
        ],
      });
      await expectLater(s.apply(await s.preview(broken)), throwsA(anything));
      expect(await db.select(db.works).get(), isEmpty);
    });
  });

  group('рекомендации', () {
    final genres = {
      1: {'Мурим', 'Система'},
      2: {'Мурим', 'Система', 'Экшен'},
      3: {'Романтика'},
      4: {'Мурим', 'Ужасы'},
    };
    test('похожее выше, объяснение, исключённые жанры', () {
      final r = recommend(genres: genres, liked: {1: 2}, exclude: {1}, excludedGenres: {'Ужасы'});
      expect(r.map((e) => e.workId), [2]);
      expect(r.first.text, startsWith('Рекомендовано, потому что вам нравятся'));
      expect(r.first.text, contains('Мурим'));
    });
    test(
      'без истории рекомендаций нет',
      () => expect(recommend(genres: genres, liked: {}, exclude: {}), isEmpty),
    );
  });
}
