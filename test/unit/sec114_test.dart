import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/startup.dart';
import 'package:koeshelf/core/network/safe_image.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/media_check.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/reader/book.dart';
import 'package:koeshelf/features/sources/web_place.dart';
import 'package:koeshelf_rooms/rooms.dart';

import '../helpers.dart';

/// PNG с заявленным размером: сами точки не нужны, проверяется только заголовок.
Uint8List png(int w, int h) {
  List<int> chunk(String t, List<int> d) {
    final body = [...ascii.encode(t), ...d];
    final n = ByteData(4)..setUint32(0, d.length), c = ByteData(4)..setUint32(0, getCrc32(body));
    return [...n.buffer.asUint8List(), ...body, ...c.buffer.asUint8List()];
  }

  final head = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8);
  final rows = const ZLibEncoder().encode(Uint8List((w + 1) * (h > 100 ? 1 : h)));
  return Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    ...chunk('IHDR', head.buffer.asUint8List()), ...chunk('IDAT', rows), ...chunk('IEND', const []),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('koe_sec'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('S-1: ключ входа не попадает в место просмотра, но страницы не смешиваются', () {
    final a = placeKey('https://kino.test/v?id=5&access_token=SECRETTEST');
    expect(a, isNot(contains('SECRETTEST')));
    expect(a, startsWith('web:kino.test/v?id=5'));
    expect(a, isNot(placeKey('https://kino.test/v?id=5&access_token=OTHER')));
    expect(placeKey('https://kino.test/v?id=5'), 'web:kino.test/v?id=5');
  });

  test('S-2: список адресов под видом видео не открывается', () async {
    Future<void> run(List<int> b) async => checkMedia((File('${dir.path}/a.mp4')..writeAsBytesSync(b)).path);
    for (final s in [
      '#EXTM3U\nhttp://127.0.0.1/x',
      '\n  [playlist]\nFile1=x',
      '#EXTM3U\n#\u0001\u0000\n//host/x',
      'edl://x',
      '//host/share/a.mp4\n',
      '<?xml version="1.0"?>',
      '[InternetShortcut]\nURL=http://127.0.0.1/x\n\u0001',
      '<!-- x -->\u007f<MPD type="static">',
      'FILE "http://127.0.0.1/x" WAVE\n\u0001',
      'ID3\u0003\u0000\u0000 <MPD >',
    ]) {
      await expectLater(run(latin1.encode(s)), throwsA(isA<AppError>()), reason: s);
    }
    // UTF-16 с меткой: её начало похоже на звук MP3.
    await expectLater(
      run([
        0xFF,
        0xFE,
        for (final c in ascii.encode('http://127.0.0.1/x\n')) ...[c, 0],
      ]),
      throwsA(isA<AppError>()),
    );
    await run([0xFF, 0xFB, 0x90, 0x64, 0, 0, 0, 0]);
    await run([0xFF, 0xF1, 0x50, 0x80, 0, 0, 0, 0]);
    await run([0x1A, 0x45, 0xDF, 0xA3, 0, 0, 0, 0]);
    await run([0, 0, 0, 24, ...ascii.encode('ftypmp42'), 0, 0, 0, 0]);
    await run([...ascii.encode('ID3'), 3, 0, 0, 0, 0]);
    await run([...ascii.encode('RIFF'), 0, 1, 2, 3, ...ascii.encode('WAVEfmt ')]);
  });

  test('S-3, S-9: чужая копия не приносит файловые адреса и согласия', () async {
    final a = memoryDb(), b = memoryDb();
    addTearDown(a.close);
    addTearDown(b.close);
    for (final (kind, t) in [
      ('web', 'file://evil/share'),
      ('web', 'https://ok.test/1'),
      ('page', '/settings'),
      ('page', '/chapter/ext%3A1%3A%2Fa(b)?p=4'),
    ]) {
      await a.into(a.bookmarks).insert(BookmarksCompanion.insert(kind: kind, target: t, title: 'Тест'));
    }
    for (final u in ['file://evil/v', 'https://ok.test/v']) {
      await a
          .into(a.webPlaces)
          .insert(WebPlacesCompanion.insert(key: u, url: u, title: 'Тест', query: '', source: 'web'));
    }
    await a
        .into(a.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            kind: 'web',
            target: 'https://ok.test/2?access_token=TEST&p=3',
            title: 'Тест',
          ),
        );
    for (final k in ['google_ok', 'save_history', 'safe_search', 'anime_mild', 'excluded_genres']) {
      await a.into(a.settingsTable).insert(SettingsTableCompanion.insert(key: k, value: '1'));
    }
    final s = BackupService(b);
    final j = jsonDecode(await BackupService(a).export()) as Map<String, dynamic>;
    expect(j['settings'], isEmpty);
    expect(jsonEncode(j), isNot(contains('access_token')));
    j['settings'] = {'google_ok': '1', 'save_history': '1', 'safe_search': '0'};
    final text = jsonEncode(j);
    await s.apply(await s.preview(text), settings: true);
    expect(
      [for (final x in await b.select(b.bookmarks).get()) x.target],
      ['https://ok.test/1', '/chapter/ext%3A1%3A%2Fa(b)?p=4', 'https://ok.test/2?p=3'],
      reason: 'закладка главы переезжает вместе с копией',
    );
    expect([for (final x in await b.select(b.webPlaces).get()) x.url], ['https://ok.test/v']);
    expect(await b.select(b.settingsTable).get(), isEmpty);
  });

  test('S-4: страница-бомба в CBZ не раскрывается ни с первого, ни со второго раза', () async {
    final z = Archive()
      ..addFile(ArchiveFile.bytes('1.png', png(20000, 20000)))
      ..addFile(ArchiveFile.bytes('2.png', png(40, 40)));
    final f = File('${dir.path}/b.cbz')..writeAsBytesSync(ZipEncoder().encode(z));
    final b = await ImageBook.open(f.path, 'cbz');
    await expectLater(b.page(0), throwsA(isA<AppError>()));
    await expectLater(b.page(0), throwsA(isA<AppError>()));
    expect(await b.page(1), isNotEmpty);
  });

  test('S-8: молчащие соединения с одного адреса ограничены, сервер отвечает', () async {
    HttpOverrides.global = null;
    final s = await RoomServer.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      limits: const RoomLimits(perAddress: 2),
      patience: const Duration(milliseconds: 900),
    );
    addTearDown(s.stop);
    final l = [for (var i = 0; i < 20; i++) await Socket.connect('127.0.0.1', s.port)];
    var closed = 0;
    for (final x in l) {
      x.listen((_) {}, onDone: () => closed++, onError: (Object _) => closed++);
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(closed, 12);
    // Молчуны ушли сами: терпение кончилось.
    for (var i = 0; i < 50 && closed < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(closed, 20);
    for (final x in l) {
      x.destroy();
    }
    // Терпение здесь 0,9 с: на занятом компьютере и честный запрос может не успеть. Тогда пробуем ещё раз.
    int? code;
    for (var i = 0; i < 3 && code == null; i++) {
      try {
        code = (await (await HttpClient().get('127.0.0.1', s.port, '/')).close()).statusCode;
      } on HttpException catch (e) {
        printOnFailure('$e');
      }
    }
    expect(code, isNotNull);
    expect(code, lessThan(500));
  });

  test('зависшая картинка не останавливает остальные', () async {
    oneAtATime(() => Completer<void>().future).ignore();
    const wait = Duration(milliseconds: 80);
    expect(await oneAtATime(() async => 7, patience: wait).timeout(const Duration(seconds: 2)), 7);
    forgetTurns();
  });

  test('без истории браузер забывает, где бывали, а разрешения помнит', () {
    final out = withoutVisits(
      '{"a":1,"profile":{"content_settings":{"exceptions":{"site_engagement":{"https://a.test":1},'
      '"media_engagement":{"https://a.test":1},"cookies":{"https://b.test":2}}}}}',
    );
    expect(out, isNot(contains('a.test')));
    expect(out, contains('b.test'));
    expect(withoutVisits('мусор'), 'мусор');
  });
}
