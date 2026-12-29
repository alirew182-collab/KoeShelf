import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart' show ResponseBody;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/sources/web_reader.dart';
import 'package:koeshelf/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

const _ai = {'ai_url': 'http://localhost/v1', 'ai_on': '1', 'ai_text_ok': '1'};

int asks = 0, fail = 0;
FakeAdapter net([String word = 'Перевод']) => FakeAdapter((o, body) {
  if (!'${o.uri}'.contains('localhost')) throw const SocketException('нет сети');
  asks++;
  if (fail-- > 0) return jsonBody({'error': 'quota'}, status: 429);
  final m = (jsonDecode(body) as Map)['messages'] as List;
  final lines = jsonDecode((m.last as Map)['content'] as String) as Map;
  return jsonBody({
    'choices': [
      {
        'message': {
          'content': jsonEncode({
            'items': [
              for (final e in lines.entries) {'n': int.parse('${e.key}'), 't': '$word ${e.value}'},
            ],
          }),
        },
      },
    ],
  });
});

final cyr = RegExp('[а-яё]', caseSensitive: false);

/// Видимые надписи с русскими буквами.
Set<String> russian(WidgetTester t) => {
  for (final w in t.allWidgets)
    if (w is RichText && cyr.hasMatch(w.text.toPlainText())) w.text.toPlainText(),
  for (final w in t.allWidgets)
    if (w is Tooltip && cyr.hasMatch(w.message ?? '')) 'tooltip ${w.message}',
};

/// Глава со страницами на диске и уже распознанным текстом: сеть и распознавание не нужны.
Future<void> chapter(
  AppDatabase db,
  Directory root,
  String id,
  String lang,
  String n, {
  String text = 'Hello',
  int pages = 4,
}) async {
  final d = Directory('${root.path}/chapters/$id')..createSync(recursive: true);
  final ocr = Directory('${root.path}/ocr')..createSync(recursive: true);
  for (var i = 0; i < pages; i++) {
    final r = ui.PictureRecorder();
    ui.Canvas(r)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
      ..drawRect(
        Rect.fromLTWH(10.0 + i, 10, 30, 30),
        Paint()..color = Color(0xFF000000 + id.hashCode % 0xFFFFFF),
      );
    final b = (await (await r.endRecording().toImage(400, 600)).toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    File('${d.path}/000${i + 1}.png').writeAsBytesSync(b);
    for (final l in ['ru', 'en']) {
      File('${ocr.path}/${sha1.convert(b)}_${l}_6.json').writeAsStringSync(
        jsonEncode([
          if (text.isNotEmpty)
            {'x': 60, 'y': 100, 'w': 150, 'h': 60, 't': '$text $lang$n p$i', 'text': '$text $lang$n p$i'},
        ]),
      );
    }
  }
  await db
      .into(db.chapters)
      .insert(
        ChaptersCompanion.insert(
          id: id,
          workId: 1,
          source: 'mdx',
          language: lang,
          number: Value(n == 'null' ? null : n),
          sort: Value(double.tryParse(n) ?? 0),
          pages: Value(pages),
          localDir: Value(d.path),
        ),
      );
}

Future<void> fresh(AppDatabase db) async {
  for (final l in ['ru', 'en', 'ja']) {
    await db.setSyncValue('chapters:1:$l', '${DateTime.now().millisecondsSinceEpoch}');
  }
}

void main() {
  setUpAll(loadFonts);
  late Directory root;
  setUp(() {
    asks = fail = 0;
    root = Directory.systemTemp.createTempSync('qa112');
    customDataDir = root.path;
  });
  tearDown(() async {
    await loadLanguage('ru');
    customDataDir = null;
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<void> until(WidgetTester t, bool Function() ok, [int n = 60]) async {
    for (var i = 0; i < n && !ok(); i++) {
      await settle(t, 1);
    }
  }

  for (final l in ['ru', 'en']) {
    for (final view in ['pages', 'scroll']) {
      testWidgets('R1 $l $view: чужая глава, 360 точек и текст 1.6', (t) async {
        await t.runAsync(() => loadLanguage(l));
        final a = await pumpApp(
          t,
          route: '/work/1',
          net: net(l == 'ru' ? 'Перевод' : 'Translated'),
          settings: {
            ..._ai,
            'locale': l,
            'text_scale': '1.6',
            'reader_mode': view,
            'tip_translate': '9',
            'tip_pages': '9',
            'tip_ribbon': '9',
          },
        );
        final db = a.container.read(dbProvider);
        await live(t, () async {
          await fresh(db);
          for (final n in ['1', '2', '3']) {
            await chapter(
              db,
              root,
              'c$l$n',
              l == 'ru' ? 'en' : 'ru',
              n,
              text: l == 'ru' ? 'Hello' : 'Привет',
            );
          }
        });
        await settle(t, 14);
        expect(t.takeException(), isNull);
        await shot(t, a, 'r1_card_${l}_$view');
        // ignore: avoid_print
        if (l == 'en') print('EN card russian: ${russian(t)}');
        await t.tap(find.text(l == 'ru' ? 'Читать с переводом' : 'Read with translation'));
        await until(
          t,
          () => find.textContaining(l == 'ru' ? 'Перевод Hello' : 'Translated ').evaluate().isNotEmpty,
        );
        await shot(t, a, 'r1_read_${l}_$view');
        expect(t.takeException(), isNull);
        expect(find.textContaining(l == 'ru' ? 'Перевод Hello' : 'Translated '), findsWidgets);
        // ignore: avoid_print
        if (l == 'en') print('EN reader russian: ${russian(t)}');
        await t.tap(find.text(l == 'ru' ? 'Ещё' : 'More').last);
        await settle(t);
        await shot(t, a, 'r1_more_${l}_$view');
        expect(t.takeException(), isNull);
        // ignore: avoid_print
        if (l == 'en') print('EN more russian: ${russian(t)}');
        await close(t);
      });
    }
  }

  testWidgets('R2: 429, повтор, затем оригинал и обратно; смена вида', (t) async {
    final a = await pumpApp(
      t,
      route: '/work/1',
      net: net(),
      settings: {
        ..._ai,
        'reader_mode': 'pages',
        'tip_translate': '9',
        'tip_pages': '9',
        'reader_translate': '1',
      },
    );
    final db = a.container.read(dbProvider);
    fail = 1;
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'cx1', 'en', '1');
    });
    await settle(t, 12);
    await t.tap(find.text('Читать с переводом'));
    await until(t, () => find.text('Повторить').evaluate().isNotEmpty);
    await shot(t, a, 'r2_429');
    expect(find.textContaining('Бесплатный запас'), findsOneWidget);
    await t.tap(find.text('Повторить'));
    await until(t, () => find.textContaining('Перевод Hello').evaluate().isNotEmpty);
    expect(find.textContaining('Перевод Hello'), findsWidgets);
    final n = asks;
    await t.tap(find.text('Оригинал'));
    await settle(t);
    expect(find.textContaining('Перевод Hello'), findsNothing);
    await t.tap(find.text('Перевести'));
    await until(t, () => find.textContaining('Перевод Hello').evaluate().isNotEmpty);
    expect(asks, n, reason: 'готовый перевод не запрашивается снова');
    await t.tap(find.text('Ещё').last);
    await settle(t);
    await t.tap(find.text('Лентой вниз'));
    await settle(t);
    await t.tapAt(const Offset(180, 20));
    await settle(t, 10);
    expect(find.textContaining('Перевод Hello'), findsWidgets);
    expect(t.takeException(), isNull);
    await close(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('R3: закрыли экран посреди запроса', (t) async {
    final a = await pumpApp(
      t,
      route: '/work/1',
      net: net(),
      settings: {..._ai, 'reader_translate': '1', 'reader_mode': 'pages'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'cy1', 'en', '1');
    });
    await settle(t, 12);
    await t.tap(find.text('Читать с переводом'));
    await settle(t, 4);
    await t.binding.handlePopRoute();
    await settle(t, 20);
    expect(t.takeException(), isNull);
    expect(find.textContaining('Тест: Башня'), findsWidgets);
    await close(t);
  });

  testWidgets('R4: карточка без ключа, только ваншот, всё прочитано, язык ja', (t) async {
    final a = await pumpApp(t, route: '/work/1', net: net(), settings: {'content_language': 'ru'});
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'ce1', 'en', '1', pages: 1);
    });
    await settle(t, 12);
    // ignore: avoid_print
    print(
      'R4 no key: ${[for (final w in t.widgetList<Text>(find.descendant(of: find.byType(FilledButton), matching: find.byType(Text)))) w.data]}',
    );
    // С версии 1.2.0 перевод есть и без ключа: его делает само устройство.
    expect(find.text('Читать с переводом'), findsOneWidget);
    await shot(t, a, 'r4_nokey');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('R4b: ваншот на чужом языке, ключ есть', (t) async {
    final a = await pumpApp(t, route: '/work/1', net: net(), settings: _ai);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'ce0', 'en', 'null', pages: 1);
    });
    await settle(t, 12);
    // ignore: avoid_print
    print(
      'R4b: ${[for (final w in t.widgetList<Text>(find.descendant(of: find.byType(FilledButton), matching: find.byType(Text)))) w.data]}',
    );
    await shot(t, a, 'r4_oneshot');
    expect(t.takeException(), isNull);
    await close(t);
  });

  WebArticle art({String url = 'https://a.example/1', bool pictures = false, String? next}) => WebArticle(
    url,
    'Test chapter 1',
    [
      for (var i = 0; i < 12; i++) ...[
        WebBlock('p', 'The hero opened door number $i and went inside quietly.'),
        if (pictures && i == 2) const WebBlock('img', 'https://a.example/x.png', 1),
      ],
      const WebBlock('p', 'The dragon waits.'),
    ],
    next,
    null,
  );

  Future<TestApp> web(
    WidgetTester t,
    WebArticle x, {
    Map<String, String> settings = _ai,
    FakeAdapter? n,
    Future<WebArticle?> Function(String)? load,
    String l = 'ru',
  }) async {
    final a = await pumpApp(t, settings: {...settings, 'locale': l}, seeded: false, net: n ?? net());
    await live(t, () => loadLanguage(l));
    await t.pumpWidget(
      RepaintBoundary(
        key: a.key,
        child: UncontrolledProviderScope(
          container: a.container,
          child: MaterialApp(
            builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(double.parse(settings['text_scale'] ?? '1'))),
              child: w!,
            ),
            theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
            home: WebReaderScreen(x, load: load ?? (_) async => null),
          ),
        ),
      ),
    );
    await settle(t);
    return a;
  }

  testWidgets('W1: поиск по переведённой главе с картинкой без текста', (t) async {
    final png = (await t.runAsync(() async {
      final r = ui.PictureRecorder();
      ui.Canvas(r).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      return (await (await r.endRecording().toImage(40, 40)).toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    }))!;
    Directory('${root.path}/ocr').createSync(recursive: true);
    for (final l in ['ru', 'en']) {
      File('${root.path}/ocr/${sha1.convert(png)}_${l}_6.json').writeAsStringSync('[]');
    }
    final base = net();
    await web(
      t,
      art(pictures: true),
      n: FakeAdapter((o, b) => '${o.uri}'.contains('x.png') ? ui_(png) : base.handler(o, b)),
    );
    await t.tap(find.text('Перевести'));
    await until(t, () => find.textContaining('Перевод The hero', findRichText: true).evaluate().isNotEmpty);
    await settle(t, 12);
    await t.tap(find.byTooltip('Ещё'));
    await settle(t);
    await t.tap(find.text('Найти на странице'));
    await settle(t);
    await t.enterText(find.byType(TextField), 'dragon');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.tap(find.byTooltip('Следующее совпадение'));
    await settle(t);
    final e = t.takeException();
    // ignore: avoid_print
    print('W1 exception: $e');
    await close(t);
    expect(e, isNull);
  });

  testWidgets('W2: битая картинка соседнего куска: до неё долистали', (t) async {
    await web(t, art(pictures: true));
    await t.tap(find.text('Перевести'));
    await until(t, () => find.textContaining('Перевод The hero', findRichText: true).evaluate().isNotEmpty);
    await settle(t, 12);
    // Картинка — кусок 3; ставим её верхней строкой.
    final s = t.widget<TranslateStatus>(find.byType(TranslateStatus));
    s.doc.want(3);
    await settle(t, 20);
    // ignore: avoid_print
    print('W2 waiting=${s.doc.waiting(3)} error=${s.doc.error}');
    final stuck = s.doc.waiting(3);
    await close(t);
    expect(stuck, isFalse);
  });

  testWidgets('W3: следующая глава сохраняет перевод', (t) async {
    await web(
      t,
      art(next: 'https://a.example/2'),
      load: (u) async => art(url: u),
    );
    await t.tap(find.text('Перевести'));
    await until(t, () => find.textContaining('Перевод The hero', findRichText: true).evaluate().isNotEmpty);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -6000));
    await settle(t);
    await t.tap(find.text('Следующая глава'));
    await until(t, () => find.textContaining('Перевод The hero', findRichText: true).evaluate().isNotEmpty);
    expect(find.text('Оригинал'), findsOneWidget);
    expect(find.textContaining('Перевод The hero', findRichText: true), findsWidgets);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('W4: история выключена — адрес страницы не остаётся в базе', (t) async {
    final a = await web(t, art(), settings: {..._ai, 'save_history': '0'});
    await t.pumpWidget(const SizedBox());
    await settle(t);
    final keys = await live(t, () async {
      final db = a.container.read(dbProvider);
      return [for (final x in await db.select(db.syncState).get()) x.key];
    });
    // ignore: avoid_print
    print('W4 keys: $keys');
    await close(t);
    expect(keys, isNot(contains('web_reads')));
    expect(keys.where((k) => k.contains('a.example')), isEmpty);
  });

  for (final l in ['ru', 'en']) {
    testWidgets('W5 $l: удобное чтение, 360 и 1.6', (t) async {
      final a = await web(
        t,
        l == 'ru'
            ? art(next: 'https://a.example/2')
            : WebArticle(
                'https://a.example/1',
                'Test',
                [
                  for (var i = 0; i < 9; i++)
                    const WebBlock('p', 'Герой открыл дверь и тихо вошёл внутрь тёмной башни.'),
                ],
                'https://a.example/2',
                null,
              ),
        settings: {..._ai, 'text_scale': '1.6'},
        l: l,
        n: net(l == 'ru' ? 'Перевод' : 'Translated'),
      );
      await shot(t, a, 'w5_$l');
      expect(t.takeException(), isNull);
      expect(find.text(l == 'ru' ? 'Перевести' : 'Translate'), findsOneWidget);
      // ignore: avoid_print
      if (l == 'en') print('EN web russian: ${russian(t)}');
      await close(t);
    });
    testWidgets('S1 $l: сайты для чтения, 360 и 1.6, без русских букв в английском', (t) async {
      await t.runAsync(() => loadLanguage(l));
      final a = await pumpApp(t, route: '/reading', settings: {'text_scale': '1.6', 'locale': l});
      await settle(t);
      await shot(t, a, 's1_$l');
      expect(t.takeException(), isNull);
      // ignore: avoid_print
      if (l == 'en') print('EN reading russian: ${russian(t)}');
      if (l == 'en') expect(russian(t), isEmpty);
      await close(t);
    });
  }

  testWidgets('реплика крупно и в оригинале: нажатием в ленте', (t) async {
    final a = await pumpApp(
      t,
      route: '/work/1',
      net: net(),
      settings: {..._ai, 'reader_mode': 'scroll', 'tip_note': '9', 'text_scale': '1.6'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'cz1', 'en', '1');
    });
    await settle(t, 12);
    await t.tap(find.text('Читать с переводом'));
    await until(t, () => find.textContaining('Перевод Hello').evaluate().isNotEmpty);
    await settle(t, 6);
    await t.tap(find.textContaining('Перевод Hello').first);
    await settle(t, 6);
    expect(find.text('Hello en1 p0'), findsOneWidget);
    await shot(t, a, 'note_big');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('в чужую главу попали мимо карточки: вопрос о переводе всё равно задан', (t) async {
    final a = await pumpApp(t, net: net(), settings: const {'ai_url': 'http://localhost/v1'});
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'cq1', 'en', '1');
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/chapter/cq1');
    await until(t, () => find.text('Как переводить?').evaluate().isNotEmpty);
    expect(asks, 0);
    await t.tap(find.text('Не переводить'));
    await settle(t, 6);
    expect(asks, 0);
    expect(a.container.read(settingsProvider).raw['reader_translate'], '0');
    expect(find.text('Перевести'), findsOneWidget);
    await close(t);
  });
}

ResponseBody ui_(List<int> b) => ResponseBody.fromBytes(
  b,
  200,
  headers: {
    'content-type': ['image/png'],
  },
);
