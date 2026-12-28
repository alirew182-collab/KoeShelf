import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/downloads/download_manager.dart';
import 'package:koeshelf/features/notifications/notification_service.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late HttpServer server;
  late Directory dir;
  late DownloadManager m;
  final data = List.generate(400000, (i) => i % 251);
  final ranges = <String?>[];
  var fail = false;
  var settings = const AppSettings({});

  DownloadManager manager() => DownloadManager(
    db,
    Dio(),
    () => settings,
    NotificationService(db, () => settings),
    directory: () async => dir,
    online: () async => true,
  );

  test('стирание: начатая загрузка прекращается и ничего не записывает', () async {
    final slow = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => slow.close(force: true));
    slow.listen((r) async {
      r.response.contentLength = 1000000;
      r.response.add(List.filled(1000, 1));
      await r.response.flush();
    });
    final m = manager();
    addTearDown(m.dispose);
    await m.enqueue('http://127.0.0.1:${slow.port}/a.mp4', title: 'Тест');
    await db.select(db.downloadJobs).watchSingle().firstWhere((j) => j.state == 'running');
    await m.stopAll();
    expect(await db.select(db.downloadJobs).get(), isEmpty);
    expect(await db.select(db.localMedia).get(), isEmpty);
    expect(await db.select(db.notifications).get(), isEmpty);
  });

  setUp(() async {
    db = memoryDb();
    dir = await Directory.systemTemp.createTemp('koeshelf_test');
    settings = const AppSettings({});
    fail = false;
    ranges.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      final range = r.headers.value('range');
      if (r.method == 'GET') ranges.add(range);
      if (fail) {
        r.response.statusCode = 500;
        return r.response.close();
      }
      if (r.uri.path == '/page') {
        r.response.headers.contentType = ContentType.html;
        r.response.write('<html>');
        return r.response.close();
      }
      final from = range == null ? 0 : int.parse(range.substring(6, range.length - 1));
      r.response.statusCode = range == null ? 200 : 206;
      r.response.headers.set('etag', '"1"');
      r.response.headers.contentType = ContentType('video', 'mp4');
      r.response.contentLength = data.length - from;
      try {
        for (var i = from; i < data.length; i += 20000) {
          r.response.add(data.sublist(i, i + 20000 > data.length ? data.length : i + 20000));
          await r.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await r.response.close();
      } catch (_) {
        // Клиент закрыл соединение — это часть теста паузы.
      }
    });
    m = manager();
  });
  tearDown(() async {
    m.dispose();
    await server.close(force: true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await db.close();
    await dir.delete(recursive: true);
  });

  String url(String p) => 'http://127.0.0.1:${server.port}/$p';
  Future<DownloadJob> until(int id, Set<String> states) =>
      (db.select(db.downloadJobs)..where((t) => t.id.equals(id)))
          .watchSingle()
          .firstWhere((j) => states.contains(j.state))
          .timeout(const Duration(seconds: 15));

  test('загрузка целиком и защита от повтора', () async {
    final id = await m.enqueue(url('a.mp4'), title: 'Мой: файл?');
    final j = await until(id, {'done', 'failed'});
    expect(j.error, isNull);
    expect(await File(j.filePath).readAsBytes(), data);
    expect(File('${j.filePath}.part').existsSync(), isFalse);
    expect((await db.select(db.localMedia).getSingle()).downloaded, isTrue);
    await expectLater(m.enqueue(url('a.mp4')), throwsA(isA<AppError>()));
  });

  test('пауза, перезапуск приложения и докачка с того же места', () async {
    settings = const AppSettings({'speed_limit': '200'});
    final id = await m.enqueue(url('b.mp4'));
    await until(id, {'running'});
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await m.pause(id);
    final paused = await until(id, {'paused'});
    expect(paused.received, inExclusiveRange(0, data.length));
    m.dispose();
    settings = const AppSettings({});
    m = manager();
    await m.restore();
    await m.resume(id);
    final j = await until(id, {'done', 'failed'});
    expect(ranges.last, 'bytes=${paused.received}-');
    expect(await File(j.filePath).readAsBytes(), data);
  });

  test('ошибка сервера и повтор', () async {
    fail = true;
    final id = await m.enqueue(url('c.mp4'));
    expect((await until(id, {'failed'})).error, contains('500'));
    fail = false;
    await m.resume(id);
    expect((await until(id, {'done'})).total, data.length);
  });

  test('YouTube, страницы и чужие схемы отклоняются', () async {
    for (final u in [
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://youtu.be/x',
      'https://r1.googlevideo.com/v.mp4',
      'file:///c:/x.mp4',
      'привет',
    ]) {
      expect(() => DownloadManager.validate(u), throwsA(isA<AppError>()), reason: u);
    }
    await expectLater(m.enqueue(url('page')), throwsA(isA<AppError>()));
  });

  test('безопасные имена файлов', () {
    expect(DownloadManager.safeName('../../a:b?.mp4'), isNot(contains('/')));
    expect(DownloadManager.safeName('CON'), 'файл');
    expect(DownloadManager.safeName('   '), 'файл');
  });

  test('чужой файл не удаляется с диска', () async {
    final f = await File('${dir.path}/own.cbz').writeAsString('x');
    await m.importPath(f.path);
    await m.removeMedia(await db.select(db.localMedia).getSingle(), deleteFile: true);
    expect(f.existsSync(), isTrue);
  });
}
