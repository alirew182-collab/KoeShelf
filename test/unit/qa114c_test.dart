// Повторная приёмка 1.1.4: атака на правки. Тест падает — ошибка есть.
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';

import '../helpers.dart';

Chapter ch(String id, String? n, {String? volume, String lang = 'ru'}) => Chapter(
  id: id,
  workId: 1,
  source: 'mdx',
  language: lang,
  number: n,
  volume: volume,
  sort: double.parse(n ?? '0'),
  pages: 4,
);

String copy(int n, {bool broken = false}) => jsonEncode({
  'format': 'koeshelf-backup',
  'version': 2,
  'works': [
    for (var i = 1; i <= n; i++)
      {
        'ref': i,
        'title': 'Тест $i',
        'kind': 'manga',
        'ids': {'mangadex': 'x$i'},
      },
  ],
  'library': [
    for (var i = 1; i <= n; i++)
      {
        'work': i,
        'status': broken && i == n ? 5 : 'reading',
        'favorite': false,
        'updatedAt': '2026-01-01T00:00:00Z',
      },
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  (ProviderContainer, AppDatabase) box() {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
        dioProvider.overrideWithValue(fakeDio(FakeAdapter((_, _) => throw StateError('нет')))),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, db);
  }

  Future<List<Chapter>> five(AppDatabase db) async {
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: const Value(1), chapterRead: const Value(1)));
    for (var i = 1; i <= 5; i++) {
      await db
          .into(db.chapters)
          .insert(
            ChaptersCompanion.insert(
              id: 'c$i',
              workId: 1,
              source: 'mdx',
              language: 'ru',
              number: Value('$i'),
              sort: Value(i * 1.0),
              pages: const Value(20),
            ),
          );
    }
    return db.select(db.chapters).get();
  }

  for (final broken in [false, true]) {
    test('QE10 восстановление${broken ? ' с ошибкой в конце' : ''}: чужие чтение и запись целы', () async {
      final (_, db) = box();
      final s = BackupService(db), b = await s.preview(copy(1500, broken: broken));
      var done = false, most = 0;
      Object? bad;
      final w = Stopwatch()..start();
      final tick = Timer.periodic(const Duration(milliseconds: 1), (_) {
        if (w.elapsedMilliseconds > most) most = w.elapsedMilliseconds;
        w.reset();
      });
      final all = Stopwatch()..start();
      final job = s
          .apply(b)
          .then<void>((_) {}, onError: (Object e) => bad = e)
          .whenComplete(() => done = true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final during = !done;
      final seen = db.select(db.works).get().then((l) => (l.length, all.elapsedMilliseconds));
      await db.setSyncValue('qe', '1').timeout(const Duration(seconds: 60));
      await job;
      final (n, at) = await seen;
      tick.cancel();

      expect(during, isTrue, reason: 'заготовка теста');
      expect(bad, broken ? isNotNull : isNull);
      expect(await db.syncValue('qe'), '1', reason: 'запись снаружи пропала');
      expect((await db.select(db.works).get()).length, broken ? 0 : 1500);
      expect((await db.select(db.libraryEntries).get()).length, broken ? 0 : 1500);
      expect(n, broken ? 0 : 1500, reason: 'снаружи видна половина копии');
      expect(most, lessThan(1000));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('QE11 две копии сразу не портят друг друга', () async {
    final (_, db) = box();
    final s = BackupService(db), b = await s.preview(copy(200));
    await Future.wait([s.apply(b), s.apply(b)]);
    expect(await db.select(db.works).get(), hasLength(200));
  });

  test('QE12 отмена не стирает главу, прочитанную после отметки', () async {
    final (c, db) = box();
    final l = await five(db), repo = c.read(chaptersProvider);
    final undo = await repo.markRead(l.take(3).toList());
    await repo.saveProgress(l[4], 19, 0, 20);
    await undo();
    final p = await (db.select(db.chapterProgress)..where((t) => t.chapterId.equals('c5'))).getSingleOrNull();
    expect(p?.finished, isTrue);
    expect(
      (await db.select(db.libraryEntries).getSingle()).chapterRead,
      5,
      reason: 'счёт откатился, хотя глава 5 прочитана',
    );
  });

  test('QE13 отмена не меняет статус, оценку и заметку, поставленные после отметки', () async {
    final (c, db) = box();
    final l = await five(db), undo = await c.read(chaptersProvider).markRead(l.take(3).toList());
    await db
        .update(db.libraryEntries)
        .write(const LibraryEntriesCompanion(rating: Value(9), status: Value('completed')));
    await undo();
    await undo();
    final e = await db.select(db.libraryEntries).getSingle();
    expect((e.rating, e.status, e.chapterRead), (9, 'completed', 1.0));
  });

  test('QE14 oneEach: тома null, 1 и 2 вперемешку — ничего не теряется и не зависит от порядка', () {
    final x = [
      ch('n', '1'),
      ch('a', '1', volume: '1'),
      ch('b', '1', volume: '2'),
      ch('n2', '1', lang: 'en'),
      ch('s', null),
      ch('s2', null),
    ];
    final r = <String>{};
    void go(List<Chapter> done, List<Chapter> rest) {
      if (rest.isEmpty) {
        final g = oneEach(done, const {}, language: 'ru');
        expect(g.expand((e) => e).map((e) => e.id).toSet(), hasLength(6));
        for (final e in g) {
          expect({for (final c in e) ?c.volume}.length, lessThan(2), reason: 'разные тома в одной строке');
        }
        r.add('${g.length}');
      }
      for (final c in rest) {
        go(
          [...done, c],
          [
            for (final y in rest)
              if (y != c) y,
          ],
        );
      }
    }

    go([], x);

    expect(r, {'4'});
  });

  test('QE15 mergeOcr и groupLines на странных рамках не падают и не теряют текст', () {
    const odd = [0.0, -50.0, 1e9, 10.0, double.infinity, double.nan];
    for (final a in odd) {
      for (final b in odd) {
        for (final pass in [0, 1]) {
          final l = [
            OcrLine(a, b, 10, 10, 'раз'),
            OcrLine(10, 10, a, b, 'два', null, pass),
            const OcrLine(10, 10, 0, 0, 'три', null, 1),
          ];
          expect(() => groupLines(l), returnsNormally, reason: '$a $b $pass');
          expect(() => groupLines(l, rtl: true), returnsNormally, reason: '$a $b $pass rtl');
        }
      }
    }
    expect(groupLines(const []), isEmpty);
    expect(
      mergeOcr(const [OcrLine(0, 0, 100, 20, 'раз'), OcrLine(0, 0, 100, 20, 'раз', null, 1)]),
      hasLength(1),
    );
    // Два облачка в одном проходе, во втором их слили в одно.
    final l = groupLines(const [
      OcrLine(0, 0, 100, 20, 'ПРИВЕТ'),
      OcrLine(200, 0, 100, 20, 'ПОКА'),
      OcrLine(0, 0, 300, 20, 'ПРИВЕТ ПОКА', null, 1),
    ]);

    expect(l.map((b) => b.text.toLowerCase()).join(' ').split(' ')..sort(), ['пока', 'привет']);
  });

  test('QE16 unmix не портит обычный текст и числа', () {
    final bad = <String>[];
    for (final s in [
      'I am here',
      'OK',
      'HTTP',
      'NO. 5',
      'ROOM 505',
      '50MPH',
      '5MIN LATER',
      '50KMH',
      '5YEARS AGO',
      'GO 5 TIMES',
      '100 KM',
      'A | B',
      'WWW.SITE.COM//',
      'U R L8',
      'r u ok',
      'TYPE R',
      'R2D2',
      'B2B',
      '2025',
      '5 l OF MILK',
      'l5 it',
      'ЧТО?',
      'ВСЁ OK',
      'MP3',
      'K.O.',
      '10 000',
      'AGENT 007',
      '3D',
      '5G',
      '5GHZ',
      '50CM',
      '50CENT',
    ]) {
      final u = unmix(s);
      if (u != s) bad.add('$s → $u');
    }

    expect(bad, isEmpty);
  });
}
