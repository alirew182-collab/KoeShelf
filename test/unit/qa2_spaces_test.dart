// ignore_for_file: unused_local_variable

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/spaces/space.dart';
import 'package:koeshelf/features/spaces/spaces.dart';

import '../fake_relay.dart';
import 'spaces_test.dart' show Device, until;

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
    await until(() => !s.dirty, 'документ сохранён');
    return (d, s);
  }

  Future<List<String>> onDisk(Device d) async {
    final h = SpacesHub(folder: d.dir);
    await h.load();
    final l = [for (final s in h.spaces) s.name];
    h.dispose();
    return l;
  }

  test('S1 одна неудачная запись на диск не выключает сохранение серверов', () async {
    final (o, so) = await owner();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Ждём, пока закончится своя запись: на занятом компьютере она дольше 300 мс.
    while (File('${o.dir.path}/spaces.json.part').existsSync()) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    // Диск на миг отказал: временный файл занят.
    final block = Directory('${o.dir.path}/spaces.json.part')..createSync();
    Object? first;
    await o.hub
        .create(name: 'Тест: второй', myName: 'Хозяин', relays: [r.url])
        .then<void>((_) {}, onError: (Object e) => first = e);
    block.deleteSync();
    Object? second;
    await o.hub
        .create(name: 'Тест: третий', myName: 'Хозяин', relays: [r.url])
        .then<void>((_) {}, onError: (Object e) => second = e);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final l = await onDisk(o);
    expect(so.mine, isTrue);
    expect(l, contains('Тест: третий'));
  });

  test('S2б сервер только что создан: комната открывается сразу, без «Нет связи»', () async {
    final d = device('Хозяин');
    final s = await d.hub.create(name: 'Тест: клуб', myName: 'Хозяин', relays: [r.url]);
    await d.room.enter(s, s.doc!.rooms.first);
    expect(d.room.isHost, isTrue);
  });

  test('S3 хозяин комнаты пропал: комнату можно открыть самому', () async {
    final (o, so) = await owner();
    final link = await o.hub.invite(so);
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    await until(() => sa.active);
    final room = sa.doc!.rooms.single;
    await a.room.enter(sa, room);
    await until(() => so.liveIn(room.id) != null);
    // Телефон Ани разрядился: прощания не было.
    await sa.pool!.close();
    final sw = Stopwatch()..start();
    Object? e1, e2;
    await o.room.enter(so, room).then<void>((_) {}, onError: (Object e) => e1 = e);
    await o.room.enter(so, room).then<void>((_) {}, onError: (Object e) => e2 = e);
    expect(o.room.inside, isTrue);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('S4 вход на сервер без интернета, приложение закрыли: заявка не пропадает', () async {
    final (o, so) = await owner();
    final link = await o.hub.invite(so);
    await until(() => !so.dirty);
    final port = r.port, kept = [...r.events];
    await r.stop();
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    await a.close();
    r = await FakeRelay.start(port);
    r.events.addAll(kept);
    a.open();
    await a.hub.load();
    final s2 = a.hub.byId(so.id)!;
    await until(() => s2.online && so.online, 'обе стороны на связи', 60);
    for (var i = 0; i < 100 && !s2.active; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(s2.active, isTrue);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('S4б то же без закрытия приложения', () async {
    final (o, so) = await owner();
    final link = await o.hub.invite(so);
    await until(() => !so.dirty);
    final port = r.port, kept = [...r.events];
    await r.stop();
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    r = await FakeRelay.start(port);
    r.events.addAll(kept);
    await until(() => sa.active, 'заявка дошла сама', 60);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('S5 вышел с сервера и вернулся по той же ссылке', () async {
    final (o, so) = await owner();
    final link = await o.hub.invite(so);
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    await until(() => sa.active);
    await a.hub.forget(sa);
    await until(() => so.doc!.members.length == 1, 'владелец узнал');
    final s2 = await a.hub.join(link, 'Аня');
    await until(() => s2.active, 'снова внутри');
    expect(so.doc!.members.length, 2);
  });

  test('S6 вышел без интернета: владелец узнаёт, когда связь вернулась, даже после перезапуска', () async {
    final (o, so) = await owner();
    final link = await o.hub.invite(so);
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    await until(() => sa.active);
    final port = r.port, kept = [...r.events];
    await r.stop();
    await a.hub.forget(sa);
    expect(a.hub.spaces, isEmpty);
    a.c.dispose();
    a.open();
    r = await FakeRelay.start(port);
    r.events.addAll(kept);
    await a.hub.load();
    expect(a.hub.spaces, isEmpty, reason: 'в списке сервера уже нет');
    await until(() => so.doc!.members.length == 1, 'владелец узнал', 60);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('S7 отозванная заявка пропадает у владельца', () async {
    final (o, so) = await owner(Access.approve);
    final link = await o.hub.invite(so);
    final a = device('Аня'), sa = await a.hub.join(link, 'Аня');
    await until(() => so.desk!.pending.length == 1 && sa.status == 'wait', 'заявка пришла');
    await a.hub.forget(sa);
    await until(() => so.desk!.pending.isEmpty, 'заявки больше нет');
  });

  test('T1 прежний spaces.json', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory.systemTemp.createTempSync('koeqt');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = SpacesHub(folder: dir);
    await a.create(name: 'Тест: клуб', myName: 'Я', relays: []);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    a.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final f = File('${dir.path}/spaces.json');
    final j = jsonDecode(f.readAsStringSync()) as List;
    (j.single as Map)['done'] = ['ab' * 32]; // прежний формат: список номеров
    f.writeAsStringSync(jsonEncode(j));
    final b = SpacesHub(folder: dir);
    await b.load();
    expect(b.spaces.length, 1);
    b.dispose();
  });
}
