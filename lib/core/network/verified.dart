import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../errors.dart';
import '../i18n.dart';

/// Файл с заранее известными размером и суммой SHA-256: подмена в пути или на сервере не пройдёт.
class VerifiedFile {
  const VerifiedFile(this.url, this.size, this.sha);
  final String url, sha;
  final int size;
}

// Отдельная функция: вложенная потянула бы в изолят отмену и ход загрузки вместе с экраном.
Future<String> _sha(String path) =>
    Isolate.run(() async => '${await sha256.bind(File(path).openRead()).first}');

/// Скачивает с продолжением и проверкой. [progress] — получено байт этого файла.
Future<void> fetchVerified(
  Dio dio,
  VerifiedFile f,
  File to, {
  void Function(int got)? progress,
  CancelToken? cancel,
}) async {
  if (to.existsSync() && to.lengthSync() == f.size) return progress?.call(f.size);
  await to.parent.create(recursive: true);
  final part = File('${to.path}.part');
  for (var again = 0; again < 2; again++) {
    var at = part.existsSync() ? part.lengthSync() : 0;
    if (at > f.size) {
      await part.delete();
      at = 0;
    }
    if (at < f.size) {
      final r = await dio.get<ResponseBody>(
        f.url,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(seconds: 40),
          headers: {if (at > 0) 'Range': 'bytes=$at-'},
        ),
      );
      // Сервер прислал файл целиком — значит, и писать его сначала.
      if (r.statusCode != 206) at = 0;
      final out = await part.open(mode: at > 0 ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in r.data!.stream) {
          if ((at += chunk.length) > f.size) break;
          await out.writeFrom(chunk);
          progress?.call(at);
        }
      } finally {
        await out.close();
      }
    }
    if (at == f.size && await _sha(part.path) == f.sha) {
      await part.rename(to.path);
      return;
    }
    if (at >= f.size) await part.delete();
  }
  throw AppError(tr('Файл скачался с ошибкой. Попробуйте ещё раз.'));
}
