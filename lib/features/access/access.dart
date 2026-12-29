import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../core/network/gate.dart';
import '../../core/network/route.dart';
import 'config.dart';
import 'engine.dart';
import 'probe.dart';
import 'system_proxy.dart';
import 'vault.dart';

final accessProvider = Provider<Access>((ref) => Access(ref.container));

enum AccessStatus {
  /// Выключен: запросы идут как обычно.
  off,
  connecting,
  on,

  /// Включён, но связи нет. Наружу ничего не уходит, пока человек не решит.
  lost,
}

/// Способ, который можно попробовать.
class _Way {
  _Way(this.mode, this.name, this.id, this.start);
  final AccessMode mode;
  final String name, id;
  final Future<Engine> Function(Halt halt) start;
}

/// «Доступ»: ведёт запросы только этого приложения через выбранный обход.
class Access extends ChangeNotifier {
  Access(
    this._ref, {
    Launcher? launcher,
    Vault? vault,
    this.sites = probeSites,
    this.watchEvery = const Duration(seconds: 30),
  }) : _run = launcher ?? Launcher(),
       _vault = vault ?? Vault('access');
  final ProviderContainer _ref;
  final Launcher _run;
  final Vault _vault;
  final List<String> sites;
  final Duration watchEvery;

  late Gate _gate;
  Engine? _engine;
  Halt _halt = Halt();
  int _turn = 0;
  Timer? _watch, _again;
  StreamSubscription<Object?>? _net, _traffic;

  AccessStatus status = AccessStatus.off;
  AccessSecrets secrets = const AccessSecrets();
  double progress = 0;
  String step = '';
  String? error;

  /// Что работает сейчас: «ByeDPI, приём 3».
  String working = '';
  Probe last = Probe.none;

  /// Байт в секунду и всего за сеанс.
  int down = 0, up = 0, totalDown = 0, totalUp = 0;
  double? speed;
  bool measuring = false;

  /// Журнал живёт только в памяти. Адресов, ключей и паролей в нём нет.
  final log = <(DateTime, String)>[];

  AccessMode get mode => AccessMode.of(_ref.read(settingsProvider).raw['access_mode']);
  bool get wanted => _ref.read(settingsProvider).raw['access_on'] == '1';
  int? get profile => int.tryParse(_ref.read(settingsProvider).raw['access_profile'] ?? '');
  String get bridge => _ref.read(settingsProvider).raw['access_bridge'] ?? 'none';
  String get site => _ref.read(settingsProvider).raw['access_site'] ?? '';
  int get port => _gate.port;

  void _note(String s) {
    log.add((DateTime.now(), s));
    if (log.length > 200) log.removeAt(0);
    notifyListeners();
  }

  /// До первого запроса приложения: включённый «Доступ» закрывает сеть раньше, чем кто-то в неё пойдёт.
  Future<void> open() async {
    _gate = await Gate.open(wanted ? Hop.closed : systemHop());
    if (Platform.isWindows) NetRoute.browser = _gate.port;
    var was = (0, 0);
    _traffic = _gate.traffic.listen((t) {
      up = t.$1 - was.$1;
      down = t.$2 - was.$2;
      was = t;
      totalUp += up;
      totalDown += down;
      if (status != AccessStatus.off) notifyListeners();
      _idle?.cancel();
      _idle = Timer(const Duration(milliseconds: 1500), () {
        up = down = 0;
        if (status != AccessStatus.off) notifyListeners();
      });
    });
    if (!wanted) return;
    await _shut();
    status = AccessStatus.connecting;
  }

  Timer? _idle;

  /// После открытия шлюза, уже при видимом экране.
  Future<void> start() async {
    if (await _vault.read() case final s?) {
      try {
        secrets = AccessSecrets.decode(s);
        notifyListeners();
      } catch (_) {
        // Непонятный файл не мешает остальным режимам.
      }
    }
    if (wanted) await connect();
  }

  /// Что закончить до перехода на новый путь: разговор идёт напрямую и выдал бы адрес.
  Future<void> Function()? beforeShut;

  /// Проверка одной записи, не включая её.
  Future<Probe> check({WgConfig? vpn, ProxyEntry? proxy}) async {
    final h = Halt(), e = await (vpn != null ? _vpn(vpn) : _proxy(proxy!)).start(h);
    try {
      return await probe(e.hop, sites: sites);
    } finally {
      await e.stop();
    }
  }

  Future<void> _shut() async {
    final first = NetRoute.port == null;
    if (first) await beforeShut?.call().catchError((Object _) {});
    NetRoute.closed = true;
    NetRoute.port = _gate.port;
    await _gate.use(Hop.closed);
    NetRoute.cut();
    await _system(_gate.port);
    if (first) NetRoute.shut.value++;
  }

  /// Встроенный браузер и расширения Android. В Windows они ходят через шлюз всегда.
  static Future<void> _system(int? port) async {
    if (!Platform.isAndroid) return;
    NetRoute.webOk =
        await appChannel.invokeMethod<bool>('route', port).catchError((Object _) => false) == true ||
        port == null;
  }

  /// Стирает ключи и настройки режимов вместе с остальными данными.
  Future<void> wipe() async {
    if (wanted || status != AccessStatus.off) await disconnect();
    secrets = const AccessSecrets();
    log.clear();
    await _vault.clear();
    notifyListeners();
  }

  Future<void> saveSecrets(AccessSecrets s) async {
    secrets = s;
    notifyListeners();
    await _vault.write(s.encode());
  }

  /// Меняет настройку режима. Работающее подключение начинается заново.
  Future<void> set(String key, String? value) async {
    if (_ref.read(settingsProvider).raw[key] == value) return;
    await _ref.read(settingsProvider.notifier).set(key, value);
    notifyListeners();
    if (wanted) await connect();
  }

  Future<void> connect() async {
    final turn = ++_turn;
    _again?.cancel();
    await _ref.read(settingsProvider.notifier).set('access_on', '1');
    await _connect(turn, 0);
  }

  Future<void> _connect(int turn, int attempt) async {
    _halt();
    final halt = _halt = Halt();
    _watch?.cancel();
    status = AccessStatus.connecting;
    error = null;
    step = tr('Подключаемся');
    progress = 0.02;
    working = '';
    speed = null;
    last = Probe.none;
    notifyListeners();
    final old = _engine;
    _engine = null;
    (Engine, _Way, Probe)? found;
    try {
      await _shut();
      await old?.stop();
      _note(tr('Подключение: {0}', [mode.title]));
      found = await _find(halt);
      if (turn != _turn) {
        await found.$1.stop();
        return;
      }
      final (engine, way, result) = found;
      _engine = engine;
      await _gate.use(engine.hop);
      if (turn != _turn) return;
      NetRoute.sameAddress = way.id.startsWith('bye:');
      NetRoute.closed = false;
      last = result;
      working = way.name;
      status = AccessStatus.on;
      progress = 1;
      step = '';
      _note(tr('Подключено: {0}, ответ за {1} мс', [way.name, result.ms]));
      if (mode == AccessMode.auto) {
        unawaited(_ref.read(settingsProvider.notifier).set('access_last', way.id));
      }
      _guard(turn, engine);
    } catch (e) {
      if (turn != _turn) return;
      status = AccessStatus.lost;
      error = e is AppError ? e.message : errorText(e);
      _note(tr('Не получилось: {0}', [error]));
      _later(turn, attempt);
    }
    notifyListeners();
  }

  /// Пробуем снова всё реже. Сеть при этом остаётся закрытой.
  void _later(int turn, int attempt) {
    // Без настроек повторять нечего.
    if (mode == AccessMode.vpn && secrets.vpns.isEmpty) return;
    if (mode == AccessMode.proxy && secrets.proxies.isEmpty) return;
    const waits = [3, 10, 30, 60, 120];
    _again?.cancel();
    _again = Timer(Duration(seconds: waits[attempt.clamp(0, waits.length - 1)]), () {
      if (turn == _turn) unawaited(_connect(turn, attempt + 1));
    });
    _net?.cancel();
    _net = Connectivity().onConnectivityChanged.skip(1).listen((n) {
      if (turn != _turn || status != AccessStatus.lost || n.contains(ConnectivityResult.none)) return;
      _again?.cancel();
      unawaited(_connect(turn, 0));
    }, onError: (Object _) {});
  }

  /// Следит, что обход жив. Пока идёт загрузка, отдельная проверка не нужна.
  void _guard(int turn, Engine engine) {
    unawaited(
      engine.gone?.then((_) {
        if (turn == _turn && identical(engine, _engine)) _broken(turn);
      }),
    );
    var before = totalDown, bad = 0, busy = false;
    _watch = Timer.periodic(watchEvery, (_) async {
      if (busy) return;
      final moved = totalDown - before;
      before = totalDown;
      if (moved > 20000 && bad == 0) return;
      busy = true;
      final p = await probePort(_gate.port, sites: sites);
      busy = false;
      before = totalDown;
      if (turn != _turn || !identical(engine, _engine)) return;
      bad = p.ok ? 0 : bad + 1;
      if (p.ok) last = p;
      notifyListeners();
      if (bad >= 2) _broken(turn);
    });
  }

  void _broken(int turn) {
    if (status == AccessStatus.lost) return;
    _watch?.cancel();
    NetRoute.closed = true;
    unawaited(_gate.use(Hop.closed));
    status = AccessStatus.lost;
    error = tr('Связь через «Доступ» оборвалась.');
    _note(tr('Связь оборвалась. Запросы остановлены, ищем другой путь.'));
    _later(turn, 0);
  }

  /// Выключает только человек: после этого запросы снова идут напрямую.
  Future<void> disconnect() async {
    ++_turn;
    _halt();
    _again?.cancel();
    _watch?.cancel();
    await _net?.cancel();
    final e = _engine;
    _engine = null;
    await _ref.read(settingsProvider.notifier).set('access_on', '0');
    await _gate.use(systemHop());
    await _system(null).catchError((Object _) {});
    NetRoute.port = null;
    NetRoute.closed = false;
    status = AccessStatus.off;
    error = null;
    step = working = '';
    progress = 0;
    speed = null;
    _note(tr('Отключено'));
    await e?.stop();
  }

  Future<void> measure() async {
    if (measuring || status != AccessStatus.on) return;
    measuring = true;
    notifyListeners();
    try {
      speed = await speedOf(_gate.port);
      _note(tr('Скорость: {0} Мбит/с', [speed!.toStringAsFixed(1)]));
    } catch (_) {
      _note(tr('Скорость измерить не удалось'));
      rethrow;
    } finally {
      measuring = false;
      notifyListeners();
    }
  }

  // ---------- Поиск рабочего способа ----------

  List<String> get _sites => [
    ...sites,
    if (Uri.tryParse(site) case final u? when u.isScheme('https') && u.host.isNotEmpty) site,
  ];

  _Way _bye(int i) => _Way(AccessMode.bye, tr('ByeDPI, приём {0}', [i + 1]), 'bye:$i', (h) => _run.bye(i, h));

  _Way _tor(String kind) => _Way(
    AccessMode.tor,
    switch (kind) {
      'none' => 'Tor',
      'own' => tr('Tor, свои мосты'),
      _ => tr('Tor, мост {0}', [kind == 'snowflake' ? 'Snowflake' : kind]),
    },
    'tor:$kind',
    (h) async {
      final list = switch (kind) {
        'none' => const <String>[],
        'own' => parseBridges(secrets.bridges),
        _ => await Launcher.bridges(kind),
      };
      if (kind == 'own' && list.isEmpty) throw AppError(tr('Вставьте хотя бы один мост.'));
      return _run.tor(list, h, (part, s) {
        if (h.done || mode == AccessMode.auto && !_torShown) return;
        _go(part * 0.95, s);
      });
    },
  );

  _Way _vpn(WgConfig c) =>
      _Way(AccessMode.vpn, 'VPN, ${c.name}', 'vpn:${c.name}', (h) => _run.wireguard(c, h));

  _Way _proxy(ProxyEntry e) => _Way(
    AccessMode.proxy,
    '${tr('Прокси')} ${e.http ? 'HTTP' : 'SOCKS5'}',
    'proxy:${e.label}',
    (_) async =>
        Engine(Hop(e.http ? Way.http : Way.socks, host: e.host, port: e.port, user: e.user, pass: e.pass)),
  );

  void _go(double part, String s) {
    if (part > progress) progress = part;
    step = s;
    notifyListeners();
  }

  Future<(Engine, _Way, Probe)> _try(
    _Way w,
    Halt halt, {
    Duration limit = const Duration(seconds: 12),
  }) async {
    if (halt.done) throw AppError(tr('Отменено'));
    final e = await w.start(halt);
    final p = await Future.any([
      probe(e.hop, sites: _sites, limit: limit),
      halt.future.then((_) => Probe.none),
    ]);
    if (!halt.done) {
      _note(
        p.ok
            ? tr('{0}: открылось {1} из {2}, {3} мс', [w.name, p.opened, p.total, p.ms])
            : tr('{0}: сайты не открылись', [w.name]),
      );
    }
    if (!p.ok) {
      await e.stop();
      throw AppError(
        w.mode == AccessMode.proxy
            ? tr('Прокси не отвечает или не принял имя и пароль.')
            : tr('Подключились, но сайты не открываются. Попробуйте другой режим.'),
      );
    }
    return (e, w, p);
  }

  /// Пробует несколько способов сразу и оставляет лучший, остальные закрывает.
  Future<(Engine, _Way, Probe)?> _best(List<_Way> ways, Halt halt) async {
    var done = 0;
    final all = await Future.wait([
      for (final w in ways)
        _try(w, halt)
            .then<(Engine, _Way, Probe)?>((r) => r, onError: (Object _) => null)
            .whenComplete(
              () => halt.done ? null : _go(0.1 + 0.5 * ++done / ways.length, tr('Проверяем способы')),
            ),
    ]);
    (Engine, _Way, Probe)? best;
    for (final r in all.nonNulls) {
      if (best == null || r.$3.better(best.$3)) best = r;
    }
    await Future.wait([
      for (final r in all.nonNulls)
        if (!identical(r, best)) r.$1.stop(),
    ]);
    return best;
  }

  static const _slow = Duration(seconds: 30);
  bool _torShown = false;

  Future<(Engine, _Way, Probe)> _find(Halt halt) async {
    switch (mode) {
      case AccessMode.bye:
        final i = profile;
        if (i != null && i >= 0 && i < byeProfiles.length) return _try(_bye(i), halt);
        final b = await _best([for (var i = 0; i < byeProfiles.length; i++) _bye(i)], halt);
        return b ?? (throw AppError(tr('Ни один приём ByeDPI здесь не помог. Попробуйте Tor или «Авто».')));
      case AccessMode.tor:
        return _try(_tor(bridge), halt, limit: _slow);
      case AccessMode.vpn:
        final c = secrets.currentVpn;
        if (c == null) throw AppError(tr('Сначала добавьте файл VPN.'));
        return _try(_vpn(c), halt);
      case AccessMode.proxy:
        final e = secrets.currentProxy;
        if (e == null) throw AppError(tr('Сначала добавьте прокси.'));
        return _try(_proxy(e), halt);
      case AccessMode.auto:
        return _auto(halt);
    }
  }

  Future<(Engine, _Way, Probe)> _auto(Halt halt) async {
    _torShown = false;
    final quick = [
      for (var i = 0; i < byeProfiles.length; i++) _bye(i),
      for (final v in secrets.vpns) _vpn(v),
      for (final e in secrets.proxies) _proxy(e),
    ];
    // Прошлый удачный способ обычно работает и сегодня.
    final before = _ref.read(settingsProvider).raw['access_last'];
    final same = quick.where((w) => w.id == before).firstOrNull;
    if (same != null) {
      try {
        final r = await _try(same, halt);
        if (r.$3.full) return r;
        await r.$1.stop();
      } catch (_) {
        // Не запустился или не отвечает: ищем заново.
      }
    }
    // Tor подключается дольше остальных, поэтому начинает вместе с ними.
    final torHalt = Halt();
    unawaited(halt.future.then((_) => torHalt()));
    final tor = () async {
      for (final k in ['none', 'obfs4', 'meek', 'snowflake']) {
        try {
          return await _try(_tor(k), torHalt, limit: _slow);
        } catch (_) {
          if (torHalt.done) break;
        }
      }
      return null;
    }();
    final best = await _best(quick, halt);
    Future<void> noTor() async {
      torHalt();
      await (await tor)?.$1.stop();
    }

    if (halt.done) {
      await best?.$1.stop();
      await noTor();
      throw AppError(tr('Отменено'));
    }
    if (best != null && best.$3.full) {
      unawaited(noTor());
      return best;
    }
    _torShown = true;
    _go(0.62, tr('Подключаем запасной способ'));
    final t = await tor;
    if (t != null && (best == null || t.$3.opened > best.$3.opened)) {
      await best?.$1.stop();
      return t;
    }
    await t?.$1.stop();
    return best ?? (throw AppError(tr('Ни один способ не сработал. Проверьте, есть ли интернет.')));
  }

  /// Перед выходом из программы.
  Future<void> close() async {
    ++_turn;
    _halt();
    _watch?.cancel();
    _again?.cancel();
    await _net?.cancel();
    await _traffic?.cancel();
    _idle?.cancel();
    await _engine?.stop();
  }
}
