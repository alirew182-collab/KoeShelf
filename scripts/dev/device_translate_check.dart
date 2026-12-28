// Живая проверка переводчика на устройстве: скачивание с проверкой сумм, перевод, выгрузка, повтор.
// Сборка: flutter build windows --release -t scripts/dev/device_translate_check.dart. Запуск: koeshelf.exe <итог> <папка>.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:koeshelf/features/player/webview_env.dart';
import 'package:koeshelf/features/reader/device_translator.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final out = File(args[0]), clock = Stopwatch()..start();
  void log(String s) => out.writeAsStringSync('${clock.elapsedMilliseconds} мс  $s\n', mode: FileMode.append);
  final d = DeviceTranslator(Dio(), dir: () async => Directory(args[1]));
  try {
    for (final pair in ['en-ru', 'ru-en']) {
      log('${await d.install(pair) ? 'PASS' : 'FAIL'} скачан $pair, ${d.size(pair)} байт');
    }
    for (final (pair, lines) in [
      ('en-ru', ['What are you doing here?', 'Damn it... he is too strong!', '…', 'Run!']),
      ('en-ru', [for (var i = 1; i <= 40; i++) 'This is test line number $i, and it is not very short.']),
      ('ru-en', ['Что ты здесь делаешь?', 'Чёрт, он слишком силён!']),
    ]) {
      final t = Stopwatch()..start();
      final r = await d.translate({for (final (i, x) in lines.indexed) i * 3: x}, pair);
      log(
        '${r.length == lines.length ? 'PASS' : 'FAIL'} $pair: ${lines.length} строк за ${t.elapsedMilliseconds} мс: ${r.values.take(4).join(' | ')}',
      );
    }
    await d.close();
    final again = await d.translate({1: 'Hello, friend!'}, 'en-ru');
    log('PASS после выгрузки: ${again[1]}');
    await d.remove('ru-en');
    log('${await d.installed('ru-en') ? 'FAIL' : 'PASS'} удалён ru-en');
  } catch (e, s) {
    log('FAIL $e\n$s');
  }
  await d.close();
  await closeWebViews();
  log('КОНЕЦ');
  exit(0);
}
