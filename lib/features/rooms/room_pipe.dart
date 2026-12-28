import 'dart:async';
import 'dart:io';

/// Соединение с комнатой. Чем оно сделано — сокетом или ретранслятором, клиенту всё равно.
abstract interface class RoomPipe {
  Stream<String> get incoming;
  bool get open;
  void add(String s);
  Future<void> close([int code]);
}

class SocketPipe implements RoomPipe {
  SocketPipe(this._ws);
  final WebSocket _ws;
  static Future<SocketPipe> dial(Uri at) async {
    final ws = await WebSocket.connect(
      '$at',
      compression: CompressionOptions.compressionOff,
    ).timeout(const Duration(seconds: 8));
    ws.pingInterval = const Duration(seconds: 10);
    return SocketPipe(ws);
  }

  @override
  Stream<String> get incoming => _ws.where((m) {
    // Столько комната не присылает никогда: это чужой или сломанный сервер.
    if (m is String && m.length > 2 << 20) unawaited(_ws.close(1009));
    return m is String && m.length <= 2 << 20;
  }).cast<String>();
  @override
  bool get open => _ws.readyState == WebSocket.open;
  @override
  void add(String s) => _ws.add(s);
  @override
  Future<void> close([int code = 1000]) => _ws.close(code);
}
