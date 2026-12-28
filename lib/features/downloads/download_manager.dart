import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/settings.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../notifications/notification_service.dart';
import '../../core/i18n.dart';

const videoExt = {'mp4', 'mkv', 'webm', 'avi', 'mov', 'm4v'};
const audioExt = {'mp3', 'm4a', 'm4b', 'ogg', 'opus', 'flac', 'wav', 'aac'};
const imageExt = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'};

/// Архивы страниц. В .cbr часто лежит обычный ZIP; настоящий RAR читалка не откроет и скажет об этом.
const comicExt = {'cbz', 'zip', 'cbt', 'tar', 'cbr'};

/// Книги с текстом. Все хранятся с видом epub: читалка у них общая.
const bookExt = {
  'epub',
  'fb2',
  'fbz',
  'txt',
  'md',
  'html',
  'htm',
  'xhtml',
  'docx',
  'odt',
  'rtf', //
  'mobi', 'prc', 'azw', 'azw3',
};

/// video, audio, cbz, pdf, epub или null для неподдерживаемых файлов.
String? mediaKind(String path) {
  final e = p.extension(path).replaceFirst('.', '').toLowerCase();
  if (videoExt.contains(e)) return 'video';
  if (audioExt.contains(e)) return 'audio';
  if (bookExt.contains(e) || path.toLowerCase().endsWith('.fb2.zip')) return 'epub';
  if (comicExt.contains(e)) return 'cbz';
  return e == 'pdf' ? e : null;
}

class _Task {
  final cancel = CancelToken();
  bool pausing = false;
}

/// Очередь загрузок по прямым ссылкам: пауза, докачка, повтор, лимит скорости.
/// Сервер закрыл соединение раньше конца файла.
class _Cut extends AppError {
  const _Cut(super.message);
}

class DownloadManager {
  DownloadManager(this._db, this._dio, this._settings, this._notifier, {this.directory, this.online});
  final AppDatabase _db;
  final Dio _dio;
  final AppSettings Function() _settings;
  final NotificationService _notifier;

  /// Подмены для тестов.
  final Future<Directory> Function()? directory;
  final Future<bool> Function()? online;

  final _tasks = <int, _Task>{};

  /// Скорость активных загрузок, байт/с.
  final speeds = ValueNotifier<Map<int, double>>({});
  bool _disposed = false;

  /// Почему очередь стоит: `offline`, `wifi` или null.
  final waiting = ValueNotifier<String?>(null);
  bool _anyNetwork = false;
  final _tries = <int, int>{};
  StreamSubscription<Object?>? _net;

  /// Один раз скачать очередь через мобильную сеть. Настройка не меняется.
  Future<void> goNow() {
    _anyNetwork = true;
    return pump();
  }

  void dispose() {
    _disposed = true;
    unawaited(_net?.cancel());
    for (final t in _tasks.values) {
      t.pausing = true;
      t.cancel.cancel();
    }
  }

  Stream<List<DownloadJob>> watch() =>
      (_db.select(_db.downloadJobs)..orderBy([(t) => OrderingTerm.desc(t.id)])).watch();

  Future<Directory> targetDir() async {
    if (directory != null) return directory!();
    final custom = _settings().downloadDir;
    if (custom != null) return Directory(custom);
    final base = Platform.isAndroid
        ? await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory()
        : await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    return Directory(p.join(base.path, Platform.isAndroid ? 'media' : 'KoeShelf'));
  }

  /// Проверяет ссылку до постановки в очередь.
  static Uri validate(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null || !(u.isScheme('https') || u.isScheme('http')) || u.host.isEmpty) {
      throw AppError(tr('Нужна прямая ссылка на файл, начиная с https://'));
    }
    if (RegExp(r'(^|\.)(youtube\.com|youtu\.be|googlevideo\.com|ytimg\.com)$').hasMatch(u.host)) {
      throw AppError(
        tr(
          'Видео с YouTube здесь не скачиваются. Откройте его в приложении YouTube: там есть официальная кнопка «Скачать».',
        ),
      );
    }
    return u;
  }

  static String safeName(String s) {
    final t = s.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_').replaceAll(RegExp(r'[. ]+$'), '').trim();
    final cut = t.length > 120 ? t.substring(0, 120) : t;
    return cut.isEmpty || RegExp(r'^(con|prn|aux|nul|com\d|lpt\d)$', caseSensitive: false).hasMatch(cut)
        ? tr('файл')
        : cut;
  }

  Future<int> enqueue(String url, {String? title, int? workId}) async {
    final u = validate(url);
    final dup = await (_db.select(
      _db.downloadJobs,
    )..where((t) => t.url.equals(u.toString()) & t.state.isIn(['canceled', 'failed']).not())).get();
    if (dup.isNotEmpty) throw AppError(tr('Этот файл уже есть в загрузках.'));
    var name = '';
    try {
      name = u.pathSegments.where((e) => e.isNotEmpty).lastOrNull ?? '';
    } on FormatException {
      // Адрес не в UTF-8: берём как есть.
      name = u.path.split('/').last.replaceAll('%', '_');
    }
    if (mediaKind(name) == null) {
      // Тип по адресу не ясен — спрашиваем сервер.
      final h = await _dio.head<void>(u.toString());
      final type = h.headers.value('content-type')?.split(';').first.trim();
      const byType = {
        'video/mp4': 'mp4', 'video/webm': 'webm', 'video/x-matroska': 'mkv', //
        'audio/mpeg': 'mp3',
        'audio/mp4': 'm4a',
        'audio/ogg': 'ogg',
        'audio/flac': 'flac',
        'application/pdf': 'pdf', 'application/epub+zip': 'epub',
        'application/vnd.comicbook+zip': 'cbz',
        'application/x-fictionbook+xml': 'fb2',
        'application/x-mobipocket-ebook': 'mobi', 'application/rtf': 'rtf',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document': 'docx',
      };
      final ext = byType[type];
      if (ext == null) {
        throw AppError(tr('По ссылке нет видео, аудио или книги. Нужна прямая ссылка на файл.'));
      }
      name = '${name.isEmpty ? u.host : name}.$ext';
    }
    final dir = await targetDir();
    await dir.create(recursive: true);
    final ext = p.extension(name);
    final stem = safeName(title?.trim().isNotEmpty ?? false ? title! : p.basenameWithoutExtension(name));
    final busy = {for (final j in await _db.select(_db.downloadJobs).get()) j.filePath};
    var path = p.join(dir.path, '$stem$ext');
    for (var i = 2; File(path).existsSync() || busy.contains(path); i++) {
      path = p.join(dir.path, '$stem ($i)$ext');
    }
    final id = await _db
        .into(_db.downloadJobs)
        .insert(
          DownloadJobsCompanion.insert(url: u.toString(), filePath: path, title: stem, workId: Value(workId)),
        );
    unawaited(pump());
    return id;
  }

  /// После перезапуска прерванные загрузки возвращаются в очередь.
  Future<void> restore() async {
    await (_db.update(
      _db.downloadJobs,
    )..where((t) => t.state.equals('running'))).write(const DownloadJobsCompanion(state: Value('queued')));
    if (online == null) _net ??= Connectivity().onConnectivityChanged.listen((_) => pump());
    await pump();
  }

  Future<bool> allowed() => _online();
  Future<bool> _online() async {
    if (online != null) return online!();
    final c = await Connectivity().checkConnectivity();
    if (c.contains(ConnectivityResult.none)) {
      waiting.value = 'offline';
      return false;
    }
    final home = c.any((e) => e == ConnectivityResult.wifi || e == ConnectivityResult.ethernet);
    // Разрешение на мобильную сеть действует, пока не вернулся Wi-Fi.
    if (home) _anyNetwork = false;
    final ok = !_settings().downloadWifiOnly || home || _anyNetwork;
    waiting.value = ok ? null : 'wifi';
    return ok;
  }

  bool _halt = false;

  /// Стирание данных: загрузки прекращаются и больше ничего не записывают.
  Future<void> stopAll() async {
    _halt = true;
    try {
      for (var i = 0; i < 100 && (_pumping || _tasks.isNotEmpty); i++) {
        for (final t in _tasks.values.where((t) => !t.cancel.isCancelled)) {
          t.cancel.cancel();
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await _db.delete(_db.downloadJobs).go();
    } finally {
      _halt = false;
    }
  }

  bool _pumping = false;
  Future<void> pump() async {
    if (_disposed || _halt || _pumping) return;
    _pumping = true;
    try {
      if (!await _online()) return;
      final free = _settings().parallel - _tasks.length;
      if (free <= 0) return;
      final next =
          await (_db.select(_db.downloadJobs)
                ..where((t) => t.state.equals('queued') & t.id.isNotIn([..._tasks.keys, ..._paused]))
                ..orderBy([(t) => OrderingTerm(expression: t.id)])
                ..limit(free))
              .get();
      for (final j in next) {
        _tasks[j.id] = _Task();
        unawaited(_run(j));
      }
    } finally {
      _pumping = false;
    }
  }

  Future<void> _set(int id, DownloadJobsCompanion c) =>
      (_db.update(_db.downloadJobs)..where((t) => t.id.equals(id))).write(c);

  final _paused = <int>{};
  static Duration retryDelay = const Duration(seconds: 3);

  static bool _network(Object e) =>
      e is SocketException ||
      e is HttpException ||
      e is TimeoutException ||
      e is _Cut ||
      e is DioException && e.response == null && e.type != DioExceptionType.cancel;

  Future<void> _run(DownloadJob j) async {
    final task = _tasks[j.id]!;
    final part = File('${j.filePath}.part');
    RandomAccessFile? out;
    try {
      await _set(j.id, const DownloadJobsCompanion(state: Value('running'), error: Value(null)));
      await part.parent.create(recursive: true);
      var have = part.existsSync() ? await part.length() : 0;
      final r = await _dio.get<ResponseBody>(
        j.url,
        cancelToken: task.cancel,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(seconds: 60),
          headers: {
            // Сжатый ответ не сошёлся бы с обещанным размером.
            'Accept-Encoding': 'identity',
            if (have > 0) 'Range': 'bytes=$have-',
            if (have > 0 && j.etag != null) 'If-Range': j.etag,
          },
          validateStatus: (s) => s == 200 || s == 206 || s == 416,
        ),
      );
      if (r.statusCode == 416) {
        if (j.total == null || have != j.total) {
          await part.delete();
          throw AppError(tr('Файл на сервере изменился. Повторите загрузку.'));
        }
      } else {
        // Сервер не поддержал докачку — начинаем заново.
        if (r.statusCode == 200) have = 0;
        // На сервере уже другой файл: половинки двух версий не склеиваем.
        final whole = int.tryParse((r.headers.value('content-range') ?? '').split('/').last);
        if (r.statusCode == 206 && whole != null && j.total != null && whole != j.total) {
          await r.data!.stream.listen((_) {}).cancel();
          await part.delete();
          await _set(j.id, const DownloadJobsCompanion(total: Value(null), received: Value(0)));
          throw _Cut(tr('Файл на сервере изменился. Повторите загрузку.'));
        }
        if ((r.headers.value('content-type') ?? '').startsWith('text/html')) {
          throw AppError(tr('По ссылке страница, а не файл.'));
        }
        final packed = !const {null, 'identity'}.contains(r.headers.value('content-encoding'));
        final len = packed ? null : int.tryParse(r.headers.value('content-length') ?? '');
        final total = len == null ? null : have + len;
        await _set(
          j.id,
          DownloadJobsCompanion(
            total: Value(total),
            received: Value(have),
            etag: Value(r.headers.value('etag')),
          ),
        );
        if (len != null) await _checkSpace(part.parent, len);
        out = await part.open(mode: have == 0 ? FileMode.write : FileMode.append);
        var last = DateTime.now(), lastBytes = have;
        final started = DateTime.now();
        final from = have;
        await for (final chunk in r.data!.stream) {
          if (task.cancel.isCancelled) break;
          await out.writeFrom(chunk);
          have += chunk.length;
          final limit = _settings().speedLimitKb * 1024;
          if (limit > 0) {
            final ahead = (have - from) / limit - DateTime.now().difference(started).inMilliseconds / 1000;
            if (ahead > 0.02) {
              await Future<void>.delayed(Duration(milliseconds: (ahead * 1000).round().clamp(0, 2000)));
            }
          }
          final ms = DateTime.now().difference(last).inMilliseconds;
          if (ms > 700) {
            speeds.value = {...speeds.value, j.id: (have - lastBytes) * 1000 / ms};
            (last, lastBytes) = (DateTime.now(), have);
            await _set(j.id, DownloadJobsCompanion(received: Value(have)));
          }
        }
        await out.close();
        out = null;
        if (task.cancel.isCancelled) {
          throw DioException.requestCancelled(requestOptions: r.requestOptions, reason: null);
        }
        if (total != null && have != total) throw _Cut(tr('Соединение прервалось.'));
      }
      _tries.remove(j.id);
      await part.rename(j.filePath);
      await _db.transaction(() async {
        await _set(
          j.id,
          DownloadJobsCompanion(state: const Value('done'), received: Value(have), total: Value(have)),
        );
        await _db
            .into(_db.localMedia)
            .insert(
              LocalMediaCompanion.insert(
                path: j.filePath,
                title: j.title,
                kind: mediaKind(j.filePath) ?? 'video',
                sizeBytes: Value(have),
                workId: Value(j.workId),
                downloaded: const Value(true),
              ),
              mode: InsertMode.insertOrReplace,
            );
      });
      await _notifier.publishDownload(j.id, j.title);
    } catch (e) {
      await out?.close();
      if (_disposed) return;
      final canceled = e is DioException && e.type == DioExceptionType.cancel;
      if (canceled) {
        final size = part.existsSync() ? await part.length() : 0;
        await _set(
          j.id,
          DownloadJobsCompanion(
            state: Value(task.pausing ? 'paused' : 'canceled'),
            received: Value(task.pausing ? size : 0),
          ),
        );
        if (!task.pausing && part.existsSync()) await part.delete();
      } else {
        final text = e is FileSystemException
            ? tr('Не удалось записать файл: {0}', [e.osError?.message ?? e.message])
            : errorText(e);
        // Сбой связи — не ошибка файла: пробуем ещё до пяти раз, с того же байта.
        final n = _tries[j.id] ?? 0;
        if (_network(e) && n < 5) {
          _tries[j.id] = n + 1;
          await _set(j.id, DownloadJobsCompanion(state: const Value('queued'), error: Value(text)));
          _paused.add(j.id);
          Timer(retryDelay * (1 << n), () {
            _paused.remove(j.id);
            unawaited(pump());
          });
          return;
        }
        _tries.remove(j.id);
        await _set(j.id, DownloadJobsCompanion(state: const Value('failed'), error: Value(text)));
        await _notifier.publishDownload(j.id, j.title, error: text);
      }
    } finally {
      _tasks.remove(j.id);
      if (!_disposed) {
        speeds.value = {...speeds.value}..remove(j.id);
        unawaited(pump());
      }
    }
  }

  /// Свободное место узнаём средствами ОС; если не вышло — ошибку даст сама запись.
  Future<void> _checkSpace(Directory d, int need) async {
    final free = await freeSpace(d.path);
    if (free != null && free < need + 50 * 1024 * 1024) {
      throw AppError(tr('На диске недостаточно места.'));
    }
  }

  static Future<int?> freeSpace(String path) async {
    try {
      if (Platform.isWindows) {
        final r = await Process.run('fsutil', ['volume', 'diskfree', p.rootPrefix(path)]);
        // Первая строка — свободные байты; разделители зависят от языка системы.
        final line = '${r.stdout}'.split('\n').first.split(':').last.split('(').first;
        return int.tryParse(line.replaceAll(RegExp(r'\D'), ''));
      }
      final r = await Process.run('df', ['-k', path]);
      final cols = '${r.stdout}'.trim().split('\n').last.split(RegExp(r'\s+'));
      final kb = int.tryParse(cols[3]);
      return kb == null ? null : kb * 1024;
    } catch (_) {
      return null;
    }
  }

  Future<void> pause(int id) async {
    final t = _tasks[id];
    if (t == null) return _set(id, const DownloadJobsCompanion(state: Value('paused')));
    t.pausing = true;
    t.cancel.cancel();
  }

  Future<void> resume(int id) async {
    await _set(id, const DownloadJobsCompanion(state: Value('queued'), error: Value(null)));
    await pump();
  }

  Future<void> cancel(DownloadJob j) async {
    final t = _tasks[j.id];
    if (t != null) return t.cancel.cancel();
    await _set(j.id, const DownloadJobsCompanion(state: Value('canceled'), received: Value(0)));
    final part = File('${j.filePath}.part');
    if (part.existsSync()) await part.delete();
  }

  /// Убирает запись из списка; готовый файл остаётся.
  Future<void> forget(int id) => (_db.delete(_db.downloadJobs)..where((t) => t.id.equals(id))).go();

  // ---------- Локальные файлы ----------

  Future<int?> importPath(String path, {int? workId, String? title, bool copied = false}) async {
    final dir = FileSystemEntity.isDirectorySync(path);
    final kind = dir ? 'folder' : mediaKind(path);
    if (kind == null) return null;
    final old = await (_db.select(_db.localMedia)..where((t) => t.path.equals(path))).getSingleOrNull();
    if (old != null) {
      if (workId != null) {
        await (_db.update(
          _db.localMedia,
        )..where((t) => t.id.equals(old.id))).write(LocalMediaCompanion(workId: Value(workId)));
      }
      return old.id;
    }
    return _db
        .into(_db.localMedia)
        .insert(
          LocalMediaCompanion.insert(
            path: path,
            title: title ?? (dir ? p.basename(path) : p.basenameWithoutExtension(path)),
            kind: kind,
            sizeBytes: Value(dir ? null : await File(path).length()),
            workId: Value(workId),
            downloaded: Value(copied),
          ),
        );
  }

  /// Файл сохранило само приложение: он лежит в его папке или записан в его загрузках.
  Future<bool> owns(LocalMediaData m) async =>
      m.downloaded &&
      (p.isWithin((await targetDir()).path, m.path) ||
          (await (_db.select(_db.downloadJobs)..where((t) => t.filePath.equals(m.path))).get()).isNotEmpty);

  /// Удаляет запись. Файл с диска — только если его скачало приложение и [deleteFile].
  Future<void> removeMedia(LocalMediaData m, {required bool deleteFile}) async {
    if (deleteFile && await owns(m)) {
      final FileSystemEntity f = m.kind == 'folder' ? Directory(m.path) : File(m.path);
      if (f.existsSync()) await f.delete(recursive: m.kind == 'folder');
      await (_db.delete(_db.downloadJobs)..where((t) => t.filePath.equals(m.path))).go();
    }
    await (_db.delete(_db.localMedia)..where((t) => t.id.equals(m.id))).go();
  }
}
