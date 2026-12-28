import 'dart:async';
import 'dart:io';
import 'dart:ui';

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

const _task = 'koeshelf-refresh';

/// Фоновое обновление Android. Точное время запуска выбирает система.
@pragma('vm:entry-point')
void backgroundMain() {
  Workmanager().executeTask((_, _) async {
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
    try {
      await c.read(notifierProvider).init();
      await c.read(channelsProvider).refreshAll(lookups: 10);
      await c.read(notifierProvider).flush();
      return true;
    } catch (_) {
      return false;
    } finally {
      c.dispose();
      await db.close();
    }
  });
}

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
  unawaited(c.read(chaptersProvider).restore());
  if (Platform.isAndroid) {
    await Workmanager().initialize(backgroundMain);
    await syncBackgroundTask(c.read(settingsProvider));
  }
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
