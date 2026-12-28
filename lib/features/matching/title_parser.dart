import '../../core/text/normalize.dart';

/// Что удалось извлечь из названия видео.
class ParsedTitle {
  const ParsedTitle({
    required this.candidates,
    required this.type,
    required this.language,
    this.from,
    this.to,
    this.season,
    this.part,
    this.full = false,
    this.compilation = false,
    this.reupload = false,
    this.extra,
  });

  /// Возможные названия произведения, лучшие первыми.
  final List<String> candidates;

  /// dub, recap, review, audiobook, other.
  final String type;
  final String language;
  final double? from, to;
  final int? season, part;

  /// «Все главы», «полностью».
  final bool full;
  final bool compilation, reupload;

  /// prologue, epilogue, special.
  final String? extra;

  String? get title => candidates.firstOrNull;
}

const _num = r'\d{1,4}(?:[.,]\d{1,2})?';
const _dash = r'\s*(?:[-–—−~]|до|по|to)\s*';
const _chWord = r'(?:глав(?:ы|а|у|ах)?|гл|chapters?|chaps?|ch|episodes?|eps?|серии|серия|выпуски?)';
RegExp _re(String s) => RegExp(s, caseSensitive: false, unicode: true);

const _b = r'(?<![\p{L}\p{N}.,])';
const _e = r'(?![\p{L}\p{N}])';
// Порядок важен: сначала диапазон со словом «глава», затем одиночная глава, затем скобки.
final _ranges = [
  _re('$_b$_chWord\\.?\\s*[:#№]?\\s*($_num)$_dash($_num)$_e'),
  _re('$_b($_num)$_dash($_num)\\+?\\s*(?:-?[яй]\\s*)?$_chWord$_e'),
  _re('[\\[(「【]\\s*($_num)$_dash($_num)\\s*(?:$_chWord\\.?)?[^\\])」】]*[\\])」】]'),
];
final _singles = [
  _re('$_b$_chWord\\.?\\s*[:#№]?\\s*($_num)$_e'),
  _re('$_b($_num)(?:-?[яй])?\\s*$_chWord$_e'),
];
final _tailRange = _re('$_b($_num)\\s*[-–—]\\s*($_num)\\s*\$');

/// «1-12 Название» и «279- Название»: номера глав перед названием.
final _headRange = _re('^[^\\p{L}\\d]*($_num)\\s*[-–—]\\s*($_num)\\+?\\s+(?=\\p{L})');
final _headSingle = _re('^[^\\p{L}\\d]*($_num)\\s*[-–—]\\s*(?=\\p{L})');
final _age = _re(r'(?<!\S)(?:0|4|6|12|16|18)\+(?!\S)');
final _from = _re(r'\s+с\s*(?=\|)');
final _notWork = _re(
  r'набор(?:\p{L}*)? ?(?:открыт|в команду|озвуч)|набороткрыт|(?<!\p{L})ищем(?!\p{L})|общаемся|обсуждаем|прямая трансляция',
);
final _seasonRange = _re('$_b\\d{1,2}\\s*[-–—]\\s*\\d{1,2}\\s*сезоны?$_e');
final _season = [
  _re('$_b(\\d{1,2})(?:-?й)?\\s*(?:сезон|season)$_e'),
  _re('$_b(?:сезон|season)\\s*(\\d{1,2})$_e'),
];
final _partRange = _re('$_b(?:часть|части|part)\\s*($_num)$_dash($_num)$_e');
final _part = [_re('$_b(?:часть|part)\\s*#?(\\d{1,3})$_e'), _re('$_b(\\d{1,3})(?:-?я)?\\s*часть$_e')];
final _hours = _re('$_b\\d{1,3}\\s*(?:часов|часа|час|hours?|ч)$_e');
final _full = _re(
  r'(?<!\p{L})(?:все главы|полностью|полный сезон|полная (?:версия|озвучка)|full|all chapters|конец|завершено)(?!\p{L})',
);
final _comp = _re(r'(?<!\p{L})(?:сборник|марафон|compilation|marathon)(?!\p{L})');
final _reup = _re(r'(?<!\p{L})(?:перезалив|переозвучка|переозвучено|reupload|re-?dub)(?!\p{L})');
final _recap = _re(r'пересказ|кратк(?:ое|ий) содержание|рекап|(?<!\p{L})recaps?(?!\p{L})');
final _review = _re(r'(?<!\p{L})(?:обзор|реакция|топ[ -]?\d+|review|reaction|top \d+)(?!\p{L})');
final _audio = _re(r'аудиокниг|ранобэ|ранобе|audiobook|light novel|(?<!\p{L})новелл');
final _dub = _re(
  r'озвучк|озвучен|манхв|маньхуа|манг[аиуе]|вебтун|глав[аы]|(?<!\p{L})dub(?!\p{L})|voice ?over|narrated|manhwa|manhua|manga|webtoon',
);

/// Служебные слова, которые не могут быть частью названия.
final _noise = _re(
  r'(?<!\p{L})(?:озвучка|озвучено|озвучена|русская|на русском(?: языке)?|манг[аиуе]|манхв[аыуе]?|маньхуа|маньхуя|вебтун[аы]?|'
  r'ранобэ|ранобе|аудиокнига|пересказ|новелла|полностью|все главы|полный сезон|сборник|марафон|перезалив|переозвучка|'
  r'конец|еще не конец|продолжение(?: в описании)?|новая|новинка|премьера|'
  r'manga|manhwa|manhua|webtoon|dub|dubbed|voice ?over|narrated|recap|full|audiobook|all chapters|глав[аы]?|chapters?)(?!\p{L})',
);
final _prologue = _re(r'(?<!\p{L})(?:пролог|prologue)');
final _epilogue = _re(r'(?<!\p{L})(?:эпилог|epilogue)');
final _special = _re(
  r'(?<!\p{L})(?:спешл|спецвыпуск|экстра|побочн\p{L}+ истори\p{L}+|special|side stor(?:y|ies)|extra)',
);

double _d(String s) => double.parse(s.replaceAll(',', '.'));

ParsedTitle parseTitle(String raw, {String description = '', String channelTitle = ''}) {
  // Свойства Unicode анализатор не разбирает, хотя Dart их поддерживает.
  // ignore: valid_regexps
  var s = raw.replaceAll(RegExp(r'\p{Extended_Pictographic}|\uFE0F|\u200D', unicode: true), ' ').trim();
  double? from, to;
  int? season, part;

  s = s.replaceAll(_age, ' ').replaceAll(_seasonRange, '|');
  for (final r in _season) {
    final m = r.firstMatch(s);
    if (m == null) continue;
    season = int.parse(m[1]!);
    s = s.replaceRange(m.start, m.end, '|');
    break;
  }
  s = s.replaceAll(_hours, '|');
  for (final r in _ranges) {
    final m = r.firstMatch(s);
    if (m == null) continue;
    final a = _d(m[1]!), b = _d(m[2]!);
    if (b < a) continue;
    (from, to) = (a, b);
    s = s.replaceRange(m.start, m.end, '|');
    break;
  }
  if (from == null) {
    for (final r in _singles) {
      final m = r.firstMatch(s);
      if (m == null) continue;
      from = to = _d(m[1]!);
      s = s.replaceRange(m.start, m.end, '|');
      break;
    }
  }
  final pr = _partRange.firstMatch(s);
  if (pr != null) {
    part = _d(pr[1]!).toInt();
    s = s.replaceRange(pr.start, pr.end, '|');
  } else {
    for (final r in _part) {
      final m = r.firstMatch(s);
      if (m == null) continue;
      part = int.parse(m[1]!);
      s = s.replaceRange(m.start, m.end, '|');
      break;
    }
  }
  final isDub = _dub.hasMatch('$raw $channelTitle');
  if (from == null && part == null && isDub) {
    final m = _tailRange.firstMatch(s);
    if (m != null && _d(m[2]!) >= _d(m[1]!)) {
      (from, to) = (_d(m[1]!), _d(m[2]!));
      s = s.replaceRange(m.start, m.end, '|');
    } else if (_headRange.firstMatch(s) case final h? when _d(h[2]!) >= _d(h[1]!)) {
      (from, to) = (_d(h[1]!), _d(h[2]!));
      s = s.substring(h.end);
    } else if (_headSingle.firstMatch(s) case final h?) {
      from = to = _d(h[1]!);
      s = s.substring(h.end);
    }
  }
  s = s.replaceAll(_from, '');

  final type = from == null && _notWork.hasMatch(raw)
      ? 'other'
      : _review.hasMatch(raw)
      ? 'review'
      : _recap.hasMatch('$raw $channelTitle')
      ? 'recap'
      : _audio.hasMatch(raw)
      ? 'audiobook'
      : isDub || from != null
      ? 'dub'
      : 'other';

  return ParsedTitle(
    candidates: _candidates(s, channelTitle),
    type: type,
    language: hasCyrillic(raw) || (hasCyrillic(description) && !RegExp('[a-z]{4}').hasMatch(raw))
        ? 'ru'
        : 'en',
    from: from,
    to: to,
    season: season,
    part: part,
    full: _full.hasMatch(raw),
    compilation: _comp.hasMatch(raw) || _hours.hasMatch(raw),
    reupload: _reup.hasMatch(raw),
    extra: _prologue.hasMatch(raw)
        ? 'prologue'
        : _epilogue.hasMatch(raw)
        ? 'epilogue'
        : _special.hasMatch(raw)
        ? 'special'
        : null,
  );
}

final _split = RegExp(r'\s*(?:[|•\\\[\](){}「」【】«»"“”]|/|\s[-–—]\s|[-–—]\s*$|^\s*[-–—]|:\s*$)\s*');

List<String> _candidates(String s, String channel) {
  final chan = normalize(channel);
  final out = <String>[];
  void add(String x) {
    final v = x
        .replaceAll(RegExp(r'^[\s\p{P}\p{S}]+|[\s\p{P}\p{S}]+$', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ');
    final n = normalize(v);
    if (n.length < 3 || n == chan || RegExp(r'^[\d ]+$').hasMatch(n)) return;
    if (RegExp(r'^(?:от|by) ').hasMatch(n)) return;
    if (!out.any((o) => normalize(o) == n)) out.add(v);
  }

  for (final piece in s.split(_split)) {
    // Кусок без служебных слов — вероятное название. «Озвучка манги» целиком исчезает.
    final clean = piece.replaceAll(_noise, '|');
    final parts = clean.split('|').map((e) => e.trim()).where((e) => e.isNotEmpty);
    if (parts.isEmpty) continue;
    if (piece.length - clean.replaceAll('|', '').length < 3) {
      add(piece);
    } else {
      final hadWords = parts.any((p) => normalize(p).split(' ').length > 1);
      for (final p in parts) {
        // Обрывок вроде «Судьба непобедимого» оставляем, одиночное слово рядом с шумом — нет.
        if (hadWords ? normalize(p).split(' ').length > 1 : normalize(p).length > 3) add(p);
      }
      // «Обычная манга о герое»: служебное слово может быть частью названия.
      if (parts.length > 1) add(piece);
    }
  }
  return out;
}
