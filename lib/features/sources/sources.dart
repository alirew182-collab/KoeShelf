import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/errors.dart';
import '../../shared/widgets.dart';
import '../../core/i18n.dart';

/// Сайт, на котором ищем видео. В адресе {q} заменяется запросом.
class WatchSource {
  const WatchSource(
    this.id,
    this.name,
    this.template,
    this.note, {
    this.own = false,
    this.langs = 'ru en',
    this.last,
    this.read = false,
    this.latin = false,
  });

  /// Сайт для чтения, а не для видео; [latin] — названия на нём английские.
  final bool read, latin;

  /// Для каких языков приложения сайт показывается.
  final String langs;
  final String id, name, template, note;
  final bool own;

  /// Последняя открытая страница своего сайта.
  final String? last;

  /// Главная страница: туда попадаем, когда искать нечего.
  String get home => template.contains('{q}') ? Uri.parse(url('')).origin : template;
  String url(String q) => template.replaceAll('{q}', Uri.encodeComponent(q));
}

List<WatchSource> get builtInSources => [
  WatchSource('youtube', 'YouTube', 'https://www.youtube.com/results?search_query={q}', tr('Бесплатно')),
  WatchSource('rutube', 'RuTube', 'https://rutube.ru/search/?query={q}', tr('Бесплатно'), langs: 'ru'),
  WatchSource('vk', tr('VK Видео'), 'https://vkvideo.ru/?q={q}', tr('Бесплатно'), langs: 'ru'),
  WatchSource(
    'ivi',
    tr('Иви'),
    'https://www.ivi.ru/search?ivi_search={q}',
    tr('Часть бесплатно'),
    langs: 'ru',
  ),
  WatchSource(
    'kinopoisk',
    tr('Кинопоиск'),
    'https://www.kinopoisk.ru/index.php?kp_query={q}',
    tr('По подписке'),
    langs: 'ru',
  ),
  WatchSource('okko', 'Okko', 'https://okko.tv/search?query={q}', tr('По подписке'), langs: 'ru'),
  WatchSource(
    'bilibili',
    'Bilibili',
    'https://www.bilibili.tv/en/search-result?q={q}',
    tr('Часть бесплатно'),
  ),
  WatchSource(
    'dzen',
    tr('Дзен'),
    'https://dzen.ru/search?query={q}&type_filter=video',
    tr('Бесплатно'),
    langs: 'ru',
  ),
  WatchSource('kion', 'KION', 'https://kion.ru/search?query={q}', tr('По подписке'), langs: 'ru'),
  WatchSource('premier', 'PREMIER', 'https://premier.one/search?query={q}', tr('По подписке'), langs: 'ru'),
  WatchSource(
    'crunchyroll',
    'Crunchyroll',
    'https://www.crunchyroll.com/${isEn ? '' : 'ru/'}search?q={q}',
    tr('По подписке'),
  ),
  WatchSource(
    'tubi',
    'Tubi',
    'https://tubitv.com/search/{q}',
    tr('Бесплатно, не во всех странах'),
    langs: 'en',
  ),
  WatchSource(
    'retrocrush',
    'RetroCrush',
    'https://www.retrocrush.tv/search?q={q}',
    tr('Бесплатно'),
    langs: 'en',
  ),
  WatchSource('hidive', 'HIDIVE', 'https://www.hidive.com/search?q={q}', tr('По подписке'), langs: 'en'),
  WatchSource('netflix', 'Netflix', 'https://www.netflix.com/search?q={q}', tr('По подписке'), langs: 'en'),
];

/// Где читают: издатели, библиотеки и площадки самих авторов. Другие сайты человек добавляет сам.
List<WatchSource> get readingSites {
  WatchSource site(String id, String name, String url, String note, String langs, {bool latin = false}) =>
      WatchSource(id, name, url, note, langs: langs, read: true, latin: latin);
  final free = tr('Бесплатно'), part = tr('Часть бесплатно');
  final english = isEn ? free : tr('На английском');
  return [
    site(
      'mangaplus',
      'MANGA Plus',
      'https://mangaplus.shueisha.co.jp/search_result?keyword={q}',
      isEn ? free : tr('Бесплатно, часть на русском'),
      'ru en',
      latin: true,
    ),
    site('authortoday', 'Author.Today', 'https://author.today/search?q={q}', part, 'ru'),
    site('litnet', tr('Литнет'), 'https://litnet.com/ru/search?q={q}', part, 'ru'),
    site('acomics', 'Acomics', 'https://acomics.ru/search?keyword={q}', free, 'ru'),
    site('litres', tr('Литрес'), 'https://www.litres.ru/search/?q={q}', part, 'ru'),
    site('yabooks', tr('Яндекс Книги'), 'https://books.yandex.ru/search/all/{q}', tr('По подписке'), 'ru'),
    site('wikisource', tr('Викитека'), 'https://ru.wikisource.org/w/index.php?search={q}', free, 'ru'),
    site(
      'webtoon',
      'WEBTOON',
      'https://www.webtoons.com/en/search?keyword={q}',
      english,
      'ru en',
      latin: true,
    ),
    site(
      'royalroad',
      'Royal Road',
      'https://www.royalroad.com/fictions/search?title={q}',
      english,
      'ru en',
      latin: true,
    ),
    site('tapas', 'Tapas', 'https://tapas.io/search?q={q}', part, 'en', latin: true),
    site('viz', 'VIZ', 'https://www.viz.com/search?search={q}', part, 'en', latin: true),
    site('globalcomix', 'GlobalComix', 'https://globalcomix.com/search?q={q}', part, 'en', latin: true),
    site('wattpad', 'Wattpad', 'https://www.wattpad.com/search/{q}', part, 'en', latin: true),
    site(
      'gutenberg',
      'Project Gutenberg',
      'https://www.gutenberg.org/ebooks/search/?query={q}',
      free,
      'en',
      latin: true,
    ),
    site(
      'standardebooks',
      'Standard Ebooks',
      'https://standardebooks.org/ebooks?query={q}',
      free,
      'en',
      latin: true,
    ),
  ];
}

/// Страница целиком на языке читателя: её переводит сам Google, ключ для этого не нужен.
String googleTranslated(String url, String to) =>
    Uri.https('translate.google.com', '/translate', {'sl': 'auto', 'tl': to, 'u': url}).toString();
bool isGoogleTranslated(String url) {
  final h = Uri.tryParse(url)?.host ?? '';
  return h == 'translate.google.com' || h.endsWith('.translate.goog');
}

/// Поисковики для строки браузера.
Map<String, (String, String)> get searchEngines => {
  'google': ('Google', 'https://www.google.com/search?q={q}'),
  'yandex': (tr('Яндекс'), 'https://ya.ru/search/?text={q}'),
  'duck': ('DuckDuckGo', 'https://duckduckgo.com/?q={q}&kl=${isEn ? 'us-en' : 'ru-ru'}'),
};

/// Весь интернет: сюда идёт запрос из строки адреса и сайты, которых нет в списке.
WatchSource webSource(AppSettings s) {
  final e = searchEngines[s.searchEngine] ?? searchEngines['google']!;
  final safe = s.safeSearch
      ? const {'google': '&safe=active', 'yandex': '&family=yes', 'duck': '&kp=1'}
      : const {};
  return WatchSource(
    'web',
    tr('Интернет'),
    '${e.$2}${safe[s.searchEngine] ?? (searchEngines.containsKey(s.searchEngine) ? '' : safe['google'] ?? '')}',
    tr('Поиск {0}', [e.$1]),
  );
}

List<WatchSource> allSources(AppSettings s) => [
  ...builtInSources.where((x) => x.langs.contains(lang)),
  ...readingSites.where((x) => x.langs.contains(lang)),
  for (final m in s.customSources)
    WatchSource(
      m['url']!,
      m['name']!,
      m['url']!,
      [
        if (m['category'] case final String c when c.isNotEmpty) c else tr('Добавлено вами'),
        if (m['language'] case final String l when l.isNotEmpty) l.toUpperCase(),
      ].join(' · '),
      own: true,
      last: m['last'],
      read: m['read'] == '1',
    ),
  webSource(s),
];

/// Сайты для чтения или для видео. Свой сайт виден в обоих списках, пока его не добавили из чтения.
List<WatchSource> sourcesFor(AppSettings s, {required bool read}) => [
  for (final x in allSources(s))
    if (x.id == 'web' || x.read == read || x.own && read) x,
];

WatchSource currentSource(AppSettings s) =>
    allSources(s).firstWhere((x) => x.id == s.watchSource, orElse: () => builtInSources.first);

String _site(String url) {
  final p = (Uri.tryParse(url)?.host ?? '').split('.');
  if (p.length < 2) return '';
  // com.ua и co.uk — общие окончания, а не сайты.
  const common = {'com', 'co', 'net', 'org', 'edu', 'gov', 'ac'};
  final n = p.length > 2 && p.last.length == 2 && common.contains(p[p.length - 2]) ? 3 : 2;
  return p.sublist(p.length - n).join('.');
}

/// Известный сайт, которому принадлежит адрес.
WatchSource? sourceOf(String url, List<WatchSource> all) {
  final site = _site(url);
  String host(String u) =>
      (Uri.tryParse(u)?.host ?? '').replaceFirst(RegExp(r'^(www|m)\.'), '').replaceFirst('.m.', '.');
  // У площадок для чтения сравнивается полное имя: books.yandex.ru — это ещё не весь Яндекс.
  return site.isEmpty
      ? null
      : all.where((x) => x.read && !x.own ? host(x.home) == host(url) : _site(x.home) == site).firstOrNull;
}

/// Проверяет адрес своего сайта. Достаточно «site.ru»: защищённый адрес подставится сам.
String checkTemplate(String raw) {
  final short = raw.trim();
  final t = short.contains('://') ? short : 'https://$short';
  final u = Uri.tryParse(t.replaceAll('{q}', 'x'));
  if (u == null || !(u.isScheme('https') || u.isScheme('http')) || !u.host.contains('.')) {
    throw AppError(tr('Это не похоже на адрес сайта. Пример: site.ru'));
  }
  return t;
}

Future<void> addSource(BuildContext context, WidgetRef ref, {bool read = false}) async {
  final url = await askText(
    context,
    tr('Свой сайт'),
    hint: isEn ? 'site.com' : 'site.ru',
    help: tr(
      'Напишите адрес любого сайта. Чтобы искать прямо на нём, вставьте адрес его страницы поиска и замените запрос на {q}: site.ru/search?q={q}',
    ),
    action: tr('Добавить'),
  );
  if (url == null || url.isEmpty || !context.mounted) return;
  await guard(context, () => saveSource(ref, url, read: read));
}

/// Добавляет сайт в список. Тот же адрес второй раз не появится.
Future<void> saveSource(WidgetRef ref, String url, {bool read = false}) async {
  final t = checkTemplate(url), s = ref.read(settingsProvider);
  final name = Uri.parse(t.replaceAll('{q}', 'x')).host.replaceFirst('www.', '');
  final was = s.customSources.where((m) => m['url'] == t).firstOrNull;
  await ref
      .read(settingsProvider.notifier)
      .set(
        'custom_sources',
        jsonEncode([
          ...s.customSources.where((m) => m['url'] != t),
          {'name': name, 'url': t, ...?was, if (read) 'read': '1'},
        ]),
      );
}

/// Меняет поля своего сайта: имя, раздел, язык, последнюю страницу.
Future<void> updateSource(WidgetRef ref, String url, Map<String, String> v) async {
  final s = ref.read(settingsProvider);
  await ref
      .read(settingsProvider.notifier)
      .set(
        'custom_sources',
        jsonEncode([
          for (final m in s.customSources) m['url'] == url ? {...m, ...v} : m,
        ]),
      );
}

Future<void> editSource(BuildContext context, WidgetRef ref, WatchSource x) async {
  final m = ref.read(settingsProvider).customSources.firstWhere((m) => m['url'] == x.id);
  final name = TextEditingController(text: m['name']), category = TextEditingController(text: m['category']);
  var language = m['language'] ?? '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, redraw) => AlertDialog(
        title: Text(tr('Мой сайт')),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: tr('Название')),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: category,
                decoration: InputDecoration(labelText: tr('Раздел'), hintText: tr('Манга, аниме, ранобэ…')),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: language,
                decoration: InputDecoration(labelText: tr('Язык сайта')),
                items: [
                  DropdownMenuItem(value: '', child: Text(tr('Не указан'))),
                  DropdownMenuItem(value: 'ru', child: Text(tr('Русский'))),
                  DropdownMenuItem(value: 'en', child: Text(tr('Английский'))),
                ],
                onChanged: (v) => redraw(() => language = v ?? ''),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Отмена'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Сохранить'))),
        ],
      ),
    ),
  );
  if (ok ?? false) {
    await updateSource(ref, x.id, {
      if (name.text.trim().isNotEmpty) 'name': name.text.trim(),
      'category': category.text.trim(),
      'language': language,
    });
  }
}

Future<void> removeSource(BuildContext context, WidgetRef ref, WatchSource x) async {
  final n = ref.read(settingsProvider.notifier), before = ref.read(settingsProvider).customSources;
  await n.set('custom_sources', jsonEncode([...before.where((m) => m['url'] != x.id)]));
  if (context.mounted) {
    toast(
      context,
      tr('Сайт «{0}» убран.', [x.name]),
      undo: () => n.set('custom_sources', jsonEncode(before)),
    );
  }
}

/// Адрес из строки браузера: ссылка, имя сайта или обычный запрос.
String addressFrom(String text, WatchSource source) {
  final t = text.trim();
  if (RegExp(r'^https?://\S+$').hasMatch(t)) return t;
  if (RegExp(r'^[^\s/]+\.[^\s/.]{2,}(/\S*)?$').hasMatch(t)) return 'https://$t';
  return source.url(t);
}

/// Открывает сайт внутри приложения. [anime] и [work] позволяют сохранить найденное видео.
void openSource(
  BuildContext context, {
  required String query,
  String? source,
  String? url,
  String? anime,
  int? work,
  bool read = false,
}) => context.push(
  Uri(
    path: '/web',
    queryParameters: {
      'q': query,
      'source': ?source,
      'url': ?url,
      'anime': ?anime,
      if (work != null) 'work': '$work',
      if (read) 'read': '1',
    },
  ).toString(),
);

/// Поиск на YouTube во встроенном браузере: ключ для него не нужен. [channels] показывает только каналы.
void openYoutube(BuildContext context, String query, {int? work, bool channels = false}) => openSource(
  context,
  query: query,
  source: 'youtube',
  work: work,
  url: channels
      ? Uri.https('www.youtube.com', '/results', {'search_query': query, 'sp': 'EgIQAg=='}).toString()
      : null,
);

/// Выбор сайта. Нажатие запоминает выбор; [onOpen] сразу открывает.
class SourceChips extends ConsumerWidget {
  const SourceChips({super.key, this.onOpen, this.read = false});
  final bool read;
  final void Function(WatchSource s)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), now = currentSource(s);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final x in sourcesFor(s, read: read))
          InputChip(
            label: Text(x.name),
            tooltip: x.note,
            showCheckmark: false,
            selected: onOpen == null && x.id == now.id,
            onPressed: () {
              if (!read) ref.read(settingsProvider.notifier).set('watch_source', x.id);
              onOpen?.call(x);
            },
            onDeleted: x.own ? () => removeSource(context, ref, x) : null,
            deleteButtonTooltipMessage: tr('Убрать сайт'),
          ),
        ActionChip(
          avatar: const Icon(Icons.add_rounded, size: 18),
          label: Text(tr('Свой сайт')),
          onPressed: () => addSource(context, ref, read: read),
        ),
      ],
    );
  }
}
