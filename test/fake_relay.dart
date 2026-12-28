import 'dart:convert';
import 'dart:io';

/// Ретранслятор для тестов: хранит, заменяет и рассылает события, как настоящий, но на этом компьютере.
class FakeRelay {
  FakeRelay._(this._http);
  final HttpServer _http;
  final events = <Map<String, dynamic>>[];
  final _clients = <WebSocket, Map<String, List<Map<String, dynamic>>>>{};

  /// Сколько раз пришло от участников и ушло им.
  int received = 0, sent = 0;

  /// Нечестный ретранслятор: меняет событие перед отдачей.
  Map<String, dynamic> Function(Map<String, dynamic> e)? tamper;
  bool refuse = false;

  /// Так отдают накопленное настоящие ретрансляторы.
  bool newestFirst = false;

  String get url => 'ws://127.0.0.1:${_http.port}';

  static Future<FakeRelay> start([int port = 0]) async {
    final r = FakeRelay._(await HttpServer.bind(InternetAddress.loopbackIPv4, port));
    r._http.listen((q) async {
      final ws = await WebSocketTransformer.upgrade(q);
      r._clients[ws] = {};
      ws.listen((m) {
        try {
          r._message(ws, jsonDecode(m as String) as List);
        } on StateError {
          // Устройство отключилось, пока ему отвечали.
        }
      }, onDone: () => r._clients.remove(ws));
    });
    return r;
  }

  int get port => _http.port;

  static bool _match(Map<String, dynamic> f, Map<String, dynamic> e) {
    if (f['kinds'] != null && !(f['kinds'] as List).contains(e['kind'])) return false;
    if (f['authors'] != null && !(f['authors'] as List).contains(e['pubkey'])) return false;
    if (f['since'] != null && (e['created_at'] as int) < (f['since'] as int)) return false;
    for (final k in f.keys.where((k) => k.startsWith('#'))) {
      final want = f[k] as List;
      if (!(e['tags'] as List).any((t) => (t as List)[0] == k[1] && want.contains(t[1]))) return false;
    }
    return true;
  }

  void _give(WebSocket ws, String sub, Map<String, dynamic> e) {
    sent++;
    ws.add(
      jsonEncode([
        'EVENT',
        sub,
        tamper?.call({...e}) ?? e,
      ]),
    );
  }

  void _message(WebSocket ws, List<dynamic> m) {
    // Устройство уже отключилось: настоящий ретранслятор такое тоже пропускает.
    if (ws.readyState != WebSocket.open || !_clients.containsKey(ws)) return;
    switch (m[0]) {
      case 'REQ':
        final f = m.sublist(2).cast<Map<String, dynamic>>();
        _clients[ws]![m[1] as String] = f;
        for (final e in newestFirst ? events.reversed.toList() : [...events]) {
          if (f.any((x) => _match(x, e))) _give(ws, m[1] as String, e);
        }
        ws.add(jsonEncode(['EOSE', m[1]]));
      case 'CLOSE':
        _clients[ws]!.remove(m[1]);
      case 'EVENT':
        received++;
        final e = m[1] as Map<String, dynamic>, kind = e['kind'] as int;
        if (refuse) return ws.add(jsonEncode(['OK', e['id'], false, 'blocked: test']));
        ws.add(jsonEncode(['OK', e['id'], true, '']));
        if (kind < 20000 || kind >= 30000) {
          String d(Map<String, dynamic> x) => [
            for (final t in x['tags'] as List)
              if ((t as List)[0] == 'd') t[1],
          ].join();
          final old = events
              .where((x) => x['kind'] == kind && x['pubkey'] == e['pubkey'] && d(x) == d(e))
              .firstOrNull;
          if (old != null) {
            if ((old['created_at'] as int) >= (e['created_at'] as int)) return;
            events.remove(old);
          }
          events.add(e);
        }
        inject(e);
    }
  }

  void inject(Map<String, dynamic> e) {
    for (final MapEntry(key: ws, value: subs) in _clients.entries) {
      for (final s in subs.entries) {
        if (s.value.any((f) => _match(f, e))) _give(ws, s.key, e);
      }
    }
  }

  void cut() {
    for (final ws in [..._clients.keys]) {
      ws.close();
    }
  }

  Future<void> stop() async {
    cut();
    await _http.close(force: true);
  }
}
