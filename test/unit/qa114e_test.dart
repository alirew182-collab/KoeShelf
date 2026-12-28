// Приёмка src114e: slot, rejoin, отмена. Данные: Тест.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/speech/page_pixels.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('QG01 slot: полоса не вывернута, и плашка в неё ставится', () {
    final r = Random(1);
    var bad = 0, inside = 0;
    String? first;
    for (var i = 0; i < 20000; i++) {
      final k = .3 + r.nextDouble(),
          own = Rect.fromLTWH(r.nextInt(500) * 1.0, 30.0 + r.nextInt(100), 80, 20.0 + r.nextInt(180));
      final near = [
        Rect.fromLTWH(own.left, own.top - 18 - r.nextInt(9), 80, 18),
        Rect.fromLTWH(own.left, own.bottom + r.nextInt(9), 80, 18),
      ];
      const page = Size(1500, 2000);
      final b = noteBox(own, k, page);
      final (top, bottom) = slot(b, own, near, k, page.height);
      if (bottom < top) inside++;
      final h = max(min(b.height, bottom - top), 16.35);
      if (h <= bottom - top) {
        try {
          noteTop(b.center.dy, h, top, bottom, page.height);
        } catch (e) {
          bad++;
          first ??= '$own $near k=$k: $e';
        }
      }
    }
    print('QG01 вывернуто $inside, исключений $bad из 20000; $first');
    expect((inside, bad), (0, 0));
  });
  test('QG02 slot: вложенные, совпавшие, пустые', () {
    const own = Rect.fromLTWH(100, 100, 100, 50);
    for (final o in const [
      own,
      Rect.zero,
      Rect.fromLTWH(120, 110, 20, 10),
      Rect.fromLTWH(50, 50, 300, 300),
      Rect.fromLTWH(100, 150, 100, 50),
      Rect.fromLTWH(150, 125, 0, 0),
    ]) {
      final (t, b) = slot(own, own, [o], 1, 1000);
      print('QG02 $o → $t..$b');
      expect(t <= own.center.dy && b >= own.center.dy, isTrue);
    }
  });
  for (final seed in [1, 2, 3]) {
    testWidgets('QG03 страница с облачками вплотную рисуется, набор $seed', (t) async {
      final r = Random(seed);
      final b = <Bubble>[];
      var y = 6.0;
      for (var i = 0; i < 9; i++) {
        final h = 30.0 + r.nextInt(120);
        b.add(Bubble(100.0 + r.nextInt(40), y, 200, h, 'ТЕСТ $i'));
        y += h + r.nextInt(6);
      }
      final d = ScreenTranslator(
        ask: (l, _) async => {for (final k in l.keys) k: 'Да $k'},
        count: 1,
        key: 'Тест',
        to: 'ru',
        load: (_) async => TranslatePart([for (final x in b) x.text], bubbles: b),
      );
      await t.runAsync(() => d.page(0));
      var bad = 0;
      Object? e;
      for (final w in [311.0, 360.0, 377.0, 402.3, 411.4, 533.7, 700.0]) {
        await t.pumpWidget(
          MaterialApp(
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: w,
                height: w * 1.3,
                child: TranslatedPage(
                  d,
                  0,
                  key: ValueKey(w),
                  size: () => const Size(1000, 1300),
                  child: const SizedBox.expand(key: ValueKey('pic')),
                ),
              ),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 50));
        final el = t.element(find.byKey(const ValueKey('pic')));
        PictureShown().dispatch(el);
        await t.pump(const Duration(milliseconds: 400));
        Object? x;
        while ((x = t.takeException()) != null) {
          bad++;
          e ??= x;
        }
        print(
          'QG03 $w плашек ${find.byType(DecoratedBox).evaluate().length}, сломано ${find.byType(ErrorWidget).evaluate().length}',
        );
      }
      d.dispose();
      print('QG03 набор $seed: исключений $bad; $e');
      expect(bad, 0);
    });
  }
  test('QG04 rejoin: ничего не теряет и не зацикливается', () {
    final r = Random(3);
    for (var i = 0; i < 400; i++) {
      final g = [
        for (var j = 0; j < 12; j++)
          [OcrLine(r.nextInt(60) * 1.0, r.nextInt(80) * 1.0, r.nextInt(4) * 30.0, r.nextInt(4) * 8.0, 'л$j')],
      ];
      for (final yes in [true, false]) {
        final out = rejoin(g, (_, _) => yes);
        expect(out.expand((x) => x).map((x) => x.text).toSet().length, 12);
        expect(out.expand((x) => x).length, 12);
        if (!yes) expect(out.length, 12);
      }
    }
  });
  test('QG05 rejoin: совпавшие и вложенные не склеиваются, соседние внахлёст — да', () {
    int n(OcrLine a, OcrLine b) => rejoin([
      [a],
      [b],
    ], (_, _) => true).length;
    print(
      'QG05 совпавшие ${n(const OcrLine(0, 0, 100, 20, 'а'), const OcrLine(0, 0, 100, 20, 'б'))}'
      ', вложенная ${n(const OcrLine(0, 0, 100, 40, 'а'), const OcrLine(10, 20, 60, 17, 'б'))}'
      ', внахлёст ${n(const OcrLine(0, 0, 100, 20, 'а'), const OcrLine(0, 15, 100, 20, 'б'))}'
      ', пустая ${n(const OcrLine(0, 0, 100, 20, 'а'), const OcrLine(0, 25, 0, 0, 'б'))}',
    );
  });
}
