import 'package:dio/dio.dart';

/// Kitsu: английские описания аниме по номеру MyAnimeList. У Shikimori номера те же.
class KitsuApi {
  KitsuApi(this._dio);
  final Dio _dio;

  Future<String?> synopsis(String malId) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        'https://kitsu.io/api/edge/mappings',
        queryParameters: {
          'filter[externalSite]': 'myanimelist/anime',
          'filter[externalId]': malId.replaceAll(RegExp(r'\D'), ''),
          'include': 'item',
        },
        options: Options(headers: {'Accept': 'application/vnd.api+json'}, responseType: ResponseType.json),
      );
      final item = (r.data?['included'] as List?)?.firstOrNull as Map?;
      final text = ((item?['attributes'] as Map?)?['synopsis'] as String?)?.trim();
      return text == null || text.isEmpty ? null : text;
    } catch (_) {
      // Без описания карточка остаётся полезной.
      return null;
    }
  }
}
