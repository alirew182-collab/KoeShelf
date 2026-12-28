import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' hide Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/wav.dart';
import 'package:path/path.dart' as p;

import '../helpers.dart';
import 'studio_test.dart' show tone;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    initPlayer();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (m) async => ['wifi'],
    );
  });
  late Directory dir;
  setUp(() {
    HttpOverrides.global = null;
    dir = Directory.systemTemp.createTempSync('koeqb');
    customDataDir = '${dir.path}/data';
    addTearDown(() {
      customDataDir = null;
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
  });
  (ProviderContainer, AppDatabase) box() {
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier({})),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, db);
  }

  Line voice(int id, {String? file, String kind = 'voice'}) => Line(
    id: id,
    text: 'Тест $id',
    file: file ?? 'rec_$id.wav',
    kind: kind,
    start: id * 1000,
    length: 1000,
    full: 1000,
  );

  test('N1 комикс: страницы видны после создания', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.createComic('Тест', 2, (i) async => Uint8List.fromList([1, 2, 3]));
    final dub = Dub.parse((await s.get(id)).data), d = await s.dir(id);
    expect(dub.pages.every((x) => File(p.join(d.path, x)).existsSync()), isTrue);
  });

  test('N2 удалённая фраза из прошлого сеанса не предлагается как потерянная запись', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.create('Тест', dub: Dub(lines: [voice(1), voice(2)]));
    final d = (await s.dir(id)).path;
    tone('$d/rec_1.wav');
    tone('$d/rec_2.wav');
    final e = await DubEditor.open(s, id);
    expect(e.lost, isEmpty);
    e.edit(() => e.dub.lines.removeWhere((l) => l.id == 2));
    await e.close();
    final again = await DubEditor.open(s, id);
    addTearDown(again.close);
    expect(again.lost, isEmpty);
  });

  for (final old in [false, true]) {
    test('N3 копия и восстановление: звук на месте, старый проект: $old', () async {
      final (c, db) = box();
      final s = c.read(studioProvider);
      final junk = await s.create('Тест: лишний');
      final id = await s.create('Тест: мой', dub: Dub(lines: [voice(1)]));
      if (old) await s.save(id, Dub(lines: [voice(1)])); // проекты до исправления не знали своей папки
      tone('${(await s.dir(id)).path}/rec_1.wav');
      await s.delete(junk);
      final text = await BackupService(db).export();
      await db.wipe();
      await BackupService(db).apply(await BackupService(db).preview(text));
      final x = (await db.select(db.dubProjects).get()).single;
      final e = await DubEditor.open(s, x.id);
      addTearDown(e.close);
      print('N3 старый=$old: был $id, стал ${x.id}, пропавших ${e.missing.length}');
      expect(e.missing, isEmpty);
    });
  }

  test('N4 переименовали и восстановили копию: правка одного проекта не стирает звук другого', () async {
    final (c, db) = box();
    final s = c.read(studioProvider);
    final id = await s.create(
      'Тест',
      dub: Dub(
        lines: [voice(1, file: 'tts_1.wav', kind: 'tts')],
      ),
    );
    tone('${(await s.dir(id)).path}/tts_1.wav');
    final text = await BackupService(db).export();
    await s.rename(id, 'Тест: новое имя');
    await BackupService(db).apply(await BackupService(db).preview(text));
    final all = await db.select(db.dubProjects).get();
    expect(all.map((x) => x.title), ['Тест: новое имя'], reason: 'тот же проект второй раз не появляется');
    // Прежняя версия такую копию создавала: две записи с одной папкой.
    final copy = await db
        .into(db.dubProjects)
        .insert(
          DubProjectsCompanion.insert(title: 'Тест: копия', language: 'ru', data: Value(all.single.data)),
        );
    final e = await DubEditor.open(s, copy);
    e.edit(() => e.dub.lines.clear());
    await e.close();
    final o = await DubEditor.open(s, id);
    addTearDown(o.close);
    expect(o.missing, isEmpty);
  });

  test('N5 экспорт с пропавшим файлом: остальное действительно звучит', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.create('Тест', dub: Dub(lines: [voice(1), voice(2)]));
    tone('${(await s.dir(id)).path}/rec_1.wav');
    final e = await DubEditor.open(s, id);
    addTearDown(e.close);
    await e.export('${dir.path}/o.wav');
    final m = measureWav('${dir.path}/o.wav', bars: 1);
    expect(e.missing.single.id, 2);
    expect(m.peak, greaterThan(0.01));
  });

  test('N6 потерянная запись возвращается в проект и звучит', () async {
    final (c, _) = box();
    final s = c.read(studioProvider);
    final id = await s.create('Тест');
    tone('${(await s.dir(id)).path}/rec_7_123.wav', ms: 5000);
    var e = await DubEditor.open(s, id);
    expect(e.lost, ['rec_7_123.wav']);
    expect(await e.restore(), 1);
    await e.close();
    e = await DubEditor.open(s, id);
    addTearDown(e.close);
    expect((e.missing.length, e.lost.length, e.dub.lines.single.length), (0, 0, 5000));
  });

  test('N7 база, уже сломанная прежней версией, открывается', () async {
    final f = File('${dir.path}/m.sqlite');
    var db = AppDatabase(NativeDatabase(f));
    await db.into(db.works).insert(WorksCompanion.insert(title: 'Тест'));
    // Столбцы и две таблицы успели появиться, номер схемы остался прежним.
    for (final t in ['web_history', 'dub_projects', 'anime_entries']) {
      await db.customStatement('DROP TABLE $t');
    }
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    db = AppDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect((await db.select(db.works).get()).single.title, 'Тест');
    expect(await db.select(db.dubProjects).get(), isEmpty);
    expect(await db.select(db.animeEntries).get(), isEmpty);
  });
}
