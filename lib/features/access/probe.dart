import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/network/gate.dart';

/// Итог проверки режима настоящими запросами.
class Probe {
  const Probe(this.opened, this.total, this.ms, this.country);
  static const none = Probe(0, 0, 0, '');
  final int opened, total, ms;

  /// Страна, которую видят сайты, двумя буквами.
  final String country;
  bool get ok => opened > 0;
  bool get full => ok && opened == total;

  /// Больше открытых сайтов важнее скорости.
  bool better(Probe o) => opened != o.opened ? opened > o.opened : ms < o.ms;
}

/// Лёгкие адреса сайтов, с которыми работает приложение.
const probeSites = [
  'https://www.cloudflare.com/cdn-cgi/trace',
  'https://www.youtube.com/generate_204',
  'https://api.mangadex.org/ping',
];

HttpClient throughGate(int port) => HttpClient()..findProxy = (_) => 'PROXY 127.0.0.1:$port';

/// Открывает сайты через [hop], не трогая остальное приложение.
Future<Probe> probe(
  Hop hop, {
  List<String> sites = probeSites,
  Duration limit = const Duration(seconds: 12),
}) async {
  final g = GateServer(patience: limit);
  await g.start(hop: hop);
  try {
    return await probePort(g.port, sites: sites, limit: limit);
  } finally {
    await g.stop();
  }
}

Future<Probe> probePort(
  int port, {
  List<String> sites = probeSites,
  Duration limit = const Duration(seconds: 12),
}) async {
  final c = throughGate(port);
  try {
    final all = await Future.wait([
      for (final u in sites)
        () async {
          final t = Stopwatch()..start();
          try {
            final (code, body) = await () async {
              final r = await (await c.getUrl(Uri.parse(u))).close();
              // Для ответа хватает начала страницы.
              final b = BytesBuilder();
              await for (final d in r) {
                b.add(d);
                if (b.length > 4096) break;
              }
              return (r.statusCode, utf8.decode(b.takeBytes(), allowMalformed: true));
            }().timeout(limit);
            // Сайт ответил сам, пусть и отказом: связь есть. 5xx от нашего шлюза — исключение, а не ответ.
            return code < 500 ? (t.elapsedMilliseconds, body) : null;
          } catch (_) {
            return null;
          }
        }(),
    ]);
    final good = all.nonNulls.toList();
    if (good.isEmpty) return Probe(0, sites.length, 0, '');
    final times = [for (final x in good) x.$1]..sort();
    final loc = good.map((x) => RegExp(r'^loc=([A-Z]{2})$', multiLine: true).firstMatch(x.$2)?[1]).nonNulls;
    return Probe(good.length, sites.length, times[times.length ~/ 2], loc.firstOrNull ?? '');
  } finally {
    c.close(force: true);
  }
}

/// Скорость загрузки в мегабитах в секунду.
Future<double> speedOf(int port, {Duration limit = const Duration(seconds: 8)}) async {
  final c = throughGate(port);
  try {
    final q = await c
        .getUrl(Uri.parse('https://speed.cloudflare.com/__down?bytes=25000000'))
        .timeout(const Duration(seconds: 20));
    final r = await q.close().timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw HttpException('${r.statusCode}');
    final t = Stopwatch()..start();
    var n = 0;
    await for (final d in r.timeout(limit, onTimeout: (s) => s.close())) {
      n += d.length;
      if (t.elapsed > limit) break;
    }
    if (n == 0) throw const HttpException('пусто');
    return n * 8 / t.elapsedMicroseconds;
  } finally {
    c.close(force: true);
  }
}
