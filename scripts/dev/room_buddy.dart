// Собеседник для проверки комнат с телефоном или эмулятором: второй участник без интерфейса, управляется строками файла.
// Сборка: flutter build windows --release -t scripts/dev/room_buddy.dart
// Запуск: koeshelf.exe ПАПКА. Команды дописываются в ПАПКА/cmd.txt, ответы и события — в ПАПКА/out.txt.
// Имена и сообщения — «Тест». Микрофон включается только командой «call speak». Звук никуда не записывается.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/rooms/call.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/spaces/space.dart';
import 'package:koeshelf/features/spaces/spaces.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final dir = args.first, clock = Stopwatch()..start();
  customDataDir = '$dir/data';
  Directory(customDataDir!).createSync(recursive: true);
  final out = File('$dir/out.txt'), cmd = File('$dir/cmd.txt');
  void log(String s) =>
      out.writeAsStringSync('${clock.elapsedMilliseconds ~/ 1000}с $s\n', mode: FileMode.append);
  final c = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())),
      settingsProvider.overrideWith(() => SettingsNotifier({'room_name': 'Тест ПК'})),
    ],
  );
  final room = c.read(roomProvider), call = c.read(callProvider), hub = c.read(spacesProvider);
  Space? space;
  var last = '';
  String state() => [
    'внутри=${room.inside} связь=${room.online} ведущий=${room.isHost}',
    'люди=${[for (final m in room.members) '${m.name}${m.online ? '' : '(нет связи)'}${m.ready ? '+готов' : ''} микрофон=${m.mic} место=${m.at}']}',
    'открыто=${jsonEncode(room.content)}',
    'чат=${[for (final m in room.messages) '${m.name}: ${m.text}']}',
    if (space != null)
      'сервер=${space!.status} связь=${space!.online} людей=${space!.doc?.members.length} комнат=${space!.doc?.rooms.length}',
  ].join(' | ');
  room.addListener(() {
    final s = state();
    if (s != last) log(last = s);
  });
  room.notes.stream.listen((x) => log('сообщение: $x'));
  // Громкость собеседника: максимум за две секунды, без самого звука.
  var loud = 0.0;
  Timer.periodic(const Duration(milliseconds: 300), (_) {
    for (final p in call.peers.values) {
      if (p.level > loud) loud = p.level;
    }
  });
  Timer.periodic(const Duration(seconds: 2), (_) {
    if (!call.inside) return;
    log(
      'разговор: ${[for (final p in call.peers.values) '${p.state.name} громкость=${loud.toStringAsFixed(4)} задержка=${p.delay} потери=${p.loss.toStringAsFixed(3)}']}',
    );
    loud = 0;
  });
  Future<void> run(String line) async {
    final i = line.indexOf(' '),
        what = i < 0 ? line : line.substring(0, i),
        rest = i < 0 ? '' : line.substring(i + 1);
    switch (what) {
      case 'create':
        await room.create(title: 'Тест', kind: 'talk', chat: true);
        log('приглашение ${room.invite}');
      case 'join':
        await room.join(rest);
      case 'send':
        room.send(jsonDecode(rest) as Map<String, dynamic>);
      case 'call':
        await call.join(speak: rest == 'speak');
      case 'mic':
        await call.speak(rest == 'on');
      case 'input':
        // Виртуальный кабель вместо живого микрофона: проверочный звук, а не комната хозяина.
        final all = await call.devices('audioinput');
        log('микрофоны: ${[for (final d in all) d.label]}');
        await call.useInput(all.firstWhere((d) => d.label.contains(rest)).deviceId);
      case 'hang':
        await call.leave();
      case 'leave':
        await room.leave();
      case 'server':
        space = await hub.create(name: 'Тест сервер', myName: 'Тест ПК');
        for (var n = 0; n < 150 && (space!.dirty || !space!.online); n++) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        log('ссылка ${await hub.invite(space!, life: const Duration(hours: 1), uses: 3)}');
      case 'enter':
        await room.enter(space!, space!.doc!.rooms.first);
      case 'server-join':
        space = await hub.join(SpaceLink.parse(rest)!, 'Тест ПК');
      case 'server-delete':
        await hub.act(space!, {'t': 'delete'});
      case 'state':
        log(state());
      case 'quit':
        await room.leave();
        log('КОНЕЦ');
        exit(0);
    }
    log('ок: $what');
  }

  log('готов');
  var done = 0;
  Timer.periodic(const Duration(milliseconds: 300), (_) {
    if (!cmd.existsSync()) return;
    final l = cmd.readAsLinesSync().where((x) => x.trim().isNotEmpty).toList();
    while (done < l.length) {
      final x = l[done++].trim();
      unawaited(run(x).catchError((Object e) => log('ОШИБКА ${x.split(' ').first}: $e')));
    }
  });
}
