// Проверка чтения вдвоём: две настоящие копии приложения и настоящий сайт Desu. У ведущего сайт подключён, у друга
// нет ничего: он соглашается, приложение само скачивает программу для чтения, ставит сайт и открывает ту же главу.
// Сборка: flutter build windows --release -t scripts/dev/read_check.dart
// Запуск: koeshelf.exe host ПАПКА и koeshelf.exe guest ПАПКА. Итог — в ПАПКА/host.txt и guest.txt.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koeshelf/app/app.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/player/local_player.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/reader/reader_screen.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

const _desu = 'eu.kanade.tachiyomi.extension.ru.desu';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  // Окно за краем экрана: оно настоящее, но не мешает человеку.
  await windowManager.ensureInitialized();
  await windowManager.setPosition(const Offset(-4000, 100));
  await windowManager.show(inactive: true);
  final host = args.first == 'host', dir = args[1], clock = Stopwatch()..start();
  customDataDir = '$dir/${args.first}';
  Directory(customDataDir!).createSync(recursive: true);
  final out = File('$dir/${args.first}.txt'), invite = File('$dir/invite.txt'), done = File('$dir/done.txt');
  void log(String s) => out.writeAsStringSync('${clock.elapsedMilliseconds} мс  $s\n', mode: FileMode.append);
  late LocalPlayer player;
  final c = ProviderContainer(
    overrides: [
      localPlayerProvider.overrideWith((_) => player),
      dbProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())),
      settingsProvider.overrideWith(
        () => SettingsNotifier({
          'onboarded': '1',
          'locale': 'ru',
          'language_chosen': '1',
          'room_name': host ? 'Тест ведущий' : 'Тест гость',
        }),
      ),
    ],
  );
  // ignore: invalid_use_of_visible_for_testing_member
  player = LocalPlayer.idle(c);
  final router = createRouter(initial: '/rooms/local');
  runApp(
    UncontrolledProviderScope(
      container: c,
      child: KoeShelfApp(routerOverride: router),
    ),
  );
  T? seek<T extends Widget>(bool Function(T) ok) {
    T? found;
    void walk(Element e) {
      if (e.widget case final T w when ok(w)) found = w;
      e.visitChildren(walk);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(walk);
    return found;
  }

  String texts() {
    final all = <String>[];
    void walk(Element e) {
      if (e.widget case Offstage(offstage: true)) return;
      if (e.widget case final RichText t) all.add(t.text.toPlainText());
      e.visitChildren(walk);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(walk);
    return all.join(' | ');
  }

  final room = c.read(roomProvider);
  FlutterError.onError = (e) => log(
    'ОШИБКА ${e.exceptionAsString().split('\n').take(4).join(' ')}\n${'${e.stack}'.split('\n').take(6).join('\n')}',
  );
  WidgetsBinding.instance.platformDispatcher.onError = (e, s) {
    log('ОШИБКА $e\n${'$s'.split('\n').take(8).join('\n')}');
    return true;
  };
  room.opened.stream.listen((x) => log('пришло: $x'));
  room.notes.stream.listen((x) => log('сообщение: $x'));
  Future<bool> until(String what, FutureOr<bool> Function() ok, [int seconds = 30]) async {
    for (var i = 0; i < seconds * 5; i++) {
      if (await ok()) {
        log('PASS $what');
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    log('FAIL $what · комната ${room.content}, путь ${router.state.uri}');
    log('на экране: ${texts()}');
    return false;
  }

  try {
    await Future<void>.delayed(const Duration(seconds: 2));
    final repo = c.read(extensionsProvider);
    if (host) {
      await repo.ensureDefault();
      await repo.install(_desu);
      log('сайты: ${[for (final x in repo.sources) x.name]}');
      final s = repo.sources.first;
      final list = (await repo.list(s.id, ExtList.search, query: 'One Punch')).items;
      final work = await repo.open(list.first);
      await c.read(chaptersProvider).sync(work, 'ru');
      final chapter = (await c.read(chaptersProvider).watch(work, 'ru').first).first;
      await room.create(title: 'Тест', kind: 'read');
      unawaited(router.push('/chapter/${Uri.encodeComponent(chapter.id)}'));
      await until('глава открылась', () => room.content?['type'] == 'chapter', 60);
      log('глава: ${room.content!['title']}');
      invite.writeAsStringSync(room.invite);
      await until('друг вошёл', () => room.members.length == 2);
      await until(
        'друг открыл главу',
        () => room.members.any((m) => m.id != room.me && m.at.isNotEmpty),
        420,
      );
      await room.target!.goTo({'page': 2, 'part': 0.0}, 0);
      log('листнул на страницу 3');
      await until('друг закончил', done.existsSync, 90);
    } else {
      await until('приглашение получено', invite.existsSync, 120);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      log('готова ли программа до входа: ${await repo.engine.ready()}');
      await room.join(invite.readAsStringSync());
      FilledButton? yes() => seek<FilledButton>(
        (b) => b.child is Text && (b.child! as Text).data == 'Подключить' && b.onPressed != null,
      );
      await until(
        'вопрос о тех же сайтах',
        () => texts().contains('Подключить те же сайты?') && yes() != null,
      );
      log('на экране: ${texts()}');
      yes()!.onPressed!();
      var seen = <String>{};
      final tick = Timer.periodic(const Duration(seconds: 1), (_) {
        final now = {...texts().split(' | ')}, fresh = now.difference(seen);
        if (fresh.isNotEmpty) log('появилось: ${fresh.join(' | ')}');
        seen = now;
      });
      await until('глава ведущего открылась', () => seek<ReaderScreen>((_) => true) != null, 90);
      tick.cancel();
      log('сайты: ${[for (final x in repo.sources) x.name]}');
      await until('та же страница', () => (room.target?.position?['page'] as num?) == 2, 60);
      await Future<void>.delayed(const Duration(seconds: 6));
      log('место: ${room.target?.spot}; на экране: ${texts()}');
      done.writeAsStringSync('1');
    }
    await repo.engine.close();
  } catch (e, s) {
    log('FAIL $e\n$s');
  }
  log('КОНЕЦ');
  await Future<void>.delayed(const Duration(seconds: 2));
  exit(0);
}
