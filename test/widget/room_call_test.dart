// Комната на экране: роли, наблюдатель, разговор и свой посредник для звука. Данные: Тест.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/spaces/together_screen.dart';
import 'package:koeshelf/features/settings/settings_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'harness.dart';

void main() {
  testWidgets('создатель отдаёт управление и возвращает; наблюдатель видит, почему нельзя говорить', (
    t,
  ) async {
    HttpOverrides.global = null;
    final a = await pumpApp(t, settings: {'room_name': 'Тест создатель'});
    final me = a.container.read(roomProvider);
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({'room_name': 'Тест друг'})),
      ],
    );
    final friend = c.read(roomProvider);
    Future<void> until(bool Function() ok) => live(t, () async {
      for (var i = 0; i < 60 && !ok(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(ok(), isTrue);
    });
    await live(t, () async {
      await me.create(title: 'Тест', kind: 'read', chat: true);
      await friend.join(me.invite);
    });
    await until(() => me.members.length == 2);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/room');
    await settle(t);
    expect(find.byType(RoomScreen), findsOneWidget);
    expect(find.text('Говорить голосом'), findsOneWidget);
    expect(find.text('Управляете вы'), findsOneWidget);
    await shot(t, a, 'room_host');

    // Разговор начинается только после объяснения; отказ ничего не включает.
    await t.ensureVisible(find.text('Говорить голосом'));
    await t.tap(find.text('Говорить голосом'));
    await settle(t);
    expect(find.textContaining('разговор не записывает'), findsOneWidget);
    await t.tap(find.text('Отмена'));
    await settle(t);
    expect(me.mine?.mic, isNull);

    me.send({'t': 'role', 'id': friend.me});
    await until(() => friend.isHost && !me.isHost);
    await settle(t);
    expect(find.text('Управляет Тест друг'), findsOneWidget);
    await t.ensureVisible(find.text('Вернуть управление'));
    await t.tap(find.text('Вернуть управление'));
    await until(() => me.isHost);
    await settle(t);
    expect(find.text('Вернуть управление'), findsNothing);

    friend.send({'t': 'react', 'v': '👍'});
    me.send({'t': 'quiet', 'id': friend.me, 'v': true});
    await until(() => friend.mine?.watch ?? false);
    await settle(t);
    expect(find.textContaining('наблюдатель'), findsWidgets);
    expect(t.takeException(), isNull);
    await live(t, () async {
      await friend.leave();
      await me.leave();
      c.dispose();
      await db.close();
    });
    await close(t);
  });

  testWidgets('свой посредник: неверный адрес объяснён, верный сохранён, пустой выключает', (t) async {
    final a = await pumpApp(t, route: '/settings');
    await settle(t);
    showDialog<void>(context: t.element(find.byType(SettingsScreen)), builder: (_) => const TurnDialog());
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, 'Адрес'), 'https://t.test');
    await t.tap(find.text('Сохранить'));
    await settle(t);
    expect(find.textContaining('Адрес выглядит так'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Адрес'), 'turn:t.test:3478');
    await t.enterText(find.widgetWithText(TextField, 'Имя пользователя'), 'Тест');
    await t.tap(find.text('Сохранить'));
    await settle(t);
    expect(find.byType(TurnDialog), findsNothing);
    expect(a.container.read(settingsProvider).raw['turn_url'], 'turn:t.test:3478');
    showDialog<void>(context: t.element(find.byType(SettingsScreen)), builder: (_) => const TurnDialog());
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, 'Адрес'), '');
    await t.tap(find.text('Сохранить'));
    await settle(t);
    final raw = a.container.read(settingsProvider).raw;
    expect([raw['turn_url'], raw['turn_user']], [null, null]);
    await close(t);
  });
}
