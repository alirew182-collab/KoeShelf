/// Фраза субтитров, время в миллисекундах.
class Cue {
  const Cue(this.start, this.end, this.text, [this.who]);
  final int start, end;
  final String text;
  final String? who;
}

final _time = RegExp(r'(?:(\d+):)?(\d{1,2}):(\d{1,2})[.,](\d{1,3})');
int? _ms(String s) {
  final m = _time.firstMatch(s);
  if (m == null) return null;
  return (int.parse(m[1] ?? '0') * 3600 + int.parse(m[2]!) * 60 + int.parse(m[3]!)) * 1000 +
      int.parse(m[4]!.padRight(3, '0'));
}

/// Читает SRT и WebVTT. Испорченная фраза пропускается, остальные остаются.
List<Cue> parseSubtitles(String s) {
  final out = <Cue>[];
  for (final block in s.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split(RegExp(r'\n[ \t]*\n'))) {
    final l = block.split('\n'), i = l.indexWhere((x) => x.contains('-->'));
    if (i < 0) continue;
    final t = l[i].split('-->'), a = _ms(t[0]), b = _ms(t[1]);
    if (a == null || b == null || b < a) continue;
    var text = l.skip(i + 1).join('\n');
    final who = RegExp(r'<v(?:\.\S+)?\s+([^>]+)>').firstMatch(text)?[1]?.trim();
    text = text
        .replaceAll(RegExp(r'<[^>]*>|\{\\[^}]*\}'), '')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .trim();
    if (text.isNotEmpty) out.add(Cue(a, b, text, who));
  }
  return out..sort((a, b) => a.start - b.start);
}

String _stamp(int ms, String dot) {
  String p(int v, [int n = 2]) => '$v'.padLeft(n, '0');
  return '${p(ms ~/ 3600000)}:${p(ms ~/ 60000 % 60)}:${p(ms ~/ 1000 % 60)}$dot${p(ms % 1000, 3)}';
}

/// Пустая строка внутри фразы закончила бы её раньше времени.
String _body(String s) => s.trim().replaceAll(RegExp(r'\n\s*\n'), '\n');

String toSrt(List<Cue> l) => [
  for (final (i, c) in l.indexed)
    '${i + 1}\n${_stamp(c.start, ',')} --> ${_stamp(c.end, ',')}\n${_body(c.text).replaceAll('-->', '→')}\n',
].join('\n');

String toVtt(List<Cue> l) {
  String safe(String s) => _body(s).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  return [
    'WEBVTT\n',
    for (final c in l)
      '${_stamp(c.start, '.')} --> ${_stamp(c.end, '.')}\n${c.who == null ? '' : '<v ${safe(c.who!)}>'}${safe(c.text)}\n',
  ].join('\n');
}
