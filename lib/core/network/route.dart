import 'dart:io';

import 'gate.dart';

/// Как сейчас ходят в сеть запросы приложения. Меняет только «Доступ».
abstract final class NetRoute {
  /// Порт шлюза; null — «Доступ» выключен, запросы идут как обычно.
  static int? port;

  /// Режим включён, но сейчас не работает: наружу не уходит ничего.
  static bool closed = false;

  static String find(Uri u) => port == null || isHome(u.host) ? 'DIRECT' : 'PROXY 127.0.0.1:$port';
}

/// Каждый HttpClient приложения: запросы, картинки, загрузки, комнаты и серверы.
class RouteOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)..findProxy = NetRoute.find;
}
