// Живой обзор: какие сайты с русским языком подключаются, показывают тайтлы, главы и страницу.
// SITES_LANG=en — другой язык, SITES_LANG=* — все сайты списка на любом языке. Нужны KOESHELF_LIVE=1, SUWA_JAR и JAVA_EXE. С каждого сайта одна страница списка, одна глава, одна картинка.
// FILTERS=1 — вместо глав проверить жанры и тип. Сайты 18+ проверяет ADULT=1: в отчёт идут только числа, картинки не открываются и не сохраняются.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/gate.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/extensions/store_index.dart';
import 'package:koeshelf/features/extensions/suwayomi_engine.dart';

import '../../scripts/dev/filter_probe.dart';

void main() {
  final e = Platform.environment;
  final on = e['KOESHELF_LIVE'] == '1' && e['SUWA_JAR'] != null && e['JAVA_EXE'] != null;
  final lang = e['SITES_LANG'] ?? 'ru', grown = e['ADULT'] == '1';
  test(
    'обзор сайтов на одном языке',
    () async {
      final dir = await Directory.systemTemp.createTemp('koeshelf_ru_');
      final gate = e['SOCKS'] == null
          ? null
          : await Gate.open(
              Hop(Way.socks, host: '127.0.0.1', port: int.parse(e['SOCKS']!), resolve: e['RESOLVE'] == '1'),
            );
      final engine = SuwayomiEngine(
        Dio(),
        root: () async => dir,
        browser: e['BROWSER'] == '1',
        command: [
          e['JAVA_EXE']!,
          '-Xmx${e['HEAP'] ?? '512m'}',
          '-XX:+UseSerialGC',
          // SOCKS=порт — как через «Доступ».
          if (gate != null)
            for (final k in ['http', 'https']) ...['-D$k.proxyHost=127.0.0.1', '-D$k.proxyPort=${gate.port}'],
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
      // ONLY_FILE — повторить только эти расширения, по имени пакета в строке.
      final only = e['ONLY_FILE'] == null ? null : File(e['ONLY_FILE']!).readAsLinesSync().toSet();
      final all = [
        for (final x in await engine.extensions(refresh: true))
          if (grown && neverOffered(x.pkg, x.name, info[x.pkg]?.home ?? ''))
            ...[]
          else if (lang == '*'
              ? x.adult == grown && info[x.pkg] != null
              : (info[x.pkg]?.langs.contains(lang) ?? false) && (lang == 'ru' || !x.adult))
            if (e['ONLY']?.split(',').contains(x.name) ?? true)
              if (only?.contains(x.pkg) ?? true) x,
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
            if (!x.adult || grown) {
              step = 'source';
              final home = info[x.pkg]!.home;
              final mine = [
                for (final s in await engine.sources())
                  if (s.pkg == x.pkg && (grown || !s.adult)) s,
              ];
              int rank(ExtSource s) => switch (baseLang(s.lang)) {
                'ru' => 0,
                'en' => 1,
                'all' => 2,
                _ => 3,
              };
              final s =
                  (mine.where((s) => lang == '*' || {lang, 'all'}.contains(baseLang(s.lang))).toList()
                        ..sort((a, b) => rank(a) - rank(b)))
                      .first;
              r['langs'] = info[x.pkg]!.langs;
              r['host'] = home;
              r['home'] = s.home;
              if (e['FILTERS'] == '1') {
                step = 'filters';
                r.addAll(
                  await (Platform.environment['NEVER'] == '1'
                      ? probeNever(engine, s.id)
                      : probeFilters(engine, s.id)),
                );
                continue;
              }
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
                  // Платные главы сайты помечают: смотрим ту, что открыта всем.
                  final k = c.lastWhere((x) => !paidMark.hasMatch(x.name), orElse: () => c.last);
                  final p = await engine.pages(s.id, (url: k.url, name: k.name, work: m.url, title: m.title));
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
              // DEEP=10 — у стольких тайтлов открыть первую, среднюю и последнюю главу.
              final deep = <String>[];
              for (final m in l.items.take(int.parse(e['DEEP'] ?? '0'))) {
                try {
                  final c = await engine.chapters(s.id, m.url, m.title);
                  if (c.isEmpty) throw 'нет глав';
                  for (final k in {0, c.length ~/ 2, c.length - 1}) {
                    try {
                      final p = await engine.pages(s.id, (
                        url: c[k].url,
                        name: c[k].name,
                        work: m.url,
                        title: m.title,
                      ));
                      deep.add(
                        '${m.title} / ${c[k].name}: ${p.length} стр., ${(await engine.image(p.last)).length} байт',
                      );
                    } catch (e) {
                      deep.add(
                        '${m.title} / ${c[k].name}: ${e is AppError ? '${e.code} ${e.detail.split('\n').first}' : e}',
                      );
                    }
                  }
                } catch (e) {
                  deep.add('${m.title}: ${e is AppError ? '${e.code} ${e.detail.split('\n').first}' : e}');
                }
              }
              if (deep.isNotEmpty) r['deep'] = deep;
              // Поиск — отдельно: без него сайт читается, но найти нужное труднее.
              try {
                final q = l.items.first.title;
                r['search'] = (await engine.list(s.id, ExtList.search, query: q)).items.length;
              } catch (e) {
                r['search'] = e is AppError ? '${e.code}' : '$e'.split('\n').first;
              }
            }
            r['ok'] = true;
          } catch (e) {
            r['step'] = step;
            r['error'] = e is AppError ? '${e.code}: ${e.detail}' : '$e';
            r['why'] = e is Error ? '${e.stackTrace}'.split('\n').first : null;
          } finally {
            if (lang == '*' && r['install'] != null) await engine.remove(x.pkg).catchError((_) {});
            r['ms'] = w.elapsedMilliseconds;
            // Сразу и целиком: сайты проверяются одновременно, общий поток записи этого не терпит.
            out.writeAsStringSync('${jsonEncode(r)}\n', mode: FileMode.append);
          }
        }
      }

      await Future.wait([for (var i = 0; i < int.parse(e['WORKERS'] ?? '5'); i++) worker()]);
    },
    skip: on ? false : 'нужен настоящий Suwayomi',
    timeout: const Timeout(Duration(minutes: 90)),
  );
}
