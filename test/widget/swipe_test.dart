// Быстрый свайп по странице переворачивает её: раньше его забирало увеличение.
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/reader/zoom.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<PageController> open(WidgetTester t) async {
    final c = PageController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: c,
          children: [for (var i = 0; i < 3; i++) Zoom(child: Center(child: Text('Тест $i')))],
        ),
      ),
    );
    return c;
  }

  for (final ms in [60, 120, 300]) {
    testWidgets('свайп за $ms мс переворачивает страницу', (t) async {
      final c = await open(t);
      await t.timedDragFrom(const Offset(700, 300), const Offset(-500, 0), Duration(milliseconds: ms));
      await t.pumpAndSettle();
      expect(c.page, 1);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('щипок двумя пальцами по-прежнему увеличивает', (t) async {
    final c = await open(t);
    final a = await t.startGesture(const Offset(390, 300)), b = await t.startGesture(const Offset(410, 300));
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(0, -12));
      await b.moveBy(const Offset(0, 12));
      await t.pump();
    }
    await a.up();
    await b.up();
    await t.pumpAndSettle();
    final v = t.widget<InteractiveViewer>(find.byType(InteractiveViewer).first);
    expect(v.transformationController!.value.getMaxScaleOnAxis(), greaterThan(1.5));
    expect(c.page, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
