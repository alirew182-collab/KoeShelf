import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/project_screen.dart';
import 'package:koeshelf/shared/theme.dart';
import 'package:koeshelf/features/speech/read_aloud_screen.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:drift/drift.dart' show Value;

import '../helpers.dart' show memoryDb;

import 'package:material_ui/material_ui.dart';
import 'package:record_platform_interface/record_platform_interface.dart';

import '../helpers.dart';
import 'harness.dart';

class _Mic extends RecordPlatform {
  final log = <String>[];
  String? path;
  @override
  Future<void> create(String id) async {}
  @override
  Future<bool> hasPermission(String id, {bool request = true}) async => true;
  Duration slow = Duration.zero;
  @override
  Future<void> start(String id, RecordConfig c, {required String path}) async {
    log.add('start');
    await Future<void>.delayed(slow);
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
  Future<Amplitude> getAmplitude(String id) async => Amplitude(current: -10, max: -5);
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

  // ignore: unused_element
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

  Future<int> project(WidgetTester t, TestApp a, Dub d) async {
    final id = await live(t, () => a.container.read(studioProvider).create('Тест', dub: d));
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
    return id;
  }

  testWidgets('Y1 двойное нажатие «Записать» без отсчёта', (t) async {
    final m = _Mic()..slow = const Duration(milliseconds: 300);
    RecordPlatform.instance = m;
    final a = await pumpApp(t, seeded: false, settings: {'studio_count': '0'}, size: const Size(400, 860));
    await project(t, a, Dub()..lines.add(Line(id: 1, text: 'Тест: реплика')));
    await t.tap(find.widgetWithText(ListTile, 'Тест: реплика'));
    await settle(t, 8);
    await t.tap(find.text('Записать'));
    await t.pump(const Duration(milliseconds: 120));
    await t.tap(find.text('Записать'), warnIfMissed: false);
    await settle(t, 6);
    final log = [...m.log];
    await t.pump(const Duration(seconds: 1));
    final label = t
        .widgetList<Text>(find.byType(Text))
        .map((x) => x.data ?? '')
        .where((x) => x.startsWith('Стоп'))
        .toList();
    await t.tapAt(const Offset(200, 20));
    await settle(t, 6);
    await t.pump(const Duration(seconds: 2));
    // ignore: avoid_print
    print('Y1: $log; подпись $label; после закрытия окна: ${'${t.takeException()}'.split('\n').first}');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Y2 длинный текст и большой проект: время построения', (t) async {
    final a = await pumpApp(t, seeded: false, size: phone);
    final text = [
      for (var i = 0; i < 3000; i++) 'Тест: абзац $i, обычная строка главы средней длины для проверки.',
    ].join('\n');
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: a.container,
        child: MaterialApp(home: ReadAloudScreen(initial: text)),
      ),
    );
    final sw = Stopwatch()..start();
    (t.element(find.byType(ReadAloudScreen))).markNeedsBuild();
    await t.pump();
    // ignore: avoid_print
    print('Y2 чтение вслух, 3000 абзацев: перестроение ${sw.elapsedMilliseconds} мс');
    final d = Dub();
    for (var i = 1; i <= 1500; i++) {
      d.lines.add(Line(id: i, start: i * 3000, text: 'Тест: реплика $i'));
    }
    sw.reset();
    await project(t, a, d);
    // ignore: avoid_print
    print('Y2 проект 1500 реплик открыт за ${sw.elapsedMilliseconds} мс');
    sw.reset();
    t.element(find.byType(ProjectScreen)).markNeedsBuild();
    await t.pump();
    // ignore: avoid_print
    print('Y2 проект: одно перестроение ${sw.elapsedMilliseconds} мс');
    await t.pumpWidget(const SizedBox());
    // Большой проект закрывается дольше: на медленном компьютере трёх шагов мало.
    await settle(t, 30);
    // Проигрыватель освобождает память через пять секунд после закрытия.
    await t.pump(const Duration(seconds: 6));
  });

  test('Y3 копия библиотеки из 5000 произведений', () async {
    final db = memoryDb();
    addTearDown(db.close);
    await db.batch((b) {
      for (var i = 1; i <= 5000; i++) {
        b.insert(db.works, WorksCompanion.insert(id: Value(i), title: 'Тест $i'));
        for (var k = 0; k < 4; k++) {
          b.insert(
            db.workTitles,
            WorkTitlesCompanion.insert(workId: i, value: 'Тест $i $k', norm: 'тест $i $k'),
          );
        }
        b.insert(db.libraryEntries, LibraryEntriesCompanion.insert(workId: Value(i)));
      }
    });
    final sw = Stopwatch()..start();
    final s = await BackupService(db).export();
    // ignore: avoid_print
    print('Y3: ${s.length} знаков за ${sw.elapsedMilliseconds} мс');
  });
}
