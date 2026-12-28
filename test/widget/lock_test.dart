// Код на вход, экран сервисов и статистика чтения. Данные: Тест.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/lock.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/chapters/chapters_repository.dart';
import 'package:koeshelf/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

void main() {
  testWidgets('код: задан, закрывает экран, ошибки замедляют, верный открывает', (t) async {
    final a = await pumpApp(t, route: '/library', size: const Size(360, 740));
    final l = a.container.read(lockProvider.notifier);
    await live(t, () => l.choose('1234'));
    expect(a.container.read(settingsProvider).raw['pin'], isNot(contains('1234')));
    await settle(t, 2);
    expect(find.text('Введите код'), findsNothing);
    a.container.invalidate(lockProvider);
    await settle(t, 4);
    expect(find.text('Введите код'), findsOneWidget);
    // За замком ничего не нажать и не прочитать.
    expect(find.byType(NavigationBar), findsNothing);
    await shot(t, a, 'lock');
    expect(t.takeException(), isNull);

    Future<void> enter(String v) async {
      await t.enterText(find.byType(TextField), v);
      await t.tap(find.text('Открыть'));
      await live(t, () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await settle(t, 3);
    }

    await enter('1111');
    expect(find.text('Код не подошёл.'), findsOneWidget);
    await enter('1234');
    expect(find.text('Введите код'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.path, '/library');

    await live(t, () async {
      for (var i = 0; i < 5; i++) {
        expect(await l.check('0000'), isFalse);
      }
      expect(l.wait().inSeconds, greaterThan(20));
      expect(await l.check('1234'), isFalse, reason: 'и верный код ждёт своего срока');
    });
    await close(t);
  });

  testWidgets('забыли код: стирание снимает замок, хотя сам экран замка уже исчез', (t) async {
    final db = memoryDb(), gone = ValueNotifier(false), wiped = Completer<void>();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({'onboarded': '1', 'pin': 'c29sdA== x'})),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: ValueListenableBuilder(
            valueListenable: gone,
            builder: (_, v, _) => v
                ? const Text('Знакомство')
                : LockGate(
                    wipe: () async {
                      gone.value = true;
                      await wiped.future;
                    },
                    child: const Text('За замком'),
                  ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Забыли код?'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'удалить');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('Знакомство'), findsOneWidget);
    wiped.complete();
    for (var i = 0; i < 5; i++) {
      await live(t, () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Знакомство'), findsOneWidget);
    expect(c.read(lockProvider), isFalse);
    expect(c.read(settingsProvider).raw['pin'], isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    c.dispose();
    await live(t, db.close);
  });

  testWidgets('стирание не удалось: замок остаётся, код цел', (t) async {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({'onboarded': '1', 'pin': 'c29sdA== x'})),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: LockGate(
            wipe: () async => throw const FileSystemException('Тест: занято'),
            child: const Text('За замком'),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Забыли код?'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'удалить');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(c.read(lockProvider), isTrue);
    expect(c.read(settingsProvider).raw['pin'], isNotNull);
    expect(find.text('Забыли код?'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
    c.dispose();
    await live(t, db.close);
  });

  test('сброс с замка забирает и автоматические копии, из настроек — оставляет', () async {
    final root = Directory.systemTemp.createTempSync('koelock');
    for (final x in ['chapters', 'backups', 'моё']) {
      File('${root.path}/$x/Тест.txt').createSync(recursive: true);
    }
    List<String> left() =>
        [for (final x in root.listSync()) x.uri.pathSegments.lastWhere((s) => s.isNotEmpty)]..sort();
    await wipeFolders(root);
    expect(left(), ['backups', 'моё']);
    await wipeFolders(root, only: const ['backups']);
    expect(left(), ['моё']);
    root.deleteSync(recursive: true);
  });

  testWidgets('сервисы: всё объяснено, проверка показывает настоящий итог', (t) async {
    var down = false;
    final a = await pumpApp(
      t,
      route: '/services',
      size: const Size(360, 740),
      net: FakeAdapter((o, _) {
        if (o.uri.host != 'api.mangadex.org') return jsonBody(<Object>[]);
        return down ? jsonBody({'errors': <Object>[]}, status: 500) : jsonBody({'ok': true});
      }),
    );
    await settle(t);
    await shot(t, a, 'services');
    await t.tap(find.text('MangaDex'));
    await settle(t, 4);
    expect(find.textContaining('Каталог и главы для чтения'), findsOneWidget);
    await t.ensureVisible(find.text('Проверить').first);
    await t.tap(find.text('Проверить').first);
    await settle(t, 6);
    expect(find.textContaining('Отвечает,'), findsOneWidget);
    down = true;
    await t.tap(find.text('Проверить').first);
    await settle(t, 40);
    expect(find.textContaining('Отвечает,'), findsNothing);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('статистика: дочитанные главы видны по дням', (t) async {
    final a = await pumpApp(t, route: '/history', size: const Size(360, 740));
    final db = a.container.read(dbProvider);
    await live(t, () async {
      final repo = a.container.read(chaptersProvider);
      Chapter c(int i) =>
          Chapter(id: 'Тест-$i', workId: 1, source: 'mdx', language: 'ru', sort: i * 1.0, pages: 5);
      await repo.saveProgress(c(1), 4, 0, 5);
      await repo.saveProgress(c(2), 4, 0, 5);
      await repo.saveProgress(c(3), 1, 0, 5);
      // Перечитал ту же главу и отметил старую: в сегодняшний день они не попадают.
      await repo.saveProgress(c(1), 2, 0, 5);
      await repo.mark(c(4), true);
      expect(await db.syncValue(ChaptersRepository.readDay(DateTime.now())), '2');
    });
    await settle(t);
    await t.tap(find.text('Статистика'));
    await settle(t, 10);
    expect(find.text('глав прочитано здесь'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.text('2'), findsWidgets);
    expect(find.text('За неделю вы не дочитали ни одной главы.'), findsNothing);
    await shot(t, a, 'stats');
    expect(t.takeException(), isNull);
    await close(t);
  });
}
