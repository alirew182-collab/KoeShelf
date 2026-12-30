// Независимая проверка 1.1.3. Каждый тест падает на 1.1.3 и должен пройти после правки.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/downloads/download_manager.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/notifications/notification_service.dart';
import 'package:koeshelf/features/player/local_player.dart';
import 'package:koeshelf/features/player/resume.dart';
import 'package:koeshelf/features/reader/book.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/sources/web_place.dart';
import 'package:koeshelf/features/sources/web_reads.dart';
import 'package:koeshelf/features/speech/speech.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/wav.dart';
import 'package:media_kit/media_kit.dart' show NativePlayer;

import '../helpers.dart';
import 'reader_test.dart' show zip;

class _Ocr implements VoiceEngine {
  @override
  Future<List<OcrLine>> ocr(Uint8List image, String language) async => const [
    OcrLine(10, 10, 100, 20, 'HELLO THERE'),
  ];
  @override
  Future<void> speak(String t, {required Voice voice, required double rate, required String path}) async {}
  @override
  Future<List<Voice>> voices() async => const [];
}

class _Loud extends ChangeNotifierFake implements BackgroundAudio {
  @override
  bool playing = true;
  @override
  String get label => 'Тест';
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> next() async {}
  @override
  Future<void> previous() async {}
  @override
  Future<void> stop() async => playing = false;
}

class ChangeNotifierFake {
  void addListener(VoidCallback l) {}
  void removeListener(VoidCallback l) {}
}

void tone(String path, int sec) {
  const rate = 8000;
  final n = sec * rate, d = ByteData(n * 2);
  for (var i = 0; i < n; i++) {
    d.setInt16(i * 2, (sin(i / 5) * 8000).round(), Endian.little);
  }
  File(path).writeAsBytesSync([...wavHeader(n, rate, 1), ...d.buffer.asUint8List()]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUpAll(() => initPlayer());
  setUp(() {
    HttpOverrides.global = null;
    dir = Directory.systemTemp.createTempSync('koeqc');
    customDataDir = '${dir.path}/data';
    Directory(customDataDir!).createSync();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (m) async => ['wifi'],
    );
  });
  tearDown(() {
    customDataDir = null;
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });
  (ProviderContainer, AppDatabase) box({
    FakeAdapter? net,
    VoiceEngine? voice,
    LocalPlayer Function()? player,
  }) {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        if (net != null) dioProvider.overrideWithValue(fakeDio(net)),
        if (voice != null) voiceEngineProvider.overrideWithValue(voice),
        if (player != null) localPlayerProvider.overrideWith((_) => player()),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, db);
  }

  test('QC01 недоступное произведение не останавливает проверку глав остальных', () async {
    const a = '11111111-1111-1111-1111-111111111111', b = '22222222-2222-2222-2222-222222222222';
    final (c, db) = box(
      net: FakeAdapter((o, _) {
        if (o.uri.path.contains(a)) return jsonBody({'result': 'error'}, status: 404);
        return jsonBody({'data': <Object>[], 'total': 0});
      }),
    );
    for (final (i, x) in [a, b].indexed) {
      final id = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест $i'));
      await db
          .into(db.workExternalIds)
          .insert(WorkExternalIdsCompanion.insert(source: 'mangadex', externalId: x, workId: id));
      await c.read(libraryProvider).subscribe('work', '$id', true);
    }
    await c.read(chaptersProvider).refreshFollowed('en');
    expect(await db.syncValue('chapters:2:en'), isNotNull, reason: 'второе произведение не проверено');
  });

  test('QC20 Shikimori недоступен: новые главы MangaDex всё равно проверяются', () async {
    const b = '22222222-2222-2222-2222-222222222222';
    final (c, db) = box(
      net: FakeAdapter((o, _) {
        if (o.uri.host.contains('shikimori')) return jsonBody({}, status: 503);
        return jsonBody({'data': <Object>[], 'total': 0});
      }),
    );
    final id = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (final (s, x) in [('mangadex', b), ('shikimori', '5')]) {
      await db
          .into(db.workExternalIds)
          .insert(WorkExternalIdsCompanion.insert(source: s, externalId: x, workId: id));
    }
    await (db.update(db.works)).write(WorksCompanion(updatedAt: Value(DateTime(2025))));
    await c.read(libraryProvider).subscribe('work', '$id', true);
    try {
      await c.read(channelsProvider).onRefresh!();
    } catch (_) {}
    expect(await db.syncValue('chapters:$id:ru'), isNotNull);
  });

  test('QC02 полный диск при загрузке главы не выдаётся за отсутствие связи', () async {
    final (c, db) = box(
      net: FakeAdapter((o, _) {
        if (o.uri.path.contains('at-home')) {
          return jsonBody({
            'baseUrl': 'https://x.test',
            'chapter': {
              'hash': 'h',
              'data': ['1.png'],
            },
          });
        }
        // dio заворачивает ошибку записи именно так: DioException без ответа.
        throw const FileSystemException('writeFrom failed', '1.png', OSError('Недостаточно места', 112));
      }),
    );
    final w = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db
        .into(db.chapters)
        .insert(ChaptersCompanion.insert(id: 'mdx:1', workId: w, source: 'mdx', language: 'en'));
    final repo = c.read(chaptersProvider);
    repo.download(await db.select(db.chapters).get());
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(repo.waiting, isNull, reason: repo.waiting);
    expect(repo.errors['mdx:1'], isNotNull);
  });

  group('загрузки', () {
    late HttpServer server;
    late void Function(HttpRequest r) serve;
    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) => serve(r));
      DownloadManager.retryDelay = const Duration(milliseconds: 30);
    });
    tearDown(() async {
      DownloadManager.retryDelay = const Duration(seconds: 3);
      await server.close(force: true);
    });
    DownloadManager manager(AppDatabase db) {
      final m = DownloadManager(
        db,
        Dio(),
        () => const AppSettings({}),
        NotificationService(db, () => const AppSettings({})),
        directory: () async => dir,
        online: () async => true,
      );
      addTearDown(m.dispose);
      return m;
    }

    Future<DownloadJob> done(AppDatabase db, int id) =>
        (db.select(db.downloadJobs)..where((t) => t.id.equals(id)))
            .watchSingle()
            .firstWhere((j) => {'done', 'failed'}.contains(j.state))
            .timeout(const Duration(seconds: 15));

    test('QC03 имя со знаком процента', () async {
      final (_, db) = box();
      serve = (r) => r.response.close();
      Object? e;
      try {
        await manager(db).enqueue('http://127.0.0.1:${server.port}/${Uri.encodeComponent('100% любви.mp4')}');
      } catch (x) {
        e = x;
      }
      expect(e, isNull);
    });

    test('QC04 файл на сервере заменили между попытками, метки etag нет', () async {
      final (_, db) = box();
      final old = Uint8List(200000)..fillRange(0, 200000, 1),
          fresh = Uint8List(300000)..fillRange(0, 300000, 2);
      var n = 0;
      serve = (r) async {
        final range = r.headers.value('range');
        r.response.headers.contentType = ContentType('video', 'mp4');
        if (n++ == 0) {
          // Обрыв на половине.
          final s = await r.response.detachSocket(writeHeaders: false);
          s.add(ascii.encode('HTTP/1.1 200 OK\r\ncontent-type: video/mp4\r\ncontent-length: 200000\r\n\r\n'));
          s.add(old.sublist(0, 100000));
          await s.flush();
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return s.destroy();
        }
        final from = range == null ? 0 : int.parse(range.substring(6, range.length - 1));
        r.response.statusCode = range == null ? 200 : 206;
        if (range != null) r.response.headers.set('content-range', 'bytes $from-299999/300000');
        r.response.contentLength = 300000 - from;
        r.response.add(fresh.sublist(from));
        await r.response.close();
      };
      final id = await manager(db).enqueue('http://127.0.0.1:${server.port}/a.mp4');
      final j = await done(db, id);
      final b = j.state == 'done' ? await File(j.filePath).readAsBytes() : fresh;
      expect(b.toSet(), {2}, reason: 'склеены две версии файла, состояние ${j.state}');
    });

    test('QC05 книга, которую сервер отдаёт сжатой', () async {
      final (_, db) = box();
      final text = utf8.encode('Тест. ' * 20000), z = gzip.encode(text);
      serve = (r) async {
        final zip = (r.headers.value('accept-encoding') ?? '').contains('gzip');
        r.response.headers.contentType = ContentType('text', 'plain');
        if (zip) r.response.headers.set('content-encoding', 'gzip');
        r.response.contentLength = zip ? z.length : text.length;
        r.response.add(zip ? z : text);
        await r.response.close();
      };
      final id = await manager(db).enqueue('http://127.0.0.1:${server.port}/b.txt');
      final j = await done(db, id);
      expect(j.state, 'done', reason: j.error);
    });
  });

  test('QC06 место, а не соседний файл: быстрые «Дальше» в плеере', () async {
    late LocalPlayer p;
    final (c, db) = box(player: () => p);
    p = await LocalPlayer.create(c);
    // Без звукового устройства (сервер автопроверки) mpv иначе не играет вовсе.
    await (p.player.platform! as NativePlayer).setProperty('ao', 'null');
    final list = <LocalMediaData>[];
    for (final n in ['a', 'b', 'c']) {
      tone('${dir.path}/$n.wav', 60);
      list.add(
        await db
            .into(db.localMedia)
            .insertReturning(LocalMediaCompanion.insert(path: '${dir.path}/$n.wav', title: n, kind: 'audio')),
      );
    }
    await p.open(list, 0);
    await p.player.stream.duration.firstWhere((d) => d > Duration.zero).timeout(const Duration(seconds: 10));
    await p.player.seek(const Duration(seconds: 40));
    await p.player.stream.position.firstWhere((d) => d.inSeconds >= 40).timeout(const Duration(seconds: 10));
    // Два быстрых нажатия «Дальше».
    await Future.wait([p.jump(1), p.jump(2)]);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final b = await LibraryRepository(db).progress('file:${list[1].id}');
    await p.shutdown();
    expect(b?.positionSec ?? 0, lessThan(5), reason: 'файлу b записано место файла a');
  });

  test('QC07 отключение наушников останавливает и чтение вслух', () async {
    late LocalPlayer p;
    final (c, _) = box(player: () => p);
    p = LocalPlayer.idle(c);
    final speech = _Loud();
    p.background = speech;
    await p.pause();
    expect(speech.playing, isFalse);
  });

  test('QC08 «Продолжить» не пустеет из-за чужих записей', () async {
    final (_, db) = box();
    final lib = LibraryRepository(db);
    final id = await db
        .into(db.localMedia)
        .insert(LocalMediaCompanion.insert(path: 'x.mp4', title: 'Тест: фильм', kind: 'video'));
    for (final (k, i) in [('file:$id', 0), for (var i = 1; i <= 30; i++) ('yt:lost$i', i)]) {
      await lib.saveProgress(k, 600, 3600);
      await (db.update(db.playbackProgress)..where((t) => t.mediaKey.equals(k))).write(
        PlaybackProgressCompanion(updatedAt: Value(DateTime(2026, 1, 1, 0, i))),
      );
    }
    expect((await watchResume(db).first).map((x) => x.title), ['Тест: фильм']);
  });

  test('QC09 английский режим: «Продолжить» называет произведение по-английски', () async {
    final (_, db) = box();
    setLang('en', File('assets/i18n/en.json').readAsStringSync());
    addTearDown(() => setLang('ru'));
    final w = await db
        .into(db.works)
        .insert(WorksCompanion.insert(title: 'Тест: Башня', titleEn: const Value('Test Tower')));
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'c', title: 'c'));
    await db
        .into(db.videos)
        .insert(VideosCompanion.insert(id: 'v', channelId: 'c', title: 'v', workId: Value(w)));
    await LibraryRepository(db).saveProgress('yt:v', 600, 3600);
    expect((await watchResume(db).first).single.title, 'Test Tower');
  });

  test('QC10 испорченный порядок блоков не роняет главную', () {
    expect(const AppSettings({'home_order': 'мусор'}).homeOrder, isEmpty);
  });

  group('перевод', () {
    test('QC11 битая последняя страница: вернулись на соседнюю, она переводится', () async {
      final t = ScreenTranslator(
        key: 'k',
        to: 'ru',
        count: 3,
        ask: (l, _) async => {for (final k in l.keys) k: 'п'},
        load: (i) async {
          if (i == 2) {
            await Future<void>.delayed(const Duration(milliseconds: 1200));
            throw StateError('бита');
          }
          return TranslatePart(['p$i']);
        },
      );
      t.want(2);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      t.want(1);
      await Future<void>.delayed(const Duration(seconds: 3));
      final ok = t.ready(1);
      t.dispose();
      expect(ok, isTrue, reason: 'вечное «Перевожу страницу…»');
    });

    test('QC12 диск полон: распознанная страница всё равно переводится', () async {
      final (c, _) = box(voice: _Ocr());
      final img = Uint8List.fromList(List.filled(64, 7));
      // На месте файла кэша — папка: запись невозможна, как и при полном диске.
      final d = Directory('$customDataDir/ocr')..createSync(recursive: true);
      final l = await c.read(pageTextProvider).read(img, 'en');
      expect(l, isNotEmpty);
      final f = d.listSync().whereType<File>().single;
      f.deleteSync();
      Directory(f.path).createSync();
      expect(await c.read(pageTextProvider).read(img, 'en'), isNotEmpty);
    });

    test('QC13 студия: пустой перевод не становится словом null', () async {
      final ai = AiClient(
        fakeDio(
          FakeAdapter(
            (_, _) => jsonBody({
              'choices': [
                {
                  'message': {'content': '{"items":["Привет",null]}'},
                },
              ],
            }),
          ),
        ),
        () => const AppSettings({'ai_url': 'http://127.0.0.1', 'ai_text_ok': '1'}),
        interval: Duration.zero,
      );
      Object r;
      try {
        r = await ai.translate(['Hello', 'Sfx'], 'ru');
      } catch (e) {
        r = 'ошибка';
      }
      expect('$r', isNot(contains('null')));
    });
  });

  test('QC21 сервис попросил подождать секунду (429): перевод ждёт и продолжается сам', () async {
    var n = 0;
    final ai = AiClient(
      fakeDio(
        FakeAdapter((_, _) {
          if (n++ == 0) {
            return ResponseBody.fromString(
              '{}',
              429,
              headers: {
                'content-type': ['application/json'],
                'retry-after': ['1'],
              },
            );
          }
          return jsonBody({
            'choices': [
              {
                'message': {'content': '{"items":[{"n":1,"s":"Hello","t":"Привет"}]}'},
              },
            ],
          });
        }),
      ),
      () => const AppSettings({'ai_url': 'http://127.0.0.1', 'ai_text_ok': '1'}),
      interval: Duration.zero,
    );
    Object r;
    try {
      r = await ai.translateLines({1: 'Hello'}, 'ru');
    } catch (e) {
      r = '$e';
    }
    expect(r, {1: 'Привет'});
  });

  test('QC22 копия с непонятной версией: понятная ошибка, а не сбой', () async {
    final (_, db) = box();
    await expectLater(
      BackupService(db).preview('{"format":"koeshelf-backup","version":"9"}'),
      throwsA(isA<AppError>()),
    );
  });

  test('QC23 место в комиксе из более новой копии применяется', () async {
    final (_, a) = box();
    final (_, b) = box();
    for (final d in [a, b]) {
      await d
          .into(d.localMedia)
          .insert(LocalMediaCompanion.insert(path: r'C:\Тест\book.cbz', title: 'Тест', kind: 'cbz'));
      await d
          .into(d.readingProgress)
          .insert(
            ReadingProgressCompanion.insert(
              mediaId: const Value(1),
              page: d == a ? 90 : 5,
              pageCount: 100,
              updatedAt: Value(DateTime(2026, d == a ? 6 : 1)),
            ),
          );
    }
    final s = BackupService(b);
    await s.apply(await s.preview(await BackupService(a).export()));
    expect((await b.select(b.readingProgress).getSingle()).page, 90);
  });

  test('QC14 порядок реплик: справа столбик, слева высокое облачко', () {
    final l = groupLines(const [
      OcrLine(50, 100, 100, 20, 'LAST ONE'),
      OcrLine(50, 124, 100, 20, 'STILL LAST'),
      OcrLine(50, 148, 100, 20, 'VERY LAST'),
      OcrLine(50, 172, 100, 20, 'THE END'),
      OcrLine(50, 196, 100, 20, 'AT LAST'),
      OcrLine(400, 101, 100, 20, 'FIRST ONE'),
      OcrLine(430, 160, 100, 20, 'SECOND ONE'),
    ], rtl: true);
    expect(l.map((b) => b.text.split(' ').first).toList(), ['First', 'Second', 'Last']);
  });

  group('студия', () {
    test('QC15 книга длиннее шести часов сохраняет время фраз', () {
      final d = Dub()
        ..addText([for (var i = 0; i < 4000; i++) 'Тестовая фраза номер $i, ${'слова ' * 15}'].join('\n'));
      expect(d.end, greaterThan(6 * 3600 * 1000));
      final back = Dub.parse(d.toJson());
      expect(back.lines.last.start, d.lines.last.start);
    });

    test('QC16 одна испорченная запись не ломает экспорт остального', () async {
      final (c, db) = box();
      final s = c.read(studioProvider), id = await s.create('Тест');
      final d = (await s.dir(id)).path;
      tone('$d/rec_1.wav', 1);
      File('$d/rec_2.wav').writeAsBytesSync([]);
      final x = Dub.parse((await s.get(id)).data)
        ..lines.addAll([
          Line(id: 1, file: 'rec_1.wav', kind: 'voice', length: 1000),
          Line(id: 2, file: 'rec_2.wav', kind: 'voice', start: 1000, length: 1000),
        ]);
      await s.save(id, x);
      final e = await DubEditor.open(s, id);
      Object? bad;
      try {
        await e.export('${dir.path}/out.wav');
      } catch (y) {
        bad = y;
      }
      await e.close();
      expect(bad, isNull);
      expect(db, isNotNull);
    });
  });

  group('чтение и браузер', () {
    test('QC17 картинка со знаком процента в адресе не портит книгу', () {
      final b = EpubBook.parse(
        zip({
          'META-INF/container.xml': utf8.encode(
            '<container><rootfiles><rootfile full-path="b.opf"/></rootfiles></container>',
          ),
          'b.opf': utf8.encode(
            '<package><manifest><item id="a" href="a.xhtml"/></manifest><spine><itemref idref="a"/></spine></package>',
          ),
          'a.xhtml': utf8.encode('<html><body><p>Текст книги.</p><img src="100%.png"/></body></html>'),
        }),
      );
      expect(b.blocks.first.text, 'Текст книги.');
    });

    test('QC18 место в видео на сайте с запросом в windows-1251', () {
      expect(placeKey('https://film.test/watch?q=%EF%F0%E8&id=5'), startsWith('web:film.test/watch'));
    });

    test('QC19 две разные книги одного сайта с названием «Глава N» остаются в списке обе', () async {
      final (_, db) = box();
      final at = DateTime(2026);
      await saveWebRead(db, WebRead('https://a.test/kniga-1/glava-5', 'Глава 5', .4, at));
      await saveWebRead(db, WebRead('https://a.test/drugaya/glava-2', 'Глава 2', .1, at));
      expect(jsonDecode((await db.syncValue('web_reads'))!), hasLength(2));
    });
  });
}
