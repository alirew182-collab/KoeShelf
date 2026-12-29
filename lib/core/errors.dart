import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../core/i18n.dart';
import 'network/route.dart';

/// Ошибка с понятным пользователю текстом.
class AppError implements Exception {
  const AppError(this.message, {this.code = '', this.detail = ''});
  final String message;

  /// Для решений в коде и для «Подробнее»: человеку сначала показываем [message].
  final String code, detail;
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

/// Android System WebView не умеет ходить через «Доступ».
String get oldWebView => tr(
  'Встроенный браузер Android слишком старый для «Доступа». Обновите «Android System WebView» в Google Play или отключите «Доступ».',
);

String errorText(Object e) {
  if (e is AppError) return e.message;
  // «Доступ» закрыл сеть: совет проверить интернет здесь только запутал бы.
  if (NetRoute.closed &&
      (e is DioException && e.response == null || e is IOException && e is! FileSystemException)) {
    return tr('«Доступ» включён, но связи через него сейчас нет. Подождите или откройте вкладку «Доступ».');
  }
  if (e is DioException) {
    if (e.error case final FileSystemException f) {
      return tr('Не удалось записать файл: {0}', [f.osError?.message ?? f.message]);
    }
    final code = e.response?.statusCode;
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout => tr('Сайт не ответил вовремя. Попробуйте ещё раз.'),
      DioExceptionType.connectionError => tr(
        'Не удалось соединиться с сайтом. Проверьте интернет. Если другие сайты открываются, попробуйте позже.',
      ),
      _ when code == 404 => tr('Страница не найдена.'),
      _ when code == 429 => tr('Слишком много запросов. Подождите минуту.'),
      _ when code != null => tr('Сайт ответил ошибкой {0}. Попробуйте позже.', [code]),
      _ => tr('Не удалось связаться с сайтом. Проверьте интернет и попробуйте ещё раз.'),
    };
  }
  if (e is SocketException || e is HttpException) return tr('Связь оборвалась. Попробуйте ещё раз.');
  debugPrint('$e');
  return tr('Что-то пошло не так. Попробуйте ещё раз.');
}
