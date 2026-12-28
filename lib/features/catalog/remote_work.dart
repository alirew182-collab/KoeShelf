import 'package:intl/intl.dart';

import '../../core/i18n.dart';

/// Произведение, полученное из внешнего каталога.
class RemoteWork {
  const RemoteWork({
    required this.source,
    required this.externalId,
    required this.title,
    this.titleRu,
    this.titleEn,
    this.titleOriginal,
    this.synonyms = const [],
    this.kind = 'manga',
    this.status,
    this.year,
    this.author,
    this.artist,
    this.coverUrl,
    this.description,
    this.descriptionEn,
    this.score,
    this.chapters,
    this.popularityRank,
    this.malId,
    this.url,
    this.genres = const [],
    this.links = const [],
    this.anime = const [],
  });
  final List<RemoteAnime> anime;
  final String source, externalId, title, kind;
  final String? titleRu, titleEn, titleOriginal, status, author, artist, coverUrl, description, descriptionEn;
  final String? malId, url;
  final List<String> synonyms;
  final int? year, chapters, popularityRank;
  final double? score;
  final List<({String name, String kind, String? shikimoriId})> genres;
  final List<({String name, String url, String? language, String type})> links;
}

/// Название аниме на языке приложения.
extension AnimeText on RemoteAnime {
  String get label => isEn ? name ?? title : title;
}

typedef RemoteAnime = ({
  String id,
  String title,
  String? name,
  int? age,
  String? kind,
  String? status,
  int? episodes,
  int? aired,
  DateTime? nextAt,
  int? year,
  String? coverUrl,
  String? posterUrl,
  double? score,
});

Map<String, String> get animeKindLabels => {
  'tv': tr('Сериал'),
  'movie': tr('Фильм'),
  'ova': 'OVA',
  'ona': 'ONA',
  'special': tr('Спецвыпуск'),
  'tv_special': tr('Спецвыпуск'),
};

/// «Выходит · вышло 5 из 12 серий» или «Завершено · 12 серий».
String animeProgress({String? status, int? episodes, int? aired, DateTime? nextAt}) => [
  ?workStatusLabels[status],
  if (status == 'ongoing' && aired != null)
    tr('вышло {0}{1}', [
      aired,
      episodes == null ? '' : tr(' из {0}', [episodes]),
    ])
  else if (episodes != null)
    plural(episodes, 'серия', 'серии', 'серий'),
  if (status == 'ongoing' && nextAt != null && nextAt.isAfter(DateTime.now()))
    tr('следующая {0}', [DateFormat('d MMMM', lang).format(nextAt.toLocal())]),
].join(' · ');

Map<String, String> get kindLabels => {
  'manga': tr('Манга'),
  'manhwa': tr('Манхва'),
  'manhua': tr('Маньхуа'),
  'comic': tr('Комикс'),
  'one_shot': tr('Ваншот'),
  'doujin': tr('Додзинси'),
  'light_novel': tr('Ранобэ'),
  'novel': tr('Новелла'),
};
Map<String, String> get kindCountry => {
  'manga': tr('Япония'),
  'manhwa': tr('Корея'),
  'manhua': tr('Китай'),
  'one_shot': tr('Япония'),
  'doujin': tr('Япония'),
  'light_novel': tr('Япония'),
};
Map<String, String> get workStatusLabels => {
  'ongoing': tr('Выходит'),
  'released': tr('Завершено'),
  'paused': tr('Приостановлено'),
  'discontinued': tr('Прекращено'),
  'anons': tr('Анонс'),
};

/// Русскоязычные сайты, на которые ссылается Shikimori.
const _sites = {
  'remanga': 'Remanga',
  'mangalib': 'MangaLib',
  'readmanga': 'ReadManga',
  'mangaovh': 'Manga OVH',
  'novel_tl': 'Novel.tl',
  'ruranobe': 'РуРанобэ',
  'senkuro': 'Senkuro',
  'mangachan': 'Манга-тян',
  'mangahub': 'MangaHub',
  'ranobelib': 'RanobeLib',
  'ranobehub': 'RanobeHub',
  'rulate': 'Rulate',
};
const _siteHosts = {
  'remanga.org': 'Remanga',
  'mangalib.me': 'MangaLib',
  'ranobelib.me': 'RanobeLib',
  'readmanga': 'ReadManga',
  'mintmanga': 'MintManga',
  'desu.': 'Desu',
  'ranobehub.org': 'RanobeHub',
  'rulate.ru': 'Rulate',
  'mangahub': 'MangaHub',
  'webtoons.com': 'WEBTOON',
  'comic.naver.com': 'Naver Webtoon',
  'series.naver.com': 'Naver Series',
  'kakao.com': 'Kakao',
  'mangaplus': 'MANGA Plus',
  'bookwalker': 'BookWalker',
};

/// Превращает внешнюю ссылку в источник чтения; null — это не место для чтения.
({String name, String url, String? language, String type})? readingLink(String kind, String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) return null;
  final host = uri.host.replaceFirst('www.', '');
  final byHost = _siteHosts.entries.where((e) => host.contains(e.key)).firstOrNull?.value;
  if (_sites.containsKey(kind)) {
    return (name: _sites[kind]!, url: url, language: 'ru', type: 'catalog');
  }
  if (kind == 'official_site') {
    final lang = host.endsWith('.ru') || uri.path.startsWith('/ru')
        ? 'ru'
        : host.contains('naver') || host.contains('kakao') || host.endsWith('.kr')
        ? 'ko'
        : uri.path.startsWith('/en')
        ? 'en'
        : null;
    return (name: byHost ?? host, url: url, language: lang, type: 'official');
  }
  const ru = {
    'Remanga',
    'MangaLib',
    'RanobeLib',
    'ReadManga',
    'MintManga',
    'Desu',
    'RanobeHub',
    'Rulate',
    'MangaHub',
  };
  if (byHost != null && ru.contains(byHost)) {
    return (name: byHost, url: url, language: 'ru', type: 'catalog');
  }
  return null;
}
