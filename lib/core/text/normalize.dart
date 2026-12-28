/// Нормализация, транслитерация и нечёткое сравнение названий.
library;

import 'dart:math';

/// «НАЗВАНИЕ КАПСОМ» → «Название капсом»; остальные строки не меняются.
String tidyTitle(String s) {
  final letters = s.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  final caps = letters.split('').where((c) => c == c.toUpperCase() && c != c.toLowerCase()).length;
  if (letters.length < 6 || caps < letters.length * 0.7) return s;
  return s[0].toUpperCase() + s.substring(1).toLowerCase();
}

final _punct = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _spaces = RegExp(r'\s+');

/// Нижний регистр, ё→е, знаки и лишние пробелы убраны.
String normalize(String s) => s
    .toLowerCase()
    .replaceAll('ё', 'е')
    .replaceAll(RegExp("['’`]"), '')
    .replaceAll(_punct, ' ')
    .replaceAll(_spaces, ' ')
    .trim();

const _ru = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ж': 'zh',
  'з': 'z', //
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'h',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'sch',
  'ъ': '',
  'ы': 'y',
  'ь': '',
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
};

/// Кириллица → латиница поверх [normalize].
String transliterate(String s) => normalize(s).split('').map((c) => _ru[c] ?? c).join();

Set<String> _trigrams(String s) {
  final p = '  $s ';
  return {for (var i = 0; i + 3 <= p.length; i++) p.substring(i, i + 3)};
}

/// Сходство 0..1 по коэффициенту Дайса на триграммах.
double similarity(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  if (a == b) return 1;
  final x = _trigrams(a), y = _trigrams(b);
  return 2 * x.intersection(y).length / (x.length + y.length);
}

/// 1 − расстояние Левенштейна / длина. Надёжнее триграмм на коротких словах с опечаткой.
double _editSimilarity(String a, String b) {
  if (a.length < 4 || (a.length - b.length).abs() > 2) return 0;
  var prev = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
    }
    prev = cur;
  }
  final s = 1 - prev.last / max(a.length, b.length);
  return s >= 0.7 ? s : 0;
}

final _digits = RegExp(r'\d+');

/// Числа в названиях обязаны совпадать: «Башня Бога» и «Башня Бога 2» — разные вещи.
bool sameNumbers(String a, String b) {
  Set<String> n(String s) => _digits.allMatches(s).map((m) => m[0]!).toSet();
  final x = n(a), y = n(b);
  return x.length == y.length && x.containsAll(y);
}

/// Насколько запрос подходит к названию: учитывает опечатки в части названия.
double searchScore(String query, String title) {
  if (title == query) return 1;
  if (title.startsWith(query)) return 0.95;
  if (title.contains(query)) return 0.9;
  final qs = query.split(' '), ts = title.split(' ');
  var sum = 0.0;
  for (final q in qs) {
    var best = 0.0;
    for (final t in ts) {
      final s = t.startsWith(q) ? 0.95 : max(similarity(q, t), _editSimilarity(q, t));
      if (s > best) best = s;
    }
    sum += best;
  }
  return 0.85 * sum / qs.length;
}

bool hasCyrillic(String s) => RegExp('[а-яё]', caseSensitive: false).hasMatch(s);
