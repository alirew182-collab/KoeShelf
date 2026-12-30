import 'dart:convert';

import '../../core/text/normalize.dart';
import 'engine.dart';
import 'filter_names.dart';
import 'proven.dart';
import 'source_filters.dart';

/// Одно и то же слово на разных языках сайтов: «Action (12)», «Acción» и «Боевик» равны.
String tagKey(String s) => normalize(foldMarks(filterLabel(tagName(s)).toLowerCase()));

/// Название пункта без числа работ.
String tagName(String s) {
  final t = (s.length > 200 ? s.substring(0, 200) : s).trim();
  return t.replaceFirst(RegExp(r'\([\d\s.,]+\)$'), '').trim();
}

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

/// То же для группы внутри группы: в «Метки» → «C» смысл задаёт внешнее название.
bool excludableIn(String filter, bool outer) => excludable(filter) || outer && !_terms.hasMatch(filter);

/// Все списки и группы, из которых можно исключать, вместе с вложенными.
Iterable<ExtFilter> excludables(List<ExtFilter> l, [bool outer = false]) sync* {
  for (final f in l.where((f) => f.type == 'group' || f.type == 'select')) {
    final own = excludableIn(f.name, outer);
    if (own) yield f;
    yield* excludables(f.items, own);
  }
}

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

  /// Не запоминаем: на другом языке программы слова другие.
  static Set<String> get _types => {
    for (final s in ['manga', 'manhwa', 'manhua', 'comic', 'webtoon', 'doujinshi', 'oneshot', 'one shot'])
      tagKey(s),
  };

  /// true — убрать, false — оставить, null — сайт не сказал, есть ли это в работе.
  /// [genres] — null, если узнать не удалось.
  bool? hides(String title, List<String>? genres) {
    final all = (genres ?? const <String>[]).take(300);
    if (neverTag(title) || all.any(neverTag)) return true;
    if (isEmpty) return false;
    final keys = {for (final g in all) tagKey(g)}, name = ' ${normalize(foldMarks(title.toLowerCase()))} ';
    if (tags.any((t) => keys.contains(tagKey(t)))) return true;
    for (final w in words) {
      final k = normalize(foldMarks(w.toLowerCase()));
      if (k.isEmpty) continue;
      // В японском и китайском слова не разделены пробелами.
      if (_solid.hasMatch(k) && name.contains(k)) return true;
      if (name.contains(' $k ') || keys.contains(tagKey(w)) || keys.any((x) => ' $x '.contains(' $k ')))
        return true;
    }
    if (keys.isEmpty) return null;
    // О типе сайты часто молчат, даже когда жанры названы.
    final types = _types;
    return tags.any((t) => types.contains(tagKey(t))) && !keys.any(types.contains) ? null : false;
  }

  static final _solid = RegExp(r'^[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}]+$', unicode: true);

  /// Что сайт исключит сам: [list] уходит ему, [rest] остаётся программе.
  ({List<ExtFilter> list, TagRules rest}) give(List<ExtFilter> filters) {
    final rest = copy(), out = [for (final f in filters) copyFilter(f)];
    for (final g in excludables(out)) {
      for (final x in g.items.where((x) => x.type == 'tri' && has(x.name))) {
        x.value = 2;
        rest.drop(x.name);
      }
    }
    return (list: out, rest: rest);
  }

  /// Фильтры, где отмечен один этот пункт: так у сайта можно спросить всё, что надо убрать. null — пункта нет.
  static List<ExtFilter>? only(List<ExtFilter> filters, String tag) {
    final out = [for (final f in filters) copyFilter(f, clean: true)], key = tagKey(tag);
    for (final f in excludables(out)) {
      if (f.type == 'select') {
        final i = f.values.indexWhere((v) => tagKey(v) == key);
        if (i < 0 || i == f.base) continue;
        f.value = i;
        return out;
      }
      for (final x in f.items.where((x) => (x.type == 'check' || x.type == 'tri') && tagKey(x.name) == key)) {
        x.value = x.type == 'tri' ? 1 : true;
        return out;
      }
    }
    return null;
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
  static var _age = 0;

  /// Вместе с данными: ответы, которые ещё в пути, тоже не запоминаем.
  static void clear() {
    _age++;
    _known.clear();
  }

  static bool has(ExtManga m) => m.genres.isNotEmpty || _known.containsKey('${m.source}|${m.url}');

  /// Что можно показать с сайта 18+ в общем ряду или поиске: только проверенное и не запретное.
  static Future<List<ExtManga>> decent(ExtensionEngine e, List<ExtManga> l) async {
    final out = <ExtManga>[], some = l.take(12).toList();
    for (var i = 0; i < some.length; i += 4) {
      final part = some.skip(i).take(4).toList();
      final tags = await Future.wait([for (final m in part) of(e, m)]);
      for (final (k, m) in part.indexed) {
        if (tags[k] != null && TagRules().hides(m.title, tags[k]) != true) out.add(m);
      }
    }
    return out;
  }

  /// null — узнать не удалось; пусто — сайт жанров не назвал.
  static Future<List<String>?> of(ExtensionEngine engine, ExtManga m) async {
    if (m.genres.isNotEmpty) return m.genres;
    final key = '${m.source}|${m.url}', had = _known[key];
    if (had != null) return had;
    final age = _age;
    try {
      final d = await engine.details(m.source, m.url, m.title).timeout(const Duration(seconds: 20));
      final l = d.genres.take(300).toList();
      if (age != _age) return l;
      if (_known.length > 5000) _known.clear();
      return _known[key] = l;
    } catch (_) {
      return null;
    }
  }
}
