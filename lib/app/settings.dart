import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database.dart';
import 'providers.dart';

/// Настройки — неизменяемая карта строк с типизированным доступом.
class AppSettings {
  const AppSettings(this.raw);
  final Map<String, String> raw;

  bool _b(String k, bool d) => raw[k] == null ? d : raw[k] == '1';
  int _i(String k, int d) => int.tryParse(raw[k] ?? '') ?? d;
  List<String> _l(String k) {
    try {
      return [...jsonDecode(raw[k] ?? '[]') as List].whereType<String>().toList();
    } catch (_) {
      return const []; // Испорченная настройка не должна закрывать экран.
    }
  }

  /// system, light, dark, amoled.
  String get theme => raw['theme'] ?? 'dark';
  int get accent => _i('accent', 0xFFE8A04C);
  String get locale => raw['locale'] ?? 'ru';

  /// Язык выбран явно: экран выбора при первом запуске больше не нужен.
  bool get languageChosen => raw['locale'] != null || onboarded;

  /// Язык глав и книг. Пока человек не задал его отдельно, совпадает с языком приложения.
  String get contentLanguage => raw['content_language'] ?? locale;

  /// Переводим только между русским и английским.
  bool get canTranslate => const {'ru', 'en'}.contains(contentLanguage);
  String get subtitleLanguage => raw['subtitle_language'] ?? locale;
  String get ttsLanguage => raw['tts_language'] ?? locale;

  /// Язык озвучек: ru, en или all.
  String get dubLanguage => raw['dub_language'] ?? locale;
  bool get onboarded => _b('onboarded', false);

  /// Ключ, введённый на этом устройстве. Если его нет, работает ключ, добавленный при сборке.
  String get ownKey => raw['youtube_key'] ?? '';
  static const bundledKey = String.fromEnvironment('YOUTUBE_KEY');
  String get youtubeKey => ownKey.isNotEmpty ? ownKey : bundledKey;
  bool get sharedKey => ownKey.isEmpty && bundledKey.isNotEmpty;

  /// Нейросеть. Встроенный ключ никогда не уходит на адрес, который указал пользователь.
  String get ownAiKey => raw['ai_key'] ?? '';
  String get ownAiUrl => raw['ai_url'] ?? '';
  static const bundledAiKey = String.fromEnvironment('AI_KEY');
  static const _bundledAiUrl = String.fromEnvironment('AI_URL', defaultValue: defaultAiUrl);
  static const _bundledAiModel = String.fromEnvironment('AI_MODEL', defaultValue: defaultAiModel);
  static const defaultAiUrl = 'https://generativelanguage.googleapis.com/v1beta/openai';
  static const defaultAiModel = 'gemini-flash-lite-latest';

  /// Запасная модель Gemini: основная бывает перегружена.
  static const spareAiModel = 'gemini-flash-latest';
  bool get _ownAi => ownAiKey.isNotEmpty || ownAiUrl.isNotEmpty;
  bool get sharedAi => !_ownAi && bundledAiKey.isNotEmpty;
  String get aiKey => _ownAi ? ownAiKey : bundledAiKey;
  String get aiUrl => _ownAi ? (ownAiUrl.isEmpty ? defaultAiUrl : ownAiUrl) : _bundledAiUrl;
  String get aiModel => raw['ai_model'] ?? (_ownAi ? defaultAiModel : _bundledAiModel);

  /// Без согласия наружу не уходит ничего: названия видео и запросы — тоже данные человека.
  bool get aiOn => _b('ai_on', false);

  /// Отдельное согласие: при переводе уходит текст страниц, а названия видео — только с [aiOn].
  bool get textAllowed => _b('ai_text_ok', false);
  bool get aiPossible => _ownAi || bundledAiKey.isNotEmpty;
  bool get aiReady => aiOn && (_ownAi || bundledAiKey.isNotEmpty);
  int get dailyUnits => _i('yt_daily_units', 5000);
  int get dailySearches => _i('yt_daily_searches', 40);
  int get refreshHours => _i('refresh_hours', 6);
  bool get refreshOnStart => _b('refresh_on_start', true);
  bool get wifiOnly => _b('wifi_only', false);
  bool get dataSaver => _b('data_saver', false);
  bool get backgroundRefresh => _b('background_refresh', true);

  bool get notifications => _b('notifications', true);
  bool get digest => _b('digest', false);
  bool get favoritesOnly => _b('notify_favorites', false);
  bool get quiet => _b('quiet', false);
  int get quietFrom => _i('quiet_from', 23);
  int get quietTo => _i('quiet_to', 8);

  double get speed => double.tryParse(raw['speed'] ?? '') ?? 1;
  int get seekStep => _i('seek_step', 10);
  bool get autoNext => _b('auto_next', true);

  String? get downloadDir => raw['download_dir'];
  int get parallel => _i('parallel', 2);
  int get speedLimitKb => _i('speed_limit', 0);
  bool get downloadWifiOnly => _b('download_wifi_only', true);

  int get cacheMb => _i('cache_mb', 300);
  bool get saveHistory => _b('save_history', true);

  /// Не показывать в каталоге аниме с отметкой 17+ и 18+.
  bool get animeMild => _b('anime_mild', false);

  /// Поисковики прячут взрослые страницы. Приложением пользуются и дети.
  bool get safeSearch => _b('safe_search', true);
  bool get hideSpoilers => _b('hide_spoilers', true);
  bool get mangadexFallback => _b('mangadex', true);
  List<String> get excludedGenres => _l('excluded_genres');
  List<String> get homeOrder => _l('home_order');

  /// На главной сначала только нужное; остальное включается в настройках.
  List<String> get homeHidden => raw['home_hidden'] == null
      ? const ['popular', 'added', 'offline', 'favorites', 'sites', 'projects', 'works']
      : _l('home_hidden');
  int get subtitleSize => _i('subtitle_size', 32);
  bool get subtitleBack => _b('subtitle_back', true);
  bool get recommend => _b('recommend', true);
  int get recommendationsSince => _i('rec_since', 0);

  double get textScale => (double.tryParse(raw['text_scale'] ?? '') ?? 1).clamp(0.8, 1.6);

  String get readerMode => raw['reader_mode'] ?? 'pages';

  /// Сайт, выбранный для просмотра, и сайты, добавленные пользователем.
  String get watchSource => raw['watch_source'] ?? 'youtube';
  String get searchEngine => raw['search_engine'] ?? 'google';
  List<Map<String, String>> get customSources {
    try {
      return [
        for (final m in jsonDecode(raw['custom_sources'] ?? '[]') as List)
          {for (final e in (m as Map).entries) '${e.key}': '${e.value}'},
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Облегчённые мобильные страницы сайтов: меньше трафика и нагрузки.
  bool get liteWeb => switch (raw['web_lite']) {
    null => dataSaver,
    final v => v == '1',
  };

  /// Последняя открытая серия аниме.
  int lastEpisode(String anime) => _i('ep_$anime', 0);

  double _d(String k, double or) => double.tryParse(raw[k] ?? '') ?? or;
  double get readerDim => _d('reader_dim', 0).clamp(0, 1);
  double get readerWarm => _d('reader_warm', 0).clamp(0, 1);
  double get readerContrast => _d('reader_contrast', 0).clamp(0, 1);
  double get readerSize => _d('reader_size', 18);
  double get readerLine => _d('reader_line', 1.65);
  double get readerWidth => _d('reader_width', 700);
  bool get readerSerif => _b('reader_serif', false);
  String get readerPaper => raw['reader_paper'] ?? 'auto';

  /// Скорость автопрокрутки, точек в секунду.
  double get readerAuto => _d('reader_auto', 40);

  /// Ширина страниц и просвет между ними в ленте.
  double get readerPage => _d('reader_page', 900);
  double get readerGap => _d('reader_gap', 0);
  bool get readerRtl => _b('reader_rtl', false);
}

class SettingsNotifier extends Notifier<AppSettings> {
  SettingsNotifier([this._initial = const {}]);
  final Map<String, String> _initial;

  @override
  AppSettings build() => AppSettings(_initial);

  static Future<Map<String, String>> load(AppDatabase db) async => {
    for (final r in await db.select(db.settingsTable).get()) r.key: r.value,
  };

  Future<void> set(String key, Object? value) async {
    final v = switch (value) {
      null => null,
      bool b => b ? '1' : '0',
      List<String> l => jsonEncode(l),
      _ => '$value',
    };
    final db = ref.read(dbProvider);
    state = AppSettings(
      {...state.raw}
        ..remove(key)
        ..addAll({key: ?v}),
    );
    if (v == null) {
      await (db.delete(db.settingsTable)..where((t) => t.key.equals(key))).go();
    } else {
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(SettingsTableCompanion.insert(key: key, value: v));
    }
  }

  /// Сброс: ключи, свои сайты, начатые серии и отметка о знакомстве сохраняются.
  Future<void> reset() async {
    const keep = {
      'locale',
      'youtube_key',
      'ai_key',
      'ai_url',
      'ai_model',
      'onboarded',
      'custom_sources',
      'pin',
      'terms',
      // Сброс оформления не должен молча пустить запросы напрямую.
      'access_on',
      'access_mode',
      'access_profile',
      'access_bridge',
      // Без этой отметки снова подключились бы каналы, от которых человек отказался.
      'auto_channels',
    };
    bool kept(String k) => keep.contains(k) || k.startsWith('ep_') || k.startsWith('device_');
    final db = ref.read(dbProvider);
    final drop = [
      for (final k in state.raw.keys)
        if (!kept(k)) k,
    ];
    await (db.delete(db.settingsTable)..where((t) => t.key.isIn(drop))).go();
    state = AppSettings({
      for (final e in state.raw.entries)
        if (kept(e.key)) e.key: e.value,
    });
  }

  Future<void> reload() async => state = AppSettings(await load(ref.read(dbProvider)));
}
