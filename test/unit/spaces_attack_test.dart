import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/network/route.dart';
import 'package:koeshelf/features/spaces/nostr.dart';
import 'package:koeshelf/features/spaces/space.dart';
import 'package:koeshelf/features/spaces/space_room.dart';
import 'package:koeshelf/features/spaces/spaces.dart';

import '../fake_relay.dart';
import 'spaces_test.dart' show Device, until;

/// Атаки, которые удались на повторной проверке безопасности. Все серверы и участники — тестовые.
void main() {
  late FakeRelay r;
  final devices = <Device>[];
  Device device(String n) {
    final d = Device(n);
    devices.add(d);
    return d;
  }

  setUp(() async {
    HttpOverrides.global = null;
    r = await FakeRelay.start();
  });
  tearDown(() async {
    for (final d in devices) {
      await d.close();
    }
    devices.clear();
    await r.stop();
  });

  Future<(Device, Space)> owner([Access a = Access.invite]) async {
    final d = device('Хозяин');
    final s = await d.hub.create(name: 'Тест: клуб', myName: 'Хозяин', access: a, relays: [r.url]);
    await until(() => !s.dirty);
    return (d, s);
  }

  Future<(Device, Space)> guest(String n, SpaceLink l) async {
    final d = device(n), s = await d.hub.join(l, n);
    await until(() => s.active, '$n принят');
    return (d, s);
  }

  Future<void> pause([int ms = 500]) => Future<void>.delayed(Duration(milliseconds: ms));

  test('N-01: исключённый из комнаты не получает новый ключ и чат', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (a, sa) = await guest('Аня', l);
    final (b, sb) = await guest('Боря', l);
    final (c, sc) = await guest('Вера', l);
    final room = sa.doc!.rooms.single;
    await a.room.enter(sa, room);
    await until(() => [so, sb, sc].every((s) => s.liveIn(room.id) != null));
    await Future.wait([o.room.enter(so, room), b.room.enter(sb, room), c.room.enter(sc, room)]);
    await until(() => a.room.members.length == 4);
    final live = sb.liveIn(room.id)!;
    a.room.send({'t': 'kick', 'id': a.room.members.firstWhere((m) => m.name == 'Боря').id});
    await until(() => !b.room.inside && a.room.members.length == 3);
    // Изменённая программа просится снова и слушает всё, что ей пришлют.
    final pipe = SpaceRoomPipe(sb, live), heard = <String>[];
    pipe.incoming.listen(heard.add);
    for (var i = 0; i < 3; i++) {
      pipe.add('{"t":"join","code":"","name":"Боря"}');
      pipe.add('{"t":"lost"}');
      a.room.send({'t': 'chat', 'v': 'секрет $i'});
      await pause();
    }
    await until(() => c.room.messages.any((m) => m.text == 'секрет 2'), 'остальные читают дальше');
    expect(heard.join(), isNot(contains('секрет')));
    expect(heard.join(), isNot(contains('"room"')));
    await pipe.close();
  });

  test('N-07: модератор не выгоняет владельца, а ведущий — старшего', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (a, sa) = await guest('Аня', l);
    final (b, sb) = await guest('Боря', l);
    await o.hub.act(so, {'t': 'role', 'pub': sb.me, 'role': 'mod'});
    await until(() => sb.role == Role.mod);
    final room = sa.doc!.rooms.single;
    await a.room.enter(sa, room);
    await until(() => so.liveIn(room.id) != null && sb.liveIn(room.id) != null);
    await Future.wait([o.room.enter(so, room), b.room.enter(sb, room)]);
    await until(() => b.room.members.length == 3);
    final boss = b.room.members.firstWhere((m) => m.name == 'Хозяин').id;
    b.room.send({'t': 'kick', 'id': boss});
    a.room.send({'t': 'kick', 'id': boss});
    await pause();
    expect(o.room.inside, isTrue);
    o.room.send({'t': 'kick', 'id': b.room.members.firstWhere((m) => m.name == 'Боря').id});
    await until(() => !b.room.inside, 'старший младшего — может');
  });

  test('N-02: вместе с человеком отключается его ссылка', () {
    final owner = '0' * 64, a = 'a' * 64, b = 'b' * 64, m = 'c' * 64;
    final d = OwnerDesk.create(owner, 'Хозяин', SpaceDoc(name: 'Тест', access: Access.public));
    String inv(String s) => d.command(owner, {'t': 'invite', 's': s, 'r': 'member'});
    final s1 = '1' * 32, s2 = '2' * 32, open = d.doc.link!;
    inv(s1);
    inv(s2);
    expect(d.command(a, {'t': 'join', 's': s1, 'name': 'Аня'}), 'ok');
    expect(d.command(b, {'t': 'join', 's': open, 'name': 'хозяин'}), 'ok');
    // Чужим именем не назваться.
    expect(d.doc.member(b)!.name, 'хозяин 2');
    // Данные о ссылках переживают перезапуск.
    d.readStaff(jsonDecode(jsonEncode(d.staffJson())) as Map<String, dynamic>);
    d.command(owner, {'t': 'kick', 'pub': a});
    expect(d.command(a, {'t': 'join', 's': s1, 'name': 'Аня'}), 'revoked');
    expect(d.command(a, {'t': 'join', 's': open, 'name': 'Аня'}), 'revoked');
    expect(d.command(m, {'t': 'join', 's': s2, 'name': 'Марк'}), 'ok', reason: 'чужая ссылка цела');
    // Модератор знал все ссылки.
    d.command(owner, {'t': 'role', 'pub': m, 'role': 'mod'});
    inv('3' * 32);
    d.command(owner, {'t': 'ban', 'pub': m});
    expect(d.invites, isEmpty);
  });

  test('N-03: комнату не увести объявлением «я раньше»', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (a, sa) = await guest('Аня', l);
    final (b, sb) = await guest('Боря', l);
    final room = sa.doc!.rooms.single;
    await a.room.enter(sa, room);
    await until(() => so.liveIn(room.id) != null && sb.liveIn(room.id) != null);
    // Комната открыта только что: чужое «я раньше» не действует и в первые секунды.
    await pause(1500);
    await b.hub.announce(sb, room.id, 'f' * 32, 9, 'Ловушка', 0);
    await until(() => so.live.length == 2);
    expect(so.liveIn(room.id)!.host, sa.me);
    // «Закрыл» и снова «открыл» с той же темой: раньше так наследовалось начало «ноль».
    await b.hub.announce(sb, room.id, 'e' * 32, 0, '', 0, end: true);
    await b.hub.announce(sb, room.id, 'e' * 32, 9, 'Ловушка 2', 0);
    await until(() => so.live.values.any((x) => x.title == 'Ловушка 2'));
    expect(so.liveIn(room.id)!.host, sa.me);
    // Убранный с сервера ведущим не остаётся.
    await o.hub.act(so, {'t': 'ban', 'pub': sa.me});
    expect(so.liveIn(room.id)?.host, isNot(sa.me));
  });

  test('N-15: накопленные без владельца решения выполняются по порядку', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (a, sa) = await guest('Аня', l);
    final (_, sb) = await guest('Боря', l);
    await o.hub.act(so, {'t': 'role', 'pub': sa.me, 'role': 'admin'});
    await until(() => sa.role == Role.admin);
    await o.close();
    await a.hub.act(sa, {'t': 'role', 'pub': sb.me, 'role': 'mod'});
    // В ту же секунду: порядок всё равно сохраняется.
    await a.hub.act(sa, {'t': 'role', 'pub': sb.me, 'role': 'member'});
    r.newestFirst = true;
    o.open();
    await o.hub.load();
    final s2 = o.hub.byId(so.id)!;
    await until(() => s2.desk!.log.where((x) => x.what == 'role:member').isNotEmpty);
    await pause(500);
    expect(s2.doc!.member(sb.me)!.role, Role.member);
  });

  test('N-02, N-18: понижение отключает ссылки, «Удалить все данные» не оставляет ключей', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (_, sa) = await guest('Аня', l);
    await o.hub.act(so, {'t': 'role', 'pub': sa.me, 'role': 'mod'});
    await o.hub.act(so, {'t': 'role', 'pub': sa.me, 'role': 'member'});
    expect(so.desk!.invites, isEmpty);
    File('${o.dir.path}/spaces.json.broken').writeAsStringSync(so.secretKey);
    await o.hub.wipe();
    expect(o.dir.listSync().where((x) => x.path.contains('spaces.json')), isEmpty);
  });

  test('N-04: поток мусора от чужого не задерживает запрет', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (_, sa) = await guest('Аня', l);
    final (_, sb) = await guest('Боря', l);
    final pool = RelayPool([r.url], onChange: () {})..start();
    addTearDown(pool.close);
    await until(() => pool.connected > 0);
    var on = true;
    final flood = () async {
      while (on) {
        final sk = randomHex(32), pub = await NostrCrypto.instance.publicKey(sk);
        final k = await NostrCrypto.instance.shared(sk, so.id);
        final body = await seal(k, {'t': 'join', 's': '0' * 32, 'id': randomHex(8)}, 'cmd $pub ${so.id}');
        pool.cast(
          await NostrCrypto.instance.sign(sk, pub, 30078, [
            ['d', 'c:${randomHex(8)}'],
            ['p', so.id],
          ], body),
        );
        await pause(150);
      }
    }();
    await pause(1000);
    final from = DateTime.now();
    await o.hub.act(so, {'t': 'ban', 'pub': sb.me});
    await until(() => sb.status == 'banned' && sa.epoch == so.epoch, 'запрет дошёл под потоком');
    expect(DateTime.now().difference(from).inSeconds, lessThan(9));
    on = false;
    await flood;
  });

  test('N-05: старый файл переноса не возвращает исключённых', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (_, sa) = await guest('Аня', l);
    final (_, sb) = await guest('Боря', l);
    await until(() => !so.dirty);
    final file = await o.hub.exportServer(so, 'пароль');
    await o.hub.act(so, {'t': 'ban', 'pub': sb.me});
    await o.hub.act(so, {'t': 'edit', 'about': 'Новое'});
    await until(() => sb.status == 'banned' && sa.doc!.about == 'Новое' && !so.dirty);
    final keys = [base64Encode(so.key!)];
    await o.close();
    devices.remove(o);
    final n = device('Новый телефон'), s = await n.hub.importServer(file, 'пароль');
    expect(s.doc!.about, 'Новое', reason: 'взято последнее состояние, а не файл');
    expect(s.doc!.member(sb.me), isNull);
    expect(s.panel!.banned.keys, [sb.me]);
    expect(keys, isNot(contains(base64Encode(s.key!))));
    await n.hub.act(s, {'t': 'edit', 'about': 'С нового телефона'});
    await until(() => sa.doc!.about == 'С нового телефона', 'участник видит правку');
    expect(sb.status, 'banned');
    // Без сети старый файл не принимается: узнать, кого исключили, не у кого.
    await r.stop();
    final x = device('Без сети');
    await expectLater(x.hub.importServer(file, 'пароль'), throwsA(anything));
    expect(x.hub.spaces, isEmpty);
    r = await FakeRelay.start();
  }, timeout: const Timeout(Duration(seconds: 90)));

  test('N-06: повтор старой просьбы не возвращает снятую роль', () async {
    final (o, so) = await owner();
    final l = await o.hub.invite(so);
    final (a, sa) = await guest('Аня', l);
    final (_, sb) = await guest('Боря', l);
    await o.hub.act(so, {'t': 'role', 'pub': sa.me, 'role': 'admin'});
    await until(() => sa.role == Role.admin);
    await a.hub.act(sa, {'t': 'role', 'pub': sb.me, 'role': 'mod'});
    await until(() => so.doc!.member(sb.me)!.role == Role.mod);
    final old = [
      for (final e in r.events)
        if (e['pubkey'] == sa.me) {...e},
    ];
    await o.hub.act(so, {'t': 'role', 'pub': sb.me, 'role': 'member'});
    await until(() => !so.dirty);
    await o.close();
    devices.remove(o);
    o.open();
    devices.add(o);
    await o.hub.load();
    final s2 = o.hub.byId(so.id)!;
    await until(() => s2.online);
    old.forEach(r.inject);
    await pause(1200);
    expect(s2.doc!.member(sb.me)!.role, Role.member);
  });

  test('«Доступ» открыл сеть: комнаты подключаются сразу, а не через минуту', () async {
    final r = await FakeRelay.start();
    final url = r.url, port = Uri.parse(url).port;
    await r.stop();
    final pool = RelayPool([url], onChange: () {})..start();
    // Две неудачные попытки: следующая сама была бы через 4 секунды.
    await Future<void>.delayed(const Duration(milliseconds: 5500));
    final again = await FakeRelay.start(port);
    NetRoute.closed = true;
    NetRoute.closed = false;
    final sw = Stopwatch()..start();
    while (pool.connected == 0 && sw.elapsedMilliseconds < 1500) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(pool.connected, 1, reason: '${sw.elapsedMilliseconds} мс');
    await pool.close();
    await again.stop();
  });
}
