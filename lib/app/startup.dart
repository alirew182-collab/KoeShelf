import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:webview_flutter/webview_flutter.dart' show WebViewCookieManager;

import '../core/app_dir.dart';
import '../core/i18n.dart';
import '../shared/theme.dart';

/// Одно окно на одну папку данных. Второй запуск передаёт файлы первому и закрывается.
class SingleInstance {
  SingleInstance._(this._lock);
  final RandomAccessFile _lock;
  static SingleInstance? _held;

  /// true — мы первые. false — программа уже открыта, файлы ей переданы.
  static Future<bool> claim(List<String> files, void Function(List<String> files) onFiles) async {
    final dir = await appDataDir(), port = File(p.join(dir.path, 'instance.port'));
    final lock = await File(p.join(dir.path, 'instance.lock')).open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.exclusive);
    } on FileSystemException {
      await lock.close();
      return !await _send(port, files);
    }
    _held = SingleInstance._(lock);
    // Адрес только этого компьютера; ключ знает лишь тот, кто читает папку данных.
    final key = [for (var i = 0; i < 4; i++) Random.secure().nextInt(1 << 32).toRadixString(16)].join();
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((s) async {
      try {
        final m = await utf8.decoder.bind(s).join().timeout(const Duration(seconds: 3));
        if (m.length > 200000) return;
        final j = jsonDecode(m) as Map<String, dynamic>;
        if (j['key'] == key) onFiles((j['files'] as List).cast<String>());
      } catch (_) {
        // Чужая программа постучалась не туда.
      } finally {
        s.destroy();
      }
    });
    await port.writeAsString('${server.port} $key');
    return true;
  }

  static Future<bool> _send(File port, List<String> files) async {
    // Первое окно могло только что открыться и ещё не записать адрес.
    for (var i = 0; i < 10; i++) {
      try {
        final [n, key] = (await port.readAsString()).split(' ');
        final s = await Socket.connect(
          InternetAddress.loopbackIPv4,
          int.parse(n),
          timeout: const Duration(seconds: 1),
        );
        s.write(jsonEncode({'key': key, 'files': files}));
        await s.flush();
        await s.close();
        return true;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
    return false;
  }

  static Future<void> release() async => _held?._lock.close();
}

/// «Удалить все данные»: прежние копии базы хранят и историю, и ключи, а браузер — входы на сайты.
/// На Windows папка браузера занята до выхода из программы, поэтому она удаляется при следующем запуске.
Future<void> wipeTraces() async {
  final root = await appDataDir();
  for (final f in root.listSync().whereType<File>()) {
    if (RegExp(r'^koeshelf\.sqlite\.v\d+\.bak').hasMatch(p.basename(f.path))) await f.delete();
  }
  if (Platform.isAndroid) {
    await WebViewCookieManager().clearCookies();
  }
  await File(p.join(root.path, 'webview.wipe')).writeAsString('');
}

/// Собственная история браузера Windows. Пока он открыт, файлы заняты, поэтому они удаляются при выходе
/// или следующем запуске. Входы на сайты остаются.
Future<void> forgetBrowser() async {
  if (Platform.isWindows) await File(p.join((await appDataDir()).path, 'history.wipe')).writeAsString('');
}

/// [always] — история выключена, поэтому следы убираются каждый раз.
Future<void> cleanBrowser({required bool always}) async {
  if (!Platform.isWindows) return;
  final root = await appDataDir(), mark = File(p.join(root.path, 'history.wipe'));
  if (!always && !mark.existsSync()) return;
  final d = Directory(p.join(root.path, 'webview', 'EBWebView', 'Default'));
  try {
    if (d.existsSync()) {
      const names = {
        'History',
        'History-journal',
        'Visited Links',
        'Top Sites',
        'Top Sites-journal',
        'Shortcuts',
        'Shortcuts-journal',
        'Network Action Predictor',
        'Network Action Predictor-journal',
        'Favicons',
        'Favicons-journal',
        'Cache',
        'Code Cache',
        'Sessions',
        'shared_proto_db',
        'blob_storage',
        'DIPS',
        'DIPS-wal',
        'DIPS-shm',
        'DIPS-journal',
      };
      for (final x in d.listSync()) {
        if (names.contains(p.basename(x.path))) await x.delete(recursive: true);
      }
      final f = File(p.join(d.path, 'Preferences'));
      if (f.existsSync()) await f.writeAsString(withoutVisits(await f.readAsString()), flush: true);
    }
    if (mark.existsSync()) await mark.delete();
  } on FileSystemException {
    // Браузер ещё закрывается: остаток уберёт следующий запуск.
    await forgetBrowser().catchError((Object _) {});
  }
}

/// Браузер отдельно считает, как часто бывают на каждом сайте. Разрешения сайтам и настройки остаются.
String withoutVisits(String prefs) {
  try {
    final j = jsonDecode(prefs);
    if (j case {'profile': {'content_settings': {'exceptions': final Map<String, dynamic> e}}}) {
      e
        ..remove('site_engagement')
        ..remove('media_engagement');
      return jsonEncode(j);
    }
  } on FormatException {
    // Непонятный файл не трогаем.
  }
  return prefs;
}

/// Доделывает удаление, пока браузер ещё не запущен.
Future<void> finishWipe() async {
  final root = await appDataDir(), mark = File(p.join(root.path, 'webview.wipe'));
  if (!mark.existsSync()) return;
  // На Android браузер хранит входы и память сайтов рядом с папкой приложения.
  final d = Platform.isAndroid
      ? Directory(p.join((await getApplicationSupportDirectory()).parent.path, 'app_webview'))
      : Directory(p.join(root.path, 'webview'));
  try {
    if (d.existsSync()) await d.delete(recursive: true);
    await mark.delete();
  } on FileSystemException {
    // Папка ещё занята: метка остаётся до следующего запуска.
  }
}

/// Перед обновлением схемы сохраняет файл базы рядом: неудачное обновление не должно стоить полки.
Future<void> keepOldDatabase(int version) async {
  final f = File(p.join((await appDataDir()).path, 'koeshelf.sqlite'));
  if (!f.existsSync() || await f.length() < 100) return;
  final r = await f.open();
  final int old;
  try {
    // user_version в заголовке файла SQLite.
    await r.setPosition(60);
    final b = await r.read(4);
    old = b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3];
  } finally {
    await r.close();
  }
  if (old == 0 || old >= version) return;
  final copy = '${f.path}.v$old.bak';
  // Прежняя копия могла оборваться: верим ей, только если она того же размера.
  if (File(copy).existsSync() && await File(copy).length() == await f.length()) return;
  // Сначала журнал, потом сама база под временным именем: оборванная копия не притворится целой.
  final wal = File('${f.path}-wal');
  if (wal.existsSync()) await wal.copy('$copy-wal');
  await f.copy('$copy.part');
  await File('$copy.part').rename(copy);
}

/// База не открылась: файл не трогаем, человеку говорим, где он и что можно сделать.
class DatabaseErrorApp extends StatelessWidget {
  const DatabaseErrorApp(this.path, this.error, {super.key, required this.retry});
  final String path, error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(brightness: Brightness.dark, accent: const Color(0xFFE8A04C)),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('База не открылась'), style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 14),
                  Text(
                    tr(
                      'Ваши данные на месте, программа их не меняла. Проверьте, есть ли свободное место на диске, и попробуйте снова.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SelectableText(path),
                  const SizedBox(height: 14),
                  Text(
                    tr(
                      'Если не поможет: закройте программу, переименуйте этот файл и запустите её снова. Затем верните данные из резервной копии.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SelectableText(error, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 22),
                  FilledButton(onPressed: retry, child: Text(tr('Попробовать снова'))),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
