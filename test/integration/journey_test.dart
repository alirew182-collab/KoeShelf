import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/app.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/network/http.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/downloads/download_manager.dart';
import 'package:koeshelf/features/player/local_player.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../helpers.dart';
import '../unit/reader_test.dart' show epub;
import '../widget/harness.dart';

const _feedId = 'UCaaaaaaaaaaaaaaaaaaaaaa';

/// Лента YouTube с выдуманным каналом.
const _feed =
    '<feed xmlns="http://www.w3.org/2005/Atom" xmlns:yt="http://www.youtube.com/xml/schemas/2015" '
    'xmlns:media="http://search.yahoo.com/mrss/"><title>Тест: канал</title><author><name>Тест: канал</name></author>'
    '<entry><yt:videoId>testfeed001</yt:videoId><yt:channelId>$_feedId</yt:channelId>'
    '<title>Тест: Своя история главы 1-10 озвучка манхвы</title><published>2026-12-20T10:00:00+00:00</published>'
    '<media:group><media:title>x</media:title><media:description>Озвучка</media:description></media:group></entry></feed>';

void main() {
  setUpAll(() async {
    await loadFonts();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('путь пользователя: добавить, сохранить, перезапустить, скачать, восстановить копию', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('koeshelf_journey');
    addTearDown(() => dir.deleteSync(recursive: true));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['wifi'],
    );
    final net = FakeAdapter((o, _) {
      if (o.uri.path.contains('feeds')) {
        return ResponseBody.fromString(
          _feed,
          200,
          headers: {
            'content-type': ['text/xml'],
          },
        );
      }
      throw const SocketException('нет сети');
    });

    Future<ProviderContainer> launch() async {
      final db = AppDatabase(NativeDatabase(File(p.join(dir.path, 'app.sqlite'))));
      final settings = await live(t, () => SettingsNotifier.load(db));
      late LocalPlayer player;
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          dbProvider.overrideWithValue(db),
          dioProvider.overrideWithValue(fakeDio(net)),
          settingsProvider.overrideWith(() => SettingsNotifier(settings)),
          localPlayerProvider.overrideWith((_) => player),
        ],
      );
      player = LocalPlayer.idle(c);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: KoeShelfApp(routerOverride: createRouter()),
        ),
      );
      await settle(t);
      return c;
    }

    Future<void> quit(ProviderContainer c) async {
      await close(t);
      final db = c.read(dbProvider);
      c.dispose();
      await live(t, db.close);
    }

    // Первый запуск без сети.
    var c = await launch();
    await t.tap(find.text('Русский'));
    await settle(t);
    await t.tap(find.text('Просто посмотреть'));
    await settle(t);

    // Своё произведение.
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.digit2);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(t);
    await t.tap(find.byTooltip('Ещё').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Добавить произведение'));
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, 'Название'), 'Тест: Своя история');
    await t.tap(find.text('Добавить'));
    await settle(t, 12);
    expect(find.textContaining('лучше почитать, чем смотреть'), findsOneWidget);

    // На полку и отметка главы.
    await t.tap(find.text('На полку'));
    await settle(t, 4);
    await t.tap(find.text('Читаю').last);
    await settle(t);

    // Канал по ссылке.
    var db = c.read(dbProvider);
    await live(t, () async {
      final ch = await c.read(channelsProvider).add('https://www.youtube.com/channel/$_feedId');
      expectSync(ch.title, 'Тест: канал');
      await c.read(channelsProvider).refreshChannel(_feedId);
      await c.read(matchingProvider).run();
      await c.read(libraryProvider).saveProgress('yt:testfeed001', 321, 4000, watched: 60);
    });
    await settle(t);
    expect(find.text('Главы 1–10'), findsWidgets, reason: 'видео само привязалось к произведению');
    await quit(c);

    // Перезапуск: всё на месте.
    c = await launch();
    db = c.read(dbProvider);
    // Единственное начатое стоит в большой карточке сверху и ниже не повторяется.
    expect(find.text('Продолжить'), findsOneWidget);
    expect(find.text('Продолжить смотреть'), findsNothing);
    await live(t, () async {
      expectSync((await db.select(db.libraryEntries).get()).single.status, 'reading');
      expectSync((await c.read(libraryProvider).progress('yt:testfeed001'))!.positionSec, 321);
      expectSync(c.read(settingsProvider).onboarded, isTrue);
    });

    // Разрешённая загрузка с настоящего HTTP-сервера на этом компьютере.
    await live(
      t,
      () => HttpOverrides.runWithHttpOverrides(() async {
        final book = epub();
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((r) {
          r.response
            ..contentLength = book.length
            ..add(book)
            ..close();
        });
        final dm = DownloadManager(
          db,
          createDio(),
          () => const AppSettings({'download_wifi_only': '0'}),
          c.read(notifierProvider),
          directory: () async => dir,
          online: () async => true,
        );
        await dm.enqueue('http://127.0.0.1:${server.port}/book.epub', title: 'Тестовая книга');
        for (var i = 0; i < 100; i++) {
          final j = (await db.select(db.downloadJobs).get()).single;
          if (j.state == 'done') break;
          expectSync(j.state, isNot('failed'), reason: j.error);
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        await server.close(force: true);
        final m = (await db.select(db.localMedia).get()).single;
        expectSync(File(m.path).readAsBytesSync(), book);
        dm.dispose();
      }, _RealHttp()),
    );

    // Файл читается без интернета, место сохраняется.
    final media = await live(t, () => db.select(db.localMedia).getSingle());
    t.element(find.text('Продолжить')).go('/read/${media.id}');
    for (var i = 0; i < 100 && find.text('Глава 1').evaluate().isEmpty; i++) {
      await settle(t, 1);
    }
    expect(find.text('Глава 1'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.end);
    await settle(t, 12);
    final r = await live(t, () => db.select(db.readingProgress).getSingle());
    expect(r.page, r.pageCount - 1);

    // Резервная копия переносится на чистое устройство.
    final text = await live(t, () => c.read(backupProvider).export());
    expect(jsonDecode(text), isA<Map<String, dynamic>>());
    await quit(c);
    await live(t, () async {
      final other = memoryDb();
      final s = BackupService(other);
      final pre = await s.preview(text);
      expectSync(pre.newWorks, 1);
      await s.apply(pre);
      await s.apply(await s.preview(text));
      expectSync(
        (await other.select(other.works).get()).single.title,
        'Тест: Своя история',
        reason: 'без дублей',
      );
      expectSync((await other.select(other.libraryEntries).get()).single.status, 'reading');
      await other.update(other.works).write(const WorksCompanion(author: Value('x')));
      await other.close();
    });
  });
}

class _RealHttp extends HttpOverrides {}
