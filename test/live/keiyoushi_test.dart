// Живая проверка готового списка сайтов на Windows: настоящий Suwayomi, настоящий список и сайт авторских комиксов AComics.
// Нужны KOESHELF_LIVE=1, SUWA_JAR и JAVA_EXE. Одна страница одной главы, ничего не сохраняется.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';

import '../helpers.dart';

void main() {
  final e = Platform.environment;
  final on = e['KOESHELF_LIVE'] == '1' && e['SUWA_JAR'] != null && e['JAVA_EXE'] != null;
  test(
    'готовый список → AComics → популярное → главы → страница',
    () async {
      final dir = await Directory.systemTemp.createTemp('koeshelf_kei_'), db = memoryDb();
      final engine = SuwayomiEngine(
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
      final works = WorksRepository(db, ShikimoriApi(Dio()), MangaDexApi(Dio()), () => const AppSettings({}));
      final r = ExtensionsRepository(
        db,
        works,
        engine,
        own: () => 'ru',
        fetch: (u) async =>
            (await Dio().get<List<int>>(u, options: Options(responseType: ResponseType.bytes))).data!,
      );
      addTearDown(() async {
        await engine.close();
        await db.close();
        await Future<void>.delayed(const Duration(seconds: 1));
        await dir.delete(recursive: true).catchError((_) => dir);
      });
      final clock = Stopwatch()..start();
      void log(String s) => stdout.writeln('${clock.elapsedMilliseconds} мс  $s');
      await r.ensureDefault();
      final all = await r.offers();
      final ru = all.where((x) => x.lang == 'ru').toList();
      log('в списке ${all.length}, русских ${ru.length}, 18+ ${all.where((x) => x.adult).length}');
      final speak = all.where((x) => r.langsOf(x).contains('ru')).length;
      log('читаются на русском: $speak, сведения о ${r.sites.length} сайтах');
      expect(speak, greaterThan(ru.length));
      await r.install(all.singleWhere((x) => x.pkg.endsWith('.ru.acomics')).pkg);
      final s = r.sources.single;
      log('${s.name} ${s.lang} 18+=${s.adult} есть разделы=${s.mixed}');
      expect(s.mixed, isTrue);
      final f = await engine.filters(s.id);
      log('фильтры: ${f.map((x) => '${x.type} ${x.name}').join(', ')}');
      await Future<void>.delayed(const Duration(seconds: 4));
      final f2 = await engine.filters(s.id);
      log('фильтры ещё раз: ${f2.map((x) => '${x.type} ${x.name} ${x.items.length}').join(', ')}');
      expect(f2.length, greaterThanOrEqualTo(f.length));
      final l = await r.list(s.id, ExtList.popular);
      log('популярное: ${l.items.length}');
      expect(l.items, isNotEmpty);
      final id = await r.open(l.items.first);
      final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingle();
      final ch = await r.chaptersFrom(w, s, l.items.first.url);
      log('глав: ${ch.length}');
      expect(ch, isNotEmpty);
      await db.into(db.chapters).insert(ch.first);
      final pages = await r.pages(ch.first.id.value);
      final b = await r.image(pages.first);
      log('страниц ${pages.length}, первая ${b.length} байт');
      expect(b.length, greaterThan(1000));
    },
    skip: on ? false : 'нужен настоящий Suwayomi',
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
