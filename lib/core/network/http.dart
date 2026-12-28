import 'dart:math';

import 'package:dio/dio.dart';

const userAgent = 'KoeShelf/1.0';

Dio createDio() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
    headers: {'User-Agent': userAgent},
  ),
)..interceptors.add(RetryInterceptor());

/// Повтор при сетевых сбоях, 429 и 5xx: Retry-After или экспоненциальная пауза.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({this.retries = 2, this.base = const Duration(seconds: 1)});
  final int retries;
  final Duration base;
  final _rnd = Random();

  static Duration? retryAfter(Headers? h) {
    final s = int.tryParse(h?.value('retry-after') ?? '');
    return s == null ? null : Duration(seconds: s);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final o = err.requestOptions;
    final attempt = (o.extra['attempt'] as int? ?? 0) + 1;
    final code = err.response?.statusCode ?? 0;
    final transient =
        code == 429 ||
        code >= 500 ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout;
    final wait =
        retryAfter(err.response?.headers) ??
        base * pow(2, attempt - 1).toInt() + Duration(milliseconds: _rnd.nextInt(300));
    if (!transient ||
        attempt > retries ||
        wait > const Duration(seconds: 30) ||
        o.cancelToken?.isCancelled == true ||
        o.responseType == ResponseType.stream) {
      return handler.next(err);
    }
    await Future<void>.delayed(wait);
    o.extra['attempt'] = attempt;
    try {
      handler.resolve(await _dio(o).fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Повторы идут через тот же адаптер, чтобы тесты могли его подменить.
  Dio? client;
  Dio _dio(RequestOptions _) => client ??= createDio();
}

/// Последовательная очередь с минимальным интервалом между запросами.
class Throttle {
  Throttle(this.interval);
  final Duration interval;
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() job) {
    final r = _tail.then((_) => job());
    _tail = r.then((_) {}, onError: (_) {}).then((_) => Future<void>.delayed(interval));
    return r;
  }
}
