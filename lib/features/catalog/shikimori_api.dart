import 'package:dio/dio.dart';

import '../../core/errors.dart';
import '../../core/network/http.dart';
import '../youtube/youtube_api.dart';
import 'remote_work.dart';
import '../../core/i18n.dart';

/// Официальный GraphQL API Shikimori: русские названия, описания, жанры, ссылки.
/// Лимит сервиса — 5 запросов в секунду и 90 в минуту.
class ShikimoriApi {
  ShikimoriApi(this._dio, {Duration interval = const Duration(milliseconds: 700)})
    : _throttle = Throttle(interval);
  final Dio _dio;
  final Throttle _throttle;
  static const base = 'https://shikimori.io';

  static const _fields =
      'id malId name russian licenseNameRu english japanese synonyms kind score status chapters '
      'airedOn{year} url poster{mainUrl originalUrl} genres{id name russian kind} '
      'personRoles{rolesRu person{name russian}} externalLinks{kind url} description '
      'related{relationKind anime{$_animeFields}}';
  static const _animeFields =
      'id name english russian kind status episodes episodesAired nextEpisodeAt score rating airedOn{year} poster{mainUrl originalUrl}';

  /// GraphQL сообщает об ошибке с кодом 200. Пустой список вместо неё значил бы «произведения нет».
  static Map<dynamic, dynamic>? _data(Map<String, dynamic>? r) {
    final e = r?['errors'];
    final d = r?['data'] as Map?;
    if (e is List && e.isNotEmpty && (d == null || d.values.every((v) => v == null))) {
      throw AppError(tr('Каталог Shikimori ответил ошибкой. Попробуйте позже.'));
    }
    return d;
  }

  Future<List<RemoteWork>> _query(
    String args,
    Map<String, dynamic> vars,
    String decl, {
    int? rankFrom,
    CancelToken? cancel,
  }) => _throttle.run(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '$base/api/graphql',
      data: {'query': 'query${decl.isEmpty ? '' : '($decl)'}{mangas($args){$_fields}}', 'variables': vars},
      cancelToken: cancel,
    );
    final list = _data(r.data)?['mangas'] as List? ?? const [];
    return [
      for (final (i, m) in list.indexed)
        parse(m as Map<String, dynamic>, rank: rankFrom == null ? null : rankFrom + i),
    ];
  });

  Future<List<RemoteWork>> search(String text, {int limit = 8, CancelToken? cancel}) => _query(
    r'search:$s,limit:$l,censored:true',
    {'s': text, 'l': limit},
    r'$s:String,$l:PositiveInt',
    cancel: cancel,
  );

  Future<RemoteWork?> byId(String id) async =>
      (await _query(r'ids:$i,limit:1', {'i': id}, r'$i:String')).firstOrNull;

  /// Каталог аниме. Ничего не сохраняется: страница берётся из интернета, когда её открыли.
  Future<List<RemoteAnime>> animes({
    int page = 1,
    String order = 'popularity',
    String? kind,
    String? status,
    String? search,
    bool mild = false,
    CancelToken? cancel,
  }) => _throttle.run(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '$base/api/graphql',
      data: {
        'query':
            r'query($p:PositiveInt,$k:AnimeKindString,$st:AnimeStatusString,$s:String,$r:RatingString)'
            '{animes(page:\$p,limit:$pageSize,order:$order,kind:\$k,status:\$st,search:\$s,rating:\$r,censored:true)'
            '{$_animeFields}}',
        'variables': {'p': page, 'k': ?kind, 'st': ?status, 's': ?search, if (mild) 'r': '!r,!r_plus,!rx'},
      },
      cancelToken: cancel,
    );
    return [
      for (final m in (_data(r.data)?['animes'] as List?) ?? const []) ?parseAnime(m as Map<String, dynamic>),
    ];
  });

  /// Видео и площадки для просмотра аниме.
  Future<AnimeDetails?> anime(String id) => _throttle.run(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '$base/api/graphql',
      data: {
        'query':
            r'query($i:String){animes(ids:$i,limit:1){'
            '$_animeFields description videos{name kind url} externalLinks{kind url} '
            'related{relationKind anime{$_animeFields}}}}',
        'variables': {'i': id},
      },
    );
    final m = ((_data(r.data)?['animes'] as List?) ?? const []).firstOrNull;
    return m == null ? null : AnimeDetails.parse(m as Map<String, dynamic>);
  });

  /// До 50 карточек одним запросом: дешевле, чем обновлять по одной.
  Future<List<RemoteWork>> byIds(List<String> ids) => ids.isEmpty
      ? Future.value(const [])
      : _query(r'ids:$i,limit:$l', {
          'i': ids.take(50).join(','),
          'l': ids.length.clamp(1, 50),
        }, r'$i:String,$l:PositiveInt');

  static const pageSize = 30;

  /// Страница каталога. [order]: popularity, ranked, name, aired_on, id_desc.
  Future<List<RemoteWork>> browse({
    int page = 1,
    String order = 'popularity',
    String? kind,
    String? status,
    String? season,
    Iterable<String> genres = const [],
    Iterable<String> excluded = const [],
  }) {
    final g = [...genres, ...excluded.map((e) => '!$e')].join(',');
    final plain = kind == null && status == null && season == null && g.isEmpty;
    return _query(
      [
        'page:$page,limit:$pageSize,order:$order,censored:true',
        if (kind != null) r'kind:$k',
        if (status != null) r'status:$st',
        if (season != null) r'season:$se',
        if (g.isNotEmpty) r'genre:$g',
      ].join(','),
      {'k': ?kind, 'st': ?status, 'se': ?season, if (g.isNotEmpty) 'g': g},
      [
        if (kind != null) r'$k:MangaKindString',
        if (status != null) r'$st:MangaStatusString',
        if (season != null) r'$se:SeasonString',
        if (g.isNotEmpty) r'$g:String',
      ].join(','),
      // Место в общем рейтинге известно только без фильтров.
      rankFrom: order == 'popularity' && plain ? (page - 1) * pageSize + 1 : null,
    );
  }

  /// Описания Shikimori содержат BB-коды вида [character=1]Имя[/character].
  static String? cleanText(String? s) {
    if (s == null) return null;
    final t = s
        .replaceAll(RegExp(r'\[\[|\]\]'), '')
        .replaceAll(RegExp(r'\[/?[a-z_]+(?:=[^\]]*)?\]', caseSensitive: false), '')
        .replaceAll('\r', '')
        .trim();
    return t.isEmpty ? null : t;
  }

  /// Рейтинг, который каталог указывает сам. Нет его — возраст неизвестен, придумывать нельзя.
  static const _ages = {'g': 0, 'pg': 6, 'pg_13': 13, 'r': 17, 'r_plus': 17, 'rx': 18};

  /// Клипы, ролики и рекламу аниме-версией не считаем.
  static RemoteAnime? parseAnime(Map<String, dynamic> m) {
    if (!animeKindLabels.containsKey(m['kind'])) return null;
    int? n(String k) => m[k] == 0 ? null : m[k] as int?;
    final ru = (m['russian'] as String?)?.trim(), en = (m['english'] as String?)?.trim();
    return (
      id: m['id'].toString(),
      title: ru == null || ru.isEmpty ? m['name'] as String : ru,
      // «Attack on Titan», а не «Shingeki no Kyojin»: так его знает англоязычный зритель.
      name: en == null || en.isEmpty ? m['name'] as String? : en,
      kind: m['kind'] as String?,
      age: _ages[m['rating']],
      status: m['status'] as String?,
      episodes: n('episodes'),
      aired: n('episodesAired'),
      nextAt: DateTime.tryParse(m['nextEpisodeAt'] as String? ?? ''),
      year: (m['airedOn'] as Map?)?['year'] as int?,
      coverUrl: (m['poster'] as Map?)?['mainUrl'] as String?,
      posterUrl: (m['poster'] as Map?)?['originalUrl'] as String?,
      score: switch (m['score']) {
        final num n when n > 0 => n.toDouble(),
        _ => null,
      },
    );
  }

  static RemoteWork parse(Map<String, dynamic> m, {int? rank}) {
    String? people(List<String> roles) {
      final names = [
        for (final r in (m['personRoles'] as List? ?? const []).cast<Map<String, dynamic>>())
          if ((r['rolesRu'] as List).any(roles.contains))
            ((r['person'] as Map)['russian'] ?? (r['person'] as Map)['name']) as String,
      ];
      return names.isEmpty ? null : names.toSet().take(3).join(', ');
    }

    String? s(String k) {
      final v = (m[k] as String?)?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    final poster = m['poster'] as Map?;
    final chapters = m['chapters'] as int?;
    final score = (m['score'] as num?)?.toDouble();
    return RemoteWork(
      source: 'shikimori',
      externalId: m['id'].toString(),
      malId: m['malId']?.toString(),
      url: s('url'),
      title: s('russian') ?? s('name')!,
      titleRu: s('russian'),
      titleEn: s('english') ?? s('name'),
      titleOriginal: s('japanese'),
      synonyms: [
        s('name')!,
        ...?s('licenseNameRu')?.split('|').map((e) => e.trim()),
        ...(m['synonyms'] as List? ?? const []).cast<String>(),
      ],
      kind: s('kind') ?? 'manga',
      status: s('status'),
      year: (m['airedOn'] as Map?)?['year'] as int?,
      author: people(['Сюжет', 'Сюжет и иллюстрации', 'Автор оригинала']),
      artist: people(['Рисовка', 'Сюжет и иллюстрации', 'Иллюстрации']),
      coverUrl: (poster?['mainUrl'] ?? poster?['originalUrl']) as String?,
      description: cleanText(s('description')),
      score: score == null || score == 0 ? null : score,
      chapters: chapters == 0 ? null : chapters,
      popularityRank: rank,
      genres: [
        for (final g in (m['genres'] as List? ?? const []).cast<Map<String, dynamic>>())
          (
            name: (g['russian'] ?? g['name']) as String,
            kind: g['kind'] == 'genre' ? 'genre' : 'tag',
            shikimoriId: g['id'].toString(),
          ),
      ],
      anime: [
        for (final r in (m['related'] as List? ?? const []).cast<Map<String, dynamic>>())
          if (r['relationKind'] == 'adaptation' && r['anime'] != null)
            ?parseAnime(r['anime'] as Map<String, dynamic>),
      ],
      links: [
        for (final l in (m['externalLinks'] as List? ?? const []).cast<Map<String, dynamic>>())
          ?readingLink(l['kind'] as String, l['url'] as String),
      ],
    );
  }
}

class AnimeDetails {
  const AnimeDetails(this.anime, this.description, this.videos, this.services, this.seasons);

  /// Предыдущие и следующие сезоны, фильмы и спецвыпуски.
  final List<RemoteAnime> seasons;
  final RemoteAnime anime;
  final String? description;
  final List<({String id, String title, String kind})> videos;
  final List<({String name, String url})> services;

  static Map<String, String> get _videoKinds => {
    'episode_preview': tr('Отрывок серии'),
    'pv': tr('Трейлер'),
    'character_trailer': tr('Трейлер'),
    'clip': tr('Клип'),
    'op': tr('Опенинг'),
    'ed': tr('Эндинг'),
  };

  static Map<String, String> get _services => {
    'kinopoisk_hd': tr('Кинопоиск'),
    'ivi': tr('Иви'),
    'okko': 'Okko',
    'wink': 'Wink',
    'amediateka': tr('Амедиатека'),
    'crunchyroll': 'Crunchyroll',
    'netflix': 'Netflix',
    'amazon': 'Prime Video',
    'hidive': 'HIDIVE',
    'hulu': 'Hulu',
    'youtube': tr('Официальный YouTube'),
  };

  AnimeDetails withDescription(String? text) => AnimeDetails(anime, text, videos, services, seasons);

  static AnimeDetails? parse(Map<String, dynamic> m) {
    final a = ShikimoriApi.parseAnime(m);
    if (a == null) return null;
    final order = _videoKinds.keys.toList();
    final seen = <String>{};
    final videos = [
      for (final v in (m['videos'] as List? ?? const []).cast<Map<String, dynamic>>())
        if (YtRef.parse(v['url'] as String? ?? '') case YtVideoId(:final id)
            when order.contains(v['kind']) && seen.add(id))
          (id: id, title: (v['name'] as String?)?.trim() ?? '', kind: v['kind'] as String),
    ]..sort((x, y) => order.indexOf(x.kind).compareTo(order.indexOf(y.kind)));
    return AnimeDetails(
      a,
      ShikimoriApi.cleanText(m['description'] as String?),
      [
        for (final v in videos)
          (id: v.id, title: v.title.isEmpty ? _videoKinds[v.kind]! : v.title, kind: _videoKinds[v.kind]!),
      ],
      [
        for (final l in (m['externalLinks'] as List? ?? const []).cast<Map<String, dynamic>>())
          if (_services[l['kind']] case final String n
              when Uri.tryParse(l['url'] as String)?.isScheme('https') ?? false)
            (name: n, url: l['url'] as String),
      ],
      [
        for (final r in (m['related'] as List? ?? const []).cast<Map<String, dynamic>>())
          if (const {'sequel', 'prequel', 'side_story', 'parent_story'}.contains(r['relationKind']) &&
              r['anime'] != null)
            ?ShikimoriApi.parseAnime(r['anime'] as Map<String, dynamic>),
      ]..sort((x, y) => (x.year ?? 9999).compareTo(y.year ?? 9999)),
    );
  }
}
