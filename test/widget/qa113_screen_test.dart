import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/sources/web_reads.dart';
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
      File('${ocr.path}/${sha1.convert(b)}_${l}_5.json').writeAsStringSync(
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

  Future<TestApp> reader(
    WidgetTester t,
    String mode, {
    Map<String, String> extra = const {},
    String go = '/chapter/cz1',
  }) async {
    final a = await pumpApp(
      t,
      net: net(),
      settings: {
        ..._ai,
        'reader_translate': '1',
        'reader_mode': mode,
        'tip_note': '9',
        'tip_bars': '9',
        'tip_translate': '9',
        ...extra,
      },
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'cz1', 'en', '1');
      await chapter(db, root, 'cz2', 'ru', '2');
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).push(go);
    await settle(t, 14);
    await until(
      t,
      () =>
          find.textContaining('Перевод Hello').evaluate().isNotEmpty ||
          find.byType(AlertDialog).evaluate().isNotEmpty,
    );
    return a;
  }

  double barX(WidgetTester t) => t.widget<AnimatedSlide>(find.byType(AnimatedSlide).first).offset.dy;

  testWidgets('P1 страницы: нажатие на реплику прячет панели, у края листает, удержание открывает', (
    t,
  ) async {
    await reader(t, 'pages', extra: {'reader_rtl': '0'});
    final f = find.textContaining('Перевод Hello en1 p0');
    expect(f, findsWidgets);
    print('note rect ${t.getRect(f.first)}');
    final before = barX(t);
    await t.tapAt(t.getCenter(f.first));
    await settle(t, 6);
    print('P1 tap: bars $before -> ${barX(t)}, sheet ${find.text('Hello en1 p0').evaluate().length}');
    expect(barX(t), isNot(before));
    expect(find.text('Hello en1 p0'), findsNothing);
    await t.longPress(f.first);
    await settle(t, 6);
    expect(find.text('Hello en1 p0'), findsOneWidget);
    Navigator.of(t.element(find.text('Hello en1 p0'))).pop();
    await settle(t, 6);
    // Двойное нажатие на реплике — масштаб.
    final c = t.getCenter(f.first);
    await t.tapAt(c);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(c);
    await settle(t, 6);
    final m = t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer).first)
        .transformationController!
        .value;
    print('P1 zoom ${m.getMaxScaleOnAxis()}');
    expect(m.getMaxScaleOnAxis(), greaterThan(2));
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('P2 страницы: нажатие на реплику у правого края листает', (t) async {
    await reader(t, 'pages', extra: {'reader_rtl': '0'});
    await t.fling(find.textContaining('Перевод Hello en1 p0').first, const Offset(-250, 0), 1500);
    await settle(t, 8);
    expect(find.text('2 из 4'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('P3 лента: протягивание с реплики прокручивает, пустое место прячет панели', (t) async {
    await reader(t, 'scroll');
    final f = find.textContaining('Перевод Hello en1 p0');
    final y = t.getCenter(f.first).dy;
    await t.dragFrom(t.getCenter(f.first), const Offset(0, -60));
    await settle(t, 3);
    print('P3 moved ${y - t.getCenter(f.first).dy}');
    expect(y - t.getCenter(f.first).dy, greaterThan(20));
    final before = barX(t);
    await t.tapAt(const Offset(300, 400));
    await settle(t, 6);
    expect(barX(t), isNot(before));
    expect(t.takeException(), isNull);
    await close(t);
  });

  for (final how in ['go', 'pushReplacement']) {
    testWidgets('D1 $how: экран закрыли при вопросе о переводе', (t) async {
      final a = await reader(t, 'pages', extra: {'ai_text_ok': '', 'reader_translate': '1'});
      expect(find.text('Перевести с помощью нейросети?'), findsOneWidget);
      final r = GoRouter.of(t.element(find.byType(AlertDialog)));
      how == 'go' ? r.go('/library') : r.pushReplacement('/chapter/cz2');
      await settle(t, 16);
      final e = t.takeException();
      print(
        'D1 $how: dialog ${find.byType(AlertDialog).evaluate().length}, exception $e, setting ${a.container.read(settingsProvider).raw['reader_translate']}',
      );
      await close(t);
      final e2 = t.takeException();
      print('D1 $how later: $e2');
      expect(e, isNull);
      expect(e2, isNull);
      expect(
        a.container.read(settingsProvider).raw['reader_translate'],
        isNot('0'),
        reason: 'человек не отвечал',
      );
    });
  }

  testWidgets('D2: приложение закрыли при вопросе', (t) async {
    await reader(t, 'pages', extra: {'ai_text_ok': ''});
    expect(find.text('Перевести с помощью нейросети?'), findsOneWidget);
    await close(t);
    expect(t.takeException(), isNull);
  });

  for (final l in ['ru', 'en']) {
    testWidgets('A1 $l: полоса с кнопкой «Перевести» и вопрос при 360 и 1.6', (t) async {
      await t.runAsync(() => loadLanguage(l));
      final a = await reader(
        t,
        'pages',
        extra: {
          'locale': l,
          'text_scale': '1.6',
          'reader_translate': '1',
          'ai_text_ok': '',
          'content_language': 'ru',
        },
      );
      await shot(t, a, 'a1_ask_$l');
      expect(t.takeException(), isNull);
      if (l == 'en') print('A1 en russian ${russian(t)}');
      await t.tap(find.text(l == 'ru' ? 'Отмена' : 'Cancel'));
      await settle(t, 6);
      await shot(t, a, 'a1_bar_$l');
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('M1: прочитано на английском, своя глава: «Отметить непрочитанной» действует', (t) async {
    final a = await pumpApp(t, route: '/work/1', net: net(), settings: _ai);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'me1', 'en', '1');
      await chapter(db, root, 'mr1', 'ru', '1');
      final c = await (db.select(db.chapters)..where((x) => x.id.equals('me1'))).getSingle();
      await a.container.read(chaptersProvider).mark(c, true);
    });
    await settle(t, 14);
    await t.scrollUntilVisible(
      find.textContaining('прочитано ·'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final r1 = await live(t, () => (db.select(db.chapters)..where((x) => x.id.equals('mr1'))).getSingle());
    await live(t, () => a.container.read(chaptersProvider).mark(r1, false));
    await settle(t, 8);
    final still = find.textContaining('прочитано ·').evaluate().length;
    print('M1 still read: $still');
    await close(t);
    expect(still, 0);
  });

  testWidgets('K1: закладка на последнем абзаце открывает последний абзац', (t) async {
    final a = await pumpApp(t, seeded: false, settings: _ai);
    final x = WebArticle(
      'https://a.example/1',
      'T',
      [for (var i = 0; i < 40; i++) WebBlock('p', 'Абзац номер $i. ${'Слова идут дальше. ' * 6}')],
      null,
      null,
    );
    final db = a.container.read(dbProvider);
    for (final at in ['20', '39']) {
      await live(t, () => db.setSyncValue(webPlaceKey(x.url), at));
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: a.container,
          child: MaterialApp(
            theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
            home: WebReaderScreen(x, key: ValueKey(at), load: (_) async => null),
          ),
        ),
      );
      await settle(t);
      final n = find.textContaining('Абзац номер $at.', findRichText: true).evaluate().length;
      print('K1 at $at visible: $n');
    }
    expect(find.textContaining('Абзац номер 39.', findRichText: true), findsWidgets);
    await close(t);
  });

  testWidgets('C1: комната открывает чужую главу и ведёт по страницам', (t) async {
    final a = await reader(t, 'pages');
    expect(t.takeException(), isNull);
    final s = t.state(find.byType(ReaderScreen)) as RoomTarget;
    await t.runAsync(() => s.goTo({'page': 2, 'part': 0.0}, 0));
    await settle(t, 16);
    await until(t, () => find.textContaining('Перевод Hello en1 p2').evaluate().isNotEmpty);
    expect(find.text('3 из 4'), findsOneWidget);
    expect(find.textContaining('Перевод Hello en1 p2'), findsWidgets);
    expect(s.content['id'], 'cz1');
    expect(a.container.read(settingsProvider).raw['reader_translate'], '1');
    await close(t);
  });
}
