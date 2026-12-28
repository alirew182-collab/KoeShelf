// Живая проверка источников на Windows: настоящий Suwayomi и тестовое расширение из scripts/dev/test_extension.
// Нужны KOESHELF_LIVE=1, SUWA_JAR, JAVA_EXE и запущенный test_site.py на 127.0.0.1:45680.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';

import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';

import '../helpers.dart';

void main() {
  final e = Platform.environment;
  final on = e['KOESHELF_LIVE'] == '1' && e['SUWA_JAR'] != null && e['JAVA_EXE'] != null;
  test(
    'Тест: репозиторий → расширение → поиск → главы → страница → перезапуск',
    () async {
      final dir = await Directory.systemTemp.createTemp('koeshelf_ext_');
      SuwayomiEngine make() => SuwayomiEngine(
        Dio(),
        root: () async => dir,
        command: [
          e['JAVA_EXE']!,
          '-Xmx512m',
          '-Dsuwayomi.tachidesk.config.server.rootDir={data}',
          '-jar',
          e['SUWA_JAR']!,
        ],
      );
      final db = memoryDb(),
          works = WorksRepository(db, ShikimoriApi(Dio()), MangaDexApi(Dio()), () => const AppSettings({}));
      var engine = make();
      var r = ExtensionsRepository(db, works, engine);
      addTearDown(() async {
        await engine.close();
        await db.close();
        await Future<void>.delayed(const Duration(seconds: 1));
        await dir.delete(recursive: true).catchError((_) => dir);
      });
      final clock = Stopwatch()..start();
      void log(String s) => stdout.writeln('${clock.elapsedMilliseconds} мс  $s');

      expect(await r.load(), isEmpty);
      final repo = await r.addRepo('http://127.0.0.1:45680/repo/index.min.json');
      log('репозиторий ${repo.name}, ключ ${repo.key.length}');
      final ext = (await engine.extensions()).single;
      expect(ext.installed, false);
      await r.install(ext.pkg);
      final s = r.sources.single;
      log('источник ${s.name} ${s.lang} ${s.id}');
      final filters = await engine.filters(s.id);
      log('фильтры ${filters.map((f) => f.type).join(',')}');
      final popular = await r.list(s.id, ExtList.popular);
      expect(popular.items, isNotEmpty);
      final found = await r.list(s.id, ExtList.search, query: popular.items.first.title, filters: filters);
      expect(found.items, isNotEmpty);
      log('найдено ${found.items.length}: ${found.items.first.title}');
      final all = await r.searchAll(popular.items.first.title).toList();
      expect(all.single.$2, isNotEmpty);
      final id = await r.open(found.items.first);
      expect(await r.open(found.items.first), id);
      final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingle();
      log('карточка ${w.title}, обложка ${w.coverUrl}');
      final cover = await r.image(w.coverUrl!);
      log('обложка ${cover.length} байт');
      final key = 'ext:${s.id}';
      final ch = (await r.chapters(w, {key: found.items.first.url}, 'ru'))[key]!;
      log(
        'глав ${ch.length}, первая ${ch.first.id.value} № ${ch.first.number.value} ${ch.first.title.value}',
      );
      expect(ch, isNotEmpty);
      await db.batch((b) => b.insertAllOnConflictUpdate(db.chapters, ch));
      final pages = await r.pages(ch.first.id.value);
      expect((await r.image(pages.first)).length, greaterThan(100));
      log('страниц ${pages.length}');

      // Перезапуск приложения: другой порт и пароль, те же источники и главы.
      final old = engine.pid!;
      await engine.close();
      expect((await Process.run('tasklist', ['/FI', 'PID eq $old'])).stdout, isNot(contains('$old ')));
      engine = make();
      r = ExtensionsRepository(db, works, engine);
      expect((await r.load()).single.id, s.id);
      expect(await r.image((await r.pages(ch.last.id.value)).last), isNotEmpty);
      log('после перезапуска открылась глава ${ch.last.id.value}');

      // База Suwayomi потеряна (новое устройство): главу находим по адресу карточки.
      await engine.close();
      await Directory('${dir.path}/data').delete(recursive: true);
      engine = make();
      r = ExtensionsRepository(db, works, engine);
      await r.addRepo('http://127.0.0.1:45680/repo/index.min.json');
      await r.install(ext.pkg);
      expect(await r.image((await r.pages(ch.first.id.value)).first), isNotEmpty);
      log('после переноса на чистое устройство глава открылась');
      await r.remove(ext.pkg);
      expect(r.sources, isEmpty);
      await expectLater(r.pages(ch.first.id.value), throwsA(predicate((x) => "$x".contains("не подключён"))));
    },
    skip: on ? false : 'нужен KOESHELF_LIVE и Suwayomi',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
