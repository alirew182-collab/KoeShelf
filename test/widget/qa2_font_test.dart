import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/language.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/home/home_screen.dart';
import 'package:koeshelf/features/spaces/spaces.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

import '../unit/reader_test.dart' show png, zip;
import 'harness.dart';

void main() {
  setUpAll(() async {
    await loadFonts();
    initPlayer();
  });
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('koeqbw');
    customDataDir = '${dir.path}/data';
  });
  tearDown(() {
    customDataDir = null;
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// Все ошибки построения, а не только первая.
  Future<List<String>> errors(Future<void> Function() f) async {
    final out = <String>[], old = FlutterError.onError;
    FlutterError.onError = (d) {
      final l = '${d.exceptionAsString()}'.split('\n').first;
      final where = RegExp(r'(\w+_?\w*\.dart:\d+)').firstMatch(d.toString())?[1];
      out.add('$l @ $where');
    };
    try {
      await f();
    } finally {
      FlutterError.onError = old;
    }
    return out.toSet().toList();
  }

  Set<String> russian(WidgetTester t) {
    final cy = RegExp('[А-Яа-яЁё]');
    final out = <String>{};
    void add(String? s) {
      if (s == null || !cy.hasMatch(s) || s.contains('Тест') || s.contains('Экшен') || s.contains('Мурим'))
        return;
      out.add(s.length > 90 ? s.substring(0, 90) : s);
    }

    for (final w in t.allWidgets) {
      if (w is RichText) add(w.text.toPlainText());
      if (w is Tooltip) add(w.message);
      if (w is Semantics) add(w.properties.label);
      if (w is TextField) add(w.decoration?.hintText ?? w.decoration?.labelText);
    }
    return out;
  }

  // Самый крупный текст на узком экране: ни один раздел не должен обрезать подписи.
  const routes = [
    '/',
    '/catalog',
    '/anime',
    '/library',
    '/rooms',
    '/rooms/local',
    '/studio',
    '/settings',
    '/voices',
    '/dubs',
    '/channels',
    '/downloads',
    '/search',
    '/advise',
    '/listen',
    '/sites',
    '/notifications',
    '/review',
    '/history',
    '/bookmarks',
    '/subscriptions',
    '/work/{id}',
    '/channel/$channelId',
    'space',
    'space/settings',
    'project',
    'cbz',
    'txt',
    'txt-paged',
  ];

  for (final lang in ['ru']) {
    for (final scale in ['1.5']) {
      testWidgets('Б $lang, текст $scale × системный 1.3, ширина 360', (t) async {
        if (lang == 'en') {
          await t.runAsync(() => loadLanguage('en'));
          addTearDown(() => loadLanguage('ru'));
        }
        t.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final bad = <String, Object>{}, ru = <String, Object>{};
        for (final r in routes) {
          final e = await errors(() async {
            final own = !r.startsWith('/');
            final a = await pumpApp(
              t,
              route: own ? '/' : r,
              size: phone,
              settings: {
                'text_scale': scale,
                'locale': lang,
                if (r == 'txt-paged' || r == 'cbz') 'reader_mode': 'scroll',
              },
            );
            final db = a.container.read(dbProvider);
            if (own) {
              var to = '';
              if (r.startsWith('space')) {
                final hub = a.container.read(spacesProvider);
                final s = await live(
                  t,
                  () => hub.create(
                    name: 'Тест: клуб любителей очень длинных названий',
                    myName: 'Тест',
                    relays: [],
                  ),
                );
                to = r == 'space' ? '/space/${s.id}' : '/space/${s.id}/settings';
              } else if (r == 'project') {
                final d = Dub();
                for (var i = 1; i <= 4; i++) {
                  d.lines.add(Line(id: i, start: i * 3000, text: 'Тест: реплика $i ' * 8));
                }
                to =
                    '/studio/${await live(t, () => a.container.read(studioProvider).create('Тест: проект', dub: d))}';
              } else {
                final kind = r == 'cbz' ? 'cbz' : 'epub';
                final f = File('${dir.path}/b.${r == 'cbz' ? 'cbz' : 'txt'}')
                  ..writeAsBytesSync(
                    r == 'cbz'
                        ? zip({for (var i = 1; i <= 5; i++) '$i.png': png})
                        : utf8.encode('Тест. ' * 900),
                  );
                final id = await live(
                  t,
                  () => db
                      .into(db.localMedia)
                      .insert(
                        LocalMediaCompanion.insert(
                          path: f.path,
                          title: 'Тестовая книга с длинным названием',
                          kind: kind,
                          workId: Value(a.workId),
                          chapter: const Value(1),
                        ),
                      ),
                );
                to = '/read/$id';
              }
              t.element(find.byType(HomeScreen)).push(to);
              await settle(t, 20);
            }
            await settle(t, 6);
            if (lang == 'en') ru[r] = russian(t);
            // Прокрутка вниз: нижняя часть экрана тоже должна строиться без ошибок.
            final sc = find.byType(Scrollable);
            for (var i = 0; i < 4 && sc.evaluate().isNotEmpty; i++) {
              await t.dragFrom(const Offset(180, 560), const Offset(0, -420));
              await settle(t, 2);
              if (lang == 'en') (ru[r]! as Set<String>).addAll(russian(t));
            }
            await shot(t, a, 'qa2-$lang-$scale-${r.replaceAll(RegExp(r'\W'), '_')}');
            await close(t);
          });
          if (e.isNotEmpty) bad[r] = e;
        }
        for (final x in bad.entries) {
          debugPrint('БАГ $lang $scale ${x.key}: ${x.value}');
        }
        for (final x in ru.entries) {
          if ((x.value as Set).isNotEmpty) debugPrint('РУС $scale ${x.key}: ${x.value}');
        }
        expect(bad, isEmpty);
      }, timeout: const Timeout(Duration(minutes: 8)));
    }
  }
}
