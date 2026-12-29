import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/language.dart';
import 'package:material_ui/material_ui.dart' show Text;

import 'harness.dart';

/// Каждый экран на каждом размере: переполнение или исключение роняет тест.
void main() {
  setUpAll(loadFonts);
  const routes = {
    'home': '/',
    'dubs': '/dubs',
    'animes': '/anime',
    'manga': '/manga',
    'catalog': '/catalog',
    'search': '/search?q=Башня',
    'work': '/work/{id}',
    'channels': '/channels',
    'channel': '/channel/$channelId',
    'library': '/library',
    'subscriptions': '/subscriptions',
    'history': '/history',
    'downloads': '/downloads',
    'notifications': '/notifications',
    'settings': '/settings',
    'review': '/review',
    'watch': '/watch/testvideo00',
    'more': '/more',
    'anime': '/anime/testanime',
    'rooms': '/rooms',
    'studio': '/studio',
    'guides': '/guides',
    'guide': '/guides/export',
    'listen': '/listen',
    'bookmarks': '/bookmarks',
    'sites': '/sites',
    'services': '/services',
    'access': '/access',
    'together': '/rooms/local',
    'voices': '/voices',
    'sources': '/sources',
  };
  const sizes = {'phone': phone, 'landscape': landscape, 'tablet': tablet, 'desktop': desktop};
  for (final r in routes.entries) {
    for (final s in sizes.entries) {
      testWidgets('${r.key} · ${s.key}', (t) async {
        final a = await pumpApp(t, size: s.value, route: r.value);
        expect(t.takeException(), isNull);
        await shot(t, a, '${r.key}-${s.key}');
        await close(t);
      });
    }
  }
  for (final r in routes.entries) {
    testWidgets('${r.key} · крупный шрифт', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final a = await pumpApp(t, size: const Size(360, 780), route: r.value);
      expect(t.takeException(), isNull);
      await shot(t, a, '${r.key}-large');
      await close(t);
    });
    testWidgets('${r.key} · English', (t) async {
      await t.runAsync(() => loadLanguage('en'));
      addTearDown(() => loadLanguage('ru'));
      await pumpApp(t, route: r.value, settings: {'locale': 'en'});
      expect(t.takeException(), isNull);
      // Подписи берутся из en.json: русских среди них быть не должно. Названия каталога помечены «Тест».
      final left = [
        for (final w in t.widgetList<Text>(find.byType(Text)))
          if (w.data case final String d
              when RegExp('[а-яё]', caseSensitive: false).hasMatch(d) && !d.contains('Тест'))
            d,
      ];
      expect(left.where((d) => !{'Русский', 'Т', 'Language · Язык'}.contains(d)), isEmpty);
      await close(t);
    });
  }
}
