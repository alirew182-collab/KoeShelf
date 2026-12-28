// 1.1.5: поле поиска в списке глав и контраст страниц. Данные: Тест.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';
import 'qa113_screen_test.dart' show chapter, fresh, net;

void main() {
  setUpAll(loadFonts);
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('qa115');
    customDataDir = root.path;
  });
  tearDown(() {
    customDataDir = null;
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  testWidgets('поле поиска находит главу из скрытой части списка', (t) async {
    final a = await pumpApp(t, route: '/work/1', net: net(), settings: {'text_scale': '1.6'});
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await db.batch((b) {
        for (var n = 1; n <= 300; n++) {
          b.insert(
            db.chapters,
            ChaptersCompanion.insert(
              id: 'mdx:$n',
              workId: 1,
              source: 'mdx',
              language: 'ru',
              number: Value('$n'),
              sort: Value(n.toDouble()),
              pages: const Value(3),
            ),
          );
        }
      });
    });
    await settle(t, 14);
    final field = find.descendant(of: find.byType(ChaptersList), matching: find.byType(TextField));
    await t.scrollUntilVisible(
      field,
      200,
      scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).first,
    );
    await t.ensureVisible(field);
    await settle(t, 2);
    Finder row(String s) => find.descendant(
      of: find.byType(ChaptersList, skipOffstage: false),
      matching: find.text(s, skipOffstage: false),
      skipOffstage: false,
    );
    expect(row('глава 250'), findsNothing);
    await t.enterText(field, '250');
    await settle(t, 2);
    expect(row('глава 250'), findsOneWidget);
    expect(row('глава 1'), findsNothing);
    expect(find.textContaining('Показать все', skipOffstage: false), findsNothing);
    await t.enterText(field, '9999');
    await settle(t, 2);
    expect(find.text('Такой главы в списке нет.', skipOffstage: false), findsOneWidget);
    await t.ensureVisible(find.byTooltip('Очистить'));
    await t.tap(find.byTooltip('Очистить'));
    await settle(t, 2);
    expect(row('глава 1'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('контраст ложится на страницы только когда включён', (t) async {
    final a = await pumpApp(
      t,
      net: net(),
      settings: {'reader_mode': 'pages', 'reader_rtl': '0', 'tip_pages': '9', 'tip_bars': '9'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'f1', 'ru', '1', pages: 2);
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/chapter/f1');
    await settle(t, 14);
    int layers() => find
        .byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              [
                BlendMode.colorBurn,
                BlendMode.colorDodge,
              ].contains((w.decoration as BoxDecoration).backgroundBlendMode),
        )
        .evaluate()
        .length;
    expect(layers(), 0);
    a.container.read(settingsProvider.notifier).set('reader_contrast', 0.5);
    await settle(t, 2);
    expect(layers(), 2);
    a.container.read(settingsProvider.notifier).set('reader_contrast', null);
    await settle(t, 2);
    expect(layers(), 0);
    expect(t.takeException(), isNull);
    await close(t);
  });
}
