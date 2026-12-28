// Приёмка 1.1.4: атака на новое. Тест падает — ошибка есть.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/sources/web_reads.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:koeshelf/features/studio/project.dart';

import '../helpers.dart';
import 'qa114_test.dart' show tone;

Chapter ch(String id, String n, {String? volume, String lang = 'ru'}) => Chapter(
  id: id,
  workId: 1,
  source: 'mdx',
  language: lang,
  number: n,
  volume: volume,
  sort: double.parse(n),
  pages: 4,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initPlayer());
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('koeqd');
    customDataDir = dir.path;
  });
  tearDown(() {
    customDataDir = null;
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });
  (ProviderContainer, AppDatabase) box([FakeAdapter? net]) {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        dioProvider.overrideWithValue(
          fakeDio(net ?? FakeAdapter((_, _) => throw const SocketException('нет'))),
        ),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, db);
  }

  Future<void> put(AppDatabase db, String id, double n, [String lang = 'ru']) => db
      .into(db.chapters)
      .insert(
        ChaptersCompanion.insert(
          id: id,
          workId: 1,
          source: 'mdx',
          language: lang,
          number: Value('${n.toInt()}'),
          sort: Value(n),
          pages: const Value(20),
        ),
      );

  test('QD01 главы с одинаковым номером из разных томов не сливаются', () {
    final g = oneEach(
      [ch('a', '1', volume: '1'), ch('b', '1', volume: '2')],
      const {},
      language: 'ru',
    );
    expect(g, hasLength(2), reason: 'глава второго тома спрятана как «ещё перевод»');
  });

  test('QD02 отмена «Прочитано до этой главы» возвращает место и счёт на полке', () async {
    final (c, db) = box();
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: const Value(1), chapterRead: const Value(1)));
    for (var i = 1; i <= 5; i++) {
      await put(db, 'c$i', i.toDouble());
    }
    final repo = c.read(chaptersProvider), l = await db.select(db.chapters).get();
    await repo.saveProgress(l[1], 11, .4, 20); // Вторая глава начата.
    // Ровно то, что делает _upTo и его «Отменить».
    final undo = await repo.markRead(l);
    await undo();
    final p = await (db.select(db.chapterProgress)..where((t) => t.chapterId.equals('c2'))).getSingleOrNull();
    final e = await db.select(db.libraryEntries).getSingle();
    expect((p?.page, e.chapterRead), (11, 1.0));
  });

  test('QD03 2000 глав отмечаются быстро', () async {
    final (c, db) = box();
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (var i = 1; i <= 2000; i++) {
      await put(db, 'c$i', i.toDouble());
    }
    final l = await db.select(db.chapters).get(), w = Stopwatch()..start();
    await c.read(chaptersProvider).markAll(l, true);
    w.reset();
    await c.read(chaptersProvider).markAll(l, false);
    expect(w.elapsedMilliseconds, lessThan(5000));
  });

  test('QD04 опоздавший английский перевод не выдаётся за новую главу', () async {
    final feed = <String, List<int>>{
      'ru': [1, 2, 3, 4, 5],
      'en': [1, 2],
    };
    final (c, db) = box(
      FakeAdapter((o, _) {
        final q = '${o.uri}', lang = q.contains('=en') || q.contains('%5D=en') ? 'en' : 'ru';
        return jsonBody({
          'data': [
            for (final n in feed[lang]!)
              {
                'id': '$lang-$n',
                'type': 'chapter',
                'attributes': {
                  'chapter': '$n',
                  'translatedLanguage': lang,
                  'pages': 5,
                  'publishAt': '2026-01-01T00:00:00+00:00',
                  'readableAt': '2026-01-01T00:00:00+00:00',
                },
                'relationships': <Object>[],
              },
          ],
          'total': feed[lang]!.length,
        });
      }),
    );
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db
        .into(db.workExternalIds)
        .insert(
          WorkExternalIdsCompanion.insert(
            source: 'mangadex',
            externalId: '22222222-2222-2222-2222-222222222222',
            workId: 1,
          ),
        );
    await c.read(libraryProvider).subscribe('work', '1', true);
    final repo = c.read(chaptersProvider);
    await repo.refreshFollowed('ru', also: 'en');
    final have = await db.select(db.chapters).get();
    expect(have.where((x) => x.language == 'en'), hasLength(2), reason: 'заготовка теста');
    for (final l in ['ru', 'en']) {
      await db.setSyncValue('chapters:1:$l', '1');
    }
    feed['en'] = [1, 2, 3];
    final out = await repo.refreshFollowed('ru', also: 'en');
    expect([for (final x in out) x.last], isEmpty, reason: 'третья глава давно есть на русском');
  });

  test('QD05 битая запись длиннее заголовка не ломает экспорт', () async {
    final (c, _) = box();
    final s = c.read(studioProvider), id = await s.create('Тест'), d = (await s.dir(id)).path;
    tone('$d/rec_1.wav', 1);
    File('$d/rec_2.wav').writeAsBytesSync(List.filled(5000, 0));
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
  });

  test('QD06 «Глава 5 читать онлайн»: две книги одного сайта остаются обе', () async {
    final (_, db) = box();
    await saveWebRead(
      db,
      WebRead('https://a.test/kniga-1/glava-5', 'Глава 5 читать онлайн', .4, DateTime(2026)),
    );
    await saveWebRead(
      db,
      WebRead('https://a.test/drugaya/glava-2', 'Глава 2 читать онлайн', .1, DateTime(2026)),
    );
    expect(jsonDecode((await db.syncValue('web_reads'))!), hasLength(2));
  });

  test('QD07 рамка крупного звука не глотает реплику внутри себя', () {
    final l = groupLines(const [
      OcrLine(0, 0, 500, 260, 'BOOM'),
      OcrLine(150, 120, 180, 24, 'WHERE ARE YOU'),
    ]);
    expect(l.map((b) => b.text.toLowerCase()).join(' '), contains('where'));
  });

  test('QD08 полка: одновременные вызовы добавляют один раз, полка человека не меняется', () async {
    final (c, db) = box();
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    final r = await Future.wait([for (var i = 0; i < 5; i++) c.read(chaptersProvider).shelve(1)]);
    expect(r.where((x) => x), hasLength(1));
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест 2'));
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: const Value(2), status: const Value('dropped')));
    expect(await c.read(chaptersProvider).shelve(2), isFalse);
    expect(
      (await (db.select(db.libraryEntries)..where((t) => t.workId.equals(2))).getSingle()).status,
      'dropped',
    );
  });

  test('QD09 порядок реплик по настоящим координатам Windows OCR', () {
    final l = groupLines([
      const OcrLine(563, 148, 213, 24, 'FIRST'),
      const OcrLine(563, 176, 213, 24, 'WHO ARE YOU?'),
      for (final (i, t) in const [
        'LAST',
        'WE WAITED',
        'FOR SO LONG',
        'THAT NOBODY',
        'REMEMBERS',
        'THE NAME OF',
        'THE KING',
        'ANYMORE',
      ].indexed)
        OcrLine(104, 248.0 + i * 29, 200, 24, t),
      const OcrLine(604, 408, 172, 24, 'SECOND'),
      const OcrLine(604, 436, 172, 24, 'ANSWER ME!'),
    ], rtl: true);
    expect(l.map((b) => b.text.split(' ').first).toList(), ['First', 'Second', 'Last']);
  });
}
