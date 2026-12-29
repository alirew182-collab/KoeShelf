// Источники: подключение, связь с карточкой, главы, скачивание, сбои. Данные: Тест.
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/verified.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';

import '../fake_engine.dart';
import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeEngine engine;
  late ProviderContainer c;
  late AppDatabase db;

  void start([FakeEngine? e]) {
    engine = e ?? FakeEngine();
    db = memoryDb();
    c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        extensionEngineProvider.overrideWithValue(engine),
        // MangaDex отвечает, но таких произведений не знает.
        dioProvider.overrideWithValue(
          fakeDio(FakeAdapter((_, _) => jsonBody({'result': 'ok', 'data': <Object>[], 'total': 0}))),
        ),
      ],
    );
  }

  setUp(() {
    // В тесте нет плагина связи: отвечаем за него «есть Wi-Fi».
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['wifi'],
    );
    root = Directory.systemTemp.createTempSync('ext_test');
    customDataDir = root.path;
    start();
  });
  tearDown(() async {
    c.dispose();
    await db.close();
    customDataDir = null;
    root.deleteSync(recursive: true);
  });
  ExtensionsRepository repo() => c.read(extensionsProvider);
  Future<int> work(String title) =>
      db.into(db.works).insert(WorksCompanion.insert(title: title)).then((id) async {
        await c.read(worksProvider).addTitle(id, title, lang: 'ru');
        return id;
      });

  test('адрес репозитория: ссылка, кнопка Mihon, а чужое и опасное — нет', () {
    String? f(String s) => ExtensionsRepository.repoAddress(s);
    expect(f(' https://a.test/index.min.json '), 'https://a.test/index.min.json');
    expect(f('tachiyomi://add-repo?url=https%3A%2F%2Fa.test%2Fr.json'), 'https://a.test/r.json');
    expect(f('mihon://extension-store?url=https://a.test/r.pb'), 'https://a.test/r.pb');
    for (final bad in [
      '',
      'привет',
      'http://a.test/index.min.json',
      'file:///C:/x.json',
      'https://user:pass@a.test/x',
      'tachiyomi://add-repo?url=file:///etc/passwd',
      'tachiyomi://add-repo',
      'javascript:alert(1)',
      'https://',
    ]) {
      expect(f(bad), isNull, reason: bad);
    }
  });

  test('установил, нашёл, открыл: карточка, главы, картинка; повторно та же карточка', () async {
    final r = repo();
    await r.addRepo('https://a.test/index.min.json');
    await r.install('test.11');
    expect(r.sources.single.name, 'Тест источник');
    final m = (await r.list('11', ExtList.search, query: 'манга 2')).items.single;
    final id = await r.open(m);
    expect(await r.open(m), id);
    final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingle();
    expect((w.title, w.kind, w.status), ('Тест манга 2', 'manhwa', 'ongoing'));
    expect(await c.read(chaptersProvider).sync(id, 'ru'), 3);
    final l = await c.read(chaptersProvider).watch(id, 'ru').first;
    expect(l.map((x) => (x.number, x.title, x.team)), [
      ('1', 'Тест имя', 'Тест источник'),
      ('2', 'Тест имя', 'Тест источник'),
      ('3', 'Тест имя', 'Тест источник'),
    ]);
    expect(parseExtChapter(l.first.id), (source: '11', url: '/ch/a:b/1?x=1'));
  });

  test('скачанная глава читается без сети и без движка', () async {
    final r = repo(), chapters = c.read(chaptersProvider);
    await r.addRepo('https://a.test/i.json');
    await r.install('test.11');
    final id = await r.open(engine.catalog.first);
    await chapters.sync(id, 'ru');
    final one = (await chapters.watch(id, 'ru').first).first;
    chapters.download([one]);
    final done = await (db.select(db.chapters)..where((t) => t.id.equals(one.id)))
        .watchSingle()
        .firstWhere((x) => x.localDir != null)
        .timeout(const Duration(seconds: 10));
    final files = Directory(done.localDir!).listSync().whereType<File>().toList();
    expect(files.map((f) => f.path.split(RegExp(r'[\\/]')).last), ['0001.png', '0002.png']);
    engine.down.add('11');
    await r.remove('test.11');
    // Обновление списка не стирает скачанное.
    await chapters.sync(id, 'ru', force: true).catchError((_) => null);
    expect((await chapters.watch(id, 'ru').first).any((x) => x.id == one.id && x.localDir != null), true);
    await r.unlink(id, '11');
    final left = await chapters.watch(id, 'ru').first;
    expect(left.single.id, one.id);
  });

  test('файл подключённого сайта пропал — возвращается сам, один раз', () async {
    start(
      FakeEngine(
        sources: const [ExtSource('11', 'Тест источник', 'ru'), ExtSource('12', 'Тест второй', 'ru')],
      ),
    );
    final r = repo();
    await r.addRepo('https://a.test/index.min.json');
    await r.install('test.11');
    await r.install('test.12');
    engine
      ..lost = true
      ..installed.clear();
    expect((await r.list('11', ExtList.popular)).items, isNotEmpty);
    await pumpEventQueue();
    expect(engine.installed, {'11', '12'}, reason: 'второй пропавший сайт тоже на месте');
    engine.installed.clear();
    await expectLater(r.list('11', ExtList.popular), throwsA(isA<AppError>()));
  });

  test('сайт вернуть не вышло без сети: виноват не сайт, повтор помогает, соседи не теряются', () async {
    start(
      FakeEngine(
        sources: const [
          ExtSource('11', 'Тест источник', 'ru'),
          ExtSource('12', 'Тест второй', 'ru'),
          ExtSource('13', 'Тест третий', 'ru'),
        ],
      ),
    );
    final r = repo();
    await r.addRepo('https://a.test/index.min.json');
    await r.install('test.11');
    await r.install('test.12');
    engine
      ..lost = true
      ..offline = true
      ..installed.clear();
    await expectLater(
      r.list('11', ExtList.popular),
      throwsA(isA<AppError>().having((x) => x.code, 'причина', 'install')),
    );
    engine.offline = false;
    // Подключили ещё один: пропавшие остаются на экране.
    await r.install('test.13');
    expect({for (final s in r.sources) s.id}, {'11', '12', '13'});
    expect((await r.list('11', ExtList.popular)).items, isNotEmpty);
    await r.remove('test.12');
    expect({for (final s in r.sources) s.id}, {'11', '13'});
  });

  test('чужой список с тем же именем не подменяет подключённый сайт', () async {
    final r = repo();
    await r.addRepo('https://a.test/index.min.json');
    await r.install('test.11');
    engine
      ..newer = true
      ..from = 'https://evil.test/index.min.json'
      ..asked.clear();
    expect(await r.refresh(force: true), 0);
    await expectLater(r.install('test.11'), throwsA(isA<AppError>()));
    expect(engine.asked, isNot(contains('install test.11')));
    engine.from = null;
    expect(await r.refresh(force: true), 1);
  });

  test('платная глава объясняется словами и не портит весь сайт', () async {
    final r = repo();
    await r.addRepo('https://a.test/index.min.json');
    await r.install('test.11');
    final id = await r.open((await r.list('11', ExtList.search, query: 'манга 2')).items.single);
    engine.chapterList = [
      ExtChapter('/ch/2', '🔒 Глава 2', number: 2),
      ExtChapter('/ch/1', 'Глава 1', number: 1),
    ];
    await c.read(chaptersProvider).sync(id, 'ru');
    final l = await c.read(chaptersProvider).watch(id, 'ru').first;
    engine.paid = true;
    Matcher why(String code) => throwsA(isA<AppError>().having((x) => x.code, 'причина', code));
    await expectLater(r.pages(l.firstWhere((c) => c.number == '2').id), why('paid'));
    // Без значка глава может быть и бесплатной: не выдумываем.
    await expectLater(r.pages(l.firstWhere((c) => c.number == '1').id), why('nopages'));
    expect(r.problems, isEmpty);
  });

  test('источник прислал не картинку: понятная ошибка, мусор не сохраняется', () async {
    final r = repo(), chapters = c.read(chaptersProvider);
    await r.addRepo('https://a.test/i.json');
    await r.install('test.11');
    engine.picture = Uint8List.fromList('<html>Тест</html>'.codeUnits);
    final id = await r.open(engine.catalog.first);
    await chapters.sync(id, 'ru');
    final one = (await chapters.watch(id, 'ru').first).first;
    chapters.download([one]);
    await chapters.changes
        .firstWhere((_) => chapters.errors[one.id] != null)
        .timeout(const Duration(seconds: 20));
    expect(chapters.errors[one.id], contains('не картинку'));
    expect((await chapters.watch(id, 'ru').first).first.localDir, isNull);
  });

  test('глав нет в MangaDex — источник находится сам, но только по точному названию', () async {
    final r = repo();
    await r.addRepo('https://a.test/i.json');
    await r.install('test.11');
    final yes = await work('Тест манга 1'), no = await work('Тест манга');
    expect(await c.read(chaptersProvider).sync(yes, 'ru'), 3);
    expect(await c.read(chaptersProvider).sync(no, 'ru') ?? 0, 0);
    // Неудачу помним: второй раз сайты не спрашиваем.
    engine.asked.clear();
    await c.read(chaptersProvider).sync(no, 'ru', force: true);
    expect(engine.asked, isEmpty);
  });

  test('язык источника: русский не подмешивается к английским главам', () async {
    final r = repo();
    await r.addRepo('https://a.test/i.json');
    await r.install('test.11');
    final id = await r.open(engine.catalog.first);
    await c.read(chaptersProvider).sync(id, 'en');
    expect(await c.read(chaptersProvider).watch(id, 'en').first, isEmpty);
  });

  test('источник «все языки»: второй язык не переписывает уже полученные главы', () async {
    c.dispose();
    await db.close();
    start(FakeEngine(sources: const [ExtSource('11', 'Тест все', 'all')]));
    final r = repo();
    await r.addRepo('https://a.test/i.json');
    await r.install('test.11');
    final id = await r.open(engine.catalog.first), chapters = c.read(chaptersProvider);
    // Запасной язык спросили раньше своего: главы не должны закрепиться за ним.
    await chapters.sync(id, 'en', force: true);
    await chapters.sync(id, 'ru', force: true);
    final had = (await chapters.watch(id, 'ru').first).length;
    expect(had, greaterThan(0));
    await chapters.sync(id, 'en', force: true);
    expect(await chapters.watch(id, 'ru').first, hasLength(had));
    expect(await chapters.watch(id, 'en').first, isEmpty);
  });

  test('упавший источник не прячет остальные и помечается словами', () async {
    c.dispose();
    await db.close();
    start(
      FakeEngine(
        sources: const [
          ExtSource('11', 'Тест А', 'ru'),
          ExtSource('12', 'Тест Б', 'ru'),
          ExtSource('13', 'Тест взрослый', 'ru', adult: true),
        ],
      ),
    );
    final r = repo();
    await r.addRepo('https://a.test/i.json');
    for (final x in ['11', '12', '13']) {
      await r.install('test.$x');
    }
    engine.down.add('11');
    final got = await r.searchAll('Тест', where: (s) => !s.adult).toList();
    expect({for (final (s, l, _) in got) s.id: l.length}, {'11': 0, '12': 3});
    expect(r.problems.keys, ['11']);
    expect(r.problem('11'), contains('не отвечает'));
    engine.down.clear();
    await r.list('11', ExtList.popular);
    expect(r.problems, isEmpty);
  });

  test('нет подключённых источников — движок не запускается', () async {
    final id = await work('Тест одинокая');
    await c.read(chaptersProvider).sync(id, 'ru');
    await repo().refresh(force: true);
    expect(await repo().searchAll('Тест').toList(), isEmpty);
    expect(engine.asked, isEmpty);
  });

  test('номер главы из названия', () {
    double? f(String s) => ExtensionsRepository.chapterNumber(s);
    expect(f('Том 2 Глава 12.5 Тест'), 12.5);
    expect(f('Chapter 7'), 7);
    expect(f('Vol. 3 Ch. 40,5'), 40.5);
    expect(f('Экстра'), isNull);
  });

  test('фильтры для Suwayomi: только изменяемые, группа — по одному', () {
    final l = SuwayomiEngine.changes([
      ExtFilter('header', 'Тест'),
      ExtFilter('check', 'а', value: true),
      ExtFilter('tri', 'б', value: 2),
      ExtFilter('sort', 'в', value: -1),
      ExtFilter(
        'group',
        'г',
        items: [
          ExtFilter('check', 'д', value: false),
          ExtFilter('text', 'е', value: 'Т'),
        ],
      ),
    ]);
    expect(l, [
      {'position': 1, 'checkBoxState': true},
      {'position': 2, 'triState': 'EXCLUDE'},
      {
        'position': 4,
        'groupChange': {'position': 0, 'checkBoxState': false},
      },
      {
        'position': 4,
        'groupChange': {'position': 1, 'textState': 'Т'},
      },
    ]);
  });

  test('номер не повторяется в названии главы: «1. Глава 1 Имя» → «Имя»', () async {
    start();
    engine.chapterList = const [
      ExtChapter('/a', '1. Глава 1 Тест имя', number: 1),
      ExtChapter('/b', '100 дней', number: 2),
    ];
    final r = c.read(extensionsProvider);
    await r.install('test.11');
    final id = await r.open(engine.catalog.first);
    await c.read(chaptersProvider).syncSource(id, '11');
    final l = await c.read(chaptersProvider).watchSite(id, '11').first;
    expect([for (final x in l) x.title], ['Тест имя', '100 дней']);
  });

  test('чужая резервная копия не заставит Suwayomi выполнить посторонний адрес', () async {
    final e = SuwayomiEngine(Dio(), root: () async => root, command: ['нет такой программы']);
    for (final p in [
      '/api/graphql',
      '/api/v1/manga/1/page/../../x',
      'http://a.test/x',
      '/api/v1/manga/1/thumbnail/../',
    ]) {
      await expectLater(
        e.image(Uri(scheme: 'ext', host: '1', path: '/page', queryParameters: {'p': p}).toString()),
        throwsA(isA<AppError>()),
      );
    }
  });

  test('скачивание с проверкой: продолжает с места, подмену не принимает', () async {
    final body = List.generate(1000, (i) => i % 251), sha = '${sha256.convert(body)}';
    final net = FakeAdapter((o, _) {
      final from = int.tryParse(RegExp(r'\d+').firstMatch('${o.headers['Range'] ?? ''}')?[0] ?? '') ?? 0;
      return ResponseBody.fromBytes(body.sublist(from), from > 0 ? 206 : 200);
    });
    final f = File('${root.path}/x.bin');
    File('${f.path}.part').writeAsBytesSync(body.sublist(0, 400));
    await fetchVerified(fakeDio(net), VerifiedFile('https://a.test/x', 1000, sha), f);
    expect(f.readAsBytesSync(), body);
    expect(net.requests.single.headers['Range'], 'bytes=400-');
    final bad = File('${root.path}/y.bin');
    await expectLater(
      fetchVerified(
        fakeDio(net),
        VerifiedFile('https://a.test/y', 1000, sha.replaceRange(0, 4, '0000')),
        bad,
      ),
      throwsA(isA<AppError>()),
    );
    expect(root.listSync().where((x) => x.path.contains('y.bin')), isEmpty);
  });

  test(
    'первая подготовка на компьютере: скачать, проверить, распаковать, даже когда на экране открыт ход',
    () async {
      final zip = ZipEncoder().encodeBytes(
        Archive()..addFile(ArchiveFile.string('jdk/bin/javaw.exe', 'Тест')),
      );
      final jar = List.generate(500, (i) => i % 251);
      VerifiedFile file(String name, List<int> b) =>
          VerifiedFile('https://a.test/$name', b.length, '${sha256.convert(b)}');
      final e = SuwayomiEngine(
        fakeDio(FakeAdapter((o, _) => ResponseBody.fromBytes(o.uri.path == '/java' ? zip : jar, 200))),
        root: () async => root,
        java: file('java', zip),
        program: file('jar', jar),
      );
      // Экран в изолят не передать: раньше распаковка на этом и обрывалась.
      final screen = ReceivePort(), seen = <double>[];
      addTearDown(screen.close);
      expect(await e.ready(), isFalse);
      await e.prepare((v) {
        if (screen.hashCode != 0) seen.add(v);
      });
      expect(await e.ready(), isTrue);
      expect(seen.last, 1);
      expect(File('${root.path}/java/jdk/bin/javaw.exe').existsSync(), isTrue);
      expect(File('${root.path}/java.zip').existsSync(), isFalse);
    },
  );

  test('программа новая, а данные старые: список и подключённые сайты возвращаются', () async {
    final r = c.read(extensionsProvider);
    await r.ensureDefault();
    await r.install('test.11');
    engine
      ..repoList.clear()
      ..installed.clear()
      ..prepared = false;
    await r.prepare((_) {});
    expect(engine.repoList.map((x) => x.url), [defaultRepo]);
    expect(engine.installed, {'11'});
    expect(r.source('11'), isNotNull);
    // Список, который человек убрал сам, без просьбы не возвращается.
    await r.removeRepo(defaultRepo);
    await r.ensureDefault();
    expect(engine.repoList, isEmpty);
    await r.ensureDefault(again: true);
    expect(engine.repoList, hasLength(1));
  });
}
