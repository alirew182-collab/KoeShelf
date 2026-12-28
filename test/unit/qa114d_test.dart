// Приёмка src114d, свои случаи. Данные: Тест.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<(dynamic, AppDatabase, List<Chapter>)> five({double? shelf = 1}) async {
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
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: const Value(1), chapterRead: Value(shelf)));
    for (var i = 1; i <= 6; i++) {
      await db
          .into(db.chapters)
          .insert(
            ChaptersCompanion.insert(
              id: 'c$i',
              workId: 1,
              source: 'mdx',
              language: i == 6 ? 'en' : 'ru',
              number: Value('$i'),
              sort: Value(i * 1.0),
              pages: const Value(20),
            ),
          );
    }
    return (c.read(chaptersProvider), db, await db.select(db.chapters).get());
  }

  Future<double?> read(AppDatabase db) async => (await db.select(db.libraryEntries).getSingle()).chapterRead;

  test('QF01 отмена: позже прочитаны 5 (ru) и 6 (en)', () async {
    final (r, db, l) = await five();
    final undo = await r.markRead(l.take(3).toList());
    await r.saveProgress(l[4], 19, 0.0, 20);
    await r.saveProgress(l[5], 19, 0.0, 20);
    await undo();
    expect(await read(db), 6);
    expect(
      (await db.select(db.chapterProgress).get()).map((p) => p.chapterId),
      unorderedEquals(['c5', 'c6']),
    );
  });
  test('QF02 отмена: позже глава только начата, счёт прежний, место цело', () async {
    final (r, db, l) = await five(shelf: null);
    final undo = await r.markRead(l.take(3).toList());
    await r.saveProgress(l[4], 7, 0.5, 20);
    await undo();
    expect(await read(db), isNull);
    expect((await db.select(db.chapterProgress).get()).single.page, 7);
  });
  test('QF03 отмена не поднимает счёт, который человек сам уменьшил раньше', () async {
    final (r, db, l) = await five();
    await r.saveProgress(l[4], 19, 0.0, 20);
    await db.update(db.libraryEntries).write(const LibraryEntriesCompanion(chapterRead: Value(1)));
    final undo = await r.markRead(l.take(3).toList());
    await undo();
    expect(await read(db), 1);
  });
  test('QF04 отмена: после отметки человек перечитывает одну из отмеченных', () async {
    final (r, db, l) = await five();
    final undo = await r.markRead(l.take(3).toList());
    await r.saveProgress(l[1], 9, 0.0, 20);
    await undo();
    expect((await db.select(db.chapterProgress).get()).map((p) => (p.chapterId, p.page)), [('c2', 9)]);
  });

  test('QF05 unmix: числа и единицы', () {
    final bad = [
      for (final s in [
        '50MPH',
        '5MIN LATER',
        '50KMH',
        '5YEARS AGO',
        '5GHZ',
        '50CENT',
        '5 l OF MILK',
        '5STARS',
        '5HP LEFT',
        '5TH',
        '5HOURS',
        '5SHOTS',
        '5OZ',
        'TOP 5',
        '500XP',
        '5HUNDRED',
        '10MM',
        '5HRS',
        '5TONS',
        'LV50',
        '5TO 6',
        'ROOM 5O5',
        '1000G',
        '5URVEYS',
        'HTTP://A.COM//',
        '5HE',
      ])
        if (unmix(s) != s) '$s → ${unmix(s)}',
    ];
    print('QF05 $bad');
    for (final (a, b) in [
      ('50RRY', 'SORRY'),
      ('5HOULD r', 'SHOULD I'),
      ('5TOP!', 'STOP!'),
      ('WILL r', 'WILL I'),
    ]) {
      expect(unmix(a), b);
    }
  });

  test('QF06 legible', () {
    final no = [
      for (final s in [
        '',
        ' ',
        '🙂🙂',
        '12345',
        'We leave at 10:30.',
        'Meet me at 12:00PM',
        'F**KING IDIOT',
        'YOU B*TCH!',
        'DON`T GO',
        'DON‘T GO',
        'www.site.com',
        'Go to https://a.com/b',
        'what?!no way',
        'and/or',
        'AT&T1',
        'rock’n’roll',
        'Wait—what',
        '1,000,000',
        '\$100.50',
        'Kyaa~aa',
        'И/ИЛИ',
        'он/она/они',
        'c++',
        'ROUND2FIGHT',
        'S-RANK',
        '25/12/2026',
        'YEAH...BUT',
        'NO.WAY',
        '¿Qué pasa?',
        'WHAT"S UP',
        'HELLO:WORLD',
        'Ты(она)',
      ])
        if (!legible(s)) s,
    ];
    for (final s in [
      'We leave at 10:30.',
      'Meet me at 12:00PM',
      'F**KING IDIOT',
      'DON`T GO',
      'Go to https://a.com/b',
      '25/12/2026',
    ]) {
      expect(no, isNot(contains(s)));
    }
  });

  test('QF07 sentenceCase', () {
    for (final s in [
      '',
      ' ',
      '🙂 ПРИВЕТ КАК ТВОИ ДЕЛА',
      '123 456 789 000',
      'Он служит в ООН.',
      'Охотник ранга SSS здесь',
      'Людовик XIV умер',
      'Мой ПК сломался',
      'Вызови ДПС и ГИБДД',
      'это мечи, щиты и т. д. и т. п.',
      'НЕТ!',
      'Я из МГУ',
      'Зайди на HTTP://SITE.COM сейчас',
      'the CEO of the company',
      'i am i',
      'ЁЖ',
      '…и тогда он ушёл',
      '5 минут. потом иди',
      'A B C D',
    ]) {
      print('QF07 «$s» → «${sentenceCase(s)}»');
    }
    expect(sentenceCase('ИВАН ПОШЁЛ К АННЕ ДОМОЙ', names: {'Анне'}), 'Иван пошёл к Анне домой');
  });

  test('QF07 сокращения остаются', () {
    for (final s in [
      'Он служит в ООН.',
      'Охотник ранга SSS здесь',
      'Людовик XIV умер',
      'Мой ПК сломался',
      'Вызови ДПС и ГИБДД',
      'the CEO of the company',
    ]) {
      expect(sentenceCase(s), s);
    }
    expect(sentenceCase('это мечи, щиты и т. д. и т. п.'), 'Это мечи, щиты и т. д. и т. п.');
  });

  test('QF08 speaks', () {
    for (final (t, to) in [
      ('', 'ru'),
      ('🙂', 'ru'),
      ('123!', 'en'),
      ('HTTP://A.COM', 'ru'),
      ('OK', 'ru'),
      ('নমস্কার', 'ru'),
      ('Привет', 'en'),
      ('Привет', 'ru'),
      ('Привіт', 'uk'),
      ('Αθήνα — город', 'ru'),
      ('I said "Привет"', 'en'),
    ]) {
      print('QF08 «$t» $to ${speaks(t, to)}');
    }
  });

  test('QF09 apart и fitText на крайних рамках', () {
    const st = TextStyle(fontSize: 14, height: 1.15);
    const own = Rect.fromLTWH(100, 100, 100, 50), r = Rect.fromLTWH(80, 90, 140, 70);
    for (final near in <List<Rect>>[
      [],
      [own],
      [own.inflate(40)],
      [own.deflate(20)],
      [const Rect.fromLTWH(200, 100, 50, 50)],
      [const Rect.fromLTWH(60, 100, 40, 50), const Rect.fromLTWH(200, 100, 40, 50)],
      [const Rect.fromLTWH(150, 100, 100, 50)],
      [Rect.zero],
      [const Rect.fromLTWH(190, 95, 100, 60)],
    ]) {
      final x = apart(r, own, near, 1);
      expect(x.width, greaterThan(0));
      expect(x.left <= own.left && x.right >= own.right, isTrue, reason: '$near → $x');
    }
    final w = Stopwatch()..start();
    for (final t in [
      '',
      '🙂',
      'СЛОВО' * 200,
      'а ' * 5000,
      'https://very.long.example/adres/bez/probelov',
      '1',
    ]) {
      for (final s in const [Size.zero, Size(1, 1), Size(56, 6), Size(1000, 1000), Size(-5, 10)]) {
        for (final low in [9.0, 13.0, 30.0, 40.0]) {
          final (f, h) = fitText(t, st, s, low: low);
          expect(f.isFinite && h.isFinite && f >= 9, isTrue, reason: '${t.length} $s $low $f $h');
        }
      }
    }
    print('QF09 ${w.elapsedMilliseconds} мс');
  });

  test('QF10 отсев нарисованных звуков и короткие реплики строчными', () {
    const loud = [
      OcrLine(0, 0, 300, 20, 'WHERE HAVE YOU BEEN ALL THIS TIME'),
      OcrLine(0, 800, 300, 20, 'I WAS WAITING FOR YOU'),
    ];
    final gone = <String>[];
    for (final s in [
      'no',
      'oh no...',
      'help me',
      'Naoto!',
      'Wait!',
      'huh?',
      'i love you',
      'Yes, sir',
      'help me please',
      'Run!',
      'нет',
      'он тут',
      'nui uuu',
      'Nihil',
    ]) {
      final l = groupLines([...loud, OcrLine(500, 400, 80, 20, s)]);
      if (l.length < 3) gone.add(s);
    }
    expect(gone, ['nui uuu', 'Nihil']);
  });

  ScreenTranslator make(List<String> t, Future<Map<int, String>> Function(Map<int, String>, String) ask) =>
      ScreenTranslator(
        ask: ask,
        count: 1,
        key: 'Тест',
        to: 'ru',
        load: (_) async =>
            TranslatePart(t, bubbles: [for (final (i, x) in t.indexed) Bubble(0, i * 50, 100, 20, x)]),
      );
  test('QF11 запросы конечны при любом упрямом ответе', () async {
    final src = ['NO', 'WHERE ARE YOU GOING NOW', '', 'NO', '🙂', '12345'];
    final kinds = <String, Map<int, String> Function(Map<int, String>)>{
      'пусто': (l) => {},
      'пустые строки': (l) => {for (final k in l.keys) k: ''},
      'всегда длинно': (l) => {for (final k in l.keys) k: 'очень длинный перевод ' * 10},
      'одна из всех': (l) => {l.keys.first: 'да'},
      'чужие номера': (l) => {99: 'x', -1: 'y'},
      'ошибка': (l) => throw StateError('Тест'),
    };
    for (final e in kinds.entries) {
      var n = 0;
      final d = make(src, (l, _) async {
        n++;
        return e.value(l);
      });
      Object? err;
      List<Note>? notes;
      try {
        notes = await d.page(0).timeout(const Duration(seconds: 5));
      } catch (x) {
        err = x;
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
      print('QF11 ${e.key}: запросов $n, заметок ${notes?.length}, ошибка $err');
      expect(n, lessThan(7));
      d.dispose();
    }
  });
  test('QF12 короткая реплика с законно длинным переводом не пропадает', () async {
    final gone = <String>[];
    for (final (s, t) in [
      ('KO!', 'Нокаут! Бой окончен!'),
      ('BRB', 'Подожди, я сейчас вернусь'),
      ('OMG', 'Боже мой, не может быть!'),
      ('WTF?!', 'Что, чёрт возьми, тут творится?!'),
      ('絶対に許さない', 'Я тебя никогда не прощу!'),
      ('死ね', 'Сдохни уже, мерзавец!'),
      ('ASAP', 'Как можно скорее!'),
    ]) {
      final d = make([
        s,
        'HELLO THERE',
      ], (l, _) async => {for (final e in l.entries) e.key: e.value == s ? t : 'Привет всем'});
      final n = await d.page(0);
      if (!n.any((x) => x.original == s)) gone.add(s);
      d.dispose();
    }
    print('QF12 пропали: $gone');
    expect(gone, isEmpty);
  });
}
