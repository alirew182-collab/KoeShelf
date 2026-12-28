import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

import '../../app/settings.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';

class YtChannel {
  const YtChannel({
    required this.id,
    required this.title,
    this.handle,
    this.avatarUrl,
    this.description,
    this.uploads,
    this.subscribers,
  });
  final String id, title;
  final String? handle, avatarUrl, description, uploads;
  final int? subscribers;
}

class YtVideo {
  const YtVideo({
    required this.id,
    required this.channelId,
    required this.title,
    this.channelTitle = '',
    this.description,
    this.thumbnail,
    this.publishedAt,
    this.durationSec,
    this.views,
    this.embeddable = true,
  });
  final String id, channelId, title, channelTitle;
  final String? description, thumbnail;
  final DateTime? publishedAt;
  final int? durationSec, views;
  final bool embeddable;
}

/// Ссылка на канал или видео, введённая пользователем.
sealed class YtRef {
  static YtRef? parse(String input) {
    final s = input.trim();
    if (RegExp(r'^UC[\w-]{22}$').hasMatch(s)) return YtChannelId(s);
    if (RegExp(r'^@[\w.\-·\p{L}]{2,}$', unicode: true).hasMatch(s)) return YtHandle(s);
    final u = Uri.tryParse(s.contains('://') ? s : 'https://$s');
    if (u == null) return null;
    final host = u.host.replaceFirst(RegExp(r'^(www|m|music)\.'), '');
    final p = u.pathSegments.where((e) => e.isNotEmpty).toList();
    final vid = RegExp(r'^[\w-]{11}$');
    if (host == 'youtu.be' && p.isNotEmpty && vid.hasMatch(p[0])) return YtVideoId(p[0]);
    if (host != 'youtube.com' || p.isEmpty) return null;
    if (p[0].startsWith('@')) return YtHandle(p[0]);
    if (p[0] == 'channel' && p.length > 1) return parse(p[1]);
    if ({'c', 'user'}.contains(p[0]) && p.length > 1) return YtHandle('@${p[1]}');
    final v = p[0] == 'watch'
        ? u.queryParameters['v']
        : {'shorts', 'live', 'embed'}.contains(p[0]) && p.length > 1
        ? p[1]
        : null;
    return v != null && vid.hasMatch(v) ? YtVideoId(v) : null;
  }
}

class YtChannelId extends YtRef {
  YtChannelId(this.id);
  final String id;
}

class YtHandle extends YtRef {
  YtHandle(this.handle);
  final String handle;
}

class YtVideoId extends YtRef {
  YtVideoId(this.id);
  final String id;
}

/// Расход квоты за сутки. Сутки YouTube начинаются в полночь по тихоокеанскому времени.
class QuotaUsage {
  const QuotaUsage(this.units, this.searches);
  final int units, searches;
}

/// Официальные источники YouTube: Data API v3 (с ключом), RSS-ленты и oEmbed (без ключа).
///
/// Квота Google: 10 000 единиц в сутки на все методы и отдельно 100 вызовов search.list.
class YoutubeApi {
  YoutubeApi(this._dio, this._db, this._settings);
  final Dio _dio;
  final AppDatabase _db;
  final AppSettings Function() _settings;
  static const _base = 'https://www.googleapis.com/youtube/v3';

  bool get hasKey => _settings().youtubeKey.isNotEmpty;

  /// Дата по тихоокеанскому времени с учётом летнего времени США.
  static String pacificDay(DateTime now) {
    final u = now.toUtc();
    DateTime sunday(int month, int nth) {
      final first = DateTime.utc(u.year, month);
      return first.add(Duration(days: (7 - first.weekday) % 7 + 7 * (nth - 1)));
    }

    final dst =
        u.isAfter(sunday(3, 2).add(const Duration(hours: 10))) &&
        u.isBefore(sunday(11, 1).add(const Duration(hours: 9)));
    return u.subtract(Duration(hours: dst ? 7 : 8)).toIso8601String().substring(0, 10);
  }

  Future<QuotaUsage> usage() async {
    final raw = await _db.syncValue('quota');
    if (raw == null) return const QuotaUsage(0, 0);
    final m = jsonDecode(raw) as Map<String, dynamic>;
    if (m['day'] != pacificDay(DateTime.now())) return const QuotaUsage(0, 0);
    return QuotaUsage(m['units'] as int, m['searches'] as int);
  }

  /// Остался ли дневной запас запросов.
  Future<bool> canSpend() async => (await usage()).units + 10 < _settings().dailyUnits;

  Future<void> _charge({required bool search}) => _db.transaction(() async {
    final u = await usage();
    final s = _settings();
    if (search ? u.searches >= s.dailySearches : u.units >= s.dailyUnits) {
      throw QuotaExhausted(
        search
            ? tr('Дневной бюджет поиска исчерпан ({0}). Обновится в полночь по тихоокеанскому времени.', [
                s.dailySearches,
              ])
            : tr('Дневной бюджет запросов исчерпан ({0}). Обновится в полночь по тихоокеанскому времени.', [
                s.dailyUnits,
              ]),
      );
    }
    await _save(u.units + (search ? 0 : 1), u.searches + (search ? 1 : 0));
  });

  Future<void> _save(int units, int searches) => _db.setSyncValue(
    'quota',
    jsonEncode({'day': pacificDay(DateTime.now()), 'units': units, 'searches': searches}),
  );

  Future<Map<String, dynamic>> _get(String method, Map<String, dynamic> q) async {
    if (!hasKey) {
      throw AppError(tr('Для этого нужен ключ YouTube API. Добавьте его в настройках.'));
    }
    await _charge(search: method == 'search');
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '$_base/$method',
        queryParameters: q,
        // Ключ в заголовке не попадает в журналы запросов.
        options: Options(headers: {'X-Goog-Api-Key': _settings().youtubeKey}),
      );
      return r.data!;
    } on DioException catch (e) {
      final err = (e.response?.data is Map ? (e.response!.data as Map)['error'] : null) as Map?;
      final reason = ((err?['errors'] as List?)?.firstOrNull as Map?)?['reason'];
      if (reason == 'quotaExceeded' || reason == 'dailyLimitExceeded') {
        final s = _settings(), u = await usage();
        method == 'search' ? await _save(u.units, s.dailySearches) : await _save(s.dailyUnits, u.searches);
        throw QuotaExhausted(tr('Google сообщил, что суточная квота исчерпана.'));
      }
      if (e.response?.statusCode == 400 && '${err?['message']}'.contains('API key')) {
        throw AppError(tr('Ключ YouTube API недействителен. Проверьте его в настройках.'));
      }
      if (e.response?.statusCode == 403) {
        throw AppError(tr('Ключу запрещён YouTube Data API v3. Включите его в Google Cloud.'));
      }
      rethrow;
    }
  }

  Future<List<YtChannel>> channels({List<String>? ids, String? handle}) async {
    final out = <YtChannel>[];
    final chunks = handle != null ? [null] : _chunk(ids!);
    for (final c in chunks) {
      final d = await _get('channels', {
        'part': 'snippet,contentDetails,statistics',
        if (c == null) 'forHandle': handle else 'id': c.join(','),
        'maxResults': 50,
      });
      for (final m in (d['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        final s = m['snippet'] as Map<String, dynamic>;
        out.add(
          YtChannel(
            id: m['id'] as String,
            title: s['title'] as String,
            handle: s['customUrl'] as String?,
            description: s['description'] as String?,
            avatarUrl: _thumb(s),
            uploads: ((m['contentDetails'] as Map?)?['relatedPlaylists'] as Map?)?['uploads'] as String?,
            subscribers: int.tryParse('${(m['statistics'] as Map?)?['subscriberCount']}'),
          ),
        );
      }
    }
    return out;
  }

  static List<List<String>> _chunk(List<String> l) => [
    for (var i = 0; i < l.length; i += 50) l.sublist(i, i + 50 > l.length ? l.length : i + 50),
  ];

  static String? _thumb(Map<String, dynamic> snippet) {
    final t = snippet['thumbnails'] as Map?;
    return ((t?['medium'] ?? t?['high'] ?? t?['default']) as Map?)?['url'] as String?;
  }

  /// Страница плейлиста загрузок: ID видео и токен следующей страницы.
  Future<({List<String> ids, String? next})> uploads(String playlist, {String? page}) async {
    final d = await _get('playlistItems', {
      'part': 'contentDetails',
      'playlistId': playlist,
      'maxResults': 50,
      'pageToken': ?page,
    });
    return (
      ids: [
        for (final i in (d['items'] as List? ?? const []))
          ((i as Map)['contentDetails'] as Map)['videoId'] as String,
      ],
      next: d['nextPageToken'] as String?,
    );
  }

  /// Подробности видео. Отсутствующие в ответе ID удалены или закрыты.
  Future<List<YtVideo>> videos(List<String> ids) async {
    final out = <YtVideo>[];
    for (final c in _chunk(ids)) {
      final d = await _get('videos', {
        'part': 'snippet,contentDetails,statistics,status',
        'id': c.join(','),
        'maxResults': 50,
      });
      for (final m in (d['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        final s = m['snippet'] as Map<String, dynamic>;
        out.add(
          YtVideo(
            id: m['id'] as String,
            channelId: s['channelId'] as String,
            channelTitle: s['channelTitle'] as String? ?? '',
            title: s['title'] as String,
            description: s['description'] as String?,
            thumbnail: _thumb(s),
            publishedAt: DateTime.tryParse('${s['publishedAt']}'),
            durationSec: parseDuration('${(m['contentDetails'] as Map?)?['duration']}'),
            views: int.tryParse('${(m['statistics'] as Map?)?['viewCount']}'),
            embeddable: (m['status'] as Map?)?['embeddable'] as bool? ?? true,
          ),
        );
      }
    }
    return out;
  }

  /// Поиск видео; каналы берутся из результатов.
  Future<List<YtVideo>> search(String query, {String? language}) async {
    final d = await _get('search', {
      'part': 'snippet',
      'type': 'video',
      'q': query,
      'maxResults': 50,
      'relevanceLanguage': ?language,
    });
    return [
      for (final m in (d['items'] as List? ?? const []).cast<Map<String, dynamic>>())
        if ((m['id'] as Map)['videoId'] case final String id)
          YtVideo(
            id: id,
            channelId: (m['snippet'] as Map)['channelId'] as String,
            channelTitle: _unescape((m['snippet'] as Map)['channelTitle'] as String? ?? ''),
            title: _unescape((m['snippet'] as Map)['title'] as String),
            description: (m['snippet'] as Map)['description'] as String?,
          ),
    ];
  }

  /// search.list возвращает названия с HTML-сущностями.
  static String _unescape(String s) => s
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  /// RSS-лента канала: 15 последних видео, без ключа и без расхода квоты.
  Future<({String title, List<YtVideo> videos})> feed(String channelId) async {
    final r = await _dio.get<String>(
      'https://www.youtube.com/feeds/videos.xml',
      queryParameters: {'channel_id': channelId},
      // Лент много, и повтор каждой только продлил бы отказ. Повторяет очередное обновление.
      options: Options(responseType: ResponseType.plain, extra: {'attempt': 99}),
    );
    return parseFeed(r.data!, channelId);
  }

  static ({String title, List<YtVideo> videos}) parseFeed(String xml, String channelId) {
    final feed = XmlDocument.parse(xml).rootElement;
    String? text(XmlElement e, String name) =>
        e.descendantElements.where((x) => x.name.qualified == name).firstOrNull?.innerText;
    final title = feed.getElement('title')?.innerText ?? '';
    return (
      title: title,
      videos: [
        for (final e in feed.findElements('entry'))
          YtVideo(
            id: text(e, 'yt:videoId')!,
            channelId: channelId,
            channelTitle: title,
            title: e.getElement('title')!.innerText,
            description: text(e, 'media:description'),
            thumbnail: 'https://i.ytimg.com/vi/${text(e, 'yt:videoId')}/mqdefault.jpg',
            publishedAt: DateTime.tryParse(e.getElement('published')?.innerText ?? ''),
            views: int.tryParse(
              e.descendantElements
                      .where((x) => x.name.qualified == 'media:statistics')
                      .firstOrNull
                      ?.getAttribute('views') ??
                  '',
            ),
          ),
      ],
    );
  }

  /// Название и автор видео без ключа.
  Future<({String title, String author, String authorUrl})> oembed(String videoId) async {
    final r = await _dio.get<Map<String, dynamic>>(
      'https://www.youtube.com/oembed',
      queryParameters: {'format': 'json', 'url': 'https://www.youtube.com/watch?v=$videoId'},
    );
    return (
      title: r.data!['title'] as String,
      author: r.data!['author_name'] as String,
      authorUrl: r.data!['author_url'] as String,
    );
  }

  static int? parseDuration(String iso) {
    final m = RegExp(r'^P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$').firstMatch(iso);
    if (m == null) return null;
    int g(int i) => int.tryParse(m[i] ?? '') ?? 0;
    return g(1) * 86400 + g(2) * 3600 + g(3) * 60 + g(4);
  }
}
