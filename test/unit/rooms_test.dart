import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf_rooms/rooms.dart';

/// Настоящий сервер и настоящие соединения на этом компьютере.
class Guest {
  Guest(this.ws) {
    ws.listen((m) {
      final j = jsonDecode(m as String) as Map<String, dynamic>;
      all.add(j);
      if (j['t'] == 'joined' || j['t'] == 'room') room = j['room'] as Map<String, dynamic>;
      _new.add(j);
    }, onDone: () => closed = true);
  }
  final WebSocket ws;
  final all = <Map<String, dynamic>>[];
  final _new = StreamController<Map<String, dynamic>>.broadcast();
  Map<String, dynamic> room = {};
  bool closed = false;
  void send(Map<String, Object?> m) => ws.add(jsonEncode(m));

  Future<Map<String, dynamic>> ask(
    Map<String, Object?> m,
    String answer, [
    bool Function(Map<String, dynamic>)? where,
  ]) {
    final f = wait(answer, where);
    send(m);
    return f;
  }

  Future<Map<String, dynamic>> wait(String t, [bool Function(Map<String, dynamic>)? where]) => _new.stream
      .firstWhere((m) => m['t'] == t && (where?.call(m) ?? true))
      .timeout(
        const Duration(seconds: 5),
        onTimeout: () => fail('не дождались «$t», было: ${all.lastOrNull}'),
      );
}

Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 50 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }
  expect(ok(), isTrue);
}

void main() {
  late RoomServer s;
  setUp(() async {
    HttpOverrides.global = null;
    s = await RoomServer.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      limits: const RoomLimits(
        hold: Duration(milliseconds: 400),
        badJoins: 3,
        enter: Duration(milliseconds: 1500),
      ),
    );
  });
  tearDown(() => s.stop());
  Future<Guest> connect() async => Guest(await WebSocket.connect('ws://127.0.0.1:${s.port}/ws'));
  Future<(Guest, Map<String, dynamic>)> create([Map<String, Object?> o = const {}]) async {
    final g = await connect();
    return (g, await g.ask({'t': 'create', 'name': 'Ведущий', 'kind': 'read', ...o}, 'joined'));
  }

  Future<(Guest, Map<String, dynamic>)> join(String code, String name, {String? token}) async {
    final g = await connect();
    return (g, await g.ask({'t': 'join', 'code': code, 'name': name, 'token': ?token}, 'joined'));
  }

  test('позиция ведущего доходит до участника, участник управлять не может', () async {
    final (h, j) = await create();
    final code = h.room['code'] as String;
    expect(code, matches(RegExp(r'^[A-Z2-9]{8}$')));
    final (g, _) = await join(code.toLowerCase(), 'Гость');
    final pos = g.wait('pos');
    h.send({
      't': 'pos',
      'v': {'page': 4, 'part': 0.25},
    });
    expect((await pos)['v'], {'page': 4, 'part': 0.25});
    expect(
      (await g.ask({
        't': 'pos',
        'v': {'page': 9},
      }, 'error'))['code'],
      'not-host',
    );
    expect((await g.ask({'t': 'kick', 'id': j['you']}, 'error'))['code'], 'not-host');
    expect((await g.ask({'t': 'close'}, 'error'))['code'], 'not-host');
    // Опоздавший сразу получает место.
    final (_, late) = await join(code, 'Опоздавший');
    expect((late['pos'] as Map)['v'], {'page': 4, 'part': 0.25});
  });

  test('передача роли, выход ведущего, исключение и закрытая дверь', () async {
    final (h, _) = await create();
    final code = h.room['code'] as String;
    final (a, ja) = await join(code, 'А');
    final (b, jb) = await join(code, 'Б');
    await b.ask({'t': 'ready', 'v': true}, 'room');
    h.send({'t': 'role', 'id': ja['you']});
    await b.wait('room', (m) => (m['room'] as Map)['host'] == ja['you']);
    // Создатель управляет и после передачи роли, обычный участник — нет (SPEC, этап 3).
    expect((await b.ask({'t': 'lock', 'v': true}, 'error'))['code'], 'not-host');
    await h.ask({'t': 'lock', 'v': true}, 'room');
    await h.ask({'t': 'lock', 'v': false}, 'room');
    expect(
      (await h.ask({
        't': 'pos',
        'v': {'page': 1},
      }, 'error'))['code'],
      'not-host',
      reason: 'место ведёт только ведущий',
    );
    await a.ask({'t': 'lock', 'v': true}, 'room');
    final c = await connect();
    expect((await c.ask({'t': 'join', 'code': code, 'name': 'В'}, 'error'))['code'], 'locked');
    await a.ask({'t': 'lock', 'v': false}, 'room');
    final out = b.wait('kicked');
    a.send({'t': 'kick', 'id': jb['you']});
    await out;
    await a.wait('room', (m) => (m['room'] as Map)['code'] != code);
    expect(
      (await c.ask({'t': 'join', 'code': code}, 'error'))['code'],
      'no-room',
      reason: 'старый код не пускает',
    );
    final now = a.room['code'];
    expect((await c.ask({'t': 'join', 'code': now, 'token': jb['token']}, 'error'))['code'], 'kicked');
    a.send({'t': 'leave'});
    await h.wait('room', (m) => ((m['room'] as Map)['members'] as List).length == 1);
    expect(h.room['host'], (h.room['members'] as List).single['id'], reason: 'роль вернулась оставшемуся');
  });

  test('создатель: его не исключить, управление возвращает сам', () async {
    final (h, jh) = await create();
    final (a, ja) = await join(h.room['code'] as String, 'А');
    h.send({'t': 'role', 'id': ja['you']});
    await a.wait('room', (m) => (m['room'] as Map)['host'] == ja['you']);
    expect((await a.ask({'t': 'kick', 'id': jh['you']}, 'error'))['code'], 'not-host');
    expect((await a.ask({'t': 'quiet', 'id': jh['you'], 'v': true}, 'error'))['code'], 'no-member');
    await h.ask({'t': 'role', 'id': jh['you']}, 'room', (m) => (m['room'] as Map)['host'] == jh['you']);
  });

  test('наблюдатель видит место, но не пишет, не говорит и не раздаёт роли', () async {
    final (h, _) = await create({'chat': true});
    final (g, jg) = await join(h.room['code'] as String, 'Гость');
    await g.ask({'t': 'mic', 'v': true}, 'room');
    h.send({'t': 'quiet', 'id': jg['you'], 'v': true});
    final now = await g.wait('room', (m) => '${m['room']}'.contains('watch: true'));
    final me = ((now['room'] as Map)['members'] as List).cast<Map<String, dynamic>>().firstWhere(
      (x) => x['id'] == jg['you'],
    );
    expect((me['watch'], me['mic']), (true, null));
    for (final m in [
      {'t': 'chat', 'v': 'Тест'},
      {'t': 'react', 'v': '👍'},
      {'t': 'mic', 'v': true},
    ]) {
      expect((await g.ask(m, 'error'))['code'], 'watch-only');
    }
    expect((await g.ask({'t': 'quiet', 'id': jg['you'], 'v': false}, 'error'))['code'], 'not-host');
    final pos = g.wait('pos');
    h.send({
      't': 'pos',
      'v': {'page': 2, 'part': 0.5},
    });
    expect((await pos)['v'], {'page': 2, 'part': 0.5});
  });

  test('наблюдатель не возвращает голос ни новым входом, ни уходом ведущего', () async {
    final (h, jh) = await create({'chat': true});
    final code = h.room['code'] as String;
    final (g, jg) = await join(code, 'Наблюдатель');
    await h.ask({'t': 'quiet', 'id': jg['you'], 'v': true}, 'room');
    g.send({'t': 'leave'});
    await _until(() => (h.room['members'] as List).length == 1);
    // Вошёл как новый человек, без прежнего ключа.
    final (again, ja) = await join(code, 'Новое имя');
    expect((await again.ask({'t': 'chat', 'v': 'Тест'}, 'error'))['code'], 'watch-only');
    // Ведущий снял запрет — следующий вход обычный.
    await h.ask({'t': 'quiet', 'id': ja['you'], 'v': false}, 'room');
    final (free, jf) = await join(code, 'Третий');
    await h.ask({'t': 'quiet', 'id': ja['you'], 'v': true}, 'room');
    h.send({'t': 'leave'});
    await _until(() => free.room['host'] != jh['you']);
    expect(free.room['host'], jf['you'], reason: 'наблюдатель вошёл раньше, но не ведёт');
  });

  test('разговор: знакомство идёт только адресату и только между вошедшими', () async {
    final (h, jh) = await create();
    final code = h.room['code'] as String;
    final (a, ja) = await join(code, 'А');
    final (b, jb) = await join(code, 'Б');
    final offer = {
      't': 'rtc',
      'to': ja['you'],
      'v': {'type': 'offer', 'sdp': 'Тест', 'лишнее': 1},
    };
    await h.ask({'t': 'mic', 'v': false}, 'room');
    h.send(offer);
    // Соединения разные: ответ на ping значит, что сервер уже разобрал отправленное раньше него.
    await h.ask({'t': 'ping', 'c': 1}, 'pong');
    // Ждём именно свой микрофон: раньше может прийти чужое изменение состава.
    await a.ask({'t': 'mic', 'v': true}, 'room', (m) => '${m['room']}'.contains('mic: true'));
    expect(a.all.where((m) => m['t'] == 'rtc'), isEmpty, reason: 'А ещё не был в разговоре');
    final got = a.wait('rtc');
    h.send(offer);
    final m = await got;
    expect(m['from'], jh['you']);
    expect(m['v'], {'type': 'offer', 'sdp': 'Тест'});
    // Кто не в разговоре, ничего не пошлёт и не получит.
    b.send({...offer, 'to': jh['you']});
    h.send({...offer, 'to': jb['you']});
    expect((await h.ask({'t': 'rtc', 'to': ja['you'], 'v': 5}, 'error'))['code'], 'format');
    expect(b.all.where((m) => m['t'] == 'rtc'), isEmpty);
    expect(h.all.where((m) => m['t'] == 'rtc'), isEmpty);
    // Седьмой не помещается.
    for (var i = 0; i < 4; i++) {
      final (x, _) = await join(code, 'Тест $i');
      await x.ask({'t': 'mic', 'v': false}, 'room');
    }
    expect((await b.ask({'t': 'mic', 'v': true}, 'error'))['code'], 'call-full');
  });

  test('экран показывает только ведущий в разговоре; смена ведущего и выход выключают показ', () async {
    final (h, jh) = await create();
    final (a, ja) = await join(h.room['code'] as String, 'А');
    Object? screen(Map<String, dynamic> m) => (m['room'] as Map)['screen'];
    expect((await h.ask({'t': 'screen', 'v': true}, 'error'))['code'], 'not-host', reason: 'не в разговоре');
    await h.ask({'t': 'mic', 'v': false}, 'room', (m) => '${m['room']}'.contains('mic: false'));
    await a.ask({'t': 'mic', 'v': true}, 'room', (m) => '${m['room']}'.contains('mic: true'));
    expect((await a.ask({'t': 'screen', 'v': true}, 'error'))['code'], 'not-host');
    await h.ask({'t': 'screen', 'v': true}, 'room', (m) => screen(m) == jh['you']);
    await h.ask({'t': 'role', 'id': ja['you']}, 'room', (m) => (m['room'] as Map)['host'] == ja['you']);
    expect(h.room['screen'], isNull);
    await h.ask({'t': 'role', 'id': jh['you']}, 'room', (m) => (m['room'] as Map)['host'] == jh['you']);
    await h.ask({'t': 'mic', 'v': null}, 'room', (m) => screen(m) == null);
    await h.ask({'t': 'mic', 'v': false}, 'room', (m) => '${m['room']}'.contains('mic: false'));
    expect(h.room['screen'], isNull, reason: 'вернулся в разговор — показ сам не начинается');
  });

  test('обрыв связи: участник возвращается в своё место, не вернулся — роль уходит', () async {
    final (h, jh) = await create();
    final code = h.room['code'] as String;
    final (g, _) = await join(code, 'Гость');
    await h.ws.close();
    await g.wait(
      'room',
      (m) => ((m['room'] as Map)['members'] as List).any((x) => (x as Map)['online'] == false),
    );
    final (back, jb) = await join(code, 'Другое имя', token: jh['token'] as String);
    expect(jb['you'], jh['you']);
    expect(back.room['host'], jh['you']);
    await back.ws.close();
    await g.wait('room', (m) => (m['room'] as Map)['host'] != jh['you']);
  });

  test('новый код отменяет старое приглашение, закрытие сообщает всем', () async {
    final (h, _) = await create();
    final old = h.room['code'] as String;
    final (g, _) = await join(old, 'Гость');
    await h.ask({'t': 'newcode'}, 'room', (m) => (m['room'] as Map)['code'] != old);
    expect(h.room['code'], isNot(old));
    final c = await connect();
    expect((await c.ask({'t': 'join', 'code': old}, 'error'))['code'], 'no-room');
    final closed = g.wait('closed');
    h.send({'t': 'close'});
    await closed;
    expect(s.rooms, 0);
  });

  test('подбор кода, поток сообщений и мусор отклоняются', () async {
    final c = await connect();
    for (var i = 0; i < 3; i++) {
      expect((await c.ask({'t': 'join', 'code': 'AAAAAAA$i'}, 'error'))['code'], 'no-room');
    }
    expect((await c.ask({'t': 'join', 'code': 'AAAAAAAA'}, 'error'))['code'], 'wait');
    final (h, _) = await create();
    h.ws.add('не json');
    expect((await h.wait('error'))['code'], 'format');
    expect((await h.ask({'t': 'chat', 'v': 'привет'}, 'error'))['code'], 'chat-off');
    for (var i = 0; i < 60; i++) {
      h.send({'t': 'react', 'v': '👍'});
    }
    await h.wait('error', (m) => m['code'] == 'rate');
    final (big, _) = await create();
    big.ws.add('x' * 20000);
    expect((await big.wait('error'))['code'], 'size');
    await _until(() => big.closed);
  });

  test('вредные сообщения не роняют сервер и не портят комнату', () async {
    final deep = '${'[' * 7900}${']' * 7900}';
    final x = await connect();
    x.ws.add('{"t":"ping","c":$deep}');
    expect((await x.wait('error'))['code'], 'format');
    final (h, _) = await create();
    final (g, _) = await join(h.room['code'] as String, 'Гость');
    h.ws.add('{"t":"content","v":$deep}');
    expect((await h.wait('error'))['code'], 'format');
    h.ws.add('{"t":"content","v":{"type":"web","id":"https://a.b","title":$deep}}');
    await g.wait('room', (m) => (m['room'] as Map)['content'] != null);
    expect(g.room['content'], {'type': 'web', 'id': 'https://a.b', 'title': ''});
    for (final v in [
      {'type': 'exec', 'id': 'x'},
      {'type': 'web', 'id': 'x' * 3000},
      5,
    ]) {
      expect((await h.ask({'t': 'content', 'v': v}, 'error'))['code'], 'format');
    }
    expect(
      (await h.ask({
        't': 'pos',
        'v': {'page': -1},
      }, 'error'))['code'],
      'format',
    );
    final r = Random(7);
    for (var i = 0; i < 12; i++) {
      final z = await connect();
      z.ws.add(String.fromCharCodes([for (var k = 0; k < 400; k++) 32 + r.nextInt(900)]));
    }
    await create();
  });

  test('чужие неверные коды не мешают вернуться, комнаты нельзя плодить', () async {
    final (h, jh) = await create();
    final c = await connect();
    for (var i = 0; i < 4; i++) {
      await c.ask({'t': 'join', 'code': 'AAAAAAA$i'}, 'error');
    }
    await h.ws.close();
    await join(h.room['code'] as String, 'x', token: jh['token'] as String);
    for (var i = 0; i < 5; i++) {
      await create();
    }
    expect((await (await connect()).ask({'t': 'create'}, 'error'))['code'], 'wait');
  });

  test('ведущий, потерявший связь надолго, снова ведущий', () async {
    final (h, jh) = await create();
    final code = h.room['code'] as String;
    await h.ws.close();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final (stranger, js) = await join(code, 'Чужой');
    expect(stranger.room['host'], isNot(js['you']), reason: 'гость не становится ведущим сам');
    final (back, jb) = await join(code, 'x', token: jh['token'] as String);
    expect(back.room['host'], jb['you']);
  });

  test('страница браузера не подключается, молчащее соединение закрывается', () async {
    await expectLater(
      WebSocket.connect('ws://127.0.0.1:${s.port}/ws', headers: {'origin': 'https://evil.example'}),
      throwsA(isA<WebSocketException>()),
    );
    final c = await connect();
    await _until(() => c.closed);
  });

  test('двадцать участников получают каждую позицию, двадцать первый не входит', () async {
    final (h, _) = await create();
    final code = h.room['code'] as String;
    final guests = [for (var i = 1; i < 20; i++) (await join(code, 'Гость $i')).$1];
    final extra = await connect();
    expect((await extra.ask({'t': 'join', 'code': code}, 'error'))['code'], 'full');
    final delays = <int>[];
    for (var n = 1; n <= 20; n++) {
      final sw = Stopwatch()..start();
      final got = [for (final g in guests) g.wait('pos', (m) => (m['v'] as Map)['page'] == n)];
      h.send({
        't': 'pos',
        'v': {'page': n},
      });
      await Future.wait(got);
      delays.add(sw.elapsedMilliseconds);
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }
    delays.sort();
    // ignore: avoid_print
    print('20 участников, 20 позиций: середина ${delays[10]} мс, худшая ${delays.last} мс');
    expect(delays.last, lessThan(1000));
  });
}
