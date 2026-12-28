import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/ai/advise_screen.dart';
import 'package:koeshelf/features/player/resume.dart';
import 'package:koeshelf/features/sources/web_player.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

const _desk = Size(1280, 860);

void main() {
  for (final (name, size) in [('телефон', phone), ('компьютер', _desk)]) {
    testWidgets('браузер: свой сайт добавляется и убирается, $name', (t) async {
      final a = await pumpApp(t, route: '/sites', size: size, seeded: false);
      expect(find.text('Открыть браузер'), findsOneWidget);
      await shot(t, a, 'browser_$name');
      await t.tap(find.text('Добавить сайт'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, 'test.example.ru');
      await t.tap(find.text('Добавить'));
      await settle(t);
      expect(a.container.read(settingsProvider).customSources.single['url'], 'https://test.example.ru');
      final x = find.byTooltip('Настроить сайт');
      await t.scrollUntilVisible(x, 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(x);
      await settle(t);
      await t.tap(x);
      await settle(t);
      await t.tap(find.text('Убрать сайт'));
      await settle(t);
      expect(a.container.read(settingsProvider).customSources, isEmpty);
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  for (final (text, url) in [
    ('ru.wikipedia.org', 'https://ru.wikipedia.org'),
    ('манхва про башню', 'https://www.google.com/search?q='),
  ]) {
    testWidgets('строка браузера открывает «$text»', (t) async {
      await pumpApp(t, route: '/sites', size: _desk, seeded: false);
      await t.enterText(find.byType(TextField), text);
      await t.testTextInput.receiveAction(TextInputAction.search);
      await settle(t);
      expect(t.widget<WebPlayerScreen>(find.byType(WebPlayerScreen)).url, startsWith(url));
      await close(t);
    });
  }

  testWidgets('главная показывает, откуда продолжить, и умеет забыть', (t) async {
    final a = await pumpApp(t, size: _desk);
    final db = a.container.read(dbProvider);
    await live(t, () async {
      final id = await db
          .into(db.localMedia)
          .insert(LocalMediaCompanion.insert(path: 'C:/нет.mp4', title: 'Тест: свой фильм', kind: 'video'));
      await db
          .into(db.playbackProgress)
          .insert(
            PlaybackProgressCompanion.insert(
              mediaKey: 'file:$id',
              positionSec: 754,
              durationSec: const Value(1500),
              updatedAt: Value(DateTime.now().add(const Duration(minutes: 1))),
            ),
          );
    });
    await settle(t);
    expect(find.textContaining('с 12:34'), findsNWidgets(2), reason: 'большая карточка и строка списка');
    await shot(t, a, 'resume');
    final card = find.ancestor(of: find.text('Тест: свой фильм'), matching: find.byType(ResumeCard));
    await t.tap(find.descendant(of: card, matching: find.byTooltip('Убрать из списка')));
    await settle(t);
    expect(find.textContaining('с 12:34'), findsNothing);
    await close(t);
  });

  testWidgets('советы: без ключа — по жанрам, с ключом — проверенные', (t) async {
    final a = await pumpApp(t, route: '/advise', size: _desk);
    expect(find.text('Подключить'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Башня');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t, 20);
    expect(find.byType(AdviseScreen), findsOneWidget);
    expect(find.text('Подходит по названию или жанру'), findsWidgets);
    await shot(t, a, 'advise');
    await close(t);
  });

  testWidgets('советы нейросети, которых нет в каталоге, не показываются', (t) async {
    final a = await pumpApp(
      t,
      route: '/advise',
      size: _desk,
      settings: {'ai_key': 'тест', 'ai_on': '1'},
      net: FakeAdapter((o, _) {
        if (o.uri.path.endsWith('/chat/completions')) {
          return jsonBody({
            'choices': [
              {
                'message': {
                  'content':
                      '{"items":[{"titles":["Тест: Академия теней"],"kind":"manhwa","why":"тестовая причина"},'
                      '{"titles":["Выдумка"],"kind":"manga","why":"не должно появиться"}]}',
                },
              },
            ],
          });
        }
        return jsonBody({
          'data': o.uri.host.contains('mangadex') ? <Object>[] : {'mangas': <Object>[], 'animes': <Object>[]},
        });
      }),
    );
    await t.enterText(find.byType(TextField), 'про академию');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t, 30);
    for (var i = 0; i < 10 && find.text('тестовая причина').evaluate().isEmpty; i++) {
      await t.pump(const Duration(seconds: 1));
      await settle(t, 4);
    }
    expect(find.text('тестовая причина'), findsOneWidget);
    await settle(t, 20);
    expect(find.text('не должно появиться'), findsNothing);
    await shot(t, a, 'advise_ai');
    await close(t);
  });
}
