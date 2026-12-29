// Все разделы: 360 точек, текст 1.6, оба языка; большие списки.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/sources/browser_tabs.dart';
import 'package:koeshelf/features/sources/web_player.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _ai = {'ai_url': 'http://127.0.0.1:9/v1', 'ai_model': 'Test'};

void main() {
  for (final l in ['ru', 'en']) {
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      for (final r in [
        '/',
        '/library',
        '/catalog',
        '/search',
        '/work/{id}',
        '/channel/$channelId',
        '/advise',
        '/rooms/local',
        '/room',
        '/review',
        '/watch/testvideo00',
        '/anime/{id}',
        '/web',
        '/bookmarks',
        '/listen',
        '/voices',
        '/play',
        '/reading',
        '/settings',
        '/downloads',
        '/history',
        '/studio',
        '/guides',
        '/channels',
        '/rooms',
      ]) {
        testWidgets('QCS $l ${size.width.toInt()} $r', (t) async {
          if (l == 'en') setLang('en', File('assets/i18n/en.json').readAsStringSync());
          addTearDown(() => setLang('ru'));
          final errors = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
          final a = await pumpApp(
            t,
            size: size,
            route: r,
            settings: {..._ai, 'text_scale': '1.6', 'locale': l},
          );
          await settle(t, 6);
          // Пролистываем до конца: переполнение бывает и ниже первого экрана.
          for (var i = 0; i < 8; i++) {
            final s = find
                .byType(Scrollable)
                .evaluate()
                .map((e) => (e as StatefulElement).state as ScrollableState)
                .where(
                  (s) =>
                      s.axisDirection == AxisDirection.down &&
                      s.position.hasContentDimensions &&
                      s.position.maxScrollExtent > 0,
                );
            if (s.isEmpty) break;
            for (final x in s.toList()) {
              x.position.jumpTo((x.position.pixels + 300).clamp(0, x.position.maxScrollExtent));
            }
            await settle(t, 1);
          }
          final ru = l == 'en'
              ? {for (final x in find.byType(RichText).evaluate()) (x.widget as RichText).text.toPlainText()}
                    .where((s) => RegExp('[а-яё]', caseSensitive: false).hasMatch(s) && !s.contains('Тест'))
                    .toList()
              : const <String>[];
          await shot(t, a, 'qcs_${l}_${size.width.toInt()}_${r.replaceAll(RegExp(r'\W'), '_')}');
          await close(t);
          FlutterError.onError = old;
          // ignore: avoid_print
          if (ru.isNotEmpty) print('QCS-RU $r $ru');
          expect(errors.toSet(), isEmpty, reason: r);
        });
      }
    }
  }

  testWidgets('QCL 2000 глав: «Показать все» не строит все строки сразу', (t) async {
    final a = await pumpApp(t, route: '/work/1', settings: _ai);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      for (final l in ['ru', 'en']) {
        await db.setSyncValue('chapters:1:$l', '${DateTime.now().millisecondsSinceEpoch}');
      }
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
    await settle(t, 12);
    final b = find.textContaining('2000');
    // ignore: avoid_print
    print('QCL ${b.evaluate().map((e) => (e.widget as dynamic).toString()).take(5)}');
    final all = find.textContaining('Показать все');
    await t.scrollUntilVisible(all, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(all);
    await settle(t, 2);
    final w = Stopwatch()..start();
    await t.tap(all);
    await t.pump();
    final ms = w.elapsedMilliseconds;
    final n = find.byType(ListTile, skipOffstage: false).evaluate().length;
    // ignore: avoid_print
    print('QCL кадр $ms мс, строк построено $n');
    await close(t);
    expect(n, lessThan(300));
  });

  testWidgets('QCB новая ссылка не закрывает другие вкладки того же сайта', (t) async {
    final a = await pumpApp(t, seeded: false);
    final db = a.container.read(dbProvider);
    await live(
      t,
      () => db.setSyncValue(
        'web_tabs',
        '{"at":0,"tabs":[{"url":"https://a.test/1","title":"Тест 1"},{"url":"https://a.test/2","title":"Тест 2"},{"url":"https://a.test/3","title":"Тест 3"}]}',
      ),
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: const MaterialApp(
          home: BrowserScreen(query: '', source: 'web', url: 'https://a.test/4'),
        ),
      ),
    );
    await settle(t, 6);
    final n = t.state<BrowserScreenState>(find.byType(BrowserScreen)).tabs.length;
    // Прежние вкладки молчат, пока их не откроют: иначе в них незаметно заиграет видео.
    final loaded = find.byType(WebPlayerScreen, skipOffstage: false).evaluate().length;
    await close(t);
    expect(n, greaterThanOrEqualTo(3));
    expect(loaded, 1);
  });
}
