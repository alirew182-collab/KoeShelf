import 'dart:io';

import 'package:dio/dio.dart';

import '../core/i18n.dart';

/// Ошибка с понятным пользователю текстом.
class AppError implements Exception {
  const AppError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Данные стёрты, но часть скачанных файлов занята.
class LeftFiles extends AppError {
  const LeftFiles(super.message);
}

class QuotaExhausted extends AppError {
  const QuotaExhausted(super.message);
}

String errorText(Object e) {
  if (e is AppError) return e.message;
  if (e is DioException) {
    if (e.error case final FileSystemException f) {
      return tr('Не удалось записать файл: {0}', [f.osError?.message ?? f.message]);
    }
    final code = e.response?.statusCode;
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout => tr('Сервер не ответил вовремя. Попробуйте ещё раз.'),
      DioExceptionType.connectionError => tr('Нет соединения с интернетом.'),
      _ when code == 404 => tr('Не найдено на сервере.'),
      _ when code == 429 => tr('Слишком много запросов. Подождите минуту.'),
      _ when code != null => tr('Сервер ответил ошибкой {0}.', [code]),
      _ => tr('Не удалось связаться с сайтом. Проверьте интернет и попробуйте ещё раз.'),
    };
  }
  if (e is SocketException || e is HttpException) return tr('Связь оборвалась. Попробуйте ещё раз.');
  return tr('Что-то пошло не так: {0}', [e]);
}
