import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_windows/webview_windows.dart' as ww;

import '../../core/app_dir.dart';
import '../../core/device.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/verified.dart';
import '../../shared/format.dart';
import '../player/webview_env.dart';

const _host = 'https://firefox-settings-attachments.cdn.mozilla.net/main-workspace/translations-models';

/// Меняется вместе со списком файлов: по нему видно, что установленный набор устарел.
const deviceModel = '2.1';

/// Словари переводчика Firefox (Mozilla, MPL 2.0). Размер и сумма записаны здесь: подменить файл в пути нельзя.
const deviceFiles = {
  'en-ru': {
    'model.bin': VerifiedFile(
      '$_host/db6b48bb-b563-4ea1-bbf4-b033fa9cc482.bin',
      31561787,
      '184cb5cda528eeefc0f75f5d0035d787b71d74af135e3c5608d01ae02ecfb920',
    ),
    'lex.bin': VerifiedFile(
      '$_host/e88cc45c-0e0b-45d3-a957-8d1ba3a9b5aa.bin',
      2774540,
      '4d91839726b960e70b6d05c53d0cffd16262832b1c0e1ea99d66f412dcc6a239',
    ),
    'vocab.spm': VerifiedFile(
      '$_host/568807dd-9620-4c4d-a0b5-d651d64c0ab0.spm',
      904455,
      '56ee63e14e8cb926c394242adc3ed7cc602644c3d33058cff2ce2959d52a6258',
    ),
  },
  'ru-en': {
    'model.bin': VerifiedFile(
      '$_host/20260901210056--9781ee2a-d15e-4fe8-893d-687193373fff--37b65106-c6cd-4ed2-a28e-3acd72725429.bin',
      31561787,
      'aa0efa194b3dbd2da129ba0b8db8ef139126cb0914e57072f62061294746f1e2',
    ),
    'lex.bin': VerifiedFile(
      '$_host/20260901210100--fd808a7b-0081-427d-83a5-7043bdd97a87--215ca362-0436-495d-b89d-542187b696cb.bin',
      4397908,
      'c944e753f298bbdf6506388de7257fb48cbd12c83e2807e2c284fc323771895b',
    ),
    'vocab.spm': VerifiedFile(
      '$_host/20260901210058--222363ca-4a98-48a9-9162-65acdffc2572--ba370dc8-709d-42cd-b68c-83b912bd3e38.spm',
      952371,
      'de8af5f87e231ee4016cec4bb482e6b584cb1ca34dcb624fc7b8398f25bb35df',
    ),
  },
};

/// Переводчик, который работает на самом устройстве.
class DeviceTranslator extends ChangeNotifier {
  DeviceTranslator(this._dio, {this.files = deviceFiles, this.dir, TranslateEngine? engine, this.free}) {
    _engine = engine ?? PageEngine(folder);
  }
  final Dio _dio;
  final Map<String, Map<String, VerifiedFile>> files;
  final Future<Directory> Function()? dir;
  final Future<int?> Function(String path)? free;
  late final TranslateEngine _engine;

  /// Пара, которая скачивается сейчас, и сколько байт уже есть.
  String? loading;
  int got = 0;
  CancelToken? _cancel;

  int size(String pair) => files[pair]!.values.fold(0, (n, f) => n + f.size);

  Future<Directory> folder(String pair) async =>
      Directory(p.join((await (dir ?? appDataDir)()).path, 'translate', pair));

  Future<bool> installed(String pair) async {
    final d = await folder(pair);
    return files[pair]!.entries.every((e) {
      final f = File(p.join(d.path, e.key));
      return f.existsSync() && f.lengthSync() == e.value.size;
    });
  }

  /// Скачивает набор. false — человек остановил; начатое продолжится со следующего раза.
  Future<bool> install(String pair) async {
    if (loading != null) throw AppError(tr('Переводчик уже скачивается.'));
    loading = pair;
    got = 0;
    final cancel = _cancel = CancelToken();
    notifyListeners();
    try {
      final d = await (await folder(pair)).create(recursive: true);
      final space = await (free ?? freeSpace)(d.path), need = size(pair) + 20 * 1024 * 1024;
      if (space != null && space < need && !await installed(pair)) {
        throw AppError(
          tr('Не хватает места: нужно ещё {0}. Освободите его и попробуйте снова.', [
            formatBytes(need - space),
          ]),
        );
      }
      var before = 0;
      for (final e in files[pair]!.entries) {
        await fetchVerified(
          _dio,
          e.value,
          File(p.join(d.path, e.key)),
          cancel: cancel,
          progress: (n) {
            final now = before + n;
            // Чаще перерисовывать незачем.
            if (now - got < 200000 && n != e.value.size) return;
            got = now;
            notifyListeners();
          },
        );
        before += e.value.size;
      }
      return true;
    } catch (_) {
      if (cancel.isCancelled) return false;
      rethrow;
    } finally {
      loading = null;
      notifyListeners();
    }
  }

  void cancel() => _cancel?.cancel();

  Future<void> remove(String pair) async {
    if (loading == pair) cancel();
    await _engine.close();
    // В папке только файлы переводчика, их скачало само приложение.
    final d = await folder(pair);
    if (d.existsSync()) await d.delete(recursive: true);
    notifyListeners();
  }

  /// Переводит строки по одной: порядок и число строк не меняются, чужая реплика попасть не может.
  Future<Map<int, String>> translate(Map<int, String> lines, String pair) async {
    if (!await installed(pair)) {
      throw AppError(
        tr('Файлы переводчика пропали. Скачайте его снова: «Настройки» → «Для опытных» → «Перевод».'),
      );
    }
    final keys = lines.keys.toList();
    final out = await _engine.run(pair, [for (final k in keys) lines[k]!]);
    if (out.length != keys.length) throw AppError(tr('Перевод пришёл не целиком. Попробуйте ещё раз.'));
    return {
      for (final (i, k) in keys.indexed)
        if (out[i].trim().isNotEmpty) k: out[i].trim(),
    };
  }

  Future<void> close() => _engine.close();

  @override
  void dispose() {
    cancel();
    unawaited(_engine.close());
    super.dispose();
  }
}

abstract class TranslateEngine {
  Future<List<String>> run(String pair, List<String> lines);
  Future<void> close();
}

/// Переводчик Bergamot внутри невидимой страницы. Страница видна только этому устройству:
/// адрес местный, порт случайный, путь секретный. Через две минуты молчания выгружается.
class PageEngine implements TranslateEngine {
  PageEngine(this.folder);
  final Future<Directory> Function(String pair) folder;

  HttpServer? _server;
  ww.WebviewController? _windows;
  wf.WebViewController? _android;
  Future<void>? _starting;
  Timer? _idle;
  int _n = 0;
  final _jobs = <Map<String, Object?>>[];
  final _waits = <int, Completer<List<String>>>{};
  Completer<void>? _bell;

  @override
  Future<List<String>> run(String pair, List<String> lines) async {
    _idle?.cancel();
    try {
      await (_starting ??= _start());
    } catch (_) {
      await close();
      rethrow;
    }
    final id = ++_n, w = _waits[id] = Completer<List<String>>();
    _jobs.add({'id': id, 'pair': pair, 'lines': lines});
    _ring();
    try {
      return await w.future.timeout(const Duration(seconds: 90));
    } on TimeoutException {
      await close();
      throw AppError(tr('Переводчик не ответил. Закройте лишние программы и попробуйте ещё раз.'));
    } finally {
      _waits.remove(id);
      _idle?.cancel();
      _idle = Timer(const Duration(minutes: 2), () => _waits.isEmpty ? unawaited(close()) : null);
    }
  }

  void _ring() {
    if (_bell case final b? when !b.isCompleted) b.complete();
  }

  Future<void> _start() async {
    final r = Random.secure(), secret = [for (var i = 0; i < 16; i++) r.nextInt(16).toRadixString(16)].join();
    final s = _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    s.listen((q) => unawaited(_serve(q, secret, s)));
    final url = 'http://127.0.0.1:${s.port}/$secret/index.html';
    if (Platform.isWindows) {
      if (!await ensureWebView()) {
        throw AppError(
          tr('Для перевода нужен компонент Windows «WebView2». Установите его и откройте KoeShelf снова.'),
        );
      }
      _windows = await openWebView();
      await _windows!.loadUrl(url);
    } else {
      final c = _android = wf.WebViewController();
      await c.setJavaScriptMode(wf.JavaScriptMode.unrestricted);
      await c.loadRequest(Uri.parse(url));
    }
  }

  Future<void> _serve(HttpRequest q, String secret, HttpServer mine) async {
    final a = q.response;
    try {
      final path = q.uri.pathSegments;
      // Чужая страница могла бы угадать порт, но не путь; имя узла проверяем от подмены адреса.
      if (path.length < 2 || path.first != secret || q.headers.host != '127.0.0.1') {
        a.statusCode = 404;
        return;
      }
      a.headers
        ..set('Cache-Control', 'no-store')
        ..set(
          'Content-Security-Policy',
          "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval'",
        );
      switch (path.sublist(1)) {
        case ['next']:
          if (_jobs.isEmpty) {
            await (_bell = Completer<void>()).future.timeout(const Duration(seconds: 20), onTimeout: () {});
          }
          // Ждала страница, которую уже закрыли: задание новой страницы ей отдавать нельзя.
          if (_jobs.isEmpty || _server != mine) {
            a.statusCode = 204;
          } else {
            a.headers.contentType = ContentType.json;
            a.write(jsonEncode(_jobs.removeAt(0)));
          }
        case ['done'] when q.method == 'POST':
          final j = jsonDecode(await utf8.decodeStream(q)) as Map<String, dynamic>;
          final w = _waits[j['id']];
          if (w == null || w.isCompleted) return;
          j['lines'] is List
              ? w.complete([for (final x in j['lines'] as List) '$x'])
              : w.completeError(AppError(tr('Переводчик не справился: {0}', [j['error']])));
        case ['m', final pair, final name]
            when deviceFiles.containsKey(pair) && deviceFiles[pair]!.containsKey(name):
          final f = File(p.join((await folder(pair)).path, name));
          a.headers.contentType = ContentType.binary;
          a.contentLength = await f.length();
          await a.addStream(f.openRead());
        case [
          final name &&
              ('index.html' ||
                  'translator-worker.js' ||
                  'bergamot-translator-worker.js' ||
                  'bergamot-translator-worker.wasm'),
        ]:
          a.headers.set('Content-Type', switch (p.extension(name)) {
            '.html' => 'text/html; charset=utf-8',
            '.js' => 'text/javascript; charset=utf-8',
            _ => 'application/wasm',
          });
          a.add((await rootBundle.load('assets/translate/$name')).buffer.asUint8List());
        default:
          a.statusCode = 404;
      }
    } catch (_) {
      // Страницу закрыли посреди ответа: ждущий перевод узнает об этом по своему сроку.
    } finally {
      try {
        await a.close();
      } catch (_) {}
    }
  }

  @override
  Future<void> close() async {
    _idle?.cancel();
    _starting = null;
    _jobs.clear();
    for (final w in _waits.values) {
      if (!w.isCompleted) w.completeError(AppError(tr('Перевод остановлен.')));
    }
    _ring();
    final s = _server, w = _windows, a = _android;
    _server = _windows = _android = null;
    if (w != null) await releaseWebView(w);
    await a?.loadRequest(Uri.parse('about:blank'));
    await s?.close(force: true);
  }
}
