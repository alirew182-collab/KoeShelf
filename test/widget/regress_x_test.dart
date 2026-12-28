import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/home/home_screen.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../unit/reader_test.dart' show png, zip;
import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('koeqax'));
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });
  Future<void> open(WidgetTester t, String kind, List<int> bytes, Map<String, String> s, Size size) async {
    final f = File('${dir.path}/book.$kind')..writeAsBytesSync(bytes);
    final a = await pumpApp(t, settings: s, seeded: false, size: size);
    final db = a.container.read(dbProvider);
    final id = await live(
      t,
      () => db
          .into(db.localMedia)
          .insert(LocalMediaCompanion.insert(path: f.path, title: 'Тестовая книга', kind: kind)),
    );
    t.element(find.byType(HomeScreen)).push('/read/$id');
    await settle(t, 25);
  }

  for (final (w, scale) in [(360.0, 1.0), (393.0, 1.0), (412.0, 1.0)]) {
    testWidgets('X1 назад в ленте, ширина $w', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await open(t, 'cbz', zip({for (var i = 1; i <= 5; i++) '$i.png': png}), {
        'reader_mode': 'scroll',
      }, Size(w, 780));
      final back = t.getRect(find.byType(BackButton)), auto = t.getRect(find.text('Слушать'));
      final ex = t.takeException();
      await t.tapAt(back.center);
      await settle(t, 10);
      final left = find.byType(ReaderScreen).evaluate().isEmpty;
      final on = find.text('Не листать само').evaluate().isNotEmpty;
      // ignore: avoid_print
      print(
        'X1 $w: назад $back, автопрокрутка $auto; вышли из читалки: $left; включилась автопрокрутка: $on; $ex',
      );
      debugDefaultTargetPlatformOverride = null;
      await close(t);
      expect(left, isTrue);
    });
  }

  testWidgets('X2 повреждённый PDF в самом приложении', (t) async {
    await open(t, 'pdf', utf8.encode('это не pdf'), {}, phone);
    final e = '${t.takeException()}';
    final texts = [
      for (final x in t.widgetList<RichText>(
        find.descendant(of: find.byType(ReaderScreen), matching: find.byType(RichText)),
      ))
        x.text.toPlainText().split('\n').first,
    ];
    // ignore: avoid_print
    print(
      'X2: ${e.split('\n').take(2)} | $texts | ErrorWidget: ${find.byType(ErrorWidget).evaluate().length}',
    );
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('PDF не открывается'), findsOneWidget);
    await close(t);
  });
}
