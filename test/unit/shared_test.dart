// Совместное: глава из источника у другого участника, поддельные адреса, права создателя. Данные: Тест.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/rooms/call.dart';
import 'package:koeshelf/features/rooms/room_client.dart';

import '../fake_engine.dart';
import '../helpers.dart';

ProviderContainer _device(FakeEngine e, [String name = 'Тест']) {
  final db = memoryDb();
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      settingsProvider.overrideWith(() => SettingsNotifier({'room_name': name})),
      extensionEngineProvider.overrideWithValue(e),
      dioProvider.overrideWithValue(
        fakeDio(FakeAdapter((_, _) => jsonBody({'result': 'ok', 'data': <Object>[], 'total': 0}))),
      ),
    ],
  );
  addTearDown(() async {
    await c.read(roomProvider).leave();
    c.dispose();
    await db.close();
  });
  return c;
}

Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 80 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(ok(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => HttpOverrides.global = null);

  test('глава источника открывается у друга с таким же источником', () async {
    final a = _device(FakeEngine()), b = _device(FakeEngine());
    for (final c in [a, b]) {
      await c.read(extensionsProvider).install('test.11');
    }
    final id = await a
        .read(extensionsProvider)
        .open((await a.read(extensionsProvider).engine.details('11', '/manga/2', '')));
    final chapters = a.read(chaptersProvider);
    await chapters.sync(id, 'ru');
    final one = (await chapters.watch(id, 'ru').first)[1];
    final link = await chapters.shared(one);
    expect(link, startsWith('ext://11/chapter?'));
    final got = await b.read(chaptersProvider).adoptShared(link);
    expect(got, one.id);
    expect(
      (await b
          .read(chaptersProvider)
          .pages((await b.read(chaptersProvider).watch(1, 'ru').first).firstWhere((x) => x.id == got))),
      hasLength(2),
    );
  });

  test('мангу у друга ещё не открывали: она находится по названию', () async {
    final a = _device(FakeEngine()), b = _device(_Fresh());
    for (final c in [a, b]) {
      await c.read(extensionsProvider).install('test.11');
    }
    final r = a.read(extensionsProvider), chapters = a.read(chaptersProvider);
    final id = await r.open(await r.engine.details('11', '/manga/2', ''));
    await chapters.sync(id, 'ru');
    final one = (await chapters.watch(id, 'ru').first).first, link = await chapters.shared(one);
    expect(link.length, lessThanOrEqualTo(2048));
    expect(await b.read(chaptersProvider).adoptShared(link), one.id);
    // Прежняя версия названия не присылает: ответ понятный, а не сбой.
    final u = Uri.parse(link), old = _device(_Fresh());
    await old.read(extensionsProvider).install('test.11');
    await expectLater(
      old
          .read(chaptersProvider)
          .adoptShared('${u.replace(queryParameters: {...u.queryParameters}..remove('t'))}'),
      throwsA(isA<AppError>()),
    );
  });

  test('та же глава узнаётся, даже если манга названа у друга иначе', () {
    Map<String, Object?> at(String site, String c, String t) => {
      'type': 'chapter',
      'id': Uri(scheme: 'ext', host: site, path: '/chapter', queryParameters: {'c': c, 't': t}).toString(),
    };
    expect(RoomClient.same(at('11', '/1', 'Тест'), at('11', '/1', 'Test')), isTrue);
    expect(RoomClient.same(at('11', '/1', 'Тест'), at('11', '/2', 'Тест')), isFalse);
    expect(RoomClient.same(at('11', '/1', 'Тест'), at('12', '/1', 'Тест')), isFalse);
  });

  test('нет такого источника — сказано, какого; поддельный адрес не запрашивается', () async {
    final e = FakeEngine(), c = _device(e);
    final link = Uri(
      scheme: 'ext',
      host: '11',
      path: '/chapter',
      queryParameters: {'c': '/ch/1', 'm': '/manga/1', 'l': 'ru', 'n': 'Тест источник'},
    );
    await expectLater(
      c.read(chaptersProvider).adoptShared('$link'),
      throwsA(isA<AppError>().having((x) => x.message, 'текст', contains('Тест источник'))),
    );
    await c.read(extensionsProvider).install('test.11');
    e.asked.clear();
    for (final bad in [
      '@evil.test/x',
      '.evil.test/x',
      'evil.test/x',
      ':80/x',
      'pany',
      '//evil.test/x',
      'https://evil.test/',
      '/a b',
      r'\\evil\x',
      '',
    ]) {
      for (final k in ['c', 'm']) {
        await expectLater(
          c
              .read(chaptersProvider)
              .adoptShared('${link.replace(queryParameters: {...link.queryParameters, k: bad})}'),
          throwsA(isA<AppError>()),
          reason: '$k=$bad',
        );
      }
    }
    expect(e.asked, isEmpty);
  });

  test('сайты ведущего: лишнее отбрасывается, участник их не меняет', () async {
    final h = _device(FakeEngine(), 'Тест ведущий').read(roomProvider);
    final g = _device(FakeEngine(), 'Тест друг').read(roomProvider);
    await h.create(title: 'Тест', kind: 'read');
    await g.join(h.invite);
    h.send({
      't': 'sources',
      'v': [
        {'id': '11', 'pkg': 'test.11', 'name': 'Тест ${'я' * 90}', 'home': 'https://evil.test'},
        {'id': '../x', 'pkg': 'test.12', 'name': 'Тест'},
        {'id': '12', 'pkg': 'https://evil.test/a.apk', 'name': 'Тест'},
        'мусор',
        for (var i = 0; i < 40; i++) {'id': '9$i', 'pkg': 'test.$i', 'name': 'Тест'},
      ],
    });
    await _until(() => g.sources.isNotEmpty);
    expect(g.sources.length, lessThanOrEqualTo(20));
    expect(g.sources.first.name.length, lessThanOrEqualTo(40));
    expect(g.sources.map((s) => s.pkg), isNot(contains(startsWith('https'))));
    final was = g.sources.length, note = g.notes.stream.first;
    g.send({'t': 'sources', 'v': <Object>[]});
    await note;
    expect(h.sources.length, was);
  });

  test('седьмой в разговоре: комната отказала, и приложение не делает вид, что он говорит', () async {
    final h = _device(FakeEngine(), 'Тест 0').read(roomProvider);
    await h.create(title: 'Тест', kind: 'talk', limit: 10);
    final six = [h, for (var i = 1; i < 6; i++) _device(FakeEngine(), 'Тест $i').read(roomProvider)];
    for (final r in six) {
      if (r != h) await r.join(h.invite);
      r.send({'t': 'mic', 'v': false});
    }
    final c = _device(FakeEngine(), 'Тест 7'), r = c.read(roomProvider), call = c.read(callProvider);
    await r.join(h.invite);
    await _until(() => r.members.where((m) => m.mic != null).length == 6);
    final told = <String>[];
    r.notes.stream.listen(told.add);
    await call.join(speak: false);
    await _until(() => told.isNotEmpty && !call.inside);
    expect(call.talking, isFalse);
  });

  test('создатель передал ведение и вернул себе; наблюдатель слышит объяснение', () async {
    final h = _device(FakeEngine(), 'Тест создатель').read(roomProvider);
    final g = _device(FakeEngine(), 'Тест друг').read(roomProvider);
    await h.create(title: 'Тест', kind: 'read', chat: true);
    await g.join(h.invite);
    h.send({'t': 'role', 'id': g.me});
    await _until(() => g.isHost && !h.isHost);
    expect((h.isMaker, g.isMaker), (true, false));
    h.send({'t': 'role', 'id': h.me});
    await _until(() => h.isHost);
    h.send({'t': 'quiet', 'id': g.me, 'v': true});
    await _until(() => g.mine?.watch ?? false);
    final note = g.notes.stream.first;
    g.send({'t': 'react', 'v': '👍'});
    expect(await note, contains('наблюдатель'));
  });

  test('адрес своего посредника для звука проверяется', () {
    expect(turnServer({'turn_url': 'turn:t.test:3478', 'turn_user': 'a', 'turn_pass': 'b'}), {
      'urls': 'turn:t.test:3478',
      'username': 'a',
      'credential': 'b',
    });
    expect(turnServer({'turn_url': 'turns:t.test:443?transport=tcp'}), isNotNull);
    for (final bad in ['', 'https://t.test', 'turn:', 'turn:a b', 'stun:x']) {
      expect(turnServer({'turn_url': bad}), isNull, reason: bad);
    }
  });
}

/// Движок на компьютере, где эту мангу ещё не открывали: без верного названия карточки нет.
class _Fresh extends FakeEngine {
  @override
  Future<ExtManga> details(String source, String url, String title) async =>
      title == 'Тест манга 2' ? super.details(source, url, title) : throw extError('http404', url);
}
