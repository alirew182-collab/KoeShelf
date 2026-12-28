// Проверка разговора на одном компьютере: своя комната, три участника, настоящий WebRTC, микрофон не включается.
// Сборка: flutter build windows --release -t scripts/dev/call_check.dart. Итог пишется в файл из первого параметра.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/rooms/call.dart';
import 'package:koeshelf/features/rooms/screen_view.dart';
import 'package:koeshelf/features/rooms/room_client.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final out = File(args.first), clock = Stopwatch()..start();
  void log(String s) => out.writeAsStringSync('${clock.elapsedMilliseconds} мс  $s\n', mode: FileMode.append);
  Future<void> until(String what, bool Function() ok, [int seconds = 25]) async {
    for (var i = 0; i < seconds * 10; i++) {
      if (ok()) return log('PASS $what');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    log('FAIL $what');
  }

  try {
    final all = <(RoomClient, RoomCall)>[];
    for (final n in ['Тест А', 'Тест Б', 'Тест В']) {
      final c = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())),
          settingsProvider.overrideWith(() => SettingsNotifier({'room_name': n})),
        ],
      );
      all.add((c.read(roomProvider), c.read(callProvider)));
    }
    final (host, first) = all[0];
    await host.create(title: 'Тест', kind: 'talk');
    for (final (r, _) in all.skip(1)) {
      await r.join(host.invite);
    }
    await first.join(speak: false);
    await until('один в разговоре: соединений нет', () => first.peers.isEmpty && host.mine?.mic == false);
    await all[1].$2.join(speak: false);
    bool live(RoomCall c, int n) =>
        c.peers.length == n && c.peers.values.every((p) => p.state == PeerState.live);
    await until('двое соединились напрямую', () => live(first, 1) && live(all[1].$2, 1));
    await all[2].$2.join(speak: false);
    await until('трое: каждый с каждым', () => all.every((x) => live(x.$2, 2)));
    await until('измерена задержка', () => first.peers.values.any((p) => p.delay != null), 8);
    log('длина знакомства: ${all.map((x) => x.$2.lastOffer).join(', ')} знаков');
    log('связь: ${first.peers.values.map((p) => '${p.delay} мс, потери ${p.loss}').join('; ')}');
    log(
      'микрофоны вывода: ${(await first.devices('audiooutput')).length}, ввода: ${(await first.devices('audioinput')).length}',
    );
    first.volume(first.peers.keys.first, 0);
    first.volume(first.peers.keys.first, 2);
    final windows = await desktopCapturer.getSources(types: [SourceType.Screen]);
    log('экранов: ${windows.length}');
    if (windows.isNotEmpty) {
      await first.share(windows.first.id, ScreenQuality.light);
      await until('комната знает, кто показывает экран', () => all.every((x) => x.$1.screen == host.me));
      final p = all[1].$2.peers[host.me]!;
      log('дорожка: ${p.view != null}, поток: ${p.stream?.id}');
      final v = RTCVideoRenderer();
      await v.initialize();
      await showView(v, p);
      await until('картинка дошла до зрителя', () => v.videoWidth > 0, 12);
      log('размер ${v.videoWidth}×${v.videoHeight}');
      await v.dispose();
      await first.stopShare();
      await until('показ закончен', () => all.every((x) => x.$1.screen == null) && !first.sharing);
    }
    await all[2].$2.leave();
    await until('третий вышел, двое говорят дальше', () => live(first, 1) && live(all[1].$2, 1));
    await all[2].$2.join(speak: false);
    await until('третий вернулся', () => all.every((x) => live(x.$2, 2)));
    host.send({'t': 'quiet', 'id': all[1].$1.me, 'v': true});
    await until('наблюдатель вышел из разговора', () => !all[1].$2.inside && live(first, 1));
    await host.leave();
    await until(
      'комната закрыта: разговоров нет',
      () => all.every((x) => !x.$2.inside && x.$2.peers.isEmpty),
    );
  } catch (e, s) {
    log('FAIL $e\n$s');
  }
  log('КОНЕЦ');
  exit(0);
}
