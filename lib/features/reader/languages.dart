import '../../core/database/database.dart';

/// Второй язык чтения: его главы дополняют свои и показываются с переводом.
/// Переводим только между русским и английским; для остальных языков второго нет.
String otherLanguage(String own) => switch (own) {
  'en' => 'ru',
  'ru' => 'en',
  _ => '',
};

/// Прочитанное на другом языке прочитано и на своём: глава та же самая.
Map<String, ChapterProgressData> sharedProgress(
  List<Chapter> own,
  List<Chapter> other,
  Map<String, ChapterProgressData> read,
) {
  final done = {
    for (final c in other)
      if (read[c.id] case final r? when r.finished && c.number != null) c.sort: r,
  };
  return {
    for (final c in own)
      if (done[c.sort] case final r?) c.id: r,
    ...read,
  };
}

/// Главы на своём языке, а где их нет — на другом: такие читаются с переводом на экране.
/// Начатая на другом языке глава остаётся в списке: место в ней не должно потеряться.
List<Chapter> withTranslated(
  List<Chapter> own,
  List<Chapter> other, {
  Map<String, ChapterProgressData> read = const {},
}) {
  final touched = {
    for (final c in own)
      if (read[c.id] != null) c.sort,
  };
  bool begun(Chapter c) => read[c.id]?.finished == false && !touched.contains(c.sort);
  final have = {for (final c in own) ?(c.externalUrl == null ? c.sort : null)};
  return [
    ...own,
    for (final c in other)
      if (c.externalUrl == null && (own.isEmpty || c.number != null) && (!have.contains(c.sort) || begun(c)))
        c,
  ]..sort((a, b) {
    final n = a.sort.compareTo(b.sort);
    return n != 0 ? n : (a.publishedAt ?? DateTime(0)).compareTo(b.publishedAt ?? DateTime(0));
  });
}
