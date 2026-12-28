// 1.1.5: поиск главы, очередь глав после перезапуска. Данные: Тест.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show IsolateNameServer;

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/background.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/chapters/chapters_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers.dart';

Chapter _c(String? n, [String? title]) => Chapter(
  id: 'mdx:$n$title',
  workId: 1,
  source: 'mdx',
  language: 'ru',
  number: n,
  title: title,
  sort: double.tryParse(n ?? '') ?? 0,
  pages: 3,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('поиск главы: точный номер первым, дробный номер, слово из названия', () {
    final rows = [
      for (final c in [
        _c('1', 'Начало'),
        _c('5'),
        _c('12', 'Турнир'),
        _c('12.5'),
        _c('50'),
        _c('112'),
        _c('120'),
        _c(null, 'Ваншот 12'),
      ])
        [c],
    ];
    List<String> f(String q) => [for (final g in findChapters(rows, q)) g.first.number ?? g.first.title!];
    expect(f('12'), ['12', '12.5', '120', 'Ваншот 12']);
    expect(f('5'), ['5', '50']);
    expect(f(' Глава 12,5 '), ['12.5']);
    expect(f('№50'), ['50']);
    expect(f('chapter 1').first, '1');
    expect(f('турНИР'), ['12']);
    expect(f('999'), isEmpty);
    expect(f('.*('), isEmpty);
    expect(f('  '), hasLength(8));
  });

  test('очередь глав продолжается после перезапуска', () async {
    final root = Directory.systemTemp.createTempSync('qa115');
    customDataDir = root.path;
    final db = memoryDb();
    var busy = false;
    final dio = fakeDio(
      FakeAdapter((o, _) {
        if (busy) return ResponseBody.fromString('{}', 503);
        if (o.uri.path.contains('at-home')) {
          return ResponseBody.fromString(
            jsonEncode({
              'result': 'ok',
              'baseUrl': 'https://x.test',
              'chapter': {
                'hash': 'h',
                'data': ['1.png', '2.png'],
                'dataSaver': ['1.png', '2.png'],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        }
        return ResponseBody.fromBytes([1, 2, 3], 200);
      }),
    );
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        dioProvider.overrideWithValue(dio),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
      customDataDir = null;
      root.deleteSync(recursive: true);
    });
    ChaptersRepository repo(bool net) =>
        ChaptersRepository(db, c.read(worksProvider), dio, c.read(mangadexProvider), online: () async => net);
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (final n in [1, 2]) {
      await db
          .into(db.chapters)
          .insert(
            ChaptersCompanion.insert(
              id: 'mdx:$n',
              workId: 1,
              source: 'mdx',
              language: 'ru',
              number: Value('$n'),
              sort: Value(n * 1.0),
              pages: const Value(2),
            ),
          );
    }
    // Сети нет: обе главы ждут, приложение закрыли.
    final first = repo(false)..download(await db.select(db.chapters).get());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    first.close();
    expect((await db.select(db.chapters).get()).where((x) => x.localDir != null), isEmpty);

    // Сервер отказал, человек отменил: недокачанная папка не остаётся занимать место.
    busy = true;
    final broken = repo(true)..download([(await db.select(db.chapters).get()).first]);
    while ((broken.loading['mdx:1'] ?? 0) >= 0) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final folder = Directory('${root.path}/chapters/mdx_1');
    expect(folder.existsSync(), isTrue);
    broken.cancel('mdx:1');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(folder.existsSync(), isFalse);
    broken.close();
    busy = false;

    // Приложение закрыто, работает фоновая задача: обычная глава скачана, глава расширения дождётся запуска.
    await db.setSyncValue('chapter_queue', 'mdx:1\next:11:/тест');
    final quiet = repo(true);
    final d = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db), chaptersProvider.overrideWith((_) => quiet)],
    );
    expect(await finishChapters(d, step: const Duration(milliseconds: 20)), isTrue);
    expect((await db.select(db.chapters).get()).where((x) => x.localDir != null).single.id, 'mdx:1');
    expect(await db.syncValue('chapter_queue'), 'ext:11:/тест');
    // Приложение отвечает: задача сама не качает, а только ждёт его.
    answerAlive();
    expect(await appAlive(), isTrue);
    await db.setSyncValue('chapter_queue', 'mdx:2');
    expect(
      await finishChapters(
        d,
        limit: const Duration(milliseconds: 50),
        step: const Duration(milliseconds: 20),
      ),
      isFalse,
    );
    d.dispose();

    // Сервер занят, а объяснить некому: глава остаётся в очереди.
    busy = true;
    final later = repo(true);
    IsolateNameServer.removePortNameMapping('koeshelf-chapters');
    final f = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db), chaptersProvider.overrideWith((_) => later)],
    );
    expect(await finishChapters(f, step: const Duration(milliseconds: 20)), isFalse);
    expect(await db.syncValue('chapter_queue'), 'mdx:2');
    f.dispose();
    busy = false;

    final second = repo(true);
    await second.restore();
    final ready = await db
        .select(db.chapters)
        .watch()
        .firstWhere((l) => l.every((x) => x.localDir != null))
        .timeout(const Duration(seconds: 10));
    expect(ready, hasLength(2));
    for (final x in ready) {
      expect(Directory(x.localDir!).listSync(), hasLength(2));
    }
    // Готовое не качается заново при следующем запуске.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await db.syncValue('chapter_queue') ?? '', isEmpty);
    second.close();
  });
}
