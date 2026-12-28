import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/reader/zoom.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import 'harness.dart';
import 'qa113_screen_test.dart' show chapter, fresh, net;

class _Wake extends WakelockPlusPlatformInterface {
  _Wake(this.log);
  final List<bool> log;
  @override
  bool get isMock => true;
  @override
  Future<void> toggle({required bool enable}) async => log.add(enable);
  @override
  Future<bool> get enabled async => log.lastOrNull ?? false;
}

void main() {
  setUpAll(loadFonts);
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('qds');
    customDataDir = root.path;
  });
  tearDown(() {
    customDataDir = null;
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  testWidgets('QE01 следующая глава: экран по-прежнему не гаснет', (t) async {
    final awake = <bool>[];
    final was = wakelockPlusPlatformInstance;
    wakelockPlusPlatformInstance = _Wake(awake);
    addTearDown(() => wakelockPlusPlatformInstance = was);
    final a = await pumpApp(
      t,
      net: net(),
      settings: {'reader_mode': 'pages', 'reader_rtl': '0', 'tip_pages': '9', 'tip_bars': '9'},
    );
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await chapter(db, root, 'f1', 'ru', '1', pages: 1);
      await chapter(db, root, 'f2', 'ru', '2', pages: 3);
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/chapter/f1');
    await settle(t, 14);
    final s = t.getSize(find.byType(Pages)), right = Offset(s.width * 0.93, s.height / 2);
    await t.tapAt(right);
    await settle(t, 6);
    await t.tapAt(right);
    await settle(t, 14);
    final seen = awake.last;
    await close(t);
    final before = awake.toList();
    expect(before.length, greaterThan(1), reason: 'заготовка теста');
    expect(seen, isTrue, reason: 'закрытие прежней главы погасило экран новой');
  });

  testWidgets('QE02 2000 глав: список, выбор «до этой главы», 360 и 1.6', (t) async {
    final errors = <String>[], old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
    addTearDown(() => FlutterError.onError = old);
    final a = await pumpApp(t, route: '/work/1', net: net(), settings: {'text_scale': '1.6'});
    final db = a.container.read(dbProvider);
    await live(t, () async {
      await fresh(db);
      await db.batch((b) {
        for (var n = 1; n <= 2000; n++) {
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
    FlutterError.onError = old;
    final all = find.textContaining('Показать все');
    await t.scrollUntilVisible(
      all,
      200,
      scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).first,
    );
    await t.ensureVisible(all);
    await settle(t, 2);
    t.widget<TextButton>(find.ancestor(of: all, matching: find.byType(TextButton))).onPressed!();
    await settle(t, 4);
    final inner = find.descendant(
      of: find.byType(ChaptersList, skipOffstage: false),
      matching: find.byType(ListView, skipOffstage: false),
      skipOffstage: false,
    );
    expect(inner, findsOneWidget);
    // Пальцем изнутри окна можно вернуться к началу страницы.
    final outer = t
        .state<ScrollableState>(
          find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).first,
        )
        .position;
    await t.ensureVisible(inner);
    await settle(t, 2);
    final from = outer.pixels;
    for (var i = 0; i < 6; i++) {
      await t.drag(inner, const Offset(0, 250), warnIfMissed: false);
      await settle(t, 2);
    }
    final up = outer.pixels;
    await close(t);
    FlutterError.onError = old;
    expect(errors, isEmpty);
    expect(up, lessThan(from), reason: 'палец застревает в окне глав');
  });
}
