// Проверка сайтов на самом Android: подключить, список, главы, страница, картинка. Итог идёт в журнал строками «SITE {…}».
// flutter build apk --release --split-per-abi --target-platform android-arm64 -t scripts/dev/android_sites.dart
// Ставить только в эмулятор: сборка занимает место обычного приложения. Сайты 18+ лишь подключаются, содержимое не запрашивается.
// Настройки: --dart-define=SITES_LANG=ru, --dart-define=PROVEN=true — только сайты из `proven.dart`.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/links.dart';
import 'package:koeshelf/core/network/gate.dart';
import 'package:koeshelf/features/extensions/android_engine.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/extensions/store_index.dart';
import 'package:material_ui/material_ui.dart';

const lang = String.fromEnvironment('SITES_LANG', defaultValue: 'ru');
const onlyProven = bool.fromEnvironment('PROVEN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final text = ValueNotifier('Проверяю сайты…');
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ValueListenableBuilder(valueListenable: text, builder: (_, v, _) => Text(v)),
        ),
      ),
    ),
  );
  // ignore: avoid_print
  void say(Object o) => print('SITE ${jsonEncode(o)}');
  try {
    // Как через «Доступ»: порт SOCKS5 в /data/local/tmp/socks.txt, на компьютере — `adb reverse tcp:порт tcp:порт`.
    final socks = File('/data/local/tmp/socks.txt');
    if (socks.existsSync()) {
      final gate = await Gate.open(
        Hop(Way.socks, host: '127.0.0.1', port: int.parse(socks.readAsStringSync().trim())),
      );
      await appChannel.invokeMethod<bool>('route', gate.port);
    }
    final engine = AndroidEngine();
    await engine.addRepo(defaultRepo);
    final bytes = await Dio().get<List<int>>(defaultRepo, options: Options(responseType: ResponseType.bytes));
    final info = readStoreIndex(bytes.data!);
    // Повторить только эти расширения: adb push список /data/local/tmp/only.txt
    final f = File('/data/local/tmp/only.txt');
    final only = f.existsSync() ? f.readAsLinesSync().toSet() : null;
    final all = [
      for (final x in await engine.extensions(refresh: true))
        if ((lang == '*'
                ? x.adult == grown &&
                      !neverOffered(x.pkg, x.name, info[x.pkg]?.home ?? '') &&
                      info[x.pkg] != null
                : info[x.pkg]?.langs.contains(lang) ?? false) &&
            (!onlyProven || proven(x.pkg)) &&
            (only?.contains(x.pkg) ?? true))
          x,
    ];
    var next = 0, done = 0;
    Future<void> worker() async {
      while (next < all.length) {
        final x = all[next++], w = Stopwatch()..start();
        final r = await _site(engine, x, info[x.pkg]!.home);
        say({...r, 'ms': w.elapsedMilliseconds});
        text.value = 'Проверено ${++done} из ${all.length}';
      }
    }

    await Future.wait([for (var i = 0; i < (lang == '*' ? 10 : 6); i++) worker()]);
    say({'done': all.length});
  } catch (e) {
    say({'done': 0, 'error': '$e'});
  }
}

/// --dart-define=ADULT=1: сайты 18+. В отчёт идут только числа.
const grown = bool.fromEnvironment('ADULT') || String.fromEnvironment('ADULT') == '1';

int _rank(ExtSource s) => switch (baseLang(s.lang)) {
  'ru' => 0,
  'en' => 1,
  'all' => 2,
  _ => 3,
};

Future<Map<String, Object?>> _site(ExtensionEngine engine, Ext x, String? home) async {
  final r = <String, Object?>{'name': x.name, 'pkg': x.pkg, 'adult': x.adult};
  var step = 'install';
  try {
    await engine.install(x.pkg);
    if (!x.adult || grown) {
      step = 'source';
      final s = (await engine.sources())
          .where(
            (s) =>
                s.pkg == x.pkg &&
                (grown || !s.adult) &&
                (lang == '*' || {lang, 'all'}.contains(baseLang(s.lang))),
          )
          .reduce((a, b) => _rank(b) < _rank(a) ? b : a);
      step = 'list';
      final l = await engine.list(s.id, ExtList.popular);
      r['list'] = l.items.length;
      if (l.items.isEmpty) throw 'пустой список';
      Object? last;
      for (final m in l.items.take(6)) {
        try {
          step = 'chapters';
          final c = await engine.chapters(s.id, m.url, m.title);
          r['chapters'] = c.length;
          if (c.isEmpty) throw 'нет глав';
          step = 'pages';
          final k = c.lastWhere((x) => !paidMark.hasMatch(x.name), orElse: () => c.last);
          final p = await engine.pages(s.id, (url: k.url, name: k.name, work: m.url, title: m.title));
          r['pages'] = p.length;
          step = 'image';
          final b = await engine.image(p.first);
          final f = await (await ui.instantiateImageCodec(b)).getNextFrame();
          r['image'] = '${f.image.width}x${f.image.height}';
          last = null;
          break;
        } catch (e) {
          last = e;
        }
      }
      if (last != null) throw last;
      try {
        r['search'] = (await engine.list(s.id, ExtList.search, query: l.items.first.title)).items.length;
      } catch (e) {
        r['search'] = e is AppError ? e.code : '$e'.split('\n').first;
      }
    }
    r['ok'] = true;
  } catch (e) {
    final d = e is AppError ? '${e.code}: ${e.detail}' : '$e';
    r['step'] = step;
    r['error'] = d.length > 200 ? d.substring(0, 200) : d;
  }
  if (lang == '*' && r['step'] != 'install') await engine.remove(x.pkg).catchError((_) {});
  return r;
}
