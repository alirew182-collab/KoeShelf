import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import '../features/chapters/chapters_repository.dart';
import '../features/extensions/extensions_repository.dart' show extensionsPossible;
import '../features/spaces/spaces.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:workmanager/workmanager.dart';

import '../features/speech/speech.dart';
import '../shared/widgets.dart';

import '../core/database/database.dart';
import 'app.dart';
import 'language.dart';
import 'providers.dart';
import 'settings.dart';
import '../features/reader/translate.dart' show cleanTranslations;
import '../core/network/route.dart';

const _task = 'koeshelf-refresh', _chapters = 'koeshelf-chapters';

/// Фоновое обновление Android. Точное время запуска выбирает система.
@pragma('vm:entry-point')
void backgroundMain() {
  Workmanager().executeTask((name, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final db = AppDatabase();
    final settings = await SettingsNotifier.load(db);
    await loadLanguage(settings['locale'] ?? 'ru');
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier(settings)),
      ],
    );
    // «Доступ» живёт вместе с приложением. Идти в сеть напрямую вместо него нельзя: обновим, когда откроют.
    final guarded = settings['access_on'] == '1';
    // Включили уже во время работы: наружу больше ничего не уходит.
    HttpOverrides.global = RouteOverrides();
    final watch = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (NetRoute.port != null || (await SettingsNotifier.load(db))['access_on'] != '1') return;
      NetRoute.closed = true;
      NetRoute.port = 1;
      NetRoute.cut();
    });
    try {
      if (name == _chapters) return await finishChapters(c, guarded: guarded);
      if (guarded) return true;
      await c.read(notifierProvider).init();
      await c.read(channelsProvider).refreshAll(lookups: 10);
      await c.read(notifierProvider).flush();
      return true;
    } catch (_) {
      return false;
    } finally {
      watch.cancel();
      c.dispose();
      await db.close();
    }
  });
}

/// Приложение и фоновая задача живут в одном процессе. Приложение отвечает, пока оно на самом деле работает.
void answerAlive() {
  final p = ReceivePort()..listen((m) => m is SendPort ? m.send(true) : null);
  IsolateNameServer.removePortNameMapping(_chapters);
  IsolateNameServer.registerPortWithName(p.sendPort, _chapters);
}

Future<bool> appAlive({Duration wait = const Duration(seconds: 2)}) async {
  final to = IsolateNameServer.lookupPortByName(_chapters);
  if (to == null) return false;
  final p = ReceivePort();
  to.send(p.sendPort);
  final ok = await p.first.timeout(wait, onTimeout: () => false);
  p.close();
  return ok == true;
}

/// Докачивает главы. Приложение ещё живо — качает оно само, а задача не даёт системе его усыпить.
/// Система отводит десять минут; что не успели, продолжится в следующий раз: тогда ответ false.
Future<bool> finishChapters(
  ProviderContainer c, {
  Duration limit = const Duration(minutes: 8),
  Duration step = const Duration(seconds: 3),
  bool guarded = false,
}) async {
  final end = DateTime.now().add(limit), db = c.read(dbProvider), chapters = c.read(chaptersProvider);
  Future<bool> left() async => (await db.syncValue('chapter_queue') ?? '').isNotEmpty;
  while (await appAlive()) {
    if (!await left()) return true;
    if (DateTime.now().isAfter(end)) return false;
    await Future<void>.delayed(step);
  }
  if (guarded) return true;
  await chapters.restore(background: true);
  while (!chapters.idle && DateTime.now().isBefore(end) && !await appAlive()) {
    await Future<void>.delayed(step);
  }
  final done = chapters.idle && !chapters.postponed;
  chapters.close();
  return done;
}

/// Просит Android закончить загрузку глав, даже если приложение закроют.
Future<void> _askChapters(AppSettings s) => Workmanager().registerOneOffTask(
  _chapters,
  _chapters,
  existingWorkPolicy: ExistingWorkPolicy.keep,
  initialDelay: const Duration(seconds: 30),
  constraints: Constraints(networkType: s.wifiOnly ? NetworkType.unmetered : NetworkType.connected),
);

/// Приводит фоновую задачу в соответствие с настройками.
Future<void> syncBackgroundTask(AppSettings s) async {
  if (!Platform.isAndroid) return;
  if (!s.backgroundRefresh) return Workmanager().cancelByUniqueName(_task);
  await Workmanager().registerPeriodicTask(
    _task,
    _task,
    frequency: Duration(hours: s.refreshHours < 1 ? 1 : s.refreshHours),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    constraints: Constraints(
      networkType: s.wifiOnly ? NetworkType.unmetered : NetworkType.connected,
      requiresBatteryNotLow: true,
    ),
  );
}

/// Запуск служб после первого кадра, чтобы не задерживать показ интерфейса.
Future<void> startServices(ProviderContainer c) async {
  final notifier = c.read(notifierProvider)..onOpen = (route) => router.push(route);
  final channels = c.read(channelsProvider);
  await notifier.init();
  final added = await channels.seedSuggestions(track: c.read(settingsProvider).onboarded);
  unawaited(c.read(spacesProvider).load());
  unawaited(c.read(downloadsProvider).restore());
  if (Platform.isAndroid) {
    answerAlive();
    await Workmanager().initialize(backgroundMain);
    ChaptersRepository.onQueued = () => unawaited(_askChapters(c.read(settingsProvider)).catchError((_) {}));
    await syncBackgroundTask(c.read(settingsProvider));
  }
  unawaited(c.read(chaptersProvider).restore());
  final s = c.read(settingsProvider);
  // Раньше можно было начать без каналов, и озвучек не было совсем. Подключаем список один раз.
  final repaired = s.onboarded && s.raw['auto_channels'] == null && await channels.trackSuggestions();
  if (s.onboarded && s.raw['auto_channels'] == null) {
    await c.read(settingsProvider.notifier).set('auto_channels', 1);
  }
  if (repaired) {
    unawaited(channels.refreshAll(force: true, lookups: 120));
  } else if (s.refreshOnStart && s.onboarded) {
    unawaited(channels.refreshAll(lookups: added > 0 ? 120 : null));
  }
  // Пока приложение открыто, проверяем раз в 15 минут, не пора ли обновить каналы.
  Connectivity().onConnectivityChanged.listen((_) => c.read(chaptersProvider).pump());
  unawaited(Speech.clean().catchError((_) {}));
  unawaited(cleanTranslations().catchError((_) {}));
  unawaited(trimCovers(s.cacheMb).catchError((_) => 0));
  unawaited(notifier.clean());
  if (extensionsPossible) unawaited(c.read(extensionsProvider).refresh().catchError((_) => 0));
  unawaited(c.read(backupProvider).auto().then<void>((_) {}, onError: (_) {}));
  Timer.periodic(const Duration(hours: 24), (_) => trimCovers(c.read(settingsProvider).cacheMb));
  Timer.periodic(const Duration(minutes: 15), (_) async {
    await channels.refreshAll();
    await notifier.flush();
    await c.read(downloadsProvider).pump();
  });
}
