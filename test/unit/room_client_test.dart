import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/features/rooms/room_client.dart';

import '../helpers.dart';

/// Экран-заглушка: помнит, куда его перевели.
class _Page implements RoomTarget {
  _Page(this.id);
  final String id;
  Map<String, Object?> now = {'page': 0, 'part': 0.0};
  final went = <Map<String, dynamic>>[];
  @override
  Map<String, Object?> get content => {'type': 'chapter', 'id': id, 'title': 'Тест: глава'};
  @override
  Map<String, Object?> get position => now;
  @override
  String get spot => 'страница ${now['page']}';
  @override
  Future<void> goTo(Map<String, dynamic> pos, double secondsAgo) async => went.add(pos);
}

RoomClient _client(String name) {
  final db = memoryDb();
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      settingsProvider.overrideWith(() => SettingsNotifier({'room_name': name})),
    ],
  );
  addTearDown(() async {
    await c.read(roomProvider).leave();
    c.dispose();
    await db.close();
  });
  return c.read(roomProvider);
}

Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 80 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(ok(), isTrue);
}

void main() {
  setUp(() => HttpOverrides.global = null);

  test('приглашение понимает ссылку и код', () {
    final i = parseInvite(' http://192.168.1.5:8787/r/abcd2345 ')!;
    expect('${i.server}', 'http://192.168.1.5:8787');
    expect(i.code, 'ABCD2345');
    expect('${wsAddress(i.server!)}', 'ws://192.168.1.5:8787/ws');
    expect('${wsAddress(Uri.parse('https://rooms.example.org'))}', 'wss://rooms.example.org/ws');
    expect(parseInvite('abcd 2345')!.code, 'ABCD2345');
    expect(parseInvite('привет'), isNull);
  });

  test('комната на устройстве: режимы, место, смена ведущего', () async {
    final h = _client('Тест: ведущий'), g = _client('Тест: гость');
    await h.create(title: 'Тест', kind: 'read');
    expect(h.isHost, isTrue);
    // В проверке идём через этот компьютер, а не через домашнюю сеть.
    final invite = h.invite.replaceFirst(h.server!.host, '127.0.0.1');
    await g.join(invite);
    expect(g.members.map((m) => m.name), ['Тест: ведущий', 'Тест: гость']);

    final opened = <Map<String, dynamic>>[];
    g.opened.stream.listen(opened.add);
    final a = _Page('mdx:1'), b = _Page('mdx:1');
    h.attach(a);
    await _until(() => opened.isNotEmpty);
    expect(opened.single['id'], 'mdx:1');
    g.attach(b);
    a.now = {'page': 3, 'part': 0.5};
    await _until(() => b.went.isNotEmpty && b.went.last['page'] == 3);

    // Свободный режим: ведущий листает, гость остаётся на месте, но может догнать.
    g.setMode(RoomMode.free);
    a.now = {'page': 7, 'part': 0.1};
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    expect(b.went.last['page'], 3);
    // На занятом компьютере новое место могло ещё не дойти: человек нажал бы ещё раз.
    await _until(() {
      g.resync();
      return b.went.last['page'] == 7;
    });

    h.send({'t': 'role', 'id': g.me});
    await _until(() => g.isHost && !h.isHost);
    await h.leave();
    await _until(() => !g.inside);
  });

  test('неверный код и недоступный сервер объясняются словами', () async {
    final h = _client('Тест'), g = _client('Тест 2');
    await h.create(title: 'Тест', kind: 'talk');
    await expectLater(
      g.join('http://127.0.0.1:${h.server!.port}/r/AAAAAAAA'),
      throwsA(predicate((e) => '$e'.contains('Такой комнаты нет'))),
    );
    await expectLater(
      g.join('http://127.0.0.1:1/r/AAAAAAAA'),
      throwsA(predicate((e) => '$e'.contains('не отвечает'))),
    );
    expect(g.inside, isFalse);
  });
}
