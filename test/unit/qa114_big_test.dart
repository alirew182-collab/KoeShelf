// Большие данные: 5000 произведений.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';

import 'dart:io';

import 'package:koeshelf/core/app_dir.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('QCP большая полка', () async {
    final d = Directory.systemTemp.createTempSync('koeqcp');
    customDataDir = d.path;
    final db = memoryDb();
    await db.batch((b) {
      for (var g = 1; g <= 40; g++) {
        b.insert(db.genres, GenresCompanion.insert(id: Value(g), name: 'Жанр $g'));
      }
      for (var i = 1; i <= 5000; i++) {
        b.insert(
          db.works,
          WorksCompanion.insert(
            id: Value(i),
            title: 'Тест: Произведение номер $i',
            description: Value('слово ' * 60),
          ),
        );
        for (final n in ['a', 'b', 'c', 'd', 'e']) {
          b.insert(
            db.workTitles,
            WorkTitlesCompanion.insert(
              workId: i,
              value: 'Название $n великого мечника $i',
              norm: 'название $n великого мечника $i',
            ),
          );
        }
        for (var g = 0; g < 6; g++) {
          b.insert(
            db.workGenres,
            WorkGenresCompanion.insert(workId: i, genreId: 1 + (i * 7 + g * 5) % 40),
            mode: InsertMode.insertOrIgnore,
          );
        }
        b.insert(
          db.workExternalIds,
          WorkExternalIdsCompanion.insert(source: 'shikimori', externalId: '$i', workId: i),
        );
        b.insert(db.libraryEntries, LibraryEntriesCompanion.insert(workId: Value(i)));
      }
    });
    final dio = fakeDio(FakeAdapter((_, _) => jsonBody({})));
    final repo = WorksRepository(db, ShikimoriApi(dio), MangaDexApi(dio), () => const AppSettings({}));
    final w = Stopwatch();
    Future<int> ms(String n, Future<Object?> Function() f) async {
      w
        ..reset()
        ..start();
      // Самая долгая остановка потока интерфейса.
      var last = Stopwatch()..start(), gap = 0, run = true;
      Future<void> beat() async {
        while (run) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
          if (last.elapsedMilliseconds > gap) gap = last.elapsedMilliseconds;
          last.reset();
        }
      }

      final b = beat();
      await f();
      final t = w.elapsedMilliseconds;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      run = false;
      await b;
      // ignore: avoid_print
      print('QCP $n: $t мс, затык $gap мс');
      return gap;
    }

    await ms('query', () => repo.query(const CatalogFilter()));
    await ms('query dubs', () => repo.query(const CatalogFilter(sort: 'dubs')));
    await ms('byIds 5000', () => repo.byIds([for (var i = 1; i <= 5000; i++) i]));
    await ms('similar', () => repo.similar(77));
    final s1 = await ms('поиск с опечаткой', () => repo.searchLocal('велекого мичника'));
    await ms('поиск ничего', () => repo.searchLocal('qwertyuiop'));
    late String text;
    final e = await ms('копия', () async => text = await BackupService(db).export());
    // ignore: avoid_print
    print('QCP копия ${text.length >> 20} МБ');
    final db2 = memoryDb(), s2 = BackupService(db2);
    late BackupPreview p;
    await ms('просмотр копии', () async => p = await s2.preview(text));
    await ms('восстановление', () => s2.apply(p));
    await db.close();
    await db2.close();
    customDataDir = null;
    expect([s1, e], everyElement(lessThan(1000)));
  }, timeout: const Timeout(Duration(minutes: 6)));
}
