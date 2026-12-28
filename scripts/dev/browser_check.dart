// Проверка общего браузера: две настоящие копии приложения, ведущий и участник, своя комната на этом компьютере.
// Сборка: flutter build windows --release -t scripts/dev/browser_check.dart
// Запуск: koeshelf.exe host ПАПКА и koeshelf.exe guest ПАПКА. Итог — в ПАПКА/host.txt и guest.txt.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koeshelf/app/app.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/player/local_player.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/sources/web_player.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

const _long = 'https://en.wikipedia.org/wiki/Manga', _next = 'https://example.com/';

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
  WebPlayerState? page() {
    WebPlayerState? found;
    void walk(Element e) {
      if (e is StatefulElement && e.state is WebPlayerState) found = e.state as WebPlayerState;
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
    final p = page();
    log(
      'FAIL $what · экран ${p != null}, адрес ${p?.address}, загрузка ${p?.loading}, комната ${room.content}, '
      'путь ${router.state.uri}',
    );
    log('на экране: ${texts()}');
    return false;
  }

  try {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (host) {
      await room.create(title: 'Тест', kind: 'read');
      invite.writeAsStringSync(room.invite);
      await until('участник вошёл', () => room.members.length == 2);
      unawaited(
        router.push(Uri(path: '/web', queryParameters: {'q': '', 'source': 'web', 'url': _long}).toString()),
      );
      await until('страница открылась', () => page()?.loading == false && page()!.address.contains('Manga'));
      log(
        room.content?['type'] == 'web'
            ? 'FAIL адрес ушёл без разрешения'
            : 'PASS без разрешения адрес не виден',
      );
      page()!.share(true);
      await Future<void>.delayed(const Duration(seconds: 12));
      await page()!.goTo({'part': 0.5}, 0);
      log('прокрутил до середины');
      await Future<void>.delayed(const Duration(seconds: 12));
      page()!.follow(_next);
      log('перешёл на другую страницу');
      await Future<void>.delayed(const Duration(seconds: 15));
      page()!.share(false);
      page()!.follow('https://www.iana.org/help/example-domains');
      log('выключил показ и ушёл на третью страницу');
      await until('участник закончил', done.existsSync, 40);
    } else {
      await until('приглашение получено', invite.existsSync);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      // Вопрос о сайте проверяют тесты экрана; здесь согласие дано заранее.
      await room.join(invite.readAsStringSync());
      room.sites.addAll(['en.wikipedia.org', 'example.com']);
      await until('страница ведущего открылась сама', () => page()?.address.contains('Manga') ?? false, 40);
      await until('место совпало с ведущим', () async {
        final v = double.tryParse('${await page()?.scrolled()}');
        return v != null && (v - 0.5).abs() < 0.03;
      }, 40);
      final first = page();
      await until('перешёл за ведущим', () => page()?.address == _next, 40);
      await until('имя страницы верное', () => room.content?['title'] == 'Example Domain', 5);
      log(identical(first, page()) ? 'PASS в том же окне' : 'FAIL открылось новое окно');
      await Future<void>.delayed(const Duration(seconds: 22));
      log(
        page()?.address == _next
            ? 'PASS после выключения показа адрес не пришёл'
            : 'FAIL адрес пришёл: ${page()?.address}',
      );
      done.writeAsStringSync('1');
    }
  } catch (e, s) {
    log('FAIL $e\n$s');
  }
  log('КОНЕЦ');
  await Future<void>.delayed(const Duration(seconds: 2));
  exit(0);
}
