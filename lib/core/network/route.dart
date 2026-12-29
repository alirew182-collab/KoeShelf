import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier;

import 'gate.dart';

/// Как сейчас ходят в сеть запросы приложения. Меняет только «Доступ».
abstract final class NetRoute {
  /// Порт шлюза; null — «Доступ» выключен, запросы идут как обычно.
  static int? port;

  /// Режим включён, но сейчас не работает: наружу не уходит ничего.
  static bool get closed => _closed;
  static bool _closed = false;
  static set closed(bool v) {
    final was = _closed;
    _closed = v;
    if (was && !v) opened.value++;
  }

  /// Меняется, когда сеть снова открыта: кто ждал своей очереди, пробует сразу.
  static final opened = ValueNotifier(0);

  /// «Доступ» только что включили: открытые страницы надо загрузить заново, уже через него.
  static final shut = ValueNotifier(0);

  /// Встроенный браузер Android умеет ходить через шлюз. Старый не умеет: тогда страницы не открываем.
  static bool webOk = true;

  /// Способ не меняет адрес человека: сайты видят его как обычно.
  static bool sameAddress = false;

  /// Порт шлюза для встроенного браузера Windows: он известен и при выключенном «Доступе».
  static int? browser;

  static String find(Uri u) => port == null || isHome(u.host) ? 'DIRECT' : 'PROXY 127.0.0.1:$port';

  static final _direct = <Socket>{};

  /// Соединения, открытые до включения «Доступа», не должны жить дальше мимо него.
  static void cut() {
    for (final s in _direct.toList()) {
      s.destroy();
    }
    _direct.clear();
  }

  static Future<ConnectionTask<Socket>> _connect(
    Uri u,
    String? proxy,
    int? proxyPort,
    SecurityContext? context,
  ) async {
    if (proxy != null) return Socket.startConnect(proxy, proxyPort!);
    final t = u.isScheme('https') || u.isScheme('wss')
        ? await SecureSocket.startConnect(u.host, u.port, context: context)
        : await Socket.startConnect(u.host, u.port);
    if (isHome(u.host)) return t;
    final s = t.socket.then<Socket>((s) {
      // Пока соединялись, «Доступ» включили.
      if (port != null) {
        s.destroy();
        throw const SocketException('access');
      }
      _direct.add(s);
      s.done.then((_) => _direct.remove(s), onError: (Object _) => _direct.remove(s));
      return s;
    });
    return ConnectionTask.fromSocket(s, t.cancel);
  }
}

/// Каждый HttpClient приложения: запросы, картинки, загрузки, комнаты и серверы.
class RouteOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => super.createHttpClient(context)
    ..findProxy = NetRoute.find
    ..connectionFactory = (u, proxy, port) => NetRoute._connect(u, proxy, port, context);
}
