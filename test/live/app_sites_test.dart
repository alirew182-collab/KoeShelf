// Живой путь читателя на настоящих экранах и настоящем движке Windows: найти сайт по имени → «Подключить» →
// каталог → карточка → глава → картинки. SITES=Senkuro,MangaLib; нужны KOESHELF_LIVE=1, SUWA_JAR и JAVA_EXE.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../widget/harness.dart';

void main() {
  final e = Platform.environment;
  final on = e['KOESHELF_LIVE'] == '1' && e['SUWA_JAR'] != null && e['JAVA_EXE'] != null;
  for (final site in (e['SITES'] ?? 'Senkuro,MangaLib').split(',')) {
    testWidgets(
      '$site: от списка сайтов до страниц главы',
      (t) async {
        HttpOverrides.global = null;
        final dir = Directory.systemTemp.createTempSync('koeshelf_app_');
        final engine = SuwayomiEngine(
          Dio(),
          root: () async => dir,
          command: [
            e['JAVA_EXE']!,
            '-Xmx512m',
            '-Dsuwayomi.tachidesk.config.server.rootDir={data}',
            '-jar',
            e['SUWA_JAR']!,
          ],
        );
        Future<void> until(String what, bool Function() ok) async {
          for (var i = 0; i < 700; i++) {
            if (ok()) return;
            await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
            await t.pump(const Duration(milliseconds: 40));
          }
          final seen = [for (final x in t.widgetList<Text>(find.byType(Text)).take(60)) x.data ?? ''];
          throw TestFailure('$what: не дождались. На экране: ${seen.join(' | ')}');
        }

        final a = await pumpApp(
          t,
          size: desktop,
          engine: engine,
          route: '/sources',
          seeded: false,
          settings: {'manga_langs': 'ru'},
        );
        final name = find.widgetWithText(ListTile, site);
        await until('поле поиска сайта', () => find.byType(TextField).evaluate().isNotEmpty);
        await t.enterText(find.byType(TextField).first, site);
        final add = find.descendant(of: name, matching: find.text('Подключить'));
        await until('кнопка «Подключить»', () => add.evaluate().isNotEmpty);
        await shot(t, a, '${site}_1');
        await t.ensureVisible(add.first);
        await t.tap(add.first);
        await until('сайт подключён', () => a.container.read(extensionsProvider).sources.isNotEmpty);
        await until('сайт отвечает', () => find.textContaining('Работает').evaluate().isNotEmpty);
        await shot(t, a, '${site}_2');
        final s = a.container.read(extensionsProvider).sources.single;
        // Часть книг на сайтах без глав или платная: берём первую, которую можно читать.
        final first = await live(t, () async {
          for (final m in (await engine.list(s.id, ExtList.popular)).items) {
            try {
              final c = (await engine.chapters(s.id, m.url, m.title)).last;
              final p = await engine.pages(s.id, (url: c.url, name: c.name, work: m.url, title: m.title));
              if (p.isNotEmpty) return m;
            } catch (_) {}
          }
          throw TestFailure('Ни у одной книги нет глав');
        });
        await t.ensureVisible(name.first);
        await t.tap(name.first);
        await until('каталог', () => find.text(first.title).evaluate().isNotEmpty);
        await settle(t, 12);
        await shot(t, a, '${site}_3');
        await t.tap(find.text(first.title).first);
        final read = find.widgetWithText(FilledButton, 'Читать');
        await until(
          'карточка с главами',
          () => find.byType(GridView).evaluate().isEmpty && read.evaluate().isNotEmpty,
        );
        await settle(t, 12);
        await shot(t, a, '${site}_4');
        await t.tap(read.first);
        await until('читалка', () => find.byType(ReaderScreen).evaluate().isNotEmpty);
        final pages = find.descendant(of: find.byType(ReaderScreen), matching: find.byType(RawImage));
        bool drawn() => t.widgetList<RawImage>(pages).any((x) => (x.image?.width ?? 0) > 300);
        await until('картинка страницы', drawn);
        await settle(t, 12);
        await shot(t, a, '${site}_5');
        // Файл сайта пропал: он возвращается сам.
        await live(t, () async {
          await engine.remove(s.pkg);
          expect((await a.container.read(extensionsProvider).list(s.id, ExtList.popular)).items, isNotEmpty);
        });
        await t.runAsync(engine.close);
        await close(t);
        await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
        try {
          dir.deleteSync(recursive: true);
        } on FileSystemException catch (_) {}
      },
      skip: !on,
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
