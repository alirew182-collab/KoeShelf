import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/language.dart';
import 'package:flutter/services.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/home/home_screen.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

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
  // ignore: unused_element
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

  testWidgets('L1 смена языка при открытой книге', (t) async {
    final text = [for (var i = 1; i <= 200; i++) 'Абзац $i. ${'Тестовый текст. ' * 12}'].join('\n');
    final f = File('${dir.path}/b.txt')..writeAsStringSync(text);
    final a = await pumpApp(t, settings: {'locale': 'ru'}, seeded: false, size: phone);
    final db = a.container.read(dbProvider);
    final id = await live(
      t,
      () => db
          .into(db.localMedia)
          .insert(LocalMediaCompanion.insert(path: f.path, title: 'Тестовая книга', kind: 'epub')),
    );
    t.element(find.byType(HomeScreen)).push('/read/$id');
    await settle(t, 25);
    for (var i = 0; i < 5; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(t, 6);
    }
    double at() => t.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position.pixels;
    final from = at();
    await live(t, () => loadLanguage('en'));
    await live(t, () => a.container.read(settingsProvider.notifier).set('locale', 'en'));
    await settle(t, 8);
    // ignore: avoid_print
    print(
      'L1: $from → ${at()}; английская подпись: ${find.byTooltip('Bookmarks').evaluate().length}; ${t.takeException()}',
    );
    final tips = [
      for (final x in t.widgetList<Tooltip>(
        find.descendant(of: find.byType(ReaderScreen), matching: find.byType(Tooltip)),
      ))
        x.message ?? '',
    ];
    expect(tips, isNotEmpty);
    expect(tips.where(RegExp('[А-Яа-я]').hasMatch), isEmpty);
    expect(at(), closeTo(from, 60));
    // Закрыли и открыли снова.
    t.element(find.byType(ReaderScreen)).pop();
    await settle(t, 10);
    final p = await live(t, () => db.select(db.readingProgress).getSingle());
    t.element(find.byType(HomeScreen)).push('/read/$id');
    await settle(t, 25);
    // ignore: avoid_print
    print(
      'L1: сохранён абзац ${p.page}; на экране: ${find.textContaining('Абзац ${p.page + 1}.', findRichText: true).evaluate().length}',
    );
    await live(t, () => loadLanguage('ru'));
    await close(t);
  });
}
