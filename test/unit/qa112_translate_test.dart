import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart' show nextChapter;
import 'package:koeshelf/features/chapters/chapters_repository.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/sources/sources.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';

import '../helpers.dart';

Chapter ch(String id, String language, String? number, {String? team}) => Chapter(
  id: id,
  workId: 1,
  source: 'mdx',
  language: language,
  number: number,
  sort: double.tryParse(number ?? '') ?? 0,
  pages: 3,
  team: team,
);

Future<bool> wait(bool Function() ok, [int ms = 2500]) async {
  for (var i = 0; i < ms ~/ 10 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return ok();
}

ScreenTranslator make({
  int count = 40,
  Future<Map<int, String>> Function(Map<int, String>, String)? ask,
  Future<TranslatePart> Function(int)? load,
}) => ScreenTranslator(
  key: 'тест',
  to: 'ru',
  count: count,
  load: load ?? (i) async => TranslatePart(['page $i'], bubbles: [Bubble(1, 2, 30, 10, 'page $i')]),
  ask: ask ?? (l, _) async => {for (final e in l.entries) e.key: 'П ${e.value}'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('T1: до битой страницы долистали — виден отказ, а не вечное «Перевожу страницу…»', () async {
    final t = make(load: (i) async => i == 2 ? throw StateError('бита') : TranslatePart(['page $i']))
      ..want(0);
    expect(await wait(() => t.ready(0) && t.ready(3)), isTrue);
    t.want(2);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(t.waiting(2), isFalse, reason: 'ждать нечего: страница помечена неудачной');
    t.dispose();
  });

  test('T2: страница с текстом не ждёт десятки немых страниц', () async {
    var loads = 0;
    int? atAsk;
    final t = make(
      load: (i) async {
        loads++;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return i == 0
            ? TranslatePart(['Hello there'], bubbles: [Bubble(1, 2, 30, 10, 'Hello there')])
            : const TranslatePart([]);
      },
      ask: (l, _) async {
        atAsk ??= loads;
        return {for (final k in l.keys) k: 'Привет'};
      },
    )..want(0);
    expect(await wait(() => t.ready(0)), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // ignore: avoid_print
    print('T2 loads before first ask: $atAsk, total $loads');
    expect(atAsk, lessThan(8));
    t.dispose();
  });

  test('T2b: немая страница на экране не висит', () async {
    var loads = 0;
    final t = make(
      load: (i) async {
        loads++;
        return const TranslatePart([]);
      },
    )..want(0);
    expect(await wait(() => t.ready(0)), isTrue);
    // ignore: avoid_print
    print('T2b loads for silent page: $loads');
    expect(loads, lessThan(8));
    t.dispose();
  });

  test('T3: чтение вслух после выключения перевода не зависает на следующей странице', () async {
    final t = make(load: (i) => Future.delayed(const Duration(seconds: 1), () => TranslatePart(['p$i'])));
    final a = t.page(0);
    t.dispose();
    expect(await a, isEmpty);
    // Так делает _listenPage: пустая страница — идём к следующей.
    Object? r;
    try {
      r = await t.page(1).timeout(const Duration(seconds: 2));
    } catch (e) {
      r = e;
    }
    // ignore: avoid_print
    print('T3: ${r.runtimeType}');
    expect(r, isA<List<Note>>());
  });

  test('T4: язык глав «Японский»/«Украинский»: просим перевод на него, а не на русский', () async {
    String? system;
    final ai = AiClient(
      fakeDio(
        FakeAdapter((_, body) {
          system = ((jsonDecode(body) as Map)['messages'] as List).first['content'] as String;
          return jsonBody({
            'choices': [
              {
                'message': {'content': '{"items":[{"n":1,"t":"x"}]}'},
              },
            ],
          });
        }),
      ),
      () => const AppSettings({
        'ai_url': 'http://localhost/v1',
        'ai_text_ok': '1',
        'content_language': 'ja',
        'locale': 'en',
      }),
      interval: Duration.zero,
    );
    // Второго языка у японского нет: чужие главы с переводом не предлагаются.
    expect(otherLanguage('ja'), '');
    await ai.translateLines({1: 'One'}, 'ja');
    expect(system, contains('на японский'));
  });

  test('T5: пропущенная нейросетью строка спрашивается снова после «Повторить» или остаётся видна', () async {
    var n = 0;
    final t = make(
      count: 1,
      load: (_) async => TranslatePart(
        ['A one', 'B two', 'C three'],
        bubbles: [Bubble(0, 0, 9, 9, 'A one'), Bubble(0, 20, 9, 9, 'B two'), Bubble(0, 40, 9, 9, 'C three')],
      ),
      ask: (l, _) async {
        n++;
        return {
          for (final k in l.keys)
            if (n > 1 || k != 2) k: 'П$k',
        };
      },
    )..want(0);
    await wait(() => t.ready(0));
    t.retry();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    // ignore: avoid_print
    print('T5 asks $n');
    expect(t.notes(0), hasLength(3));
    t.dispose();
  });

  test('T6: быстрый перелист — переводится место, где остановились', () async {
    final asked = <String>[];
    final t = make(
      ask: (l, _) async {
        asked.addAll(l.values);
        return {for (final e in l.entries) e.key: 'П'};
      },
    );
    for (var i = 0; i < 30; i++) {
      t.want(i);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(await wait(() => t.ready(29)), isTrue);
    expect(asked, isNot(contains('page 10')));
    t.dispose();
  });

  test('T7: русская → английская → русская и обратно', () async {
    final db = memoryDb();
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    for (final c in [
      ch('r1', 'ru', '1'),
      ch('e1', 'en', '1'),
      ch('e2', 'en', '2', team: 'A'),
      ch('e2b', 'en', '2', team: 'B'),
      ch('r3', 'ru', '3'),
      ch('e3', 'en', '3'),
      ch('j2', 'ja', '2'),
    ]) {
      await db.into(db.chapters).insert(c);
    }
    final repo = ChaptersRepository(
      db,
      _NoWorks(),
      fakeDio(FakeAdapter((_, _) => throw 1)),
      MangaDexApi(fakeDio(FakeAdapter((_, _) => throw 1))),
    );
    expect((await repo.around(ch('r1', 'ru', '1'), own: 'ru')).next?.id, 'e2');
    expect((await repo.around(ch('e2b', 'en', '2', team: 'B'), own: 'ru')).next?.id, 'r3');
    expect((await repo.around(ch('r3', 'ru', '3'), own: 'ru')).prev?.id, 'e2');
    expect((await repo.around(ch('e2', 'en', '2'), own: 'ru')).prev?.id, 'r1');
    expect(
      (await repo.around(ch('r1', 'ru', '1'))).next?.id,
      'r3',
      reason: 'без нейросети — только свой язык',
    );
    expect((await repo.around(ch('j2', 'ja', '2'), own: 'ru')).next, isNull);
    await db.close();
  });

  test('T8: прочитал 1–3 по-английски, потом вышли русские 1–3: «Продолжить» не с начала', () {
    final read = {
      for (final i in [1, 2, 3])
        'e$i': ChapterProgressData(
          chapterId: 'e$i',
          workId: 1,
          page: 9,
          part: 0,
          pageCount: 10,
          finished: true,
          updatedAt: DateTime(2026),
        ),
    };
    final own = [
      for (final i in [1, 2, 3, 4]) ch('r$i', 'ru', '$i'),
    ];
    final other = [
      for (final i in [1, 2, 3, 4, 5]) ch('e$i', 'en', '$i'),
    ];
    final both = sharedProgress(own, other, read);
    expect(nextChapter(withTranslated(own, other, read: both), both)?.id, 'r4');
  });

  test('T8b: недочитанная английская глава не теряется, когда вышла русская', () {
    final read = {
      'e2': ChapterProgressData(
        chapterId: 'e2',
        workId: 1,
        page: 5,
        part: 0,
        pageCount: 10,
        finished: false,
        updatedAt: DateTime(2026),
      ),
      'e1': ChapterProgressData(
        chapterId: 'e1',
        workId: 1,
        page: 9,
        part: 0,
        pageCount: 10,
        finished: true,
        updatedAt: DateTime(2025),
      ),
    };
    final own = [ch('r1', 'ru', '1'), ch('r2', 'ru', '2')],
        other = [ch('e1', 'en', '1'), ch('e2', 'en', '2')];
    final both = sharedProgress(own, other, read), all = withTranslated(own, other, read: both);
    // Место было в английской главе: продолжаем её же, а русская остаётся в списке.
    expect(nextChapter(all, both)?.id, 'e2');
    expect([for (final c in all) c.id], containsAll(['r1', 'r2', 'e2']));
  });

  test('T9: всё прочитано на двух языках — перечитать первую', () {
    final all = withTranslated([ch('r1', 'ru', '1')], [ch('e2', 'en', '2')]);
    ChapterProgressData d(String id) => ChapterProgressData(
      chapterId: id,
      workId: 1,
      page: 9,
      part: 0,
      pageCount: 10,
      finished: true,
      updatedAt: DateTime(2026),
    );
    expect(nextChapter(all, {'r1': d('r1')})?.id, 'e2');
    expect(nextChapter(all, {'r1': d('r1'), 'e2': d('e2')})?.id, 'r1');
  });

  test('T10: «Удалить все данные» не оставляет ключ в самом файле базы', () async {
    final dir = Directory.systemTemp.createTempSync('qa112w');
    final f = File('${dir.path}/koeshelf.sqlite');
    final db = AppDatabase(NativeDatabase(f));
    const secret = 'QA-TEST-SECRET-0123456789';
    await db.customStatement("INSERT INTO settings(key, value) VALUES ('ai_key', '$secret')");
    for (var i = 0; i < 200; i++) {
      await db.setSyncValue('webread:https://test.example/$secret/$i', '$i');
    }
    await db.wipe();
    await db.close();
    bool has(File x) => latin1.decode(x.readAsBytesSync()).contains(secret);
    final left = [
      for (final x in dir.listSync().whereType<File>())
        if (has(x)) x.uri.pathSegments.last,
    ];
    // ignore: avoid_print
    print('T10 left in: $left');
    dir.deleteSync(recursive: true);
    expect(left, isEmpty);
  });

  test('T11: свой сайт из чтения виден только в чтении, аниме и озвучки — на видеосайтах', () {
    for (final l in ['ru', 'en']) {
      final s = AppSettings({
        'locale': l,
        'custom_sources': jsonEncode([
          {'name': 'read.example', 'url': 'https://read.example', 'read': '1'},
          {'name': 'any.example', 'url': 'https://any.example'},
        ]),
      });
      final read = [for (final x in sourcesFor(s, read: true)) x.id],
          watch = [for (final x in sourcesFor(s, read: false)) x.id];
      expect(read, contains('https://read.example'));
      expect(watch, isNot(contains('https://read.example')));
      expect(watch, contains('https://any.example'));
      expect(currentSource(s).read, isFalse);
    }
  });

  test('T12: телефонные адреса площадок для чтения узнаются', () {
    const s = AppSettings({});
    for (final (u, id) in [
      ('https://m.webtoons.com/en/x', 'webtoon'),
      ('https://www.royalroad.com/fiction/1', 'royalroad'),
      ('https://ru.m.wikisource.org/wiki/x', 'wikisource'),
    ]) {
      expect(sourceOf(u, allSources(s))?.id, id, reason: u);
    }
  });

  test('абзац без перевода остаётся оригиналом и не запоминается пустым', () async {
    final asked = <String>[];
    final t = make(
      count: 3,
      load: (i) async => TranslatePart(['Title $i']),
      ask: (l, _) async {
        asked.addAll(l.values);
        return {for (final e in l.entries) e.key: e.value == 'Title 1' ? '  ' : 'П'};
      },
    )..want(0);
    expect(await wait(() => t.ready(2)), isTrue);
    expect(t.of(0), ['П']);
    expect(t.of(1), [null]);
    t.dispose();
  });
}

class _NoWorks implements WorksRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}
