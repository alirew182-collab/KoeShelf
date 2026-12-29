import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/background.dart';
import 'app/language.dart';
import 'app/providers.dart';
import 'app/settings.dart';
import 'app/startup.dart';
import 'core/app_dir.dart';
import 'core/database/database.dart';
import 'core/exit.dart';
import 'core/network/route.dart';
import 'features/access/access.dart';
import 'features/rooms/call.dart';
import 'core/links.dart';
import 'features/player/local_player.dart';
import 'features/player/webview_env.dart';

/// Параметры Windows: `--data=папка` — переносная копия, `--route=/anime` — раздел при запуске,
/// путь к файлу — открыть его сразу.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = RouteOverrides();
  String? option(String name) =>
      args.where((a) => a.startsWith('--$name=')).firstOrNull?.substring(name.length + 3);
  if (Platform.isWindows) customDataDir = option('data');
  final files = args.where((a) => !a.startsWith('--') && File(a).existsSync()).toList();
  final link = args.where((a) => a.startsWith('koeshelf:')).firstOrNull;
  if (Platform.isWindows && !await SingleInstance.claim([...files, ?link], _fromOther)) exit(0);
  if (link != null) gotLink(link);
  MediaKit.ensureInitialized();
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    unawaited(
      windowManager.waitUntilReadyToShow(
        const WindowOptions(
          size: Size(1280, 800),
          minimumSize: Size(420, 560),
          center: true,
          title: 'KoeShelf',
        ),
        () async {
          await windowManager.show();
          await windowManager.focus();
        },
      ),
    );
  }
  await _start(option('route'), files);
}

Future<void> _start(String? route, List<String> files) async {
  AppDatabase? opened;
  final Map<String, String> saved;
  try {
    await finishWipe();
    await keepOldDatabase(AppDatabase.version);
    opened = AppDatabase();
    saved = await SettingsNotifier.load(opened);
    await cleanBrowser(always: !AppSettings(saved).saveHistory);
  } catch (e) {
    await opened?.close().catchError((_) {});
    await loadLanguage(systemLanguage);
    return runApp(
      DatabaseErrorApp(
        p.join((await appDataDir()).path, 'koeshelf.sqlite'),
        '$e',
        retry: () => _start(route, files),
      ),
    );
  }
  final db = opened;
  final container = ProviderContainer(
    overrides: [
      dbProvider.overrideWithValue(db),
      settingsProvider.overrideWith(() => _initialSettings!),
      localPlayerProvider.overrideWith((ref) => _player!),
    ],
  );
  _initialSettings = SettingsNotifier(saved);
  await loadLanguage(saved['locale'] ?? (AppSettings(saved).onboarded ? 'ru' : systemLanguage));
  // Раньше всех запросов: включённый «Доступ» сначала закрывает сеть, потом ищет путь.
  final access = container.read(accessProvider)
    ..beforeShut = () async =>
        container.read(callProvider).inside ? container.read(callProvider).leave() : null;
  await access.open();
  unawaited(access.start());
  _player = await LocalPlayer.create(container);
  if (Platform.isWindows) {
    windowManager.addListener(_OnClose());
    await windowManager.setPreventClose(true);
  }
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Onest'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    for (final n in ['tor', 'lyrebird', 'byedpi', 'wireproxy']) {
      yield LicenseEntryWithLineBreaks([n], await rootBundle.loadString('assets/access/licenses/$n.txt'));
    }
  });
  runApp(UncontrolledProviderScope(container: container, child: const KoeShelfApp()));
  unawaited(startServices(container));
  unawaited(listenLinks().catchError((Object _) {}));
  _container = container;
  if (route != null) router.go(route);
  if (files.isNotEmpty) unawaited(_openFiles(container, files));
}

ProviderContainer? _container;

/// Второй запуск: показать это окно и открыть переданные файлы.
Future<void> _fromOther(List<String> files) async {
  await windowManager.show();
  await windowManager.restore();
  await windowManager.focus();
  files.where((f) => f.startsWith('koeshelf:')).forEach(gotLink);
  final c = _container, l = files.where((f) => File(f).existsSync()).toList();
  if (c != null && l.isNotEmpty) await _openFiles(c, l);
}

/// Файлы из Проводника: «Открыть с помощью» → KoeShelf.
Future<void> _openFiles(ProviderContainer c, List<String> paths) async {
  final db = c.read(dbProvider);
  final list = <LocalMediaData>[];
  for (final p in paths) {
    final id = await c.read(downloadsProvider).importPath(p);
    final m = await (db.select(db.localMedia)..where((t) => t.path.equals(p))).getSingleOrNull();
    if (id != null || m != null) {
      list.add(m ?? await (db.select(db.localMedia)..where((t) => t.id.equals(id!))).getSingle());
    }
  }
  if (list.isEmpty) return;
  final kind = list.first.kind;
  if (kind != 'video' && kind != 'audio') {
    unawaited(router.push('/read/${list.first.id}'));
    return;
  }
  await _player!.open(list.where((m) => m.kind == kind).toList(), 0);
  unawaited(router.push('/play'));
}

/// Выход из программы: сохраняем место в файле и закрываем страницы, затем само окно.
class _OnClose with WindowListener {
  bool _closing = false;

  @override
  Future<void> onWindowClose() async {
    if (_closing) return;
    _closing = true;
    try {
      await windowManager.hide();
      await SingleInstance.release();
      await saveBeforeExit().timeout(const Duration(seconds: 2));
      await Future.wait([
        closeWebViews(),
        _player!.shutdown(),
        if (_container case final c?) ...[
          c.read(extensionEngineProvider).close(),
          c.read(accessProvider).close(),
        ],
      ]).timeout(const Duration(seconds: 3));
      if (_container case final c?) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await cleanBrowser(always: !c.read(settingsProvider).saveHistory);
      }
    } catch (_) {
      // Закрываемся в любом случае.
    }
    await windowManager.destroy();
  }
}

SettingsNotifier? _initialSettings;
LocalPlayer? _player;
