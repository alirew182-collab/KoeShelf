import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/backup/backup_service.dart';

import 'package:koeshelf/core/text/normalize.dart';

import '../helpers.dart';

/// Проверки по замечаниям критика и главы из открытого источника.
ProviderContainer container(AppDatabase db, {Map<String, String> settings = const {}, FakeAdapter? net}) {
  final dio = Dio()..httpClientAdapter = net ?? FakeAdapter((_, _) => jsonBody({}, status: 404));
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      dioProvider.overrideWithValue(dio),
      settingsProvider.overrideWith(() => SettingsNotifier(settings)),
    ],
  );
  addTearDown(() async {
    c.dispose();
    await db.close();
  });
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('сброс настроек не трогает свои сайты и начатые серии', () async {
    final c = container(memoryDb());
    final n = c.read(settingsProvider.notifier);
    for (final e in {
      'custom_sources': '[]',
      'ep_z1': '5',
      'theme': 'dark',
      'speed': '2.0',
      'locale': 'en',
    }.entries) {
      await n.set(e.key, e.value);
    }
    await n.reset();
    expect(c.read(settingsProvider).raw.keys.toSet(), {'custom_sources', 'ep_z1', 'locale'});
    expect((await SettingsNotifier.load(c.read(dbProvider))).keys.toSet(), {
      'custom_sources',
      'ep_z1',
      'locale',
    });
  });

  test('слияние карточек складывает заметки, главы и подписки', () async {
    final db = memoryDb(), c = container(db);
    final a = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест: А'));
    final b = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест: Б'));
    for (final (id, note, ch) in [(a, 'первая', 30.0), (b, 'вторая', 10.0)]) {
      await db
          .into(db.libraryEntries)
          .insert(
            LibraryEntriesCompanion.insert(workId: Value(id), notes: Value(note), chapterRead: Value(ch)),
          );
      await db.into(db.subscriptions).insert(SubscriptionsCompanion.insert(kind: 'work', target: '$id'));
    }
    await c.read(matchingProvider).merge(a, b);
    final e = await db.select(db.libraryEntries).getSingle();
    expect(e.workId, b);
    expect(e.notes, allOf(contains('первая'), contains('вторая')));
    expect(e.chapterRead, 30);
    expect((await db.select(db.subscriptions).getSingle()).target, '$b');
  });

  test('копия возвращает все пользовательские данные в пустую базу', () async {
    final db = memoryDb(), other = memoryDb();
    addTearDown(db.close);
    addTearDown(other.close);
    final file = File('${Directory.systemTemp.createTempSync('koeshelf_bk').path}/a.cbz')
      ..writeAsStringSync('x');
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final w = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест: копия'));
    await db
        .into(db.workTitles)
        .insert(WorkTitlesCompanion.insert(workId: w, value: 'Тест: копия', norm: normalize('Тест: копия')));
    await other.into(other.works).insert(WorksCompanion.insert(title: 'Тест: чужая запись'));
    await db.batch((b) {
      b.insert(db.animeVideos, AnimeVideosCompanion.insert(animeId: '1', videoId: 'v', title: 'Тест'));
      b.insert(
        db.webPlaces,
        WebPlacesCompanion.insert(
          key: 'web:1',
          url: 'https://a.test',
          title: 'Тест',
          query: '',
          source: 'web',
          workId: Value(w),
        ),
      );
      b.insert(db.bookmarks, BookmarksCompanion.insert(kind: 'web', target: 'https://a.test', title: 'Тест'));
      b.insert(
        db.chapterProgress,
        ChapterProgressCompanion.insert(chapterId: 'mdx:1', workId: w, page: 3, pageCount: 9),
      );
      b.insert(
        db.dubProjects,
        DubProjectsCompanion.insert(title: 'Тест: проект', language: 'ru', workId: Value(w)),
      );
      b.insert(db.watchHistory, WatchHistoryCompanion.insert(mediaKey: 'web:1', seconds: const Value(60)));
      b.insert(db.playbackProgress, PlaybackProgressCompanion.insert(mediaKey: 'web:1', positionSec: 70));
      b.insert(
        db.localMedia,
        LocalMediaCompanion.insert(path: file.path, title: 'Тест: файл', kind: 'cbz', workId: Value(w)),
      );
      b.insert(
        db.readingProgress,
        ReadingProgressCompanion.insert(mediaId: const Value(1), page: 2, pageCount: 5),
      );
      b.insert(
        db.channels,
        ChannelsCompanion.insert(id: 'c', title: 'Тест: канал', state: const Value('external')),
      );
      b.insert(
        db.videos,
        VideosCompanion.insert(
          id: 'v1',
          channelId: 'c',
          title: 'Тест',
          workId: Value(w),
          manual: const Value(true), //
          chapterFrom: const Value(1),
          chapterTo: const Value(50),
        ),
      );
    });
    final text = await BackupService(db).export();
    final s = BackupService(other);
    for (var i = 0; i < 2; i++) {
      await s.apply(await s.preview(text));
    }
    final id = (await (other.select(
      other.works,
    )..where((t) => t.title.equals('Тест: копия'))).getSingle()).id;
    expect(id, isNot(w), reason: 'номера произведений в двух базах разные');
    expect((await other.select(other.animeVideos).getSingle()).videoId, 'v');
    expect((await other.select(other.webPlaces).getSingle()).workId, id);
    expect((await other.select(other.bookmarks).getSingle()).target, 'https://a.test');
    expect((await other.select(other.chapterProgress).getSingle()).workId, id);
    expect((await other.select(other.dubProjects).getSingle()).workId, id);
    expect((await other.select(other.watchHistory).getSingle()).seconds, 60);
    expect((await other.select(other.playbackProgress).getSingle()).positionSec, 70);
    expect((await other.select(other.localMedia).getSingle()).workId, id);
    expect((await other.select(other.readingProgress).getSingle()).page, 2);
    expect((await other.select(other.videos).getSingle()).chapterTo, 50);
  });

  test('новая таблица без решения о резервной копии роняет тест', () {
    final db = memoryDb();
    addTearDown(db.close);
    const saved = {
      'works',
      'work_titles',
      'work_external_ids',
      'genres',
      'work_genres',
      'channels',
      'videos',
      'match_corrections', //
      'library_entries',
      'anime_entries',
      'collections',
      'collection_entries',
      'playback_progress',
      'local_media',
      'reading_progress',
      'reading_sources',
      'subscriptions',
      'settings',
      'anime_videos',
      'web_places',
      'bookmarks',
      'chapter_progress',
      'dub_projects', 'watch_history',
    };
    expect({...saved, ...BackupService.skipped}, {for (final t in db.allTables) t.actualTableName});
  });

  test('главы: список, выбор соседней, отметка прочитанного, начатая глава не теряется', () async {
    Map<String, Object?> ch(String id, String n, String team, {String? external}) => {
      'id': id,
      'attributes': {
        'chapter': n,
        'volume': null,
        'title': '',
        'pages': external == null ? 3 : 0,
        'externalUrl': external, //
        'publishAt': '2024-01-01T00:00:00+00:00',
      },
      'relationships': [
        {
          'type': 'scanlation_group',
          'attributes': {'name': team},
        },
      ],
    };
    var list = [
      ch('a', '1', 'Тест-1'),
      ch('b', '2', 'Тест-2'),
      ch('c', '2', 'Тест-1'),
      ch('d', '3', 'Тест-1', external: 'https://e.test'),
    ];
    final net = FakeAdapter((o, _) {
      if (o.path.contains('/feed')) return jsonBody({'data': list, 'total': list.length});
      if (o.path.contains('/at-home/')) {
        return jsonBody({
          'baseUrl': 'https://uploads.mangadex.org',
          'chapter': {
            'hash': 'h',
            'data': ['1.png', '2.png', '3.png'],
            'dataSaver': ['1.jpg'],
          },
        });
      }
      return jsonBody({}, status: 404);
    });
    final db = memoryDb(), c = container(db, net: net), r = c.read(chaptersProvider);
    final w = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест: главы'));
    await db.into(db.libraryEntries).insert(LibraryEntriesCompanion.insert(workId: Value(w)));
    await db
        .into(db.workExternalIds)
        .insert(WorkExternalIdsCompanion.insert(source: 'mangadex', externalId: 'm', workId: w));
    expect(await r.sync(w, 'ru'), 4);
    final all = await r.watch(w, 'ru').first;
    final first = all.first, near = await r.around(first);
    expect(near.next!.id, 'mdx:c', reason: 'следующая глава той же команды');
    expect((await r.around(near.next!)).next, isNull, reason: 'глава издателя открывается на его сайте');
    expect((await r.pages(first)).map((p) => p.uri).first, 'https://uploads.mangadex.org/data/h/1.png');
    await r.saveProgress(first, 2, 1, 3);
    expect((await db.select(db.libraryEntries).getSingle()).chapterRead, 1);
    await r.saveProgress(first, 0, 0, 3);
    expect((await db.select(db.chapterProgress).getSingle()).finished, isTrue);
    list = [list[1]];
    await r.sync(w, 'ru', force: true);
    expect({for (final x in await r.watch(w, 'ru').first) x.id}, {'mdx:a', 'mdx:b'});
  });

  group('язык', () {
    tearDown(() => setLang('ru'));
    test('у каждой подписи есть английский перевод', () async {
      await loadLanguage('en');
      final json = jsonDecode(await rootBundle.loadString('assets/i18n/en.json')) as Map<String, dynamic>;
      expect(tr('Главная'), json['Главная']);
      final used = <String>{};
      final call = RegExp(r"\btr\(\s*'((?:[^'\\]|\\.)*)'");
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart') || f.path.endsWith('.g.dart')) continue;
        for (final m in call.allMatches(f.readAsStringSync())) {
          used.add(m[1]!.replaceAll(r"\'", "'").replaceAll(r'\n', '\n'));
        }
      }
      expect(used.where((k) => !json.containsKey(k) && RegExp('[а-яА-Я]').hasMatch(k)), isEmpty);
    });
    test('английская карточка не выдаёт русское описание за перевод', () {
      final w = Work(
        id: 1,
        title: 'Тест',
        titleRu: 'Тест: имя',
        titleEn: 'Test name',
        kind: 'manga',
        description: 'Тест: описание', //
        source: 'x',
        updatedAt: DateTime(2024),
        addedAt: DateTime(2024),
      );
      expect((w.name, w.about), ('Тест: имя', 'Тест: описание'));
      setLang('en', '{}');
      expect((w.name, w.about), ('Test name', null));
      expect(plural(1, 'глава', 'главы', 'глав'), isNotEmpty);
    });
  });
}
