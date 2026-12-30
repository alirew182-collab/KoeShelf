import 'dart:convert';

import '../../core/text/normalize.dart';
import 'engine.dart';
import 'filter_names.dart';
import 'proven.dart';

/// Одно и то же слово на разных языках сайтов: «Action (12)», «Acción» и «Боевик» равны.
String tagKey(String s) => normalize(filterLabel(tagName(s)));

/// Название пункта без числа работ.
String tagName(String s) => s.replaceFirst(RegExp(r'\s*\([\d\s.,]+\)\s*$'), '').trim();

/// Жанр, тип или категория: такое можно исключить самим, сверив с жанрами работы.
bool excludable(String filter) =>
    _tags.hasMatch(filter) && !_terms.hasMatch(filter) && !RegExp('^\\s*(статус|status)').hasMatch(filter);
final _tags = RegExp(
  r'genre|жанр|tag|тег|метк|g[eé]nero|gênero|kategori|categor|категори|жанри|thể loại|loại|\btür|장르|ジャンル|类|類|题材|題材|etiqueta|تصنيف|النوع|\btype|тип|\btip[oe]|format|формат|demogra|демограф|аудитори|theme|тем[аы]|сеттинг|элемент|черты|parod|пароди|fetish|фетиш',
  caseSensitive: false,
);
final _terms = RegExp(
  r'condition|matching|\bmode\b|sort|order|operator|inclusion|exclusion|\bby\b|порядок|сортир|услови|режим|совпаден|search|поиск|orden|urut|status|статус',
  caseSensitive: false,
);

/// Что человек не хочет видеть на этом сайте. Сам сайт об этом не знает: лишнее убирает программа.
class TagRules {
  TagRules([Iterable<String> tags = const [], Iterable<String> words = const []])
    : tags = [...tags],
      words = [...words];

  /// [tags] — пункты сайта, сверяются целиком. [words] — свои слова: ищутся и в названии.
  final List<String> tags, words;

  factory TagRules.of(Object? j) => j is! Map
      ? TagRules()
      : TagRules(
          [for (final x in j['t'] is List ? j['t'] as List : const []) '$x'],
          [for (final x in j['w'] is List ? j['w'] as List : const []) '$x'],
        );
  Map<String, Object?> toJson() => {'t': tags, 'w': words};
  TagRules copy() => TagRules(tags, words);

  int get count => tags.length + words.length;
  bool get isEmpty => count == 0;
  bool has(String tag) => tags.any((x) => tagKey(x) == tagKey(tag));
  void drop(String tag) => tags.removeWhere((x) => tagKey(x) == tagKey(tag));
  void add(String tag) => has(tag) ? null : tags.add(tagName(tag));

  static final _types = {
    for (final s in ['manga', 'manhwa', 'manhua', 'comic', 'webtoon', 'doujinshi', 'oneshot', 'one shot'])
      tagKey(s),
  };

  /// true — убрать, false — оставить, null — сайт не сказал, есть ли это в работе.
  /// [genres] — null, если узнать не удалось.
  bool? hides(String title, List<String>? genres) {
    if (genres != null && genres.any(neverTag)) return true;
    final keys = {for (final g in genres ?? const <String>[]) tagKey(g)}, name = ' ${normalize(title)} ';
    if (tags.any((t) => keys.contains(tagKey(t)))) return true;
    for (final w in words) {
      final k = normalize(w);
      if (k.isEmpty) continue;
      if (name.contains(' $k ') || keys.contains(tagKey(w)) || keys.any((x) => ' $x '.contains(' $k ')))
        return true;
    }
    if (isEmpty) return false;
    if (keys.isEmpty) return null;
    // О типе сайты часто молчат, даже когда жанры названы.
    final types = tags.where((t) => _types.contains(tagKey(t)));
    return types.isNotEmpty && !keys.any(_types.contains) ? null : false;
  }

  /// Выбор всех сайтов лежит в одной настройке: в копию он не попадает.
  static const setting = 'site_hide';
  static Map<String, dynamic> _all(String? raw) {
    try {
      return (jsonDecode(raw ?? '{}') as Map).cast();
    } catch (_) {
      return {};
    }
  }

  static TagRules read(String? raw, String source) => TagRules.of(_all(raw)[source]);
  String? write(String? raw, String source) {
    final all = _all(raw)..remove(source);
    if (!isEmpty) all[source] = toJson();
    return all.isEmpty ? null : jsonEncode(all);
  }
}

/// Жанры работ, которые уже спрашивали: повторный показ списка сайт не тревожит.
class TagMemory {
  static final _known = <String, List<String>>{};
  static void clear() => _known.clear();

  static Future<List<String>?> of(ExtensionEngine engine, ExtManga m) async {
    if (m.genres.isNotEmpty) return m.genres;
    final key = '${m.source}|${m.url}', had = _known[key];
    if (had != null) return had;
    try {
      final d = await engine.details(m.source, m.url, m.title).timeout(const Duration(seconds: 20));
      if (_known.length > 5000) _known.clear();
      return _known[key] = d.genres;
    } catch (_) {
      return null;
    }
  }
}
