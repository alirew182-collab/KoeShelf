import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/network/gate.dart';

/// Живая проверка: KOESHELF_LIVE=1, SOCKS=порт готового SOCKS5, RESOLVE=1 — имена узнаёт шлюз.
void main() {
  final env = Platform.environment;
  test(
    'сайты открываются через готовый SOCKS5',
    () async {
      HttpOverrides.global = null;
      final g = await Gate.open(
        Hop(Way.socks, host: '127.0.0.1', port: int.parse(env['SOCKS']!), resolve: env['RESOLVE'] == '1'),
      );
      final c = HttpClient()..findProxy = (_) => 'PROXY 127.0.0.1:${g.port}';
      for (final u in [
        'https://www.youtube.com/generate_204',
        'https://api.mangadex.org/ping',
        'https://www.cloudflare.com/cdn-cgi/trace',
        'http://example.com/',
      ]) {
        final t = Stopwatch()..start();
        final r = await (await c.getUrl(Uri.parse(u))).close(), b = await utf8.decodeStream(r);
        // ignore: avoid_print
        print('$u ${r.statusCode} ${t.elapsedMilliseconds} мс ${RegExp('loc=..').firstMatch(b)?[0] ?? ''}');
        expect(r.statusCode, lessThan(400));
      }
      final t = Stopwatch()..start();
      final r = await (await c.getUrl(Uri.parse('https://speed.cloudflare.com/__down?bytes=20000000')))
          .close();
      final n = await r.fold(0, (a, d) => a + d.length);
      // ignore: avoid_print
      print('скорость ${(n * 8 / t.elapsedMicroseconds).toStringAsFixed(1)} Мбит/с');
      g.close();
    },
    skip: env['KOESHELF_LIVE'] != '1' || env['SOCKS'] == null,
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
