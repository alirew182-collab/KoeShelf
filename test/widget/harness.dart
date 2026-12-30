import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:koeshelf/app/app.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/network/safe_image.dart' show forgetTurns;
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/player/local_player.dart';
import 'package:media_kit/media_kit.dart' show NativePlayer;
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import '../helpers.dart';

const phone = Size(360, 740), landscape = Size(740, 360), tablet = Size(800, 1100), desktop = Size(1280, 800);
const channelId = 'UCtestchannel00000000000';

Future<void> loadFonts() async {
  await initializeDateFormatting('ru');
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  );
  for (final (name, f) in [('Onest', File('assets/fonts/Onest.ttf')), ('MaterialIcons', icons)]) {
    if (!f.existsSync()) continue;
    final b = f.readAsBytesSync();
    await (FontLoader(name)..addFont(Future.value(ByteData.sublistView(b)))).load();
  }
}

/// Выдуманные записи: названия помечены словом «Тест».
Future<int> seed(ProviderContainer c) async {
  final db = c.read(dbProvider), works = c.read(worksProvider);
  const names = [
    'Тест: Башня тысячи дверей',
    'Тест: Возвращение мечника в Мурим',
    'Тест: Лекарь при дворе Нефритового императора',
    'Тест: Академия теней',
    'Тест: Последний игрок',
    'Тест: Кухня драконов',
    'Тест: Регрессор с первого уровня',
    'Тест: Сын семьи меча',
    'Тест: Полночный почтальон',
  ];
  late int first;
  for (final (i, n) in names.indexed) {
    final id = await works.upsert(
      fixtureWork(
        '${i + 1}',
        title: n,
        en: 'Test Tower $i',
        kind: const ['manhwa', 'manhua', 'manga'][i % 3],
        year: 2015 + i,
        rank: i,
        genres: ['Экшен', if (i.isEven) 'Фэнтези', if (i % 3 == 0) 'Приключения', 'Мурим'],
        description:
            'Тестовое описание. Каждую ночь в городе появляется башня с новой дверью, и однажды курьер видит на ней своё имя. '
            'Чтобы вернуться домой, ему придётся пройти этаж, который никто не проходил. Внутри время идёт иначе, '
            'а хозяева этажей помнят прошлых гостей и не любят повторений. Это продолжение нужно для длинного текста.',
      ),
    );
    if (i == 0) first = id;
  }
  await db
      .into(db.channels)
      .insert(
        ChannelsCompanion.insert(
          id: channelId,
          title: 'Тестовый канал',
          state: const Value('tracked'),
          favorite: const Value(true),
          contentType: const Value('dub'),
          language: const Value('ru'),
        ),
      );
  for (final (i, r) in const [(1.0, 25.0), (26.0, 50.0), (61.0, 80.0)].indexed) {
    await db
        .into(db.videos)
        .insert(
          VideosCompanion.insert(
            id: 'testvideo0$i',
            channelId: channelId,
            title: 'Тест: Башня тысячи дверей — главы ${r.$1.toInt()}–${r.$2.toInt()}',
            parsedTitle: const Value('Тест: Башня тысячи дверей'),
            chapterFrom: Value(r.$1),
            chapterTo: Value(r.$2),
            workId: Value(first),
            durationSec: Value(7200 + i * 900),
            viewCount: Value(12000 + i),
            publishedAt: Value(DateTime.now().subtract(Duration(days: 3 - i))),
          ),
        );
  }
  await db
      .into(db.videos)
      .insert(
        VideosCompanion.insert(
          id: 'testvideo99',
          channelId: channelId,
          title: 'Тест: Неизвестная история глава 5',
          parsedTitle: const Value('Тест: Неизвестная история'),
          chapterFrom: const Value(5),
          chapterTo: const Value(5),
          publishedAt: Value(DateTime.now()),
        ),
      );
  // Аниме есть только у первого произведения.
  await db
      .into(db.workAnime)
      .insert(
        WorkAnimeCompanion.insert(
          workId: first,
          animeId: 'testanime',
          title: 'Тест: Башня тысячи дверей, аниме',
          kind: const Value('tv'),
          status: const Value('ongoing'),
          episodes: const Value(12),
          episodesAired: const Value(5),
        ),
      );
  await db
      .into(db.animeVideos)
      .insert(
        AnimeVideosCompanion.insert(animeId: 'testanime', videoId: 'testepisod1', title: 'Тест: серия 1'),
      );
  await c
      .read(libraryProvider)
      .save(first, const LibraryEntriesCompanion(status: Value('watching'), rating: Value(9)));
  await c.read(libraryProvider).saveProgress('yt:testvideo00', 2400, 7200, watched: 2400);
  return first;
}

class TestApp {
  TestApp(this.container, this.workId, this.key);
  final ProviderContainer container;
  final int workId;
  final GlobalKey key;
}

/// Запускает приложение целиком на базе в памяти. Сеть отвечает [net], по умолчанию — ошибкой связи.
var _fonts = false;

/// Настоящие шрифты вместо квадратиков: иначе ширина подписей в тестах не похожа на правду.
Future<void> _loadFonts() async {
  if (_fonts) return;
  _fonts = true;
  await (FontLoader('Onest')..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<TestApp> pumpApp(
  WidgetTester t, {
  Size size = phone,
  String route = '/',
  bool seeded = true,
  Map<String, String> settings = const {},
  FakeAdapter? net,
  ExtensionEngine? engine,
}) async {
  forgetTurns();
  await t.runAsync(_loadFonts);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // Кеш картинок спрашивает папку; картинки в тестах всё равно не загружаются.
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => Directory.systemTemp.path,
  );
  for (final c in ['connectivity', 'connectivity_status']) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel('dev.fluttercommunity.plus/$c'),
      (m) async => m.method == 'check' ? ['wifi'] : null,
    );
  }
  final db = memoryDb();
  late LocalPlayer player;
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      dbProvider.overrideWithValue(db),
      extensionEngineProvider.overrideWithValue(engine ?? FakeEngine()),
      dioProvider.overrideWithValue(
        fakeDio(net ?? FakeAdapter((_, _) => throw const SocketException('нет сети'))),
      ),
      settingsProvider.overrideWith(() => SettingsNotifier({'onboarded': '1', ...settings})),
      localPlayerProvider.overrideWith((_) => player),
    ],
  );
  player = LocalPlayer.idle(c);
  var id = 0;
  if (seeded) id = (await t.runAsync(() => seed(c)))!;
  final key = GlobalKey();
  await t.pumpWidget(
    RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: c,
        child: KoeShelfApp(routerOverride: createRouter(initial: route.replaceAll('{id}', '$id'))),
      ),
    ),
  );
  await settle(t);
  addTearDown(() async {
    c.dispose();
    await db.close();
  });
  return TestApp(c, id, key);
}

/// База отвечает в реальном времени, анимации — в тестовом: чередуем.
Future<void> settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 120));
  }
}

/// Закрывает экран и даёт таймерам потоков завершиться.
Future<void> close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await settle(t, 3);
  // Замок media_kit общий на все плееры. Если тест закончится, пока плеер закрывается,
  // его работа замрёт вместе с тестовым временем, и следующий плеер не дождётся очереди.
  for (var free = 0, i = 0; free < 8 && i < 300; i++) {
    await settle(t, 1);
    free = NativePlayer.lock.locked ? 0 : free + 1;
  }
  await t.pump(const Duration(seconds: 5));
  // Кеш картинок откладывает уборку на 10 секунд.
  await t.pump(const Duration(seconds: 11));
}

/// Снимок экрана в папку KOESHELF_SHOTS, если она задана.
Future<void> shot(WidgetTester t, TestApp a, String name) async {
  final dir = Platform.environment['KOESHELF_SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final img = await (a.key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(b!.buffer.asUint8List());
  });
}

/// Ждёт настоящую операцию, продолжая прокручивать тестовое время: очереди приложения живут в обоих.
Future<T> live<T>(WidgetTester t, Future<T> Function() f) async {
  T? value;
  Object? error;
  StackTrace? trace;
  var done = false;
  await t.runAsync(() async {
    unawaited(() async {
      try {
        value = await f();
      } catch (e, st) {
        (error, trace) = (e, st);
      } finally {
        done = true;
      }
    }());
  });
  for (var i = 0; i < 400 && !done; i++) {
    await settle(t, 1);
  }
  if (!done) throw TestFailure('Операция не завершилась');
  if (error != null) Error.throwWithStackTrace(error!, trace!);
  return value as T;
}
