import 'dart:io';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' hide Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/app/startup.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/speech/speech.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf_rooms/rooms.dart';

import '../helpers.dart';
import 'studio_test.dart' show tone;

class _Page implements RoomTarget {
  _Page(this.id);
  final String id;
  Map<String, Object?> now = {'page': 0, 'part': 0.0};
  @override
  Map<String, Object?> get content => {'type': 'chapter', 'id': id, 'title': 'Тест'};
  @override
  Map<String, Object?> get position => now;
  @override
  String get spot => 'x';
  @override
  Future<void> goTo(Map<String, dynamic> pos, double secondsAgo) async {}
}

class _Engine implements VoiceEngine {
  List<Voice> now = [];
  @override
  Future<List<Voice>> voices() async => now;
  @override
  Future<void> speak(String text, {required Voice voice, required double rate, required String path}) async =>
      tone(path, ms: 300);
  @override
  Future<List<OcrLine>> ocr(Uint8List image, String language) async => [];
}

RoomClient client(String name) {
  final db = memoryDb();
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      settingsProvider.overrideWith(() => SettingsNotifier({'room_name': name})),
    ],
  );
  addTearDown(() async {
    await c.read(roomProvider).leave();
    c.dispose();
    await db.close();
  });
  return c.read(roomProvider);
}

Future<bool> until(bool Function() ok, [int tenths = 80]) async {
  for (var i = 0; i < tenths && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return ok();
}

/// Обрывает обновление схемы: будто программу убили.
class Killer extends QueryInterceptor {
  Killer(this.at);
  final String at;
  @override
  Future<void> runCustom(QueryExecutor e, String s, List<Object?> a) async {
    if (s.contains(at)) throw StateError('убита');
    return e.runCustom(s, a);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => HttpOverrides.global = null);
  setUpAll(() {
    initPlayer();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (m) async => ['wifi'],
    );
  });
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('koeqa');
    customDataDir = '${dir.path}/data';
    addTearDown(() {
      customDataDir = null;
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
  });
  (ProviderContainer, AppDatabase) box([_Engine? v]) {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        if (v != null) voiceEngineProvider.overrideWithValue(v),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, db);
  }

  test('01 обновление базы прервано посреди шага 4', () async {
    final f = File('${dir.path}/m.sqlite');
    var db = AppDatabase(NativeDatabase(f));
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (final t in [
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
    await db.customStatement('ALTER TABLE work_anime DROP COLUMN title_en');
    await db.customStatement('PRAGMA user_version = 3');
    // Обрыв посреди шага: вид с именем таблицы не даёт её создать.
    await db.customStatement('CREATE VIEW web_history_at AS SELECT 1');
    await db.close();
    db = AppDatabase(NativeDatabase(f));
    Object? first;
    await db.select(db.works).get().then<void>((_) {}, onError: (Object e) => first = e);
    // ignore: avoid_print
    print('ОБРЫВ: $first');
    expect(first, isNotNull);
    await db.close();
    // Причина обрыва ушла (как после повторного запуска).
    db = AppDatabase(NativeDatabase(f, setup: (x) => x.execute('DROP VIEW IF EXISTS web_history_at')));
    addTearDown(db.close);
    expect((await db.select(db.works).get()).length, 1, reason: 'второй запуск');
  });

  test('02 первый запуск прерван при создании базы', () async {
    final f = File('${dir.path}/n.sqlite');
    var db = AppDatabase(NativeDatabase(f));
    await db.select(db.works).get();
    // Программу убили после создания поискового индекса, но до записи номера схемы.
    await db.customStatement('PRAGMA user_version = 0');
    await db.close();
    db = AppDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect(await db.select(db.works).get(), isEmpty);
  });

  test('03 обрезанный .bak считается готовой копией', () async {
    Directory(customDataDir!).createSync(recursive: true);
    final f = File('${customDataDir!}/koeshelf.sqlite');
    final db = AppDatabase(NativeDatabase(f));
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    File('${f.path}.v3.bak').writeAsBytesSync([1, 2, 3]);
    await keepOldDatabase(5);
    expect(File('${f.path}.v3.bak').lengthSync(), greaterThan(1000));
  });

  test('04 экспорт: пропал один файл из двух', () async {
    final (c, _) = box();
    final s = c.read(studioProvider), d = Dub();
    d.lines.addAll([
      Line(id: 1, text: 'Тест', file: 'rec_1.wav', kind: 'voice', length: 1000, full: 1000),
      Line(id: 2, text: 'Тест', file: 'rec_2.wav', kind: 'voice', start: 1000, length: 1000, full: 1000),
    ]);
    final id = await s.create('Тест', dub: d);
    tone('${(await s.dir(id)).path}/rec_1.wav');
    final e = await DubEditor.open(s, id);
    addTearDown(e.close);
    Object? err;
    await e.export('${dir.path}/o.wav').catchError((Object x) => err = x);
    // ignore: avoid_print
    print('ЭКСПОРТ: $err');
    expect(err, isNull);
  });

  test('05 запись, прерванная убийством программы, после открытия и закрытия проекта', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.create('Тест');
    final f = '${(await s.dir(id)).path}/rec_7_123.wav';
    tone(f, ms: 5000);
    final e = await DubEditor.open(s, id);
    await e.close();
    expect(File(f).existsSync(), isTrue);
  });

  test('06 копия с проектом студии на другом устройстве', () async {
    final (c, db) = box();
    final s = c.read(studioProvider), d = Dub();
    d.lines.add(Line(id: 1, text: 'Тест', file: 'rec_1.wav', kind: 'voice', length: 1000, full: 1000));
    final junk = await s.create('Тест: лишний');
    final id = await s.create('Тест: мой', dub: d);
    tone('${(await s.dir(id)).path}/rec_1.wav');
    await s.delete(junk);
    final text = await BackupService(db).export();
    // «Удалить все данные», затем восстановление на том же устройстве: файлы записей на диске остались.
    await db.wipe();
    final b = BackupService(db);
    await b.apply(await b.preview(text));
    final p = (await db.select(db.dubProjects).get()).single;
    // ignore: avoid_print
    print(
      'был $id, стал ${p.id}; старая папка с записью цела: ${File('${(await s.dir(id)).path}/rec_1.wav').existsSync()}',
    );
    final e = await DubEditor.open(s, p.id);
    addTearDown(e.close);
    Object? err;
    await e.export('${dir.path}/o.wav').catchError((Object x) => err = x);
    // ignore: avoid_print
    print('ЭКСПОРТ: $err');
    expect(err, isNull);
    expect(e.missing, isEmpty);
  });

  test('07 архив проекта не несёт путь к видео', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.create('Тест', dub: Dub(video: r'C:\Users\Тест Имя\Videos\a.mp4'));
    final z = await s.pack(id, '${dir.path}/p.zip');
    final raw = latin1.decode(z.readAsBytesSync());
    final x = await Process.run('unzip', ['-p', z.path, 'project.json'], stdoutEncoding: utf8);
    // ignore: avoid_print
    print('${raw.length} ${x.stdout}');
    expect('${x.stdout}', isNot(contains('Users')));
  });

  test('08 поле «Начало» и «Расставить подряд»', () {
    final d = Dub();
    for (var i = 1; i <= 3; i++) {
      d.lines.add(Line(id: i, text: '$i', start: i * 1000, length: 500));
    }
    d.lines[2].start = 0; // так делает поле «Начало»: без сортировки
    d.arrange();
    expect(([...d.lines]..sort((a, b) => a.start - b.start)).map((l) => l.id), [3, 1, 2]);
  });

  test('09 «озвучить остальное» и отмена во время озвучки', () async {
    final v = _Engine()..now = [const Voice('v', 'v', 'ru-RU')];
    final (c, _) = box(v);
    final s = c.read(studioProvider);
    final id = await s.create('Тест');
    final e = await DubEditor.open(s, id);
    addTearDown(e.close);
    e.edit(() => e.dub.addText('Раз.\nДва.'));
    e.edit(() => e.dub.shift(100));
    final todo = e.dub.lines.where((l) => l.file == null).toList(); // как _speakAll
    for (final l in todo) {
      final f = await s.speak(l, e.dub.roleOf(l), 'ru', e.dir);
      await e.attach(l, f.path, 'tts');
      if (l == todo.first) {
        e.undo();
        e.redo();
      }
    }
    expect(e.dub.lines.where((l) => l.file != null).length, 2);
  });

  test('набранная фраза отменяется целиком, а прежние шаги остаются', () async {
    final (c, _) = box(_Engine());
    final s = c.read(studioProvider);
    final e = await DubEditor.open(s, await s.create('Тест'));
    addTearDown(e.close);
    e.edit(() => e.dub.addText('Раз.'));
    for (var i = 1; i <= 80; i++) {
      e.edit(() => e.dub.lines.first.text = 'а' * i, field: 'text1');
    }
    e.undo();
    expect(e.dub.lines.first.text, 'Раз.');
    e.undo();
    expect(e.dub.lines, isEmpty);
    e.redo();
    e.redo();
    expect(e.dub.lines.first.text, 'а' * 80);
  });

  test('10 закладка на свой файл после восстановления на другом устройстве', () async {
    final (_, a) = box();
    final (_, b) = box();
    final ia = await a
        .into(a.localMedia)
        .insert(LocalMediaCompanion.insert(path: '/нет/а.epub', title: 'Тест: книга А', kind: 'epub'));
    await a
        .into(a.bookmarks)
        .insert(BookmarksCompanion.insert(kind: 'page', target: '/read/$ia?p=5', title: 'Тест: книга А'));
    await a.into(a.watchHistory).insert(WatchHistoryCompanion.insert(mediaKey: 'file:$ia'));
    await b
        .into(b.localMedia)
        .insert(LocalMediaCompanion.insert(path: '/б.epub', title: 'Тест: книга Б', kind: 'epub'));
    final s = BackupService(b);
    await s.apply(await s.preview(await BackupService(a).export()));
    final m = (await b.select(b.bookmarks).get()).singleOrNull;
    final to = (await b.select(b.localMedia).get())
        .where((x) => m?.target == '/read/${x.id}?p=5')
        .firstOrNull;
    // ignore: avoid_print
    print(
      'закладка «${m?.title}» открывает «${to?.title}»; история: ${(await b.select(b.watchHistory).get()).map((x) => x.mediaKey)}',
    );
    expect(to?.title, isNot('Тест: книга Б'));
  });

  test('11 восстановление: более новое место чтения главы', () async {
    final (_, a) = box();
    final (_, b) = box();
    for (final (db, page, at) in [(a, 40, DateTime(2026, 12, 20)), (b, 3, DateTime(2026, 1, 1))]) {
      final w = await db
          .into(db.works)
          .insert(WorksCompanion.insert(title: 'Тест', kind: const Value('manga')));
      await db.into(db.workTitles).insert(WorkTitlesCompanion.insert(workId: w, value: 'Тест', norm: 'тест'));
      await db
          .into(db.chapterProgress)
          .insert(
            ChapterProgressCompanion.insert(
              chapterId: 'mdx:1',
              workId: w,
              page: page,
              pageCount: 50,
              updatedAt: Value(at),
            ),
          );
    }
    final s = BackupService(b);
    await s.apply(await s.preview(await BackupService(a).export()));
    expect((await b.select(b.chapterProgress).get()).single.page, 40);
  });

  test('12 связь пропала при скачивании трёх глав', () async {
    final db = memoryDb();
    var down = true;
    final dio = fakeDio(FakeAdapter((_, _) => down ? throw const SocketException('нет сети') : jsonBody({})));
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        dioProvider.overrideWithValue(dio),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    final w = await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (var i = 1; i <= 3; i++) {
      await db
          .into(db.chapters)
          .insert(ChaptersCompanion.insert(id: 'mdx:$i', workId: w, source: 'mdx', language: 'ru'));
    }
    final r = c.read(chaptersProvider);
    r.download(await db.select(db.chapters).get());
    await until(() => r.waiting != null, 200);
    expect(r.waiting, isNotNull);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print(
      'ход: ${r.loading}; ошибки: ${r.errors.values.toSet()}; очередь: «${await db.syncValue('chapter_queue')}»',
    );
    expect((await db.syncValue('chapter_queue'))!.split('\n').where((x) => x.isNotEmpty).length, 3);
  });

  test('13 ведущий открыл другую главу без связи', () async {
    final srv = await RoomServer.start(address: '127.0.0.1', port: 0);
    addTearDown(srv.stop);
    // Прокси, который можно оборвать.
    final links = <Socket>[];
    var on = true;
    final px = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(px.close);
    px.listen((a) async {
      if (!on) return a.destroy();
      final b = await Socket.connect('127.0.0.1', srv.port);
      links.addAll([a, b]);
      a.listen(b.add, onDone: b.destroy, onError: (_) => b.destroy());
      b.listen(a.add, onDone: a.destroy, onError: (_) => a.destroy());
    });
    final h = client('Тест: ведущий'), g = client('Тест: гость');
    await h.create(on: Uri.parse('http://127.0.0.1:${px.port}'), title: 'Тест', kind: 'read');
    await g.join('http://127.0.0.1:${srv.port}/r/${h.code}');
    final p1 = _Page('mdx:1');
    h.attach(p1);
    expect(await until(() => g.content?['id'] == 'mdx:1'), isTrue);
    on = false;
    for (final s in links) {
      s.destroy();
    }
    expect(await until(() => !h.online), isTrue);
    h.detach(p1);
    h.attach(_Page('mdx:2'));
    on = true;
    expect(await until(() => h.online && h.isHost), isTrue);
    await until(() => g.content?['id'] == 'mdx:2', 60);
    expect(g.content?['id'], 'mdx:2');
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('14 закрытая комната: гость спал дольше ожидания', () async {
    final srv = await RoomServer.start(
      address: '127.0.0.1',
      port: 0,
      limits: const RoomLimits(hold: Duration(milliseconds: 300)),
    );
    addTearDown(srv.stop);
    final links = <Socket>[];
    var on = true;
    final px = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(px.close);
    px.listen((a) async {
      if (!on) return a.destroy();
      final b = await Socket.connect('127.0.0.1', srv.port);
      links.addAll([a, b]);
      a.listen(b.add, onDone: b.destroy, onError: (_) => b.destroy());
      b.listen(a.add, onDone: a.destroy, onError: (_) => a.destroy());
    });
    final h = client('Тест: ведущий'), g = client('Тест: гость');
    await h.create(on: Uri.parse('http://127.0.0.1:${px.port}'), title: 'Тест', kind: 'read');
    await g.join('http://127.0.0.1:${srv.port}/r/${h.code}');
    h.send({'t': 'lock', 'v': true});
    expect(await until(() => g.locked), isTrue);
    on = false;
    for (final s in links) {
      s.destroy();
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final notes = <String>[];
    h.notes.stream.listen(notes.add);
    on = true;
    await until(() => h.online || !h.inside);
    await Future<void>.delayed(const Duration(seconds: 1));
    // ignore: avoid_print
    print('создатель комнаты: внутри=${h.inside} $notes; ведущий теперь гость=${g.isHost}');
    expect(h.inside, isTrue);
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('15 голос установлен, пока программа открыта', () async {
    final v = _Engine();
    final (c, _) = box(v);
    final s = c.read(speechProvider);
    await expectLater(s.voiceFor('ru'), throwsA(anything));
    v.now = [const Voice('v', 'Тест', 'ru-RU')];
    expect((await s.voiceFor('ru')).id, 'v');
  });
}
