// Проверка фильтров одного сайта: жанр и тип действительно меняют список. Названия работ в отчёт не идут.
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/tag_rules.dart';
import 'package:koeshelf/core/errors.dart';

final _genre = RegExp(
  r'genre|жанр|tag|тег|метк|género|genero|gênero|kategori|categor|thể loại|tür|장르|ジャンル|类|類|题材|題材|etiqueta|تصنيف',
  caseSensitive: false,
);
final _type = RegExp(r'type|тип|format|формат|tipo|origin|demograph|loại', caseSensitive: false);
final _common = RegExp(
  r'^\s*(romance|романтика|action|экшен|экшн|боевик|comedy|комедия|fantasy|фэнтези|drama|драма|acción|ação|aksi|comedia)\s*$',
  caseSensitive: false,
);
final _kind = RegExp(r'manhwa|манхва|webtoon|manhua|маньхуа|manga|манга', caseSensitive: false);
final _never = RegExp(
  r'loli|shota|under.?age|minor|child|kid|лоли|сёта|шота|школь|school',
  caseSensitive: false,
);

String signature(List<ExtFilter> l) =>
    [for (final f in l) '${f.type}:${f.name}:${f.values.length}:${signature(f.items)}'].join('|');

bool _on(ExtFilter f) {
  if (f.type == 'check') f.value = true;
  if (f.type == 'tri') f.value = 1;
  return f.type == 'check' || f.type == 'tri';
}

/// Включает один понятный пункт в фильтре с подходящим названием. Возвращает его название.
String? _pick(List<ExtFilter> l, RegExp title, RegExp want, {int skip = 0}) {
  for (final f in l.where((f) => title.hasMatch(f.name))) {
    if (f.type == 'group') {
      final can = f.items
          .where((x) => (x.type == 'check' || x.type == 'tri') && !_never.hasMatch(x.name))
          .toList();
      if (can.isEmpty) {
        final s = _pick(f.items, RegExp(''), want, skip: skip);
        if (s != null) return s;
        continue;
      }
      final x = can.where((x) => want.hasMatch(x.name)).skip(skip).firstOrNull ?? can.elementAtOrNull(skip);
      if (x != null && _on(x)) return '${f.name} / ${x.name}';
    } else if (f.type == 'select' && f.values.length > 1) {
      var i = -1, n = 0;
      for (final (k, v) in f.values.indexed) {
        if (k != f.value && want.hasMatch(v) && n++ == skip) i = k;
      }
      if (i < 0) i = 1 + skip;
      if (i >= f.values.length || _never.hasMatch(f.values[i])) continue;
      f.value = i;
      return '${f.name} / ${f.values[i]}';
    }
  }
  return null;
}

Future<Map<String, Object?>> probeFilters(ExtensionEngine e, String source) async {
  final r = <String, Object?>{};
  var nth = 0;
  final first = await e.filters(source);
  final base = [for (final m in (await e.list(source, ExtList.search)).items) m.url];
  r['base'] = base.length;
  var now = await e.filters(source);
  for (var i = 0; i < 4 && signature(now) == signature(first); i++) {
    // Жанры приходят позже — ждём только там, где сайт об этом говорит.
    if (!first.any(
      (f) => f.type == 'header' && RegExp(r'reset|сброс', caseSensitive: false).hasMatch(f.name),
    ))
      break;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    now = await e.filters(source);
  }
  r['n'] = now.length;
  r['late'] = signature(now) != signature(first);
  r['names'] = [
    for (final f in now)
      '${f.type}:${f.name.length > 40 ? f.name.substring(0, 40) : f.name}(${f.items.length + f.values.length})',
  ];
  for (final (key, title, want) in [('genre', _genre, _common), ('type', _type, _kind)]) {
    for (var i = 0; i < 2; i++) {
      final f = await e.filters(source), what = _pick(f, title, want, skip: i);
      if (what == null) {
        r[key] ??= 'нет';
        break;
      }
      r['$key-what'] = what;
      if (key == 'genre') nth = i;
      try {
        final got = [for (final m in (await e.list(source, ExtList.search, filters: f)).items) m.url];
        r['$key-n'] = got.length;
        r[key] = got.isEmpty
            ? 'пусто'
            : '$got' == '$base'
            ? 'не меняет'
            : 'работает';
      } catch (x) {
        r[key] = 'ошибка ${x is AppError ? '${x.code}: ${x.detail}' : x}'.split('\n').first;
      }
      if (r[key] == 'работает') break;
    }
  }
  // Исключение силами программы: у работ, найденных по жанру, этот жанр должен узнаваться в карточке.
  if (r['genre'] == 'работает') {
    final f = await e.filters(source), what = _pick(f, _genre, _common, skip: nth)!;
    final l = (await e.list(source, ExtList.search, filters: f)).items.take(4).toList();
    final rules = TagRules()..add(what.substring(what.indexOf(' / ') + 3));
    final got = [for (final m in l) rules.hides(m.title, await TagMemory.of(e, m))];
    r['hide'] = '${got.where((x) => x == true).length}/${got.length}';
    r['hide-unsure'] = got.where((x) => x == null).length;
    // Второй способ: сколько работ обычного списка сайт сам относит к этому разделу.
    final only = TagRules.only(await e.filters(source), rules.tags.single);
    r['only'] = only == null
        ? 'нет пункта'
        : (await e.list(
            source,
            ExtList.search,
            filters: only,
          )).items.where((m) => l.any((x) => x.url == m.url)).length;
    r['hide-can'] = excludable(what.substring(0, what.indexOf(' / ')));
  }
  // Исключение силами сайта: работы исключённого раздела не должны остаться в списке.
  for (final key in ['genre', 'type']) {
    final what = r['$key-what'] as String?;
    if (what == null || r[key] != 'работает') continue;
    final rules = TagRules()..add(what.substring(what.indexOf(' / ') + 3));
    final give = rules.give(await e.filters(source));
    if (!give.rest.isEmpty) continue;
    try {
      final only = TagRules.only(await e.filters(source), what.substring(what.indexOf(' / ') + 3))!;
      final bad = {for (final m in (await e.list(source, ExtList.search, filters: only)).items) m.url};
      final l = (await e.list(source, ExtList.search, filters: give.list)).items;
      r['$key-own'] = '${l.where((m) => bad.contains(m.url)).length}/${l.length}';
      final said = [for (final m in l.take(6)) rules.hides(m.title, await TagMemory.of(e, m))];
      r['$key-own-cards'] = '${said.where((x) => x == true).length}/${said.length}';
    } catch (x) {
      r['$key-own'] = 'ошибка ${'$x'.split('\n').first}';
    }
  }
  return r;
}

/// Сколько работ сайта носят запретные метки. В отчёт идут только числа, картинки не загружаются.
Future<Map<String, Object?>> probeNever(ExtensionEngine e, String source) async {
  final l = <ExtManga>[];
  for (final (m, p) in const [(ExtList.popular, 1), (ExtList.popular, 2), (ExtList.latest, 1)]) {
    try {
      l.addAll((await e.list(source, m, page: p)).items.take(8));
    } catch (_) {
      // Нет второй страницы или новинок — хватит того, что есть.
    }
  }
  final cards = await Future.wait([for (final m in l) TagMemory.of(e, m)]);
  return {
    'all': l.length,
    'told': cards.where((c) => c != null && c.isNotEmpty).length,
    'never': [for (final (i, m) in l.indexed) TagRules().hides(m.title, cards[i])]
        .where((x) => x == true)
        .length,
  };
}
