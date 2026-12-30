import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/exit.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/project_screen.dart';
import 'package:koeshelf/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

import 'package:record_platform_interface/record_platform_interface.dart';

import '../unit/reader_test.dart' show png, zip;
import 'harness.dart';

class _Mic extends RecordPlatform {
  final log = <String>[];
  String? path;
  @override
  Future<void> create(String id) async {}
  @override
  Future<bool> hasPermission(String id, {bool request = true}) async => true;
  @override
  Future<void> start(String id, RecordConfig c, {required String path}) async {
    log.add('start');
    this.path = path;
    File(path).writeAsBytesSync(List.filled(200000, 1));
  }

  @override
  Future<String?> stop(String id) async {
    log.add('stop');
    return path;
  }

  @override
  Future<void> cancel(String id) async {
    log.add('cancel');
    if (path != null && File(path!).existsSync()) File(path!).deleteSync();
  }

  @override
  Future<bool> isRecording(String id) async => log.isNotEmpty && log.last == 'start';
  @override
  Future<bool> isPaused(String id) async => false;
  @override
  Future<Amplitude> getAmplitude(String id) async => Amplitude(current: loud, max: loud);
  double loud = -10;
  @override
  Future<void> dispose(String id) async {}
  @override
  Stream<RecordState> onStateChanged(String id) => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() async {
    await loadFonts();
    initPlayer();
  });
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('koeqaw');
    customDataDir = '${dir.path}/data';
  });
  tearDown(() {
    customDataDir = null;
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<TestApp> read(
    WidgetTester t,
    String kind,
    List<int> bytes,
    Map<String, String> s, {
    String? ext,
    Size size = phone,
  }) async {
    final f = File('${dir.path}/book.${ext ?? kind}')..writeAsBytesSync(bytes);
    final a = await pumpApp(t, settings: s, seeded: false, size: size);
    final db = a.container.read(dbProvider);
    final id = await live(
      t,
      () => db
          .into(db.localMedia)
          .insert(LocalMediaCompanion.insert(path: f.path, title: 'Тестовая книга', kind: kind)),
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(
          theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
          home: Builder(
            builder: (c) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.push(c, MaterialPageRoute<void>(builder: (_) => ReaderScreen(id))),
                  child: const Text('открыть'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('открыть'));
    await settle(t, 20);
    return a;
  }

  testWidgets('W1 автопрокрутка книги: место в базе через 30 секунд', (t) async {
    final text = [for (var i = 1; i <= 200; i++) 'Абзац $i. ${'Тестовый текст. ' * 12}'].join('\n');
    final a = await read(t, 'epub', utf8.encode(text), {}, ext: 'txt');
    final db = a.container.read(dbProvider);
    await t.sendKeyEvent(LogicalKeyboardKey.keyA);
    final sw = Stopwatch()..start();
    // Лента отмечает место по настоящим часам, автопрокрутка идёт по тестовым: держим их вместе.
    while (sw.elapsed < const Duration(seconds: 15)) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
    final px = t.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position.pixels;
    final r = await t.runAsync(() => db.select(db.readingProgress).get());
    // ignore: avoid_print
    print('W1: прокручено $px точек, в базе: $r');
    expect(r, isNotEmpty);
    await close(t);
  });

  for (final (name, size) in [('360', phone), ('412', const Size(412, 900))]) {
    testWidgets('W2 кнопка «Назад» в ленте на телефоне $name', (t) async {
      await read(t, 'cbz', zip({for (var i = 1; i <= 5; i++) '$i.png': png}), {
        'reader_mode': 'scroll',
      }, size: size);
      final back = t.getRect(find.byType(BackButton));
      final auto = t.getRect(find.text('Слушать'));
      // ignore: avoid_print
      print('W2 $name: назад $back, автопрокрутка $auto, исключение: ${t.takeException()}');
      await t.tapAt(back.center);
      await settle(t, 10);
      expect(find.text('открыть'), findsOneWidget);
      await close(t);
    });
  }

  testWidgets('W3 PDF: место ведущего приходит до загрузки страниц', (t) async {
    await read(t, 'pdf', utf8.encode('%PDF-1.4 тест'), {});
    t.takeException();
    final s = t.state(find.byType(ReaderScreen)) as RoomTarget;
    Object? err;
    await t.runAsync(() async {
      try {
        await s.goTo({'page': 4, 'part': 0.0}, 0);
      } catch (e) {
        err = e;
      }
    });
    // ignore: avoid_print
    print('W3: $err');
    expect(err, isNull);
    await close(t);
  });

  testWidgets('W4 запись: касание мимо окна', (t) async {
    final mic = RecordPlatform.instance = _Mic();
    final m = mic;
    final a = await pumpApp(t, seeded: false, settings: {'studio_count': '0'}, size: const Size(400, 860));
    final s = a.container.read(studioProvider);
    final d = Dub();
    d.lines.add(Line(id: 1, text: 'Тест: длинная реплика'));
    final id = await live(t, () => s.create('Тест', dub: d));
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(
          theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
          home: ProjectScreen(id),
        ),
      ),
    );
    await settle(t, 20);
    // ignore: avoid_print
    print('W4 макет: ${t.takeException()}');
    await t.tap(find.widgetWithText(ListTile, 'Тест: длинная реплика'));
    await settle(t, 8);
    await t.tap(find.text('Записать'));
    for (var i = 0; i < 10 && find.textContaining('Стоп').evaluate().isEmpty; i++) {
      await settle(t, 8);
    }
    expect(find.textContaining('Стоп'), findsOneWidget);
    final f = File(m.path!);
    expect(f.existsSync(), isTrue);
    await t.tapAt(const Offset(200, 20));
    await settle(t, 12);
    // ignore: avoid_print
    print(
      'W4: ${m.log}; файл цел: ${f.existsSync()}; диалогов: ${find.byType(AlertDialog).evaluate().length}',
    );
    expect(f.existsSync(), isTrue);
    await close(t);
  });

  testWidgets('W4 запись при выключенном микрофоне: сказано про тишину', (t) async {
    RecordPlatform.instance = _Mic()..loud = -160;
    final a = await pumpApp(t, seeded: false, settings: {'studio_count': '0'}, size: const Size(400, 860));
    final s = a.container.read(studioProvider);
    final id = await live(
      t,
      () => s.create('Тест', dub: Dub()..lines.add(Line(id: 1, text: 'Тест: реплика'))),
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(home: ProjectScreen(id)),
      ),
    );
    await settle(t, 20);
    await t.tap(find.widgetWithText(ListTile, 'Тест: реплика'));
    await settle(t, 8);
    await t.tap(find.text('Записать'));
    // Кнопка сменится, когда откроется микрофон: ждём её саму, а не время.
    for (var i = 0; i < 10 && find.textContaining('Стоп').evaluate().isEmpty; i++) {
      await settle(t, 14);
    }
    await t.tap(find.textContaining('Стоп'));
    for (var i = 0; i < 10 && find.textContaining('Микрофон молчал').evaluate().isEmpty; i++) {
      await settle(t, 6);
    }
    expect(find.textContaining('Микрофон молчал'), findsOneWidget);
    await close(t);
  });

  testWidgets('W6 программу закрыли сразу после правки: проект студии сохранён', (t) async {
    final a = await pumpApp(t, seeded: false, size: phone);
    final s = a.container.read(studioProvider);
    final id = await live(t, () => s.create('Тест', dub: Dub()..lines.add(Line(id: 1, text: 'Тест: было'))));
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(home: ProjectScreen(id)),
      ),
    );
    await settle(t, 20);
    await t.tap(find.widgetWithText(ListTile, 'Тест: было'));
    await settle(t, 8);
    await t.enterText(find.widgetWithText(TextField, 'Тест: было'), 'Тест: стало');
    // Полсекунды до обычного сохранения ещё не прошли, а окно уже закрывают.
    await live(t, saveBeforeExit);
    final saved = await live(t, () => s.get(id));
    expect(Dub.parse(saved.data).lines.single.text, 'Тест: стало');
    await close(t);
  });

  testWidgets('W5 проект студии на маленьких экранах', (t) async {
    final a = await pumpApp(t, seeded: false, size: phone);
    final s = a.container.read(studioProvider);
    final d = Dub();
    for (var i = 1; i <= 12; i++) {
      d.lines.add(Line(id: i, start: i * 3000, text: 'Тест: реплика $i ' * 20));
    }
    final id = await live(t, () => s.create('Тест', dub: d));
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(
          theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
          home: ProjectScreen(id),
        ),
      ),
    );
    await settle(t, 20);
    for (final z in [phone, landscape, const Size(640, 320), const Size(420, 560)]) {
      t.view.physicalSize = z;
      await settle(t, 4);
      expect(t.takeException(), isNull, reason: '$z');
    }
    await close(t);
  });
}
