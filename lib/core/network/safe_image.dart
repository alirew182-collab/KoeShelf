import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:dio/dio.dart';

import '../errors.dart';
import '../i18n.dart';
import 'route.dart';

/// Адрес этого компьютера или домашней сети: чужая страница не должна туда обращаться нашими руками.
bool privateHost(String host) {
  final h = host.toLowerCase().replaceAll(RegExp(r'^\[|\]$|\.$'), '');
  if (h.isEmpty || h == 'localhost' || h.endsWith('.localhost') || h.endsWith('.local')) return true;
  final ip = InternetAddress.tryParse(h);
  // Имя без точки бывает только в своей сети; необычная запись адреса числом — уловка.
  if (ip == null) return !h.contains('.') || RegExp(r'^(0x[\da-f]+|\d+)(\.(0x[\da-f]+|\d+))*$').hasMatch(h);
  return _privateIp(ip);
}

bool _privateIp(InternetAddress ip) {
  var b = ip.rawAddress;
  if (ip.isLoopback || ip.isLinkLocal || ip.isMulticast) return true;
  if (b.length == 16) {
    if (b.take(10).every((x) => x == 0)) {
      // ::ffff:10.0.0.1 — тот же внутренний адрес в другой записи.
      b = Uint8List.sublistView(b, 12);
    } else {
      if (b[0] & 0xFE == 0xFC || b[0] == 0xFE && b[1] & 0xC0 == 0x80) return true;
      // Переходные записи, внутри которых спрятан обычный адрес.
      final at = b[0] == 0x20 && b[1] == 0x02
          ? 2
          : b[0] == 0 && b[1] == 0x64 && b[2] == 0xFF && b[3] == 0x9B
          ? 12
          : null;
      return at != null && _privateIp(InternetAddress.fromRawAddress(Uint8List.sublistView(b, at, at + 4)));
    }
  }
  return b[0] == 0 ||
      b[0] == 10 ||
      b[0] == 127 ||
      b[0] == 100 && b[1] >= 64 && b[1] < 128 ||
      b[0] == 169 && b[1] == 254 ||
      b[0] == 172 && b[1] >= 16 && b[1] < 32 ||
      b[0] == 192 && b[1] == 168;
}

@visibleForTesting
Future<List<InternetAddress>> Function(String host) lookupHost = InternetAddress.lookup;

/// Картинка чужой страницы: не больше 30 МБ, не дольше минуты, без обращений в домашнюю сеть.
Future<Uint8List> loadPageImage(Dio dio, String url, String page) async {
  const limit = 30 << 20;
  final from = Uri.parse(page), home = privateHost(from.host);
  final stop = CancelToken(), timer = Timer(const Duration(seconds: 60), stop.cancel);
  try {
    var at = Uri.parse(url);
    for (var hop = 0; hop < 6; hop++) {
      if (!(at.isScheme('https') || at.isScheme('http'))) break;
      if (!home) {
        final found = privateHost(at.host)
            ? null
            // С «Доступом» имя узнаёт шлюз: вопрос к системе выдал бы провайдеру, что здесь читают.
            : NetRoute.port != null
            ? const <InternetAddress>[]
            : await lookupHost(at.host).catchError((_) => <InternetAddress>[]);
        if (found == null || found.any(_privateIp)) break;
      }
      final r = await dio.getUri<List<int>>(
        at,
        cancelToken: stop,
        onReceiveProgress: (n, _) => n > limit ? stop.cancel() : null,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
          validateStatus: (c) => c != null && c < 400,
          // Многие сайты отдают картинки только своим страницам.
          headers: {'Referer': '${from.origin}/'},
        ),
      );
      final to = r.headers.value('location');
      if ((r.statusCode ?? 0) >= 300 && to != null) {
        at = at.resolve(to);
        continue;
      }
      final b = r.data!;
      if (b.length > limit) break;
      final bytes = b is Uint8List ? b : Uint8List.fromList(b);
      await imageSize(bytes);
      return bytes;
    }
  } finally {
    timer.cancel();
  }
  throw AppError(tr('Сайт не отдал картинку. Она видна на самой странице.'));
}

/// Предел для своих книг: сканы крупнее, чем картинки сайтов, но страница 20000×20000 заняла бы 1,6 ГБ.
void checkSize(num w, num h) {
  if (w * h > (Platform.isAndroid ? 30000000 : 50000000) || w > 30000 || h > 60000) {
    throw AppError(tr('Картинка слишком большая, поэтому не открыта.'));
  }
}

/// Размер картинки без её раскрытия. Маленький файл может развернуться в гигабайты: такой не открываем.
Future<ui.Size> imageSize(Uint8List bytes) async {
  final ui.Size(width: w, height: h) = await rawSize(bytes);
  // Лента 800×30000 проходит.
  if (w * h > 25000000 || w > 30000 || h > 60000) {
    throw AppError(tr('Картинка слишком большая, поэтому не открыта.'));
  }
  return ui.Size(w, h);
}

Future<ui.Size> rawSize(Uint8List bytes) async {
  final d = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List(bytes));
  final s = ui.Size(d.width.toDouble(), d.height.toDouble());
  d.dispose();
  return s;
}

Future<void> _turn = Future.value();

/// Большие картинки раскрываются по одной: десяток сразу занял бы гигабайты.
/// Зависшая картинка очередь не держит: через десять секунд следующая идёт без неё.
Future<T> oneAtATime<T>(Future<T> Function() f, {Duration patience = const Duration(seconds: 10)}) {
  final r = _turn.timeout(patience, onTimeout: () {}).then((_) => f());
  _turn = r.then((_) {}, onError: (_) {});
  return r;
}

/// Тесты закрывают экран на полуслове: очередь прошлого теста к новому не относится.
@visibleForTesting
void forgetTurns() => _turn = Future.value();

Future<ui.Image> firstFrame(Uint8List bytes, int width) => oneAtATime(() async {
  final size = await imageSize(bytes);
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: min(width, size.width.toInt()));
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
});

final _secret = RegExp(
  r'^(.*[_-])?(access|auth|token|key|session|sess|sid|code|password|passwd|pwd|secret|sig|signature|jwt)([_-].*)?$|token$|sessid$|apikey$',
  caseSensitive: false,
);

/// Ключ входа, а не номер книги: у «?sid=77» номер короткий и из одних цифр.
bool _isSecret(String pair) {
  final [name, ...rest] = pair.split('=');
  return _secret.hasMatch(name) &&
      !(const {'sid', 'key', 'code'}.contains(name.toLowerCase()) &&
          RegExp(r'^\d{1,9}$').hasMatch(rest.join('=')));
}

/// Адрес без ключей входа: для истории и списков, которые остаются на устройстве.
String withoutSecrets(String url) {
  final u = Uri.tryParse(url);
  if (u == null) return url;
  final q = u.query.split('&'),
      keep = [
        for (final x in q)
          if (!_isSecret(x)) x,
      ];
  // Некоторые сайты передают ключ после решётки.
  final tail = u.fragment.split(RegExp('[?&]')).any(_isSecret);
  if (keep.length == q.length && u.userInfo.isEmpty && !tail) return url;
  final head = u.replace(userInfo: '', query: keep.join('&')).removeFragment().toString();
  final clean = head.endsWith('?') ? head.substring(0, head.length - 1) : head;
  return tail || !u.hasFragment ? clean : '$clean#${u.fragment}';
}
