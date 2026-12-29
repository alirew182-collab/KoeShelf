// Чтение вдвоём: друг подключает те же сайты и видит ту же главу; сайт с проверкой уступает место другому. Данные: Тест.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import '../helpers.dart';
import 'harness.dart';

const _sites = [
  ExtSource('11', 'Тест источник', 'ru'),
  ExtSource('12', 'Тест второй', 'ru'),
  ExtSource('13', 'Тест взрослый', 'ru', adult: true),
];

class _Page implements RoomTarget {
  _Page(this.id);
  final String id;
  int page = 0;
  @override
  Map<String, Object?> get content => {'type': 'chapter', 'id': id, 'title': 'Тест глава'};
  @override
  Map<String, Object?> get position => {'page': page, 'part': 0};
  @override
  String get spot => 'Тест';
  @override
  Future<void> goTo(Map<String, dynamic> pos, double ago) async {}
}

/// Ведущий с тремя сайтами, один из них 18+.
Future<(ProviderContainer, RoomClient)> _leader(WidgetTester t) async {
  final db = memoryDb();
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      settingsProvider.overrideWith(() => SettingsNotifier({'room_name': 'Тест ведущий'})),
      extensionEngineProvider.overrideWithValue(FakeEngine(sources: _sites)),
    ],
  );
  await live(t, () async {
    for (final s in _sites) {
      await c.read(extensionsProvider).install('test.${s.id}');
    }
  });
  return (c, c.read(roomProvider));
}

void main() {
  Future<void> until(WidgetTester t, bool Function() ok) async {
    for (var i = 0; i < 80 && !ok(); i++) {
      await live(t, () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(ok(), isTrue);
  }

  for (final size in [phone, desktop]) {
    testWidgets('друг соглашается: сайты подключены, та же глава и страница, ${size.width}', (t) async {
      HttpOverrides.global = null;
      final (c, host) = await _leader(t);
      final e = FakeEngine(sources: _sites);
      final a = await pumpApp(t, size: size, engine: e, settings: {'room_name': 'Тест друг'});
      final me = a.container.read(roomProvider);
      final link = Uri(
        scheme: 'ext',
        host: '11',
        path: '/chapter',
        queryParameters: {'c': '/ch/a:b/1?x=1', 'm': '/manga/1', 'l': 'ru', 'n': 'Тест источник'},
      );
      final page = _Page('$link');
      await live(t, () async {
        await host.create(title: 'Тест', kind: 'read');
        host.attach(page);
      });
      await until(t, () => host.sources.length == 2);
      expect(host.sources.map((s) => s.name), isNot(contains('Тест взрослый')));
      await live(t, () => me.join(host.invite));
      await until(t, () => find.text('Подключить те же сайты?').evaluate().isNotEmpty);
      await settle(t, 3);
      expect(find.text('Отсюда читает Тест ведущий. С ними главы откроются и у вас.'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNWidgets(2));
      expect(e.installed, isEmpty, reason: 'без согласия ничего не ставится');
      await shot(t, a, 'same_sites_${size.width.round()}');
      await t.tap(find.text('Подключить'));
      await until(t, () => find.byType(ReaderScreen).evaluate().isNotEmpty);
      expect(e.installed, {'11', '12'});
      await until(t, () => me.target != null);
      page.page = 1;
      await until(t, () => (me.target!.position!['page']! as num) == 1);
      expect(t.takeException(), isNull);
      await live(t, () async {
        await me.leave();
        await host.leave();
      });
      c.dispose();
      await close(t);
    });
  }

  testWidgets('отказ: второй раз не спрашиваем, кнопка остаётся в комнате', (t) async {
    HttpOverrides.global = null;
    final (c, host) = await _leader(t);
    final e = FakeEngine(sources: _sites);
    final a = await pumpApp(t, size: desktop, engine: e, settings: {'room_name': 'Тест друг'});
    final me = a.container.read(roomProvider);
    await live(t, () => host.create(title: 'Тест', kind: 'read'));
    await until(t, () => host.sources.length == 2);
    await live(t, () => me.join(host.invite));
    await until(t, () => find.text('Не сейчас').evaluate().isNotEmpty);
    await settle(t, 3);
    await t.tap(find.text('Не сейчас'));
    await settle(t);
    expect(e.installed, isEmpty);
    me.offered.add(null);
    await settle(t);
    expect(find.text('Подключить те же сайты?'), findsNothing);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/room');
    await settle(t);
    await shot(t, a, 'same_sites_room');
    await t.ensureVisible(find.text('Подключить те же сайты: 2'));
    await t.tap(find.text('Подключить те же сайты: 2'));
    await settle(t);
    await t.tap(find.text('Подключить'));
    await until(t, () => e.installed.length == 2);
    await settle(t);
    expect(find.text('Подключить те же сайты: 2'), findsNothing);
    // Другой ведущий: сайты прежнего за ним не остаются.
    host.send({'t': 'role', 'id': me.me});
    await until(t, () => me.isHost && host.sources.length == 2);
    await live(t, () async {
      await me.leave();
      await host.leave();
    });
    c.dispose();
    await close(t);
  });

  testWidgets('сайт просит проверку: первым предлагаем другой сайт', (t) async {
    final e = _Asking();
    final a = await pumpApp(t, engine: e, route: '/');
    await live(t, () async {
      for (final id in ['11', '12']) {
        await a.container.read(extensionsProvider).install('test.$id');
      }
    });
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/source/11');
    await settle(t);
    expect(find.text('Этот сайт просит проверку'), findsOneWidget);
    await shot(t, a, 'asks_check');
    await t.tap(find.text('Выбрать другой сайт'));
    await settle(t);
    expect(GoRouter.of(t.element(find.byType(Scaffold).first)).state.uri.path, '/manga');
    await close(t);
  });

  test('сайт с проверкой не бывает «открывался у нас»', () {
    const p = 'eu.kanade.tachiyomi.extension.';
    for (final x in ['ru.comx', 'ru.webofcomics', 'en.manganelo', 'all.mangafire']) {
      expect((asksCheck('$p$x'), proven('$p$x')), (true, false));
    }
    expect(asksCheck('${p}ru.desu'), isFalse);
  });
}

class _Asking extends FakeEngine {
  _Asking()
    : super(
        sources: const [
          ExtSource('11', 'Тест источник', 'ru', home: 'https://a.test'),
          ExtSource('12', 'Тест второй', 'ru'),
        ],
      );
  @override
  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) async => source == '11'
      ? throw extError('check', '')
      : await super.list(source, mode, page: page, query: query, filters: filters);
}
