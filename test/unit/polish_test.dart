import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/app/startup.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/anime/anime_library.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/downloads/download_manager.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/notifications/notification_service.dart';
import 'package:koeshelf/features/reader/book.dart';
import 'package:koeshelf/features/recommendations/recommender.dart';
import 'package:koeshelf/features/sources/web_reader.dart';
import 'package:koeshelf/shared/widgets.dart';
import 'package:path/path.dart' as p;

import '../helpers.dart';

/// Проверки по второй половине замечаний критика и новым разделам.
void main() {
  Future<Directory> temp() async {
    final d = await Directory.systemTemp.createTemp('koeshelf_test');
    addTearDown(() => d.delete(recursive: true).catchError((_) => d));
    return d;
  }

  test('обложки: удаляются самые старые сверх предела', () async {
    final d = await temp();
    for (var i = 0; i < 4; i++) {
      final f = File(p.join(d.path, '$i.jpg'))..writeAsBytesSync(List.filled(400 * 1024, 1));
      f.setLastModifiedSync(DateTime(2026, 1, 1 + i));
    }
    expect(await trimCovers(1, at: d), 2 * 400 * 1024);
    expect([for (final f in d.listSync()) p.basename(f.path)]..sort(), ['2.jpg', '3.jpg']);
    expect(await trimCovers(1, at: d), 0);
  });

  test('перед обновлением схемы база копируется один раз', () async {
    final d = await temp(), f = File(p.join(d.path, 'koeshelf.sqlite'));
    customDataDir = d.path;
    addTearDown(() => customDataDir = null);
    final db = AppDatabase(NativeDatabase(f));
    await db.customStatement('SELECT 1');
    await db.customStatement('PRAGMA journal_mode = DELETE');
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    await keepOldDatabase(AppDatabase.version);
    final copy = File('${f.path}.v3.bak');
    expect(copy.existsSync(), isTrue);
    final at = copy.lastModifiedSync();
    await keepOldDatabase(AppDatabase.version);
    expect(copy.lastModifiedSync(), at);
    copy.deleteSync();
    await keepOldDatabase(3);
    expect(copy.existsSync(), isFalse, reason: 'та же версия — копия не нужна');
  });

  test('второй запуск отдаёт файлы первому; чужой ключ не принимается', () async {
    final d = await temp();
    customDataDir = d.path;
    addTearDown(() => customDataDir = null);
    final got = Completer<List<String>>();
    expect(await SingleInstance.claim(const [], got.complete), isTrue);
    addTearDown(SingleInstance.release);
    final [port, key] = File(p.join(d.path, 'instance.port')).readAsStringSync().split(' ');
    Future<void> send(String k, String file) async {
      final s = await Socket.connect('127.0.0.1', int.parse(port));
      s.write(
        jsonEncode({
          'key': k,
          'files': [file],
        }),
      );
      await s.close();
      await s.drain<void>().catchError((_) {});
    }

    await send('нет', 'Тест-чужой.epub');
    expect(got.isCompleted, isFalse);
    await send(key, 'Тест.epub');
    expect(await got.future.timeout(const Duration(seconds: 3)), ['Тест.epub']);
  });

  test('Shikimori: ошибка с кодом 200 — это ошибка, а не пустой каталог', () async {
    final api = ShikimoriApi(
      fakeDio(
        FakeAdapter(
          (_, _) => jsonBody({
            'errors': [
              {'message': 'Тест'},
            ],
            'data': null,
          }),
        ),
      ),
    );
    await expectLater(api.animes(), throwsA(isA<AppError>()));
  });

  test('аниме на полке: счёт серий, завершение, новые серии', () async {
    final db = memoryDb(), lib = AnimeLibrary(db);
    addTearDown(db.close);
    Map<String, Object?> anime(int aired) => {
      'id': '7',
      'name': 'Test',
      'russian': 'Тест: Аниме',
      'kind': 'tv',
      'status': 'ongoing', //
      'episodes': 3, 'episodesAired': aired,
    };
    await lib.put(ShikimoriApi.parseAnime(anime(1))!, 'planned');
    await lib.setEpisode('7', 1);
    var e = (await lib.watch().first).single;
    expect((e.status, e.episode, e.total), ('watching', 1, 3));
    await db.update(db.animeEntries).write(AnimeEntriesCompanion(checkedAt: Value(DateTime(2026))));
    final net = FakeAdapter(
      (_, _) => jsonBody({
        'data': {
          'animes': [anime(2)],
        },
      }),
    );
    final fresh = await lib.refresh(ShikimoriApi(fakeDio(net)));
    expect((fresh.single.aired, fresh.single.animeId), (2, '7'));
    expect(await lib.refresh(ShikimoriApi(fakeDio(net))), isEmpty, reason: 'не чаще раза в 12 часов');
    await lib.setEpisode('7', 3);
    await lib.setEpisode('7', 4);
    e = (await lib.watch().first).single;
    expect((e.status, e.episode), ('watched', 3));

    final other = memoryDb();
    addTearDown(other.close);
    final to = BackupService(other);
    await to.apply(await to.preview(await BackupService(db).export()));
    final back = await other.select(other.animeEntries).getSingle();
    expect((back.title, back.status, back.episode), ('Тест: Аниме', 'watched', 3));
  });

  test('автокопия: раз в неделю, хранятся три последние', () async {
    final d = await temp(), db = memoryDb(), b = BackupService(db);
    customDataDir = d.path;
    addTearDown(() => customDataDir = null);
    addTearDown(db.close);
    expect(await b.auto(), isNull, reason: 'пустую базу не копируем');
    final w = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db.into(db.libraryEntries).insert(LibraryEntriesCompanion.insert(workId: Value(w)));
    for (var i = 0; i < 5; i++) {
      final at = DateTime(2026, 1, 1 + i * 8), f = await b.auto(now: at);
      f!.setLastModifiedSync(at);
      expect(await b.auto(now: at.add(const Duration(days: 6))), isNull);
    }
    expect(
      [for (final f in await b.copies()) p.basename(f.path)],
      [
        'auto-2026-02-02.json',
        'auto-2026-01-25.json',
        'auto-2026-01-17.json', //
      ],
    );
    expect((await b.preview(await (await b.copies()).first.readAsString())).counts['library'], 1);
  });

  test('рекомендации: скрыть, «не похоже», выключить', () async {
    final db = memoryDb(), lib = LibraryRepository(db);
    addTearDown(db.close);
    final g = <String, int>{};
    for (final n in ['Экшен', 'Драма']) {
      g[n] = await db.into(db.genres).insert(GenresCompanion.insert(name: n));
    }
    Future<int> work(String t, List<String> genres) async {
      final id = await db.into(db.works).insert(WorksCompanion.insert(title: t));
      for (final x in genres) {
        await db.into(db.workGenres).insert(WorkGenresCompanion.insert(workId: id, genreId: g[x]!));
      }
      return id;
    }

    final liked = await work('Тест: Люблю', ['Экшен', 'Драма']);
    final a = await work('Тест: А', ['Экшен']), b = await work('Тест: Б', ['Драма']);
    final c = await work('Тест: В', ['Драма']);
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: Value(liked), status: const Value('reading')));
    Future<Set<int>> now([Map<String, String> s = const {}]) async => {
      for (final r in await loadRecommendations(db, AppSettings(s))) r.workId,
    };
    expect(await now(), {a, b, c});
    await lib.subscribe('hide', '$a', true);
    expect(await now(), {b, c});
    await lib.subscribe('hide', '$a', false);
    await lib.subscribe('unlike', '$b', true);
    expect(await now(), {a}, reason: 'жанр нелюбимого больше не советуем');
    expect(await now({'recommend': '0'}), isEmpty);
  });

  test('уведомления: одна запись об ошибке в день, старые убираются', () async {
    final db = memoryDb(), n = NotificationService(db, () => const AppSettings({}));
    addTearDown(db.close);
    await n.publishError('Тест: каналов 1');
    await n.publishError('Тест: каналов 2');
    expect((await db.select(db.notifications).get()).single.body, 'Тест: каналов 2');
    await db.update(db.notifications).write(NotificationsCompanion(createdAt: Value(DateTime(2020))));
    await n.clean();
    expect(await db.select(db.notifications).get(), isEmpty);
  });

  test('загрузка: обрыв связи повторяется сам и продолжает с того же байта', () async {
    final db = memoryDb(), d = await temp();
    addTearDown(db.close);
    final data = List.generate(200000, (i) => i % 251), ranges = <String?>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      if (r.method != 'GET') {
        r.response.headers
          ..set('etag', '"1"')
          ..contentType = ContentType('video', 'mp4');
        r.response.contentLength = data.length;
        return r.response.close();
      }
      final range = r.headers.value('range');
      ranges.add(range);
      final from = range == null ? 0 : int.parse(range.substring(6, range.length - 1));
      r.response
        ..statusCode = range == null ? 200 : 206
        ..headers.set('etag', '"1"')
        ..headers.contentType = ContentType('video', 'mp4')
        ..contentLength = data.length - from;
      if (ranges.length == 1) {
        final s = await r.response.detachSocket();
        s.add(data.sublist(0, 80000));
        await s.flush();
        return s.destroy();
      }
      r.response.add(data.sublist(from));
      await r.response.close();
    });
    DownloadManager.retryDelay = const Duration(milliseconds: 50);
    const s = AppSettings({});
    final m = DownloadManager(
      db,
      Dio(),
      () => s,
      NotificationService(db, () => s),
      directory: () async => d,
      online: () async => true,
    );
    await m.enqueue('http://127.0.0.1:${server.port}/a.mp4', title: 'Тест');
    final done = await (db.select(db.downloadJobs))
        .watchSingle()
        .firstWhere((j) => j.state == 'done' || j.state == 'failed')
        .timeout(const Duration(seconds: 10));
    expect(done.state, 'done', reason: '${done.error} $ranges');
    expect(ranges.length, 2);
    expect(File(done.filePath).readAsBytesSync(), data);
    m.dispose();
  });

  test('глава из сети: страница открывается, после отказа берутся новые адреса', () async {
    var renewed = 0;
    final b = NetBook(
      ['старый-0', 'старый-1', 'старый-2'],
      (u) async => u.startsWith('старый') ? throw const SocketException('Тест') : Uint8List.fromList([7]),
      () async {
        renewed++;
        return ['новый-0', 'новый-1', 'новый-2'];
      },
    );
    expect(await b.read(0).timeout(const Duration(seconds: 2)), [7]);
    expect(await b.read(2).timeout(const Duration(seconds: 2)), [7]);
    expect(renewed, greaterThan(0));
  });

  test('режим чтения: статья, лента картинок и пустая страница', () {
    String page(List<Map<String, Object?>> blocks) =>
        jsonEncode({'title': ' Тест ', 'blocks': blocks, 'next': 'https://test.example/2', 'prev': null});
    final a = WebArticle.parse(
      'https://test.example/1',
      jsonEncode(
        page([
          {'t': 'p', 'v': 'Тест. ' * 60},
        ]),
      ),
    )!;
    expect((a.title, a.next, a.prev), ('Тест', 'https://test.example/2', null));
    final strip = WebArticle.parse(
      'u',
      page([
        for (var i = 0; i < 3; i++) {'t': 'img', 'v': 'https://test.example/$i.jpg', 'r': 1.5},
      ]),
    )!;
    expect(
      [for (final b in strip.blocks) b.value],
      [for (var i = 0; i < 3; i++) 'https://test.example/$i.jpg'],
    );
    expect(
      WebArticle.parse(
        'u',
        page([
          {'t': 'p', 'v': 'Меню'},
        ]),
      ),
      isNull,
    );
    expect(WebArticle.parse('u', 'не json'), isNull);
  });
}
