import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/shared/smooth_scroll.dart';
import 'package:koeshelf/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../unit/reader_test.dart' show epub, png, zip;
import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('koeshelf_reader'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<TestApp> open(
    WidgetTester t,
    String kind,
    List<int> bytes,
    Map<String, String> settings, {
    String? name,
  }) async {
    final f = File('${dir.path}/book.${name ?? kind}')..writeAsBytesSync(bytes);
    final a = await pumpApp(t, settings: settings, seeded: false);
    final id = await live(
      t,
      () => a.container
          .read(dbProvider)
          .into(a.container.read(dbProvider).localMedia)
          .insert(LocalMediaCompanion.insert(path: f.path, title: 'Тестовая книга', kind: kind)),
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: a.key,
        child: UncontrolledProviderScope(
          container: a.container,
          child: MaterialApp(
            theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
            home: ReaderScreen(id),
          ),
        ),
      ),
    );
    for (var i = 0; i < 60 && find.byType(Slider).evaluate().isEmpty; i++) {
      await settle(t, 1);
    }
    await settle(t, 4);
    return a;
  }

  testWidgets('EPUB показывает текст и помнит место', (t) async {
    final a = await open(t, 'epub', epub(), {});
    await shot(t, a, 'r-epub');
    expect(t.takeException(), isNull);
    expect(find.text('Первый жирный абзац.', findRichText: true), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.end);
    await settle(t);
    final db = a.container.read(dbProvider);
    final r = await live(t, () => db.select(db.readingProgress).getSingle());
    expect(r.page, r.pageCount - 1);
    await close(t);
  });

  for (final mode in ['pages', 'scroll']) {
    testWidgets('CBZ листается: $mode', (t) async {
      final a = await open(t, 'cbz', zip({for (var i = 1; i <= 12; i++) '$i.png': png}), {
        'reader_mode': mode,
      });
      expect(find.text('1 из 12'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(t);
      expect(find.text('2 из 12'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t);
      expect(a.workId, 0);
    });
  }

  final long =
      'Глава 1\n${[for (var i = 1; i <= 200; i++) 'Абзац $i. ${'Тестовый текст. ' * 12}'].join('\n')}';
  Future<TestApp> book(WidgetTester t, [Map<String, String> s = const {}]) =>
      open(t, 'epub', utf8.encode(long), s, name: 'txt');
  double at(WidgetTester t) =>
      t.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position.pixels;

  testWidgets('колёсико двигает плавно, щелчки складываются', (t) async {
    await book(t);
    final from = at(t);
    final m = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(200, 400));
    await t.sendEventToBinding(m.scroll(const Offset(0, 100)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    expect(at(t) - from, inExclusiveRange(1, 99), reason: 'движение ещё идёт');
    await t.sendEventToBinding(m.scroll(const Offset(0, 100)));
    await t.pumpAndSettle();
    expect(at(t) - from, closeTo(200, 1));
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pumpAndSettle();
    expect(at(t) - from, greaterThan(500), reason: 'пробел листает почти на экран');
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('без колёсика: нажать и вести мышь', (t) async {
    await book(t);
    final from = at(t);
    // Удержание: отпускание останавливает.
    final g = await t.startGesture(
      const Offset(200, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await t.pump();
    expect(find.byIcon(Icons.unfold_more_rounded), findsOneWidget);
    await g.moveBy(const Offset(0, 120), timeStamp: const Duration(milliseconds: 100));
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    final down = at(t);
    expect(down - from, greaterThan(200));
    await g.up(timeStamp: const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 300));
    expect(at(t), down);
    expect(find.byIcon(Icons.unfold_more_rounded), findsNothing);
    // Щелчок: режим остаётся, пока не нажать снова.
    final h = await t.startGesture(
      const Offset(200, 400),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await h.up(timeStamp: const Duration(milliseconds: 80));
    await t.pump();
    final mouse = TestPointer(9, PointerDeviceKind.mouse);
    await t.sendEventToBinding(mouse.hover(const Offset(200, 300)));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(at(t), lessThan(down - 100), reason: 'мышь выше места нажатия — едем вверх');
    final stop = await t.startGesture(
      const Offset(200, 300),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await stop.up();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.unfold_more_rounded), findsNothing);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('автопрокрутка и вид текста', (t) async {
    final a = await book(t, {'reader_auto': '100'});
    await shot(t, a, 'r-text');
    final from = at(t);
    await t.tap(find.text('Ещё'));
    await t.pumpAndSettle();
    await t.tap(find.text('Листать само'));
    await t.pump();
    for (var i = 0; i < 62; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(at(t) - from, closeTo(100, 12));
    await t.tap(find.text('Стоп'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ещё'));
    await t.pumpAndSettle();
    await t.tap(find.text('Размер текста и фон'));
    await t.pumpAndSettle();
    await t.tap(find.text('Сепия'));
    await t.pumpAndSettle();
    await shot(t, a, 'r-look');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('касание края листает, касание середины прячет панели', (t) async {
    await open(t, 'cbz', zip({for (var i = 1; i <= 5; i++) '$i.png': png}), {'reader_mode': 'pages'});
    final size = t.getSize(find.byType(ReaderScreen));
    Future<void> tap(double x) async {
      await t.tapAt(Offset(size.width * x, size.height / 2));
      await t.pump(const Duration(milliseconds: 400));
      await settle(t);
    }

    await tap(0.9);
    expect(find.text('2 из 5'), findsOneWidget);
    await tap(0.1);
    expect(find.text('1 из 5'), findsOneWidget);
    await tap(0.5);
    expect(t.getTopLeft(find.byType(AppBar)).dy, lessThan(0));
    final m = TestPointer(1, PointerDeviceKind.mouse)..hover(Offset(size.width / 2, size.height / 2));
    await t.sendEventToBinding(m.scroll(const Offset(0, 100)));
    await settle(t);
    expect(find.text('2 из 5'), findsOneWidget, reason: 'колёсико листает страницы');
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('обычные списки тоже слушают нажатое колёсико', (t) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        scrollBehavior: const AppScrollBehavior(),
        home: ListView(
          controller: c,
          children: [for (var i = 0; i < 99; i++) SizedBox(height: 60, child: Text('Тест $i'))],
        ),
      ),
    );
    final g = await t.startGesture(
      const Offset(200, 200),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await g.moveBy(const Offset(0, 100));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(c.offset, greaterThan(100));
    await g.up(timeStamp: const Duration(seconds: 1));
    await t.pump();
  });
}
