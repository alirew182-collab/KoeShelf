import 'dart:async';
import 'dart:io';

import 'package:koeshelf_rooms/rooms.dart';

/// Отдельный сервер комнат: `dart run bin/server.dart`. Порт — переменная PORT, по умолчанию 8787.
///
/// За своим HTTPS-прокси задайте TRUST_PROXY=1: иначе у всех участников будет один адрес и общие лимиты.
void main() => runZonedGuarded(_run, (e, _) => stderr.writeln('Ошибка: $e'));

Future<void> _run() async {
  final s = await RoomServer.start(
    port: int.tryParse(Platform.environment['PORT'] ?? '') ?? 8787,
    proxy: Platform.environment['TRUST_PROXY'] == '1',
  );
  stdout.writeln('KoeShelf Rooms: порт ${s.port}');
  final stop = Completer<void>();
  ProcessSignal.sigint.watch().listen(
    (_) => stop.isCompleted ? null : stop.complete(),
  );
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen(
      (_) => stop.isCompleted ? null : stop.complete(),
    );
  }
  await stop.future;
  await s.stop();
  exit(0);
}
