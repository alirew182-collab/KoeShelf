import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;

import '../../core/app_dir.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../core/network/gate.dart';
import '../extensions/suwayomi_engine.dart' show dieTogether;
import 'config.dart';

/// Работающий обход: куда отдавать соединения и как узнать, что он закончился.
class Engine {
  Engine(this.hop, {Process? process, this.gone}) : _process = process;
  final Hop hop;
  final Process? _process;

  /// Программа закрылась сама. null — за режимом нет программы.
  final Future<void>? gone;

  Future<void> stop() async {
    final run = _process;
    if (run == null) return;
    run.kill();
    await run.exitCode.timeout(
      const Duration(seconds: 3),
      onTimeout: () {
        run.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
  }
}

/// Отмена: человек передумал, пока режим подключался.
class Halt {
  final _c = Completer<void>();
  bool get done => _c.isCompleted;
  Future<void> get future => _c.future;
  void call() {
    if (!done) _c.complete();
  }
}

/// Программы режимов. Работают без прав администратора и видны только этому приложению.
class Launcher {
  Launcher({this.folder});

  /// Где лежат программы; null — рядом с приложением.
  final String? folder;

  static const _names = {
    'tor': ('tor.exe', 'libTor.so'),
    'bridges': ('lyrebird.exe', 'liblyrebird.so'),
    'bye': ('ciadpi.exe', 'libbyedpi.so'),
    'wg': ('koewg.exe', 'libkoewg.so'),
  };
  String? _dir;

  Future<String> path(String what) async {
    _dir ??=
        folder ??
        (Platform.isAndroid
            ? await appChannel.invokeMethod<String>('programs')
            : p.join(p.dirname(Platform.resolvedExecutable), 'access'));
    final (win, android) = _names[what]!;
    final f = File(p.join(_dir!, Platform.isWindows ? win : android));
    if (!f.existsSync()) {
      // Антивирусы иногда убирают такие программы.
      throw AppError(
        tr('Нет файла {0}. Возможно, его убрал антивирус. Установите приложение заново.', [win]),
      );
    }
    return f.path;
  }

  static Future<int> _port() async {
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port = s.port;
    await s.close();
    return port;
  }

  Future<(Process, Future<void>)> _run(
    String what,
    List<String> args, {
    String? input,
    String? home,
    void Function(String line)? onLine,
  }) async {
    final run = await Process.start(await path(what), args, workingDirectory: home);
    if (Platform.isWindows) dieTogether(run.pid);
    run.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((l) => onLine?.call(l), onError: (Object _) {});
    unawaited(run.stderr.drain<void>().catchError((Object _) {}));
    if (input != null) {
      run.stdin.write(input);
      await run.stdin.flush();
    }
    return (run, run.exitCode.then((_) {}));
  }

  /// Ждёт, пока программа начнёт принимать соединения.
  static Future<void> _open(int port, Future<void> gone, Halt halt) async {
    var dead = false;
    unawaited(gone.then((_) => dead = true));
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (!dead && !halt.done && DateTime.now().isBefore(end)) {
      try {
        (await Socket.connect('127.0.0.1', port, timeout: const Duration(seconds: 1))).destroy();
        return;
      } on SocketException {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
    }
    throw AppError(tr('Программа не запустилась. Попробуйте другой режим.'));
  }

  Future<Engine> _ready(int port, Process run, Future<void> gone, Halt halt, {bool resolve = false}) async {
    final e = Engine(
      Hop(Way.socks, host: '127.0.0.1', port: port, resolve: resolve),
      process: run,
      gone: gone,
    );
    try {
      await _open(port, gone, halt);
      return e;
    } catch (_) {
      await e.stop();
      rethrow;
    }
  }

  Future<Engine> bye(int profile, Halt halt) async {
    final port = await _port();
    final (run, gone) = await _run('bye', [
      '--ip', '127.0.0.1', '--port', '$port', //
      // Адреса сайтов узнаём только IPv4: шестой протокол бывает выключен.
      '--conn-ip', '0.0.0.0',
      ...byeProfiles[profile],
    ]);
    return _ready(port, run, gone, halt, resolve: true);
  }

  Future<Engine> wireguard(WgConfig c, Halt halt) async {
    final port = await _port(), e = Uri.parse('x://${c.endpoint}');
    var ip = e.host;
    if (InternetAddress.tryParse(ip) == null) {
      try {
        ip = (await InternetAddress.lookup(ip).timeout(const Duration(seconds: 10))).first.address;
      } catch (_) {
        throw AppError(
          tr('Не удалось найти сервер VPN. Проверьте интернет или возьмите файл другого сервера.'),
        );
      }
    }
    var bad = false;
    final (run, gone) = await _run(
      'wg',
      const [],
      input: c.script('${ip.contains(':') ? '[$ip]' : ip}:${e.port}', port),
      onLine: (l) => bad |= l.contains('bad-config'),
    );
    try {
      return await _ready(port, run, gone, halt);
    } on AppError {
      if (bad) throw AppError(tr('Файл WireGuard не подошёл. Скачайте его заново.'));
      rethrow;
    }
  }

  /// [bridges] — строки мостов, пустой список — без них. [onStep] получает долю готовности и название шага.
  Future<Engine> tor(List<String> bridges, Halt halt, void Function(double part, String step) onStep) async {
    final port = await _port(), root = await appDataDir();
    // Своя папка на каждый набор: одновременно запущенные не мешают друг другу.
    final kind = bridges.isEmpty ? 'direct' : bridges.first.split(' ').first;
    final home = await Directory(
      p.join(root.path, 'access', RegExp(r'^[a-z_0-9]+$').hasMatch(kind) ? kind : 'own'),
    ).create(recursive: true);
    final helper = bridges.isEmpty ? '' : await path('bridges');
    final conf = [
      'SocksPort 127.0.0.1:$port',
      'DataDirectory ${shortPath(home.path)}',
      'Log notice stdout',
      'AvoidDiskWrites 1',
      '__OwningControllerProcess $pid',
      if (bridges.isNotEmpty) ...[
        'UseBridges 1',
        // Рядом с основной программой её находят без пути: в пути бывают пробелы.
        'ClientTransportPlugin meek_lite,obfs4,webtunnel,snowflake exec ${Platform.isWindows ? 'lyrebird.exe' : helper}',
        for (final b in bridges) 'Bridge $b',
      ],
      '',
    ].join('\n');
    final up = Completer<void>();
    // Настройки идут через stdin: адреса своих мостов не остаются на диске.
    final (run, gone) = await _run(
      'tor',
      ['-f', '-', '--defaults-torrc', p.join(home.path, 'none'), '--ignore-missing-torrc'],
      input: conf,
      home: home.path,
      onLine: (l) {
        final m = RegExp(r'Bootstrapped (\d+)% \((\w+)\)').firstMatch(l);
        if (m == null) return;
        onStep(int.parse(m[1]!) / 100, torStep(m[2]!));
        if (m[1] == '100' && !up.isCompleted) up.complete();
      },
    );
    await run.stdin.close();
    final e = Engine(
      Hop(Way.socks, host: '127.0.0.1', port: port),
      process: run,
      gone: gone,
    );
    try {
      var slow = false;
      await Future.any([
        up.future,
        gone,
        halt.future,
        Future<void>.delayed(Duration(seconds: bridges.isEmpty ? 90 : 180), () => slow = true),
      ]);
      if (up.isCompleted) return e;
      throw AppError(
        slow
            ? tr('Не удалось подключиться за отведённое время. Попробуйте другой мост.')
            : tr('Программа не запустилась. Попробуйте другой режим.'),
      );
    } catch (_) {
      await e.stop();
      rethrow;
    }
  }

  static Map<String, List<String>>? _bridges;
  static Future<List<String>> bridges(String kind) async {
    _bridges ??= (jsonDecode(await rootBundle.loadString('assets/access/bridges.json')) as Map).map(
      (k, v) => MapEntry('$k', [...(v as List).cast<String>()]),
    );
    return _bridges![kind] ?? const [];
  }
}

/// Шаг подключения словами, по метке из журнала программы.
@visibleForTesting
String torStep(String tag) => switch (tag) {
  'starting' || 'conn_pt' || 'conn_proxy' || 'conn' => tr('Ищем вход в сеть'),
  'conn_done_pt' ||
  'conn_done_proxy' ||
  'conn_done' ||
  'handshake' ||
  'handshake_done' => tr('Знакомимся с сервером'),
  'onehop_create' || 'requesting_status' || 'loading_status' => tr('Получаем список серверов'),
  'loading_keys' || 'requesting_descriptors' || 'loading_descriptors' => tr('Загружаем сведения о серверах'),
  'enough_dirinfo' ||
  'ap_conn_pt' ||
  'ap_conn' ||
  'ap_conn_done' ||
  'ap_handshake' ||
  'ap_handshake_done' => tr('Выбираем путь'),
  'circuit_create' => tr('Строим путь'),
  'done' => tr('Проверяем связь'),
  _ => tr('Подключаемся'),
};

/// Программа не понимает букв вне кодировки Windows: имя пользователя бывает на любом языке.
String shortPath(String path) {
  if (!Platform.isWindows || path.codeUnits.every((c) => c < 128)) return path;
  return using((a) {
    final out = a<Uint16>(1024).cast<Utf16>();
    final n = DynamicLibrary.open('kernel32.dll')
        .lookupFunction<
          Uint32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32),
          int Function(Pointer<Utf16>, Pointer<Utf16>, int)
        >('GetShortPathNameW')(path.toNativeUtf16(allocator: a), out, 1024);
    return n == 0 || n >= 1024 ? path : out.toDartString();
  });
}
