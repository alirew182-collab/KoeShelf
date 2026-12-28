import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/spaces/spaces.dart';

import '../fake_relay.dart';
import '../unit/spaces_test.dart' show Device, until;

/// KOESHELF_LIVE=1 — через настоящие ретрансляторы, с тестовыми именами и текстом.
/// KOESHELF_LOAD=1 — двадцать участников одной комнаты на этом компьютере.
void main() {
  Future<void> run(int people, List<String> relays, FakeRelay? fake) async {
    final d = [for (var i = 0; i < people; i++) Device('Тест $i')];
    try {
      final sw = Stopwatch()..start();
      final s = await d[0].hub.create(name: 'Тест KoeShelf', myName: 'Тест 0', limit: 30, relays: relays);
      await until(() => s.pool!.connected > 0, 'есть связь', 30);
      final l = await d[0].hub.invite(s, life: const Duration(hours: 1), uses: people);
      await d[0].hub.act(s, {'t': 'room', 'id': s.doc!.rooms.single.id, 'l': 20});
      await until(() => !s.dirty, 'отправлено', 30);
      print('сервер создан и отправлен: ${sw.elapsedMilliseconds} мс, ретрансляторов ${s.pool!.connected}');
      sw.reset();
      final g = [for (final x in d.skip(1)) await x.hub.join(l, x.name)];
      await until(() => g.every((x) => x.active), 'все приняты', 60);
      print('принято ${g.length}: ${sw.elapsedMilliseconds} мс');
      await d[0].room.enter(s, s.doc!.rooms.single);
      await until(() => g.every((x) => x.liveIn(s.doc!.rooms.single.id) != null), 'видят комнату', 30);
      sw.reset();
      for (final (i, x) in g.indexed) {
        await d[i + 1].room.enter(x, x.doc!.rooms.single);
      }
      await until(() => d.every((x) => x.room.members.length == people), 'все в комнате', 60);
      print('вошли в комнату: ${sw.elapsedMilliseconds} мс');
      final r = fake?.received, delays = <int>[];
      for (var n = 1; n <= 10; n++) {
        final t = Stopwatch()..start();
        d[0].room.send({
          't': 'content',
          'v': {'type': 'chapter', 'id': 'n$n', 'title': 'Тест'},
        });
        await until(() => d.every((x) => x.room.content?['id'] == 'n$n'), 'дошло $n');
        delays.add(t.elapsedMilliseconds);
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
      delays.sort();
      print(
        '10 смен материала до $people устройств: середина ${delays[5]} мс, худшая ${delays.last} мс'
        '${fake == null ? '' : ', событий ${fake.received - r!}'}',
      );
      await d[0].hub.act(s, {'t': 'ban', 'pub': g.last.me});
      await until(() => g.last.status == 'banned' && !d.last.room.inside, 'исключён', 30);
      await d[0].room.leave();
      await until(() => d.every((x) => !x.room.inside), 'комната закрыта', 30);
      // Убираем за собой: сервер удалён для всех.
      await d[0].hub.act(s, {'t': 'delete'});
      await until(() => !s.dirty, 'удалён', 30);
    } finally {
      for (final x in d) {
        await x.close();
      }
    }
  }

  setUp(() => HttpOverrides.global = null);
  test(
    'настоящие ретрансляторы',
    () => run(3, defaultRelays, null),
    skip: Platform.environment['KOESHELF_LIVE'] != '1',
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test(
    'двадцать участников',
    () async {
      final f = await FakeRelay.start();
      await run(20, [f.url], f);
      await f.stop();
    },
    skip: Platform.environment['KOESHELF_LOAD'] != '1',
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
