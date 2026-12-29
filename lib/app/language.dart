import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../core/i18n.dart';
import '../core/links.dart' show appChannel;
import '../features/extensions/languages.dart';
import 'providers.dart';

/// Загружает словарь языка. Русский — исходный, словарь ему не нужен.
Future<void> loadLanguage(String code) async {
  await initializeDateFormatting(code);
  setLang(code, code == 'ru' ? null : await rootBundle.loadString('assets/i18n/$code.json', cache: false));
  // Сайты и YouTube внутри приложения открываются на том же языке. В фоновом обновлении окна нет, и это не нужно.
  if (Platform.isAndroid) {
    await appChannel.invokeMethod<void>('language', lang).catchError((_) {});
  }
}

/// Язык устройства, если приложение его знает.
String get systemLanguage {
  final code = PlatformDispatcher.instance.locale.languageCode;
  return supportedLangs.containsKey(code)
      ? code
      : const {'uk', 'be', 'kk', 'ky'}.contains(code)
      ? 'ru'
      : 'en';
}

/// Переключает всё приложение: подписи, язык глав, озвучек и субтитров, подборку каналов.
/// Полка, прогресс и открытый экран остаются на месте.
Future<void> changeLanguage(WidgetRef ref, String code) async {
  final settings = ref.read(settingsProvider.notifier), channels = ref.read(channelsProvider);
  final started = ref.read(settingsProvider).onboarded;
  final old = ref.read(settingsProvider).locale, raw = ref.read(settingsProvider).raw;
  await loadLanguage(code);
  for (final k in ['content_language', 'dub_language', 'subtitle_language', 'tts_language']) {
    await settings.set(k, null);
  }
  // У каждого языка свой набор сайтов: английские видны только в английском режиме, русские — в русском.
  // Подключённые сайты, полка и история никуда не деваются и возвращаются вместе с языком.
  if (old != code) {
    await settings.set('$langsKey@$old', raw[langsKey]);
    await settings.set(langsKey, raw['$langsKey@$code']);
  }
  await settings.set('locale', code);
  await channels.seedSuggestions(track: started);
  if (started) await channels.refreshAll(lookups: 40);
}

/// Перестраивает все экраны, не создавая их заново: место на странице и открытый раздел сохраняются.
void rebuildEverything(BuildContext context) {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
}
