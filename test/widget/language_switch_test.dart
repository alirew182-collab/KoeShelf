import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/i18n.dart';
import 'package:koeshelf/features/extensions/languages.dart';

import 'harness.dart';

void main() {
  tearDown(() => loadLanguage('ru'));

  testWidgets('смена языка: у каждого свой набор сайтов, полка и история на месте', (t) async {
    final a = await pumpApp(t, route: '/settings', settings: {'locale': 'ru', langsKey: 'ru'});
    Map<String, String> raw() => a.container.read(settingsProvider).raw;
    final db = a.container.read(dbProvider);
    Future<List<int>> counts() async => (await live(t, () async {
      final n = <int>[];
      for (final x in [
        'library_entries',
        'watch_history',
        'reading_progress',
        'bookmarks',
        'chapter_progress',
      ]) {
        n.add((await db.customSelect('select count(*) n from $x').getSingle()).read<int>('n'));
      }
      return n;
    }));
    final before = await counts();
    expect(before.any((n) => n > 0), isTrue, reason: 'есть что терять: $before');

    await t.tap(find.text('English'));
    await settle(t, 30);
    expect(isEn, isTrue);
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Настройки'), findsNothing);
    expect(raw()[langsKey], isNull, reason: 'русские сайты не видны в английском режиме');
    expect(await counts(), before);

    await live(t, () => a.container.read(settingsProvider.notifier).set(langsKey, 'en'));
    await t.tap(find.text('Русский'));
    await settle(t, 30);
    expect(find.text('Настройки'), findsWidgets);
    expect(raw()[langsKey], 'ru');
    expect(await counts(), before);

    await t.tap(find.text('English'));
    await settle(t, 30);
    expect(raw()[langsKey], 'en');
    await close(t);
  });
}
