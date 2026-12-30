import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/background.dart';
import '../../app/language.dart';
import '../../app/lock.dart';
import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../app/startup.dart' show forgetBrowser, wipeTraces;
import '../../core/app_dir.dart';
import '../../core/errors.dart';
import '../../shared/format.dart';
import '../../shared/theme.dart';
import '../../shared/widgets.dart';
import '../backup/backup_service.dart';
import '../channels/channels_screen.dart' show saveTextFile;
import '../home/home_screen.dart';
import '../player/local_player.dart';
import '../player/local_player_screen.dart' show speedLabel;
import '../../core/i18n.dart';
import '../extensions/tag_rules.dart';
import '../reader/compare_dialog.dart';
import '../reader/terms.dart';
import '../reader/translate.dart';
import '../rooms/call.dart' show turnServer;
import '../rooms/call.dart';
import '../rooms/room_client.dart';
import '../spaces/spaces.dart';
import '../speech/speech.dart';
import '../speech/speech_bar.dart';
import '../../core/device.dart';
import '../access/access.dart';

const appVersion = '1.4.2';

Future<int> _dirSize(Directory d) async {
  if (!d.existsSync()) return 0;
  var n = 0;
  await for (final f in d.list(recursive: true, followLinks: false).handleError((_) {})) {
    if (f is File) n += await f.length();
  }
  return n;
}

final _sizesProvider = FutureProvider.autoDispose<({int db, int covers, int downloads})>((ref) async {
  final db = ref.watch(dbProvider);
  final pages = await db
      .customSelect('SELECT page_count * page_size AS n FROM pragma_page_count(), pragma_page_size()')
      .getSingle();
  final files = await db
      .customSelect('SELECT COALESCE(SUM(size_bytes), 0) AS n FROM local_media WHERE downloaded = 1')
      .getSingle();
  return (
    db: pages.read<int>('n'),
    covers: await _dirSize(Directory(p.join((await getTemporaryDirectory()).path, 'covers'))),
    downloads:
        files.read<int>('n') +
        [
          for (final x in ['chapters', 'voices', 'translate', 'speech', 'studio'])
            await _dirSize(Directory(p.join((await appDataDir()).path, x))),
        ].fold<int>(0, (a, b) => a + b),
  );
});
final _quotaProvider = FutureProvider.autoDispose((ref) => ref.watch(youtubeProvider).usage());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier), t = Theme.of(context);
    final sizes = ref.watch(_sizesProvider).value, quota = ref.watch(_quotaProvider).value;

    Widget head(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 6),
      child: Text(text, style: t.textTheme.titleMedium!.copyWith(color: t.colorScheme.primary)),
    );
    Widget toggle(String title, String key, bool v, {String? sub, Future<void> Function(bool)? then}) =>
        SwitchListTile(
          title: Text(title),
          subtitle: sub == null ? null : Text(sub),
          value: v,
          onChanged: (x) async {
            await n.set(key, x);
            await then?.call(x);
          },
        );
    Widget pick<T>(String title, T v, Map<T, String> items, Future<void> Function(T) set, {String? sub}) =>
        ListTile(
          title: Text(title),
          // Значение под названием: при крупном тексте рядом они не помещаются.
          subtitle: Text([items[v] ?? items.values.first, ?sub].join(' · ')),
          trailing: const Icon(Icons.expand_more_rounded),
          onTap: () async {
            final x = await showDialog<(T,)>(
              context: context,
              builder: (c) => SimpleDialog(
                title: Text(title),
                children: [
                  for (final e in items.entries)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                      title: Text(e.value),
                      selected: e.key == v,
                      trailing: e.key == v ? const Icon(Icons.check_rounded) : null,
                      onTap: () => Navigator.pop(c, (e.key,)),
                    ),
                ],
              ),
            );
            if (x != null) await set(x.$1);
          },
        );
    Widget action(String title, IconData icon, VoidCallback f, {String? sub, bool danger = false}) =>
        ListTile(
          leading: Icon(icon, color: danger ? t.colorScheme.error : null),
          title: Text(title, style: danger ? TextStyle(color: t.colorScheme.error) : null),
          subtitle: sub == null ? null : Text(sub),
          onTap: f,
        );
    Future<void> background([Object? _]) => syncBackgroundTask(ref.read(settingsProvider));
    final hours = {for (var h = 0; h < 24; h++) h: '$h:00'};

    return Scaffold(
      appBar: AppBar(title: Text(tr('Настройки'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              head('Language · Язык'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SegmentedButton<String>(
                  segments: [
                    for (final l in supportedLangs.entries) ButtonSegment(value: l.key, label: Text(l.value)),
                  ],
                  selected: {lang},
                  onSelectionChanged: (v) => guard(context, () => changeLanguage(ref, v.first)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text(
                  tr('Меняет подписи, названия, язык глав, озвучек и сайты. Полка и прогресс остаются.'),
                  style: t.textTheme.bodySmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(tr('Размер текста'), style: t.textTheme.titleMedium),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<double>(
                  showSelectedIcon: false,
                  // Крупные слова в ряд не помещаются.
                  direction: MediaQuery.textScalerOf(context).scale(1) > 1.2
                      ? Axis.vertical
                      : Axis.horizontal,
                  segments: [
                    ButtonSegment(value: 1, label: Text(tr('Обычный'))),
                    ButtonSegment(value: 1.25, label: Text(tr('Крупный'), softWrap: false)),
                    ButtonSegment(value: 1.5, label: Text(tr('Очень крупный'), textAlign: TextAlign.center)),
                  ],
                  selected: {s.textScale},
                  onSelectionChanged: (v) => n.set('text_scale', v.first),
                ),
              ),
              const SizedBox(height: 8),
              pick(tr('Тема'), s.theme, {
                'dark': tr('Тёмная'),
                'amoled': tr('Чёрная (AMOLED)'),
                'light': tr('Светлая'),
                'system': tr('Как в системе'),
              }, (v) => n.set('theme', v)),
              action(
                tr('Голос'),
                Icons.record_voice_over_outlined,
                () => showSpeechSettings(context),
                sub: tr('Кто читает вслух и с какой скоростью'),
              ),
              toggle(
                tr('Показывать уведомления'),
                'notifications',
                s.notifications,
                then: (on) async {
                  if (on) await ref.read(notifierProvider).requestPermission();
                },
              ),
              toggle(
                tr('Скрывать аниме 17+'),
                'anime_mild',
                s.animeMild,
                sub: tr(
                  'По данным Shikimori. Аниме без отметки о возрасте остаются. На сайты в браузере это не действует.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.sd_storage_outlined),
                title: Text(tr('Место на устройстве')),
                onTap: () => context.push('/downloads'),
                subtitle: Text(
                  sizes == null
                      ? tr('Считаю…')
                      : tr('Данные {0} · обложки {1} · скачанное {2}', [
                          formatBytes(sizes.db),
                          formatBytes(sizes.covers),
                          formatBytes(sizes.downloads),
                        ]),
                ),
              ),
              action(
                tr('Код на вход'),
                Icons.lock_outline_rounded,
                () => showDialog<void>(context: context, builder: (_) => const PinDialog()),
                sub: s.raw['pin'] == null ? tr('Не задан') : tr('Включён'),
              ),
              action(
                tr('Сохранить мои данные'),
                Icons.save_alt_rounded,
                () async {
                  final text = await guard(context, ref.read(backupProvider).export);
                  if (text != null && context.mounted) {
                    final d = DateTime.now().toIso8601String().substring(0, 10);
                    await saveTextFile(context, 'koeshelf-$d.json', text);
                  }
                },
                sub: tr(
                  'Полка, история, закладки, заметки и проекты. Файл не зашифрован: храните его у себя.',
                ),
              ),
              action(
                tr('Вернуть мои данные из файла'),
                Icons.settings_backup_restore_rounded,
                () => _import(context, ref),
              ),

              action(
                tr('Помощь'),
                Icons.help_outline_rounded,
                () => context.push('/guides'),
                sub: tr('Как читать, смотреть, звать друзей и озвучивать'),
              ),
              ListTile(
                title: const Text('KoeShelf $appVersion'),
                subtitle: Text(
                  tr('Каталог: Shikimori и MangaDex. Видео: YouTube. Приложение с ними не связано.'),
                ),
                trailing: TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'KoeShelf',
                    applicationVersion: appVersion,
                    useRootNavigator: true,
                  ),
                  child: Text(tr('Лицензии')),
                ),
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                leading: const Icon(Icons.tune_rounded),
                title: Text(tr('Для опытных')),
                subtitle: Text(tr('Каналы, загрузки, нейросеть, резервные копии')),
                shape: const Border(),
                children: [
                  ExpansionTile(
                    title: Text(tr('Задать языки отдельно')),
                    shape: const Border(),
                    children: [
                      pick(tr('Язык глав'), s.contentLanguage, {
                        'ru': tr('Русский'),
                        'en': tr('Английский'),
                        'ja': tr('Японский'),
                        'ko': tr('Корейский'),
                        'uk': tr('Украинский'),
                      }, (v) => n.set('content_language', v)),
                      pick(tr('Язык озвучек'), s.dubLanguage, {
                        'ru': tr('Русский'),
                        'en': tr('Английский'),
                        'all': tr('Любой'),
                      }, (v) => n.set('dub_language', v)),
                      pick(tr('Язык субтитров'), s.subtitleLanguage, {
                        'ru': tr('Русский'),
                        'en': tr('Английский'),
                      }, (v) => n.set('subtitle_language', v)),
                      pick(tr('Язык чтения вслух'), s.ttsLanguage, {
                        'ru': tr('Русский'),
                        'en': tr('Английский'),
                      }, (v) => n.set('tts_language', v)),
                    ],
                  ),

                  head(tr('Главная и цвет')),
                  ListTile(
                    title: Text(tr('Акцентный цвет')),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        spacing: 10,
                        children: [
                          for (final a in accents.entries)
                            Tooltip(
                              message: a.value,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => n.set('accent', a.key),
                                child: CircleAvatar(
                                  radius: 18,
                                  backgroundColor: Color(a.key),
                                  child: s.accent == a.key
                                      ? const Icon(Icons.check_rounded, color: Color(0xFF14161B), size: 20)
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  action(
                    tr('Блоки на главной'),
                    Icons.dashboard_customize_outlined,
                    () => _blocks(context),
                    sub: tr('Порядок и видимость'),
                  ),

                  head(tr('Каталог')),
                  action(
                    tr('Скрытые жанры'),
                    Icons.block_rounded,
                    () => _genres(context),
                    sub: s.excludedGenres.isEmpty
                        ? tr('Не показываем в каталоге и советах')
                        : s.excludedGenres.map(tr).join(', '),
                  ),
                  toggle(
                    tr('Искать в MangaDex'),
                    'mangadex',
                    s.mangadexFallback,
                    sub: tr('Если в Shikimori ничего не нашлось'),
                  ),
                  toggle(
                    tr('Персональные рекомендации'),
                    'recommend',
                    s.recommend,
                    sub: tr('Считаются на устройстве по вашей полке'),
                  ),
                  action(tr('Сбросить рекомендации'), Icons.restart_alt_rounded, () async {
                    final db = ref.read(dbProvider);
                    await (db.delete(db.subscriptions)..where((t) => t.kind.isIn(['hide', 'unlike']))).go();
                    await n.set('rec_since', DateTime.now().millisecondsSinceEpoch);
                    if (context.mounted) toast(context, tr('Рекомендации начнутся с чистого листа.'));
                  }, sub: tr('Прошлые просмотры перестанут на них влиять, скрытое вернётся')),

                  head('YouTube'),
                  ListTile(
                    leading: const Icon(Icons.key_rounded),
                    title: Text(
                      s.sharedKey
                          ? tr('Ключ API уже встроен')
                          : s.ownKey.isEmpty
                          ? tr('YouTube работает без ключа')
                          : tr('Ключ API добавлен'),
                    ),
                    subtitle: Text(
                      s.sharedKey
                          ? tr(
                              'Ничего вводить не нужно. Свой ключ можно добавить, чтобы не делить дневной запас запросов.',
                            )
                          : s.youtubeKey.isEmpty
                          ? tr(
                              'Не нужен: новинки каналов приходят сами, а поиск и старые видео открываются во встроенном браузере.',
                            )
                          : tr('Хранится только на этом устройстве, в резервную копию не попадает.'),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => showDialog<void>(context: context, builder: (_) => const _KeyDialog()),
                      child: Text(s.ownKey.isEmpty ? tr('Добавить') : tr('Изменить')),
                    ),
                  ),
                  if (s.youtubeKey.isNotEmpty) ...[
                    ListTile(
                      title: Text(tr('Израсходовано сегодня')),
                      subtitle: Text(
                        quota == null
                            ? '…'
                            : tr(
                                '{0} из {1} единиц, {2} из {3} поисков. Счётчик обнуляется в полночь по тихоокеанскому времени.',
                                [quota.units, s.dailyUnits, quota.searches, s.dailySearches],
                              ),
                      ),
                    ),
                    pick(
                      tr('Дневной предел запросов'),
                      s.dailyUnits,
                      const {1000: '1 000', 2500: '2 500', 5000: '5 000', 9000: '9 000'},
                      (v) => n.set('yt_daily_units', v),
                      sub: tr('Квота YouTube — 10 000 единиц в сутки'),
                    ),
                    pick(
                      tr('Дневной предел поисков'),
                      s.dailySearches,
                      const {10: '10', 40: '40', 90: '90'},
                      (v) => n.set('yt_daily_searches', v),
                      sub: tr('Квота YouTube — 100 поисков в сутки'),
                    ),
                  ],
                  pick(
                    tr('Проверять каналы'),
                    s.refreshHours,
                    {
                      1: tr('Каждый час'),
                      3: tr('Раз в 3 часа'),
                      6: tr('Раз в 6 часов'),
                      12: tr('Раз в 12 часов'),
                      24: tr('Раз в сутки'),
                    },
                    (v) async {
                      await n.set('refresh_hours', v);
                      await background();
                    },
                  ),
                  toggle(tr('Обновлять при запуске'), 'refresh_on_start', s.refreshOnStart),
                  if (Platform.isAndroid)
                    toggle(
                      tr('Проверять в фоне'),
                      'background_refresh',
                      s.backgroundRefresh,
                      sub: tr('Точное время выбирает Android, чтобы беречь батарею'),
                      then: background,
                    ),
                  toggle(tr('Только по Wi-Fi'), 'wifi_only', s.wifiOnly, then: background),
                  toggle(
                    tr('Экономия трафика'),
                    'data_saver',
                    s.dataSaver,
                    sub: tr('Реже искать названия в сети'),
                  ),

                  action(
                    tr('Подключённые сервисы'),
                    Icons.hub_outlined,
                    () => context.push('/services'),
                    sub: tr('Что куда отправляется, сколько стоит, проверка связи'),
                  ),
                  head(tr('Нейросеть')),
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_rounded),
                    title: Text(
                      s.sharedAi
                          ? tr('Нейросеть уже встроена')
                          : s.aiReady
                          ? tr('Нейросеть подключена')
                          : tr('Нейросеть не подключена'),
                    ),
                    subtitle: Text(
                      tr(
                        'Узнаёт, что за произведение в видео, советует похожее и переводит. Отправляются названия, ваш запрос, а при переводе — текст страниц.',
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => showDialog<void>(context: context, builder: (_) => const _AiDialog()),
                      child: Text(s.ownAiKey.isEmpty && s.ownAiUrl.isEmpty ? tr('Добавить') : tr('Изменить')),
                    ),
                  ),
                  if (s.aiPossible) ...[
                    toggle(tr('Советы и узнавание названий'), 'ai_on', s.aiOn),
                    toggle(tr('Перевод страниц через интернет'), 'ai_text_ok', s.textAllowed),
                  ],

                  head(tr('Разговоры')),
                  ListTile(
                    leading: const Icon(Icons.call_outlined),
                    title: Text(tr('Помощь со связью в разговорах')),
                    subtitle: Text(
                      turnServer(s.raw) == null
                          ? tr(
                              'Не нужна, пока разговоры соединяются. В строгих сетях поможет свой сервер TURN.',
                            )
                          : tr('Подключён свой сервер: {0}', [s.raw['turn_url']!]),
                    ),
                    onTap: () => showDialog<void>(context: context, builder: (_) => const TurnDialog()),
                  ),

                  head(tr('Перевод')),
                  for (final (pair, name) in [
                    ('en-ru', tr('С английского на русский')),
                    ('ru-en', tr('С русского на английский')),
                  ])
                    ListTile(
                      leading: const Icon(Icons.translate_rounded),
                      title: Text(name),
                      subtitle: Text(
                        s.hasDevice(pair)
                            ? tr('На устройстве. Бесплатно, без ключа и интернета.')
                            : tr('Можно скачать, {0}: бесплатно, без ключа и интернета.', [
                                formatBytes(ref.read(deviceTranslatorProvider).size(pair)),
                              ]),
                      ),
                      trailing: s.hasDevice(pair)
                          ? TextButton(
                              onPressed: () => guard(context, () async {
                                await ref.read(deviceTranslatorProvider).remove(pair);
                                await n.set('device_$pair', null);
                              }),
                              child: Text(tr('Удалить')),
                            )
                          : FilledButton.tonal(
                              onPressed: () => installTranslator(context, ref, pair),
                              child: Text(tr('Скачать')),
                            ),
                    ),
                  pick(tr('Чем переводить'), s.translator, {
                    '': tr('Само: сначала на устройстве'),
                    'device': tr('Только на устройстве'),
                    if (s.aiPossible) 'ai': tr('Только нейросетью'),
                  }, (v) => n.set('translator', v.isEmpty ? null : v)),
                  action(
                    tr('Словарь имён'),
                    Icons.spellcheck_rounded,
                    () => showDialog<void>(context: context, builder: (_) => const TermsDialog()),
                    sub: tr('Чтобы имена переводились одинаково'),
                  ),
                  if (s.hasDevice('en-ru') || s.hasDevice('ru-en'))
                    action(
                      tr('Сравнить переводчики'),
                      Icons.compare_arrows_rounded,
                      () => showDialog<void>(context: context, builder: (_) => const CompareDialog()),
                      sub: tr('Одна фраза, два перевода и время каждого'),
                    ),

                  head(tr('Какие уведомления показывать')),
                  if (s.notifications) ...[
                    toggle(
                      tr('Только любимое'),
                      'notify_favorites',
                      s.favoritesOnly,
                      sub: tr('Любимые каналы и произведения'),
                    ),
                    toggle(
                      tr('Одним уведомлением'),
                      'digest',
                      s.digest,
                      sub: tr('Одно уведомление на все новинки'),
                    ),
                    toggle(tr('Тихие часы'), 'quiet', s.quiet),
                    if (s.quiet) ...[
                      pick(tr('Начало'), s.quietFrom, hours, (v) => n.set('quiet_from', v)),
                      pick(tr('Окончание'), s.quietTo, hours, (v) => n.set('quiet_to', v)),
                    ],
                  ],
                  if (Platform.isWindows) const _Autostart(),

                  head(tr('Воспроизведение и чтение')),
                  pick(tr('Скорость файлов'), s.speed, {
                    for (final v in const [0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5]) v: speedLabel(v),
                  }, ref.read(localPlayerProvider).setSpeed),
                  pick(tr('Шаг перемотки'), s.seekStep, {
                    5: tr('5 секунд'),
                    10: tr('10 секунд'),
                    15: tr('15 секунд'),
                    30: tr('30 секунд'),
                  }, (v) => n.set('seek_step', v)),
                  toggle(tr('Включать следующее'), 'auto_next', s.autoNext),
                  pick(tr('Картинки листать'), s.raw['reader_mode'] ?? '', {
                    '': tr('Само: мангу страницами, манхву лентой'),
                    'pages': tr('По страницам'),
                    'scroll': tr('Лентой вниз'),
                  }, (v) => n.set('reader_mode', v.isEmpty ? null : v)),
                  pick(tr('Куда листать'), s.raw['reader_rtl'] ?? '', {
                    '': tr('Само: мангу справа налево'),
                    '1': tr('Справа налево'),
                    '0': tr('Слева направо'),
                  }, (v) => n.set('reader_rtl', v.isEmpty ? null : v)),

                  head(tr('Загрузки')),
                  if (Platform.isWindows)
                    action(tr('Папка загрузок'), Icons.folder_outlined, () async {
                      final d = (await FilePicker.pickDirectory(dialogTitle: tr('Папка загрузок')))
                          ?.toFilePath();
                      if (d != null) await n.set('download_dir', d);
                    }, sub: s.downloadDir ?? tr('Загрузки/KoeShelf')),
                  pick(tr('Одновременных загрузок'), s.parallel, const {
                    1: '1',
                    2: '2',
                    3: '3',
                    5: '5',
                  }, (v) => n.set('parallel', v)),
                  pick(tr('Предел скорости'), s.speedLimitKb, {
                    0: tr('Нет'),
                    512: tr('512 КБ/с'),
                    1024: tr('1 МБ/с'),
                    3072: tr('3 МБ/с'),
                  }, (v) => n.set('speed_limit', v)),
                  toggle(tr('Скачивать только по Wi-Fi'), 'download_wifi_only', s.downloadWifiOnly),

                  head(tr('Хранилище')),
                  pick(tr('Предел для обложек'), s.cacheMb, {
                    100: tr('100 МБ'),
                    300: tr('300 МБ'),
                    1000: tr('1 ГБ'),
                  }, (v) => n.set('cache_mb', v)),
                  action(tr('Очистить обложки'), Icons.cleaning_services_outlined, () async {
                    await guard(context, () async {
                      await coverCache.emptyCache();
                      imageCache.clear();
                    }, done: tr('Обложки удалены. Они загрузятся снова при показе.'));
                    ref.invalidate(_sizesProvider);
                  }),

                  head(tr('Приватность')),
                  toggle(
                    tr('Вести историю'),
                    'save_history',
                    s.saveHistory,
                    sub: tr(
                      'Без неё не записываются просмотры и запросы. Место, где вы остановились, и прочитанные главы остаются.',
                    ),
                    then: (v) async {
                      if (v) return;
                      await forgetBrowser();
                      await ref.read(dbProvider).setSyncValue('recent_searches', '[]');
                    },
                  ),
                  toggle(
                    tr('Безопасный поиск'),
                    'safe_search',
                    s.safeSearch,
                    sub: tr('Поисковик в браузере скрывает страницы для взрослых'),
                  ),
                  toggle(tr('Скрывать спойлеры в заметках'), 'hide_spoilers', s.hideSpoilers),
                  ListTile(
                    subtitle: Text(
                      tr(
                        'Полка, история и заметки хранятся только на устройстве. Названия для поиска уходят в Shikimori и MangaDex, запросы видео — в YouTube. При переводе текст страниц уходит в нейросеть, картинки — нет. Аналитики и рекламы нет.',
                      ),
                    ),
                  ),

                  head(tr('Резервные копии')),
                  action(tr('Сохранить только каналы'), Icons.graphic_eq_rounded, () async {
                    final text = await guard(
                      context,
                      () => ref.read(backupProvider).export(channelsOnly: true),
                    );
                    if (text != null && context.mounted) {
                      await saveTextFile(context, 'koeshelf-channels.json', text);
                    }
                  }),
                  action(
                    tr('Автоматические копии'),
                    Icons.history_toggle_off_rounded,
                    () => _copies(context, ref),
                    sub: tr('Раз в неделю, хранятся три последние'),
                  ),
                  head(tr('Прочее')),
                  if (Platform.isWindows)
                    action(tr('Горячие клавиши'), Icons.keyboard_outlined, () => _keys(context)),
                  ListTile(
                    title: Text(tr('Условия и приватность YouTube')),
                    subtitle: Wrap(
                      children: [
                        TextButton(
                          onPressed: () => openUrl(context, 'https://www.youtube.com/t/terms'),
                          child: Text(tr('Условия YouTube')),
                        ),
                        TextButton(
                          onPressed: () => openUrl(context, 'https://policies.google.com/privacy'),
                          child: Text(tr('Политика Google')),
                        ),
                      ],
                    ),
                  ),
                  action(tr('Сбросить настройки'), Icons.tune_rounded, () async {
                    if (await confirm(
                      context,
                      tr('Сбросить настройки?'),
                      tr('Полка, каналы и ключ API останутся.'),
                      action: tr('Сбросить'),
                    )) {
                      await n.reset();
                      await background();
                    }
                  }),
                  action(tr('Удалить все данные'), Icons.delete_forever_outlined, () async {
                    if (await confirm(
                          context,
                          tr('Удалить все данные KoeShelf?'),
                          tr(
                            'Исчезнут полка, каналы, история, заметки, настройки, ключ API, скачанные главы и голоса, проекты и записи студии, входы на сайты в браузере (после перезапуска). Ваши серверы пропадут, и участники больше не смогут ими пользоваться. Отменить это нельзя. Ваши видео, аудио и книги на диске и автоматические копии останутся.',
                          ),
                          action: tr('Удалить всё'),
                        ) &&
                        context.mounted) {
                      await guard(context, () => wipeEverything(ref));
                      if (context.mounted) context.go('/');
                    }
                  }, danger: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Копии, которые программа делает сама раз в неделю.
  Future<void> _copies(BuildContext context, WidgetRef ref) async {
    final l = await ref.read(backupProvider).copies();
    if (!context.mounted) return;
    if (l.isEmpty) {
      return toast(context, tr('Первая автоматическая копия появится, когда будет что сохранять.'));
    }
    final f = await showDialog<File>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(tr('Автоматические копии')),
        children: [
          for (final f in l)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, f),
              child: Text(p.basenameWithoutExtension(f.path).substring(5)),
            ),
        ],
      ),
    );
    if (f != null && context.mounted) {
      await guard(context, () async => _apply(context, ref, await f.readAsString()));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) => guard(context, () async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (f == null) return;
    final text = utf8.decode(await f.xFile.readAsBytes(), allowMalformed: true);
    if (context.mounted) await _apply(context, ref, text);
  });

  Future<void> _apply(BuildContext context, WidgetRef ref, String text) async {
    final b = await ref.read(backupProvider).preview(text);
    if (!context.mounted) return;
    final r = await showDialog<(ConflictPolicy, bool)>(context: context, builder: (_) => _ImportDialog(b));
    if (r == null) return;
    await ref.read(backupProvider).apply(b, policy: r.$1, settings: r.$2);
    // Язык из копии включается сразу, а не после перезапуска.
    final code = (await SettingsNotifier.load(ref.read(dbProvider)))['locale'];
    if (code != null && code != lang) await loadLanguage(code);
    await ref.read(settingsProvider.notifier).reload();
    if (context.mounted) toast(context, tr('Данные восстановлены.'));
  }

  Future<void> _blocks(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => const FractionallySizedBox(heightFactor: 0.8, child: _Blocks()),
  );

  Future<void> _genres(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => const FractionallySizedBox(heightFactor: 0.8, child: _ExcludedGenres()),
  );

  Future<void> _keys(BuildContext context) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr('Горячие клавиши')),
      content: Text(
        tr(
          'Ctrl+F — поиск\nCtrl+1…5 — главные разделы\nCtrl+R — обновить каналы\nCtrl+, — настройки\nAlt+← — назад\nF11 — полный экран\n\nВ плеере: пробел — пауза, ← и → — перемотка, ↑ и ↓ — громкость, M — без звука, F — на весь экран, Shift+N и Shift+P — следующее и предыдущее.\n\nВ читалке: ← и → — страницы, Home и End — начало и конец, F — на весь экран.',
        ),
        style: TextStyle(height: 1.6),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Закрыть')))],
    ),
  );
}

class _KeyDialog extends ConsumerStatefulWidget {
  const _KeyDialog();
  @override
  ConsumerState<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends ConsumerState<_KeyDialog> {
  late final c = TextEditingController(text: ref.read(settingsProvider).ownKey);
  bool busy = false, hidden = true;
  String? problem;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = ref.read(settingsProvider.notifier), old = ref.read(settingsProvider).ownKey;
    // Окно могут закрыть во время проверки: верный ключ всё равно останется.
    final app = ProviderScope.containerOf(context, listen: false);
    final v = c.text.trim();
    if (v.isEmpty) {
      await n.set('youtube_key', null);
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      busy = true;
      problem = null;
    });
    await n.set('youtube_key', v);
    try {
      // Самый дешёвый запрос: одна единица квоты.
      await app.read(youtubeProvider).channels(ids: ['UC_x5XG1OV2P6uZZ5FSM9Ttw']);
      app.invalidate(_quotaProvider);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      await n.set('youtube_key', old.isEmpty ? null : old);
      if (mounted) {
        setState(() {
          busy = false;
          problem = errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Ключ YouTube Data API')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                '1. Войдите в Google Cloud Console и создайте проект.\n2. В библиотеке API включите «YouTube Data API v3».\n3. В разделе «Учётные данные» создайте ключ API.\n4. Ограничьте ключ этим API и вставьте его сюда.\n\nКлюч бесплатный, карта не нужна.',
              ),
              style: TextStyle(height: 1.5),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () =>
                  openUrl(context, 'https://console.cloud.google.com/apis/library/youtube.googleapis.com'),
              child: Text(tr('Открыть Google Cloud Console')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: c,
              obscureText: hidden,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: tr('Ключ'),
                errorText: problem,
                errorMaxLines: 4,
                suffixIcon: IconButton(
                  tooltip: hidden ? tr('Показать') : tr('Скрыть'),
                  icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => hidden = !hidden),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(
        onPressed: busy ? null : _save,
        child: Text(busy ? tr('Проверяю…') : tr('Проверить и сохранить')),
      ),
    ],
  );
}

/// Только папки, которые создаёт и наполняет само приложение.
Future<void> wipeFolders(
  Directory root, {
  List<String> only = const ['studio', 'speech', 'chapters', 'ocr', 'translate', 'extensions', 'access'],
}) async {
  FileSystemException? stuck;
  for (final x in only) {
    final d = Directory(p.join(root.path, x));
    try {
      if (d.existsSync()) await d.delete(recursive: true);
    } on FileSystemException catch (e) {
      // Один занятый файл не спасает остальное.
      stuck = e;
    }
  }
  if (stuck != null) throw stuck;
}

/// Стирает всё, что приложение накопило на устройстве. Файлы человека на диске не трогает.
/// [copies] — вместе с автоматическими копиями: без кода их не должен получить и тот, кто сбросил замок.
Future<void> wipeEverything(WidgetRef ref, {bool copies = false}) async {
  // Стирание долгое, экран за это время могут закрыть: дальше нужен не он, а само приложение.
  final app = ProviderScope.containerOf(ref.context, listen: false), root = await appDataDir();
  final n = app.read(settingsProvider.notifier), engine = app.read(extensionEngineProvider);
  final device = app.read(deviceTranslatorProvider), channels = app.read(channelsProvider);
  final voices = app.read(voicePackProvider);
  final room = app.read(roomProvider), hub = app.read(spacesProvider), speech = app.read(speechProvider);
  final db = app.read(dbProvider);
  final chapters = app.read(chaptersProvider);
  await app.read(callProvider).leave();
  // Иначе загрузка создала бы стёртые папки заново.
  device.cancel();
  await chapters.stopAll();
  await app.read(downloadsProvider).stopAll();
  if (room.inside) await room.leave();
  await hub.wipe();
  await speech.pause();
  // Сначала останавливаем сайты: без «Доступа» незаконченный запрос ушёл бы напрямую.
  await engine.close();
  TagMemory.clear();
  await device.close();
  Object? stuck;
  try {
    await app.read(accessProvider).wipe();
  } catch (e) {
    stuck = e;
  }
  // Копии — раньше базы: не удалились они — не снимется и замок.
  if (copies) await wipeFolders(root, only: const ['backups']);
  await db.wipe();
  for (final step in <Future<void> Function()>[
    // На Android расширения и пароли сайтов хранит система приложения, а не папка данных.
    engine.wipe,
    voices.remove,
    () => wipeFolders(root),
    wipeTraces,
    if (Platform.isWindows)
      () async => Process.run(systemExe('reg'), ['delete', _AutostartState._key, '/v', 'KoeShelf', '/f']),
    coverCache.emptyCache,
  ]) {
    try {
      await step();
    } catch (e) {
      stuck = e;
    }
  }
  await n.reload();
  // Прежние источники помнили стёртое, а их движок уже закрыт.
  app
    ..invalidate(extensionsProvider)
    ..invalidate(extensionEngineProvider);
  await channels.seedSuggestions();
  if (stuck != null) {
    throw LeftFiles(
      tr('Часть скачанных файлов занята. Закройте KoeShelf, откройте снова и повторите удаление.'),
    );
  }
}

/// Свой посредник для звука. Приложение его не предлагает и не оплачивает: адрес есть только у того, кто сам его завёл.
class TurnDialog extends ConsumerStatefulWidget {
  const TurnDialog({super.key});
  @override
  ConsumerState<TurnDialog> createState() => _TurnDialogState();
}

class _TurnDialogState extends ConsumerState<TurnDialog> {
  late final raw = ref.read(settingsProvider).raw;
  late final fields = {
    for (final k in ['turn_url', 'turn_user', 'turn_pass']) k: TextEditingController(text: raw[k] ?? ''),
  };
  String? problem;

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final now = {for (final e in fields.entries) e.key: e.value.text.trim()};
    if (now['turn_url']!.isNotEmpty && turnServer(now) == null) {
      setState(() => problem = tr('Адрес выглядит так: turn:пример.рф:3478'));
      return;
    }
    final n = ref.read(settingsProvider.notifier);
    for (final e in now.entries) {
      await n.set(e.key, now['turn_url']!.isEmpty || e.value.isEmpty ? null : e.value);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Помощь со связью в разговорах')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Если устройства не видят друг друга напрямую, звук может идти через сервер TURN. Обычно он платный, поэтому в приложении его нет. Чтобы выключить, очистите адрес. Изменения подействуют со следующего разговора.',
              ),
              style: const TextStyle(height: 1.5),
            ),
            for (final (k, label) in [
              ('turn_url', tr('Адрес')),
              ('turn_user', tr('Имя пользователя')),
              ('turn_pass', tr('Пароль')),
            ])
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  controller: fields[k],
                  autocorrect: false,
                  enableSuggestions: false,
                  obscureText: k == 'turn_pass',
                  decoration: InputDecoration(labelText: label, errorText: k == 'turn_url' ? problem : null),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: _save, child: Text(tr('Сохранить'))),
    ],
  );
}

class _AiDialog extends ConsumerStatefulWidget {
  const _AiDialog();
  @override
  ConsumerState<_AiDialog> createState() => _AiDialogState();
}

class _AiDialogState extends ConsumerState<_AiDialog> {
  late final now = ref.read(settingsProvider);
  late final key = TextEditingController(text: now.ownAiKey);
  late final url = TextEditingController(text: now.ownAiUrl);
  late final model = TextEditingController(text: now.raw['ai_model'] ?? '');
  bool busy = false;
  String? problem;

  @override
  void dispose() {
    key.dispose();
    url.dispose();
    model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = ref.read(settingsProvider.notifier);
    final u = url.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(u);
    // По открытому каналу ключ отправлять нельзя, кроме нейросети на этом же компьютере.
    final local = const {'localhost', '127.0.0.1'}.contains(parsed?.host);
    if (u.isNotEmpty && !(parsed!.hasAuthority && (parsed.isScheme('https') || local))) {
      setState(() => problem = tr('Адрес должен начинаться с https://'));
      return;
    }
    final values = {'ai_key': key.text.trim(), 'ai_url': u, 'ai_model': model.text.trim()};
    Future<void> put(Map<String, String?> m) async {
      for (final e in m.entries) {
        await n.set(e.key, (e.value ?? '').isEmpty ? null : e.value);
      }
    }

    setState(() {
      busy = true;
      problem = null;
    });
    final on = now.aiOn;
    await put(values);
    if (values['ai_key']!.isNotEmpty || u.isNotEmpty) {
      await n.set('ai_on', true);
      try {
        await ref.read(aiProvider).check();
      } catch (e) {
        await put({for (final k in values.keys) k: now.raw[k]});
        await n.set('ai_on', on);
        if (mounted) {
          setState(() {
            busy = false;
            problem = errorText(e);
          });
        }
        return;
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Нейросеть')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Бесплатный ключ Gemini выдаёт Google AI Studio: войдите, нажмите «Create API key» и вставьте ключ сюда. На бесплатном тарифе Google может использовать запросы для улучшения своих продуктов.',
              ),
              style: TextStyle(height: 1.5),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => openUrl(context, 'https://aistudio.google.com/apikey'),
              child: Text(tr('Открыть Google AI Studio')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: tr('Ключ'), errorText: problem, errorMaxLines: 4),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr('Другой сервис')),
              children: [
                Text(
                  tr(
                    'Подойдёт любой сервис с интерфейсом chat/completions, в том числе Ollama на этом компьютере.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: url,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: tr('Адрес'), hintText: AppSettings.defaultAiUrl),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: model,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: tr('Модель'), hintText: AppSettings.defaultAiModel),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(
        onPressed: busy ? null : _save,
        child: Text(busy ? tr('Проверяю…') : tr('Проверить и сохранить')),
      ),
    ],
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog(this.b);
  final BackupPreview b;
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  var policy = ConflictPolicy.newest;
  bool settings = false;
  static Map<String, String> get _names => {
    'works': tr('Произведений'),
    'library': tr('Записей на полке'),
    'collections': tr('Коллекций'),
    'channels': tr('Каналов'),
    'subscriptions': tr('Подписок'),
    'anime': tr('Аниме на полке'),
    'progress': tr('Отметок просмотра'),
  };
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Восстановить данные')),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in widget.b.counts.entries)
              Text('${_names[e.key]}: ${e.value}', style: const TextStyle(height: 1.6)),
            if (widget.b.counts.isEmpty) Text(tr('В копии нет записей.')),
            const SizedBox(height: 12),
            Text(tr('Новых произведений: {0}. Повторы не появятся.', [widget.b.newWorks])),
            if (widget.b.conflicts > 0) ...[
              const SizedBox(height: 16),
              Text(tr('Отличаются от ваших: {0}. Что оставить?', [widget.b.conflicts])),
              const SizedBox(height: 8),
              DropdownButtonFormField(
                initialValue: policy,
                items: [
                  DropdownMenuItem(value: ConflictPolicy.newest, child: Text(tr('Более новое'))),
                  DropdownMenuItem(value: ConflictPolicy.keepMine, child: Text(tr('Моё'))),
                  DropdownMenuItem(value: ConflictPolicy.takeFile, child: Text(tr('Из копии'))),
                ],
                onChanged: (v) => policy = v!,
              ),
            ],
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Восстановить и настройки')),
              value: settings,
              onChanged: (v) => setState(() => settings = v!),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(
        onPressed: () => Navigator.pop(context, (policy, settings)),
        child: Text(tr('Восстановить')),
      ),
    ],
  );
}

class _Blocks extends ConsumerWidget {
  const _Blocks();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier);
    final l = orderedBlocks(s.homeOrder);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            tr('Перетащите, чтобы изменить порядок'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Expanded(
          child: ReorderableListView(
            buildDefaultDragHandles: false,
            onReorderItem: (a, b) {
              final x = [...l];
              x.insert(b, x.removeAt(a));
              n.set('home_order', x);
            },
            children: [
              for (final (i, b) in l.indexed)
                ListTile(
                  key: ValueKey(b),
                  leading: ReorderableDragStartListener(
                    index: i,
                    child: const Icon(Icons.drag_indicator_rounded),
                  ),
                  title: Text(homeBlocks[b]!),
                  trailing: Switch(
                    value: !s.homeHidden.contains(b),
                    onChanged: (v) => n.set('home_hidden', [...s.homeHidden.where((x) => x != b), if (!v) b]),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExcludedGenres extends ConsumerWidget {
  const _ExcludedGenres();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), all = ref.watch(genresProvider).value ?? const [];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(tr('Не рекомендовать'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        if (all.isEmpty) Text(tr('Список появится после первой загрузки каталога.')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final g in all)
              FilterChip(
                label: Text(tr(g.name)),
                selected: s.excludedGenres.contains(g.name),
                onSelected: (v) => ref.read(settingsProvider.notifier).set('excluded_genres', [
                  ...s.excludedGenres.where((x) => x != g.name),
                  if (v) g.name,
                ]),
              ),
          ],
        ),
      ],
    );
  }
}

/// Автозапуск Windows: запись в разделе Run текущего пользователя, только по его выбору.
class _Autostart extends StatefulWidget {
  const _Autostart();
  @override
  State<_Autostart> createState() => _AutostartState();
}

class _AutostartState extends State<_Autostart> {
  static const _key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  bool on = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final r = await Process.run(systemExe('reg'), ['query', _key, '/v', 'KoeShelf']);
    if (mounted) setState(() => on = r.exitCode == 0);
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
    title: Text(tr('Запускать вместе с Windows')),
    subtitle: Text(tr('Уведомления приходят, пока KoeShelf открыт')),
    value: on,
    onChanged: (v) => guard(context, () async {
      final r = v
          ? await Process.run(systemExe('reg'), [
              'add',
              _key,
              '/v',
              'KoeShelf',
              '/d',
              '"${Platform.resolvedExecutable}"',
              '/f',
            ])
          : await Process.run(systemExe('reg'), ['delete', _key, '/v', 'KoeShelf', '/f']);
      if (r.exitCode != 0) throw AppError(tr('Windows не разрешила изменить автозапуск.'));
      await _check();
    }),
  );
}
