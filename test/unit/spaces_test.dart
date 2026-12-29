import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/spaces/nostr.dart';
import 'package:koeshelf/features/spaces/space.dart';
import 'package:koeshelf/features/spaces/spaces.dart';

import '../fake_relay.dart';
import '../helpers.dart';

/// Одно устройство: своя папка, свои серверы, свой клиент комнат.
class Device {
  Device(this.name) {
    dir = Directory.systemTemp.createTempSync('koe_space');
    open();
  }
  final String name;
  late final Directory dir;
  late ProviderContainer c;
  late SpacesHub hub;
  RoomClient get room => c.read(roomProvider);

  void open() {
    final db = memoryDb();
    c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({'room_name': name})),
        spacesProvider.overrideWith((ref) => SpacesHub(folder: dir)),
      ],
    );
    hub = c.read(spacesProvider);
  }

  Future<void> close() async {
    await room.leave();
    // Запись в базу успевает и на занятом компьютере.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    c.dispose();
  }
}

Future<void> until(bool Function() ok, [String why = '', int seconds = 15]) async {
  for (var i = 0; i < seconds * 20 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  expect(ok(), isTrue, reason: why);
}

void main() {
  group('правила', () {
    const all = Role.values;
    test('каждая пара «роль × действие» — только то, что разрешено', () {
      const least = {
        'edit': Role.admin,
        'unban': Role.admin,
        'room': Role.mod,
        'roomdel': Role.mod,
        'invite': Role.mod,
        'uninvite': Role.mod,
        'approve': Role.mod,
        'delete': Role.owner,
        'chat': Role.member,
        'leave': Role.guest,
        'exec': null,
        '': null,
      };
      for (final r in all) {
        for (final a in least.entries) {
          expect(can(r, a.key), a.value != null && r.index >= a.value!.index, reason: '${r.name} ${a.key}');
        }
        for (final t in all) {
          expect(can(r, 'ban', target: t), r.index >= Role.mod.index && r.index > t.index);
          for (final g in all) {
            expect(
              can(r, 'role', target: t, grant: g),
              r.index >= Role.admin.index && r.index > t.index && r.index > g.index,
              reason: '${r.name}: ${t.name} → ${g.name}',
            );
          }
        }
      }
    });

    String pk(int i) => i.toRadixString(16).padLeft(64, '0');
    OwnerDesk desk([Access a = Access.invite, int limit = 5]) =>
        OwnerDesk.create(pk(1), 'Хозяин', SpaceDoc(name: 'Тест', access: a, limit: limit));
    String add(OwnerDesk d, int who, [Role r = Role.member]) {
      final s = randomHex(16);
      d.command(pk(1), {'t': 'invite', 's': s});
      final a = d.command(pk(who), {'t': 'join', 's': s, 'name': 'Гость $who'});
      if (r != Role.member) d.command(pk(1), {'t': 'role', 'pub': pk(who), 'role': r.name});
      return a;
    }

    test('роль себе не повысить, старшего не тронуть', () {
      final d = desk();
      add(d, 2, Role.mod);
      add(d, 3, Role.admin);
      add(d, 4, Role.admin);
      for (final (who, m) in [
        (2, {'t': 'role', 'pub': pk(2), 'role': 'admin'}),
        (2, {'t': 'ban', 'pub': pk(3)}),
        (2, {'t': 'edit', 'name': 'Взлом'}),
        (3, {'t': 'role', 'pub': pk(3), 'role': 'owner'}),
        (3, {'t': 'role', 'pub': pk(2), 'role': 'admin'}),
        (3, {'t': 'ban', 'pub': pk(4)}),
        (3, {'t': 'kick', 'pub': pk(1)}),
        (3, {'t': 'delete'}),
        (9, {'t': 'edit', 'name': 'Чужой'}),
      ]) {
        final rev = d.doc.rev;
        expect(d.command(pk(who), m), 'denied', reason: '$who $m');
        expect(d.doc.rev, rev);
      }
      expect(d.command(pk(3), {'t': 'role', 'pub': pk(2), 'role': 'member'}), 'ok');
      expect(d.command(pk(3), {'t': 'kick', 'pub': pk(2)}), 'ok');
      expect(d.doc.member(pk(2)), isNull);
      // Роли владельца в приглашении быть не может.
      final s = randomHex(16);
      d.command(pk(1), {'t': 'invite', 's': s, 'r': 'owner'});
      d.command(pk(7), {'t': 'join', 's': s, 'name': 'x'});
      expect(d.doc.member(pk(7))!.role, Role.member);
    });

    test('приглашения: срок, число входов, отзыв, места, запрет', () {
      final d = desk(), now = DateTime.now();
      final once = randomHex(16), old = randomHex(16), gone = randomHex(16);
      d.command(pk(1), {'t': 'invite', 's': once, 'm': 1});
      d.command(pk(1), {
        't': 'invite',
        's': old,
        'u': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
      });
      d.command(pk(1), {'t': 'invite', 's': gone});
      d.command(pk(1), {'t': 'uninvite', 's': gone});
      expect(d.command(pk(2), {'t': 'join', 's': once, 'name': 'A'}), 'ok');
      expect(
        d.command(pk(2), {'t': 'join', 's': once, 'name': 'A'}),
        'ok',
        reason: 'повтор той же заявки не вредит',
      );
      expect(d.command(pk(3), {'t': 'join', 's': once, 'name': 'B'}), 'used');
      expect(
        d.command(pk(3), {'t': 'join', 's': old, 'name': 'B'}, now: now.add(const Duration(hours: 2))),
        'expired',
      );
      expect(d.command(pk(3), {'t': 'join', 's': gone, 'name': 'B'}), 'revoked');
      expect(d.command(pk(3), {'t': 'join', 's': randomHex(16), 'name': 'B'}), 'revoked');
      final key = d.key;
      expect(d.command(pk(1), {'t': 'ban', 'pub': pk(2)}), 'ok');
      expect(d.key, isNot(key), reason: 'исключённый не читает дальше');
      expect(d.command(pk(2), {'t': 'join', 's': old, 'name': 'A'}), 'banned');
      for (var i = 10; i < 14; i++) {
        expect(add(d, i), 'ok');
      }
      expect(add(d, 20), 'full');
      d.command(pk(1), {'t': 'edit', 'access': 'closed'});
      expect(add(d, 21), 'closed');
    });

    test('одобрение владельцем и публичная ссылка', () {
      final d = desk(Access.approve);
      expect(add(d, 2), 'wait');
      expect(d.doc.member(pk(2)), isNull);
      expect(d.command(pk(2), {'t': 'approve', 'pub': pk(2), 'ok': true}), 'denied');
      expect(d.command(pk(1), {'t': 'approve', 'pub': pk(2), 'ok': true}), 'ok');
      expect(d.doc.member(pk(2))!.role, Role.member);
      final o = desk(Access.public), link = o.doc.link!;
      expect(o.command(pk(2), {'t': 'join', 's': link, 'name': 'x'}), 'ok');
      o.command(pk(1), {'t': 'uninvite', 's': link});
      expect(o.doc.link, isNot(link));
      expect(o.command(pk(3), {'t': 'join', 's': link, 'name': 'x'}), 'revoked');
    });

    test('случайный мусор не ломает стол владельца', () {
      final d = desk(), r = Random(5);
      Object? junk(int depth) => switch (r.nextInt(depth > 3 ? 5 : 8)) {
        0 => null,
        1 => r.nextInt(1 << 30) - 5,
        2 => 'x' * r.nextInt(3000),
        3 => pk(r.nextInt(4)),
        4 => r.nextBool(),
        5 => [for (var i = 0; i < 3; i++) junk(depth + 1)],
        6 => {'p': junk(depth + 1), 'r': junk(depth + 1)},
        _ => 1.5,
      };
      const kinds = [
        'edit',
        'room',
        'roomdel',
        'invite',
        'uninvite',
        'approve',
        'kick',
        'ban',
        'unban',
        'role',
        'join',
        'name',
      ];
      for (var i = 0; i < 4000; i++) {
        final m = <String, dynamic>{
          't': kinds[r.nextInt(kinds.length)],
          for (final k in [
            'name',
            'about',
            'image',
            'access',
            'limit',
            'id',
            'title',
            's',
            'u',
            'm',
            'r',
            'pub',
            'ok',
            'role',
          ])
            if (r.nextBool()) k: junk(0),
        };
        try {
          d.command(pk(1 + r.nextInt(3)), m);
        } catch (_) {
          // Наружу это выходит отказом «format»; важно, что сам документ остаётся целым.
        }
        expect(d.doc.member(pk(1))!.role, Role.owner);
        expect(jsonEncode(d.doc.toJson()).length, lessThan(100000));
      }
      expect(SpaceDoc.parse(jsonDecode(jsonEncode(d.doc.toJson())))!.toJson(), d.doc.toJson());
    });

    test('ссылка читается среди текста, чужие адреса в ней отбрасываются', () {
      final l = SpaceLink(pk(5), randomHex(16), defaultRelays, room: randomHex(8));
      expect('$l'.length, lessThan(230));
      final b = SpaceLink.parse('Заходи к нам!\n$l — жду')!;
      expect([b.space, b.secret, b.room, b.relays], [l.space, l.secret, l.room, l.relays]);
      expect(SpaceLink.parse('koeshelf://join#AAAA'), isNull);
      expect(SpaceLink.parse('${SpaceLink(pk(5), randomHex(16), const ['ws://evil.example'])}'), isNull);
      expect(clip('  Имя\u202e\u0000  с  \n хвостом ', 30), 'Имя с хвостом');
    });
  });

  group('шифрование', () {
    test('общий ключ совпадает с примером NIP-44, подделка не открывается', () async {
      final k = await NostrCrypto.instance.shared(
        '315e59ff51cb9209768cf7da80791ddcaae56ac9775eb25b6dee1234bc5d2268',
        'c2f9d9948dc8c7c38321e4b85c8558872eafa0641cd269db76848a6073e69133',
      );
      expect(toHex(k), '3dfef0ce2a4d80a25e7a328accf73448ef67096f65f79588e358d9a0eb9013f1');
      final a = randomHex(32), b = randomHex(32);
      final pa = await NostrCrypto.instance.publicKey(a), pb = await NostrCrypto.instance.publicKey(b);
      final ka = await NostrCrypto.instance.shared(a, pb);
      expect(ka, await NostrCrypto.instance.shared(b, pa));
      final box = await seal(ka, {'x': 'привет'}, 'кому');
      expect(await unseal(ka, box, 'кому'), {'x': 'привет'});
      expect(await unseal(ka, box, 'другому'), isNull);
      expect(await unseal(randomBytes(32), box, 'кому'), isNull);
      final e = await NostrCrypto.instance.sign(a, pa, 1, const [], 'x');
      expect(await NostrCrypto.instance.verify(e), isTrue);
      expect(NostrEvent.parse({...e.toJson(), 'content': 'y'}), isNull);
      final other = await NostrCrypto.instance.sign(b, pb, 1, const [], 'x');
      expect(
        await NostrCrypto.instance.verify(NostrEvent(e.id, pa, e.at, 1, const [], 'x', other.sig)),
        isFalse,
      );
    });
  });

  group('через ретранслятор', () {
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
      await until(() => !s.dirty, 'документ сохранён');
      return (d, s);
    }

    Future<(Device, Space)> guest(String n, SpaceLink l) async {
      final d = device(n);
      return (d, await d.hub.join(l, n));
    }

    test('вход по ссылке, права по сети, исключение и новый ключ', () async {
      final (o, so) = await owner();
      final l = await o.hub.invite(so, uses: 3);
      final (a, sa) = await guest('Аня', l);
      await until(() => sa.active, 'принят');
      expect(sa.doc!.name, 'Тест: клуб');
      expect(sa.doc!.rooms.single.title, 'Общая комната');
      final (_, sb) = await guest('Боря', l);
      await until(() => sb.active);
      // На ретрансляторе ни названия, ни имён.
      final all = jsonEncode(r.events);
      for (final secret in ['клуб', 'Аня', so.name, l.secret, base64Encode(so.key!)]) {
        expect(all, isNot(contains(secret)));
      }
      // Участник просит то, на что прав нет.
      await a.hub.act(sa, {'t': 'edit', 'name': 'Взлом'});
      await until(() => sa.waiting.isEmpty, 'ответ пришёл');
      expect(so.name, 'Тест: клуб');
      await o.hub.act(so, {'t': 'role', 'pub': sa.me, 'role': 'admin'});
      await until(() => sa.role == Role.admin && sa.panel != null);
      await a.hub.act(sa, {'t': 'edit', 'about': 'Новое описание'});
      await until(() => sb.doc!.about == 'Новое описание', 'увидел третий участник');
      final key = so.key;
      await o.hub.act(so, {'t': 'ban', 'pub': sb.me});
      await until(() => sb.status == 'banned');
      expect(sb.key, isNull);
      await until(() => sa.epoch == so.epoch, 'остальным пришёл новый ключ');
      expect(so.key, isNot(key));
      await o.hub.act(so, {'t': 'edit', 'about': 'После'});
      await until(() => sa.doc!.about == 'После');
    });

    test('одобрение, перезапуск, владелец не в сети', () async {
      final (o, so) = await owner(Access.approve);
      final l = await o.hub.invite(so);
      await until(() => !so.dirty);
      await o.close();
      devices.remove(o);
      // Владельца нет: заявка ждёт на ретрансляторе.
      final (a, sa) = await guest('Аня', l);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(sa.status, 'asked');
      o.open();
      devices.add(o);
      await o.hub.load();
      final s2 = o.hub.byId(so.id)!;
      expect(s2.mine, isTrue);
      await until(() => s2.panel!.pending.length == 1);
      await until(() => sa.status == 'wait');
      await o.hub.act(s2, {'t': 'approve', 'pub': sa.me, 'ok': true});
      await until(() => sa.active);
      // И участник после перезапуска остаётся участником.
      await a.close();
      a.open();
      await a.hub.load();
      expect(a.hub.byId(so.id)!.active, isTrue);
    });

    test('нечестный ретранслятор: подмена, старая версия, чужая подпись', () async {
      final (o, so) = await owner();
      final (a, sa) = await guest('Аня', await o.hub.invite(so));
      await until(() => sa.active);
      Map<String, dynamic> last() =>
          r.events.lastWhere((e) => (e['tags'] as List).any((t) => (t as List)[0] == 'd' && t[1] == 's'));
      final old = {...last()};
      await o.hub.act(so, {'t': 'edit', 'about': 'Второе'});
      await until(() => sa.doc!.about == 'Второе');
      r.inject(old);
      r.inject({...last(), 'content': 'x', 'id': '0' * 64});
      final sk = randomHex(32), pub = await NostrCrypto.instance.publicKey(sk);
      final fake = await NostrCrypto.instance.sign(sk, pub, 30078, [
        ['d', 's'],
      ], old['content'] as String);
      r.inject({...fake.toJson(), 'pubkey': so.id});
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(sa.doc!.about, 'Второе');
      expect(a.hub.spaces, hasLength(1));
      // Чужие команды владельцу ничего не меняют, повтор старой заявки — тоже.
      final rev = so.doc!.rev;
      for (final e in [...r.events]) {
        r.inject(e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(so.doc!.rev, rev);
    });

    test('сервер или комнату удалили: из открытой комнаты выходят все', () async {
      final (o, so) = await owner();
      final (a, sa) = await guest('Аня', await o.hub.invite(so));
      await until(() => sa.active);
      await o.hub.act(so, {'t': 'room', 'title': 'Тест вторая', 'kind': 'talk'});
      await until(() => sa.doc!.rooms.length == 2);
      final two = sa.doc!.rooms.last, one = sa.doc!.rooms.first;
      await o.room.enter(so, so.doc!.rooms.last);
      await until(() => sa.liveIn(two.id) != null);
      await a.room.enter(sa, two);
      await until(() => o.room.members.length == 2);
      await o.hub.act(so, {'t': 'roomdel', 'id': two.id});
      await until(() => !o.room.inside && !a.room.inside);

      await o.room.enter(so, so.doc!.rooms.first);
      await until(() => sa.liveIn(one.id) != null);
      await a.room.enter(sa, one);
      await until(() => o.room.members.length == 2);
      await o.hub.act(so, {'t': 'delete'});
      await until(() => !o.room.inside && !a.room.inside);
      expect(a.room.space, isNull);
    });

    test('комната сервера: место, чат, исключение, обрыв, уход хозяина комнаты', () async {
      final (o, so) = await owner();
      final l = await o.hub.invite(so);
      final (a, sa) = await guest('Аня', l);
      final (b, sb) = await guest('Боря', l);
      await until(() => sa.active && sb.active);
      final room = sa.doc!.rooms.single;
      // Открывает не владелец, а обычный участник.
      await a.room.enter(sa, room);
      expect(a.room.isHost, isTrue);
      await until(() => so.liveIn(room.id) != null && sb.liveIn(room.id) != null);
      expect(so.liveIn(room.id)!.hostName, 'Аня');
      await Future.wait([o.room.enter(so, room), b.room.enter(sb, room)]);
      expect(b.room.isHost, isFalse);
      await until(() => a.room.members.length == 3 && b.room.members.length == 3);
      expect({for (final m in b.room.members) m.name}, {'Аня', 'Хозяин', 'Боря'});
      a.room.send({
        't': 'content',
        'v': {'type': 'chapter', 'id': 'x1', 'title': 'Тест: глава'},
      });
      await until(() => b.room.content?['id'] == 'x1' && o.room.content?['id'] == 'x1');
      a.room.send({'t': 'chat', 'v': 'привет'});
      await until(() => b.room.messages.any((m) => m.name == 'Аня' && m.text == 'привет'));
      // Гость не управляет комнатой.
      b.room.send({'t': 'content', 'v': null});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(a.room.content, isNotNull);
      // Ретранслятор оборвал всех: каждый возвращается на своё место.
      r.cut();
      await until(() => !sa.online || !sb.online);
      await until(() => sa.online && sb.online && so.online, 'снова на связи');
      a.room.send({'t': 'chat', 'v': 'после обрыва'});
      await until(() => b.room.messages.any((m) => m.text == 'после обрыва'));
      // Запрет на сервере действует и в открытой комнате.
      await o.hub.act(so, {'t': 'ban', 'pub': sb.me});
      await until(() => !b.room.inside, 'исключённый вышел');
      await until(() => a.room.members.length == 2);
      await a.room.leave();
      await until(() => !o.room.inside);
      await until(() => so.liveIn(room.id) == null, 'комната больше не открыта');
      // Комната остаётся на сервере: её открывает другой.
      await o.room.enter(so, room);
      expect(o.room.isHost, isTrue);
    });

    test('свой сервер переносится файлом с паролем', () async {
      final (o, so) = await owner();
      final file = await o.hub.exportServer(so, 'пароль');
      expect(file, isNot(contains(so.secretKey)));
      final n = device('Новый телефон');
      await expectLater(n.hub.importServer(file, 'не тот'), throwsA(isA<AppError>()));
      final s = await n.hub.importServer(file, 'пароль');
      expect(s.mine, isTrue);
      expect(s.doc!.name, 'Тест: клуб');
    });
  });
}
