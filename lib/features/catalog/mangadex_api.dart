import 'package:dio/dio.dart';

import '../../core/network/http.dart';
import 'remote_work.dart';

typedef MdxChapter = ({
  String id,
  String? number,
  String? volume,
  String? title,
  String? team,
  int pages,
  String? externalUrl,
  DateTime? publishedAt,
});

/// Запасной каталог: используется, когда Shikimori ничего не нашёл.
class MangaDexApi {
  MangaDexApi(this._dio);
  final Dio _dio;
  final _throttle = Throttle(const Duration(milliseconds: 300));

  /// Теги MangaDex на русском. Остальные теги не показываются, чтобы не смешивать языки.
  static const tagsRu = {
    'Action': 'Экшен',
    'Adventure': 'Приключения',
    'Comedy': 'Комедия',
    'Drama': 'Драма', //
    'Fantasy': 'Фэнтези',
    'Isekai': 'Исэкай',
    'Martial Arts': 'Боевые искусства',
    'Reincarnation': 'Реинкарнация', 'Mystery': 'Тайна', 'Sci-Fi': 'Фантастика',
    'Sports': 'Спорт',
    'Magic': 'Магия',
    'School Life': 'Школа',
    'Romance': 'Романтика',
    'Horror': 'Ужасы',
    'Psychological': 'Психологическое',
    'Historical': 'Исторический',
    'Supernatural': 'Сверхъестественное', 'Slice of Life': 'Повседневность',
    'Time Travel': 'Путешествие во времени',
    'Wuxia': 'Мурим',
    'Survival': 'Выживание',
    'Video Games': 'Видеоигры',
    'Monsters': 'Монстры',
    'Military': 'Военное',
    'Tragedy': 'Трагедия',
  };

  Future<List<RemoteWork>> search(String text, {int limit = 6, CancelToken? cancel}) =>
      _throttle.run(() async {
        final r = await _dio.get<Map<String, dynamic>>(
          'https://api.mangadex.org/manga',
          queryParameters: {
            'title': text,
            'limit': limit,
            'includes[]': ['cover_art', 'author', 'artist'],
            'contentRating[]': ['safe', 'suggestive'],
          },
          options: Options(listFormat: ListFormat.multi),
          cancelToken: cancel,
        );
        return [for (final m in (r.data?['data'] as List? ?? const [])) parse(m as Map<String, dynamic>)];
      });

  /// Все главы на одном языке, по порядку.
  Future<List<MdxChapter>> feed(String manga, String language) async {
    final out = <MdxChapter>[];
    for (var offset = 0; offset < 5000; offset += 500) {
      final r = await _throttle.run(
        () => _dio.get<Map<String, dynamic>>(
          'https://api.mangadex.org/manga/$manga/feed',
          queryParameters: {
            'limit': 500,
            'offset': offset,
            'translatedLanguage[]': [language],
            'order[chapter]': 'asc',
            'includes[]': ['scanlation_group'],
            'contentRating[]': ['safe', 'suggestive'],
          },
          options: Options(listFormat: ListFormat.multi),
        ),
      );
      final l = r.data?['data'] as List? ?? const [];
      out.addAll(l.map((c) => parseChapter(c as Map<String, dynamic>)));
      if (offset + l.length >= (r.data?['total'] as int? ?? 0) || l.isEmpty) break;
    }
    return out;
  }

  /// Глава и её произведение — по ссылке или из комнаты.
  Future<({MdxChapter chapter, String language, RemoteWork work})> chapter(String id) async {
    final c = await _throttle.run(
      () => _dio.get<Map<String, dynamic>>(
        'https://api.mangadex.org/chapter/$id',
        queryParameters: {
          'includes[]': ['scanlation_group'],
        },
        options: Options(listFormat: ListFormat.multi),
      ),
    );
    final d = c.data!['data'] as Map<String, dynamic>;
    final manga = (d['relationships'] as List).firstWhere((r) => (r as Map)['type'] == 'manga') as Map;
    final m = await _throttle.run(
      () => _dio.get<Map<String, dynamic>>(
        'https://api.mangadex.org/manga/${manga['id']}',
        queryParameters: {
          'includes[]': ['cover_art', 'author', 'artist'],
        },
        options: Options(listFormat: ListFormat.multi),
      ),
    );
    return (
      chapter: parseChapter(d),
      language: (d['attributes'] as Map)['translatedLanguage'] as String,
      work: parse(m.data!['data'] as Map<String, dynamic>),
    );
  }

  static MdxChapter parseChapter(Map<String, dynamic> c) {
    final a = c['attributes'] as Map<String, dynamic>;
    final teams = [
      for (final r in c['relationships'] as List? ?? const [])
        if ((r as Map)['type'] == 'scanlation_group')
          if ((r['attributes'] as Map?)?['name'] case final String n) n,
    ];
    String? s(String k) {
      final v = (a[k] as String?)?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    return (
      id: c['id'] as String,
      number: s('chapter'),
      volume: s('volume'),
      title: s('title'),
      team: teams.isEmpty ? null : teams.join(', '),
      pages: a['pages'] as int? ?? 0,
      externalUrl: s('externalUrl'),
      publishedAt: DateTime.tryParse(s('publishAt') ?? ''),
    );
  }

  /// Адреса страниц. Действуют 15 минут, поэтому не сохраняются. [saver] — сжатые картинки.
  Future<List<String>> pages(String chapter, {bool saver = false}) => _throttle.run(() async {
    final r = await _dio.get<Map<String, dynamic>>('https://api.mangadex.org/at-home/server/$chapter');
    final d = r.data!, c = d['chapter'] as Map;
    final files = (c[saver ? 'dataSaver' : 'data'] as List? ?? const []).cast<String>();
    return [for (final f in files) '${d['baseUrl']}/${saver ? 'data-saver' : 'data'}/${c['hash']}/$f'];
  });

  /// Сеть MangaDex@Home просит сообщать, как загрузилась каждая картинка. Ошибка отчёта чтению не мешает.
  Future<void> report(String url, {required bool ok, bool cached = false, int bytes = 0, int ms = 0}) async {
    if (url.contains('mangadex.org')) return;
    try {
      await _dio.post<void>(
        'https://api.mangadex.network/report',
        data: {'url': url, 'success': ok, 'cached': cached, 'bytes': bytes, 'duration': ms},
      );
    } catch (_) {}
  }

  static RemoteWork parse(Map<String, dynamic> m) {
    final a = m['attributes'] as Map<String, dynamic>;
    // Пустые словари сервер отдаёт как [].
    Map<String, dynamic> map(Object? o) => o is Map<String, dynamic> ? o : const {};
    final alts = [for (final t in a['altTitles'] as List? ?? const []) ...map(t).entries];
    String? alt(String l) => alts.where((e) => e.key == l).firstOrNull?.value as String?;
    final title = map(a['title']).values.first as String;
    final lang = a['originalLanguage'] as String? ?? 'ja';
    final ru = map(a['title'])['ru'] as String? ?? alt('ru');
    final desc = map(a['description']);
    final links = map(a['links']);
    final rel = (m['relationships'] as List? ?? const []).cast<Map<String, dynamic>>();
    String? person(String type) =>
        map(rel.where((e) => e['type'] == type).firstOrNull?['attributes'])['name'] as String?;
    final file = map(rel.where((e) => e['type'] == 'cover_art').firstOrNull?['attributes'])['fileName'];
    final id = m['id'] as String;
    return RemoteWork(
      source: 'mangadex',
      externalId: id,
      malId: links['mal'] as String?,
      url: 'https://mangadex.org/title/$id',
      title: ru ?? title,
      titleRu: ru,
      titleEn: map(a['title'])['en'] as String? ?? alt('en') ?? title,
      titleOriginal: alt(lang),
      synonyms: [
        title,
        for (final e in alts)
          if (const {'ru', 'en'}.contains(e.key)) e.value as String,
      ],
      kind: switch (lang) {
        'ko' => 'manhwa',
        'zh' || 'zh-hk' => 'manhua',
        'ja' => 'manga',
        _ => 'comic',
      },
      status: switch (a['status']) {
        'ongoing' => 'ongoing',
        'completed' => 'released',
        'hiatus' => 'paused',
        'cancelled' => 'discontinued',
        _ => null,
      },
      year: a['year'] as int?,
      author: person('author'),
      artist: person('artist'),
      coverUrl: file == null ? null : 'https://uploads.mangadex.org/covers/$id/$file.512.jpg',
      description: desc['ru'] as String?,
      descriptionEn: (desc['en'] as String?)?.split('\n---').first.trim(),
      genres: [
        for (final t in a['tags'] as List? ?? const [])
          if (tagsRu[map(map(map(t)['attributes'])['name'])['en']] case final String n)
            (name: n, kind: 'genre', shikimoriId: null),
      ],
      links: [
        if (links['engtl'] case final String u) ?readingLink('official_site', u),
        (name: 'MangaDex', url: 'https://mangadex.org/title/$id', language: null, type: 'catalog'),
      ],
    );
  }
}
