import '../../core/i18n.dart';
import '../../core/text/normalize.dart';

class TitleRef {
  const TitleRef(this.workId, this.norm);
  final int workId;
  final String norm;
}

class MatchResult {
  const MatchResult(this.workId, this.confidence);
  final int workId;
  final double confidence;
  bool get auto => confidence >= autoThreshold;
  bool get suggest => confidence >= suggestThreshold && !auto;
}

const autoThreshold = 0.88, suggestThreshold = 0.62;

/// Сопоставляет названия-кандидаты с известными произведениями.
class TitleMatcher {
  TitleMatcher(Iterable<TitleRef> titles) {
    for (final t in titles) {
      if (t.norm.isEmpty) continue;
      _exact.putIfAbsent(t.norm, () => {}).add(t.workId);
      for (final w in t.norm.split(' ')) {
        if (w.length > 3) _byWord.putIfAbsent(_stem(w), () => []).add(t);
      }
    }
  }
  final _exact = <String, Set<int>>{};
  final _byWord = <String, List<TitleRef>>{};

  static String _stem(String w) => w.length > 5 ? w.substring(0, 5) : w;

  MatchResult? match(List<String> candidates) {
    MatchResult? best;
    var rival = 0.0;
    for (var i = 0; i < candidates.length; i++) {
      final n = normalize(candidates[i]);
      final penalty = i == 0 ? 0.0 : 0.02;
      final exact = _exact[n];
      if (exact != null) {
        // Одинаковое название у разных произведений — решает пользователь.
        final c = exact.length > 1 ? 0.7 : (n.length < 5 ? 0.8 : 1.0) - penalty;
        if (best == null || c > best.confidence) best = MatchResult(exact.first, c);
        if (exact.length > 1) rival = c;
        continue;
      }
      final seen = <TitleRef>{};
      for (final w in n.split(' ')) {
        if (w.length > 3) seen.addAll(_byWord[_stem(w)] ?? const []);
      }
      for (final t in seen) {
        var c = similarity(n, t.norm) - penalty;
        if (!sameNumbers(n, t.norm)) c -= 0.3;
        // Лишнее слово часто означает продолжение: «…: Рагнарёк».
        final dw = (n.split(' ').length - t.norm.split(' ').length).abs();
        if (dw > 0 && c >= autoThreshold) c = autoThreshold - 0.01;
        if (best == null || c > best.confidence) {
          if (best != null && best.workId != t.workId) rival = best.confidence;
          best = MatchResult(t.workId, c);
        } else if (t.workId != best.workId && c > rival) {
          rival = c;
        }
      }
    }
    if (best == null || best.confidence < suggestThreshold) return null;
    // Два почти равных варианта нельзя выбирать автоматически.
    if (best.auto && best.confidence < 0.97 && best.confidence - rival < 0.05) {
      return MatchResult(best.workId, autoThreshold - 0.01);
    }
    return best;
  }
}

typedef ChapterRange = ({double from, double to});

/// Вероятные пропуски между известными диапазонами глав.
List<ChapterRange> chapterGaps(Iterable<ChapterRange> ranges) {
  final r = ranges.toList()..sort((a, b) => a.from.compareTo(b.from));
  final out = <ChapterRange>[];
  if (r.isEmpty) return out;
  var end = r.first.to;
  if (r.first.from > 1) out.add((from: 1, to: (r.first.from - 1).ceilToDouble()));
  for (final x in r.skip(1)) {
    if (x.from.floor() > end.floor() + 1) {
      out.add((from: end.floorToDouble() + 1, to: x.from.floorToDouble() - 1));
    }
    if (x.to > end) end = x.to;
  }
  return out;
}

String chapterLabel(double? from, double? to) {
  if (from == null) return '';
  String f(double d) => d == d.roundToDouble() ? d.toInt().toString() : d.toString();
  return to == null || to == from ? tr('Глава {0}', [f(from)]) : tr('Главы {0}–{1}', [f(from), f(to)]);
}
