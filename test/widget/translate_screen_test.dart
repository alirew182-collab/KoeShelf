import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/sources/sites_screen.dart';
import 'package:koeshelf/features/sources/web_reader.dart';
import 'package:koeshelf/features/sources/web_reads.dart';
import 'package:koeshelf/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

const _ai = {'ai_url': 'http://localhost/v1', 'ai_on': '1'};

/// Нейросеть-заглушка: к каждой строке добавляет «Перевод».
FakeAdapter _net() => FakeAdapter((o, body) {
  final m = (jsonDecode(body) as Map)['messages'] as List;
  final lines = jsonDecode((m.last as Map)['content'] as String) as Map;
  return jsonBody({
    'choices': [
      {
        'message': {
          'content': jsonEncode({
            'items': [
              for (final e in lines.entries) {'n': int.parse('${e.key}'), 't': 'Перевод: ${e.value}'},
            ],
          }),
        },
      },
    ],
  });
});

void main() {
  setUpAll(loadFonts);

  testWidgets('карточка предлагает читать с переводом, когда русских глав не хватает', (t) async {
    final a = await pumpApp(t, route: '/work/1', settings: _ai);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      final now = DateTime.now();
      for (final l in ['ru', 'en']) {
        await db.setSyncValue('chapters:1:$l', '${now.millisecondsSinceEpoch}');
      }
      for (final (l, n) in [('en', 1), ('en', 2), ('ru', 2)]) {
        await db
            .into(db.chapters)
            .insert(
              ChaptersCompanion.insert(
                id: 'mdx:$l$n',
                workId: 1,
                source: 'mdx',
                language: l,
                number: Value('$n'),
                sort: Value(n.toDouble()),
                pages: const Value(3),
              ),
            );
      }
    });
    await settle(t, 12);
    expect(find.text('Читать с переводом'), findsOneWidget);
    await shot(t, a, 'tr_card');
    await t.scrollUntilVisible(
      find.textContaining('с переводом ·'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('с переводом ·'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t);
  });

  for (final scale in ['1', '1.6']) {
    testWidgets('сайты для чтения открываются с телефона, текст $scale', (t) async {
      final a = await pumpApp(t, route: '/reading', settings: {'text_scale': scale});
      final db = a.container.read(dbProvider);
      await live(t, () => saveWebRead(db, WebRead('https://a.ru/1', 'Тест: глава 1', 0.4, DateTime.now())));
      await settle(t);
      expect(find.text('Продолжить чтение'), findsOneWidget);
      expect(find.text('Тест: глава 1'), findsOneWidget);
      await shot(t, a, 'tr_sites$scale');
      expect(find.text('YouTube'), findsNothing);
      final list = find.descendant(of: find.byType(SitesScreen), matching: find.byType(ListView)).first;
      for (var i = 0; i < 20 && find.text('Author.Today').hitTestable().evaluate().isEmpty; i++) {
        await t.drag(list, const Offset(0, -200));
        await settle(t, 2);
      }
      await shot(t, a, 'tr_list$scale');
      expect(find.text('Author.Today').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('английская страница сайта переводится на месте и помнится', (t) async {
    final a = await pumpApp(t, settings: _ai, seeded: false, net: _net());
    final article = WebArticle(
      'https://a.example/1',
      'Test chapter 1',
      [for (var i = 0; i < 12; i++) WebBlock('p', 'The hero opened door number $i and went inside quietly.')],
      null,
      null,
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: a.key,
        child: UncontrolledProviderScope(
          container: a.container,
          child: MaterialApp(
            theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
            home: WebReaderScreen(article, load: (_) async => null),
          ),
        ),
      ),
    );
    await settle(t);
    expect(find.text('Перевести'), findsOneWidget);
    await t.tap(find.text('Перевести'));
    await settle(t);
    expect(find.textContaining('Текст этой и следующих страниц уйдёт'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Перевести'));
    for (var i = 0; i < 60 && find.textContaining('Перевод: The hero').evaluate().isEmpty; i++) {
      await settle(t, 1);
    }
    expect(find.textContaining('Перевод: The hero', findRichText: true), findsWidgets);
    await shot(t, a, 'tr_web');
    await t.tap(find.text('Оригинал'));
    await settle(t);
    expect(find.textContaining('Перевод: The hero', findRichText: true), findsNothing);
    await close(t);
    final v = await live(t, () => a.container.read(dbProvider).syncValue('web_reads'));
    expect(v, contains('a.example'));
    expect(t.takeException(), isNull);
  });
}
