// Живой обзор: какие сайты с русским языком подключаются, показывают тайтлы, главы и страницу.
// SITES_LANG=en — другой язык. Нужны KOESHELF_LIVE=1, SUWA_JAR и JAVA_EXE. С каждого сайта одна страница списка, одна глава, одна картинка.
// Сайты 18+ только устанавливаются: содержимое не запрашивается.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/store_index.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';

void main() {
  final e = Platform.environment;
  final on = e['KOESHELF_LIVE'] == '1' && e['SUWA_JAR'] != null && e['JAVA_EXE'] != null;
  final lang = e['SITES_LANG'] ?? 'ru';
  test(
    'обзор сайтов на одном языке',
    () async {
      final dir = await Directory.systemTemp.createTemp('koeshelf_ru_');
      final engine = SuwayomiEngine(
        Dio(),
        root: () async => dir,
        command: [
          e['JAVA_EXE']!,
          '-Xmx512m',
          '-XX:+UseSerialGC',
          '-Dsuwayomi.tachidesk.config.server.rootDir={data}',
          '-jar',
          e['SUWA_JAR']!,
        ],
      );
      addTearDown(() async {
        await engine.close();
        await Future<void>.delayed(const Duration(seconds: 1));
        await dir.delete(recursive: true).catchError((_) => dir);
      });
      final out = File(e['OUT'] ?? '${Directory.systemTemp.path}/koeshelf_ru.txt')..writeAsStringSync('');
      await engine.addRepo(defaultRepo);
      final info = readStoreIndex(
        (await Dio().get<List<int>>(defaultRepo, options: Options(responseType: ResponseType.bytes))).data!,
      );
      final all = [
        for (final x in await engine.extensions(refresh: true))
          if ((info[x.pkg]?.langs.contains(lang) ?? false) && (lang == 'ru' || !x.adult))
            if (e['ONLY']?.split(',').contains(x.name) ?? true) x,
      ];
      var next = 0;
      Future<void> worker() async {
        while (next < all.length) {
          final x = all[next++], r = <String, Object?>{'name': x.name, 'pkg': x.pkg, 'adult': x.adult};
          final w = Stopwatch()..start();
          var step = 'install';
          try {
            await engine.install(x.pkg);
            r['install'] = w.elapsedMilliseconds;
            if (!x.adult) {
              step = 'source';
              final home = info[x.pkg]!.home;
              final s = (await engine.sources())
                  .where((s) => {lang, 'all'}.contains(baseLang(s.lang)))
                  .firstWhere((s) => Uri.tryParse(s.home ?? '')?.host == home || s.name.startsWith(x.name));
              r['home'] = s.home;
              step = 'list';
              final l = await engine.list(s.id, ExtList.popular);
              r['list'] = l.items.length;
              if (l.items.isEmpty) throw 'пустой список';
              // Один тайтл бывает закрыт или пуст: пробуем несколько первых.
              Object? last;
              final tries = <String>[];
              for (final m in l.items.take(6)) {
                try {
                  step = 'chapters';
                  final c = await engine.chapters(s.id, m.url, m.title);
                  r['chapters'] = c.length;
                  if (c.isEmpty) throw 'нет глав';
                  step = 'pages';
                  final p = await engine.pages(s.id, (
                    url: c.last.url,
                    name: c.last.name,
                    work: m.url,
                    title: m.title,
                  ));
                  r['pages'] = p.length;
                  step = 'image';
                  r['image'] = (await engine.image(p.first)).length;
                  last = null;
                  break;
                } catch (e) {
                  last = e;
                  final d = e is AppError
                      ? '${e.code}: ${e.detail.split('\n').first.split(' : ').last}'
                      : '$e';
                  tries.add('$step ${d.length > 90 ? d.substring(0, 90) : d}');
                }
              }
              if (tries.isNotEmpty) r['tries'] = tries;
              if (last != null) throw last;
            }
            r['ok'] = true;
          } catch (e) {
            r['step'] = step;
            r['error'] = e is AppError ? '${e.code}: ${e.detail}' : '$e';
            r['why'] = e is Error ? '${e.stackTrace}'.split('\n').first : null;
          }
          r['ms'] = w.elapsedMilliseconds;
          // Сразу и целиком: сайты проверяются одновременно, общий поток записи этого не терпит.
          out.writeAsStringSync('${jsonEncode(r)}\n', mode: FileMode.append);
        }
      }

      await Future.wait([for (var i = 0; i < 5; i++) worker()]);
    },
    skip: on ? false : 'нужен настоящий Suwayomi',
    timeout: const Timeout(Duration(minutes: 40)),
  );
}
