// Находки проверки комнат на Android: сообщения под листом, кнопка поверх «Отправить», значки, названия устройств.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf/features/rooms/call_bar.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/shared/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  testWidgets('сообщение видно поверх открытого листа, а его кнопка нажимается', (t) async {
    await pumpApp(t, size: phone);
    await settle(t);
    late BuildContext sheet;
    var done = 0;
    showModalBottomSheet<void>(
      context: t.element(find.byType(Scaffold).first),
      isScrollControlled: true,
      builder: (c) {
        sheet = c;
        return const SizedBox(height: 600, child: Center(child: Text('Тест: лист')));
      },
    );
    await settle(t);
    toast(sheet, 'Тест: нет доступа', label: 'Тест: открыть', onLabel: () => done++);
    await settle(t);
    expect(find.text('Тест: нет доступа').hitTestable(), findsOneWidget);
    await t.tap(find.text('Тест: открыть'));
    await settle(t);
    expect(done, 1);
    expect(find.text('Тест: нет доступа'), findsNothing);

    // Второе сообщение заменяет первое и уходит само.
    toast(sheet, 'Тест: первое');
    toast(sheet, 'Тест: второе');
    await t.pump();
    expect(find.text('Тест: первое'), findsNothing);
    expect(find.text('Тест: второе').hitTestable(), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    expect(find.text('Тест: второе'), findsNothing);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('в открытой комнате плавающей кнопки нет: «Отправить» ничем не закрыто', (t) async {
    HttpOverrides.global = null;
    final a = await pumpApp(t, size: phone, settings: {'room_name': 'Тест создатель'});
    final r = a.container.read(roomProvider);
    await live(t, () => r.create(title: 'Тест', kind: 'talk', chat: true));
    await settle(t);
    final button = find.bySemanticsLabel('Комната');
    final icon = find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == 'Комната');
    expect(icon, findsOneWidget);
    await t.tap(icon);
    await settle(t);
    expect(find.byType(CallBar), findsOneWidget);
    expect(icon, findsNothing, reason: '$button');
    await t.ensureVisible(find.byTooltip('Отправить'));
    expect(find.byTooltip('Отправить').hitTestable(), findsOneWidget);
    // Реакция друга показывается, но не поверх поля.
    r.notes.add('Тест 🔥');
    await settle(t);
    expect(t.getBottomLeft(find.text('Тест 🔥')).dy, lessThan(200));

    Navigator.of(t.element(find.byType(CallBar))).pop();
    await settle(t);
    expect(icon, findsOneWidget);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/room');
    await settle(t);
    expect(icon, findsNothing);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/home');
    await settle(t);
    expect(icon, findsOneWidget);
    await live(t, r.leave);
    await close(t);
  });

  test('устройства звука Android названы по-русски, чужие имена не тронуты', () {
    expect(deviceName('speaker', 'Speakerphone'), 'Громкая связь');
    expect(deviceName('earpiece', 'Earpiece'), 'Динамик у уха');
    expect(deviceName('microphone-bottom', 'Built-in Microphone (bottom)'), 'Микрофон устройства');
    expect(deviceName('bluetooth', 'Тест Buds'), 'Тест Buds');
    expect(deviceName('x', ''), 'Устройство без названия');
  });

  test('значки, которые Android ищет по имени, сборщик не выбросит', () {
    final keep = File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    expect(keep, contains('@drawable/ic_notification'));
    expect(keep, contains('@drawable/audio_service_*'));
  });
}
