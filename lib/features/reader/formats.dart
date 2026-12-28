import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../core/errors.dart';
import 'book.dart';
import '../../core/i18n.dart';

typedef _Run = (String, bool, bool);

const _cp1251 = 'ЂЃ‚ѓ„…†‡€‰Љ‹ЊЌЋЏђ‘’“”•–—\uFFFD™љ›њќћџ\u00A0ЎўЈ¤Ґ¦§Ё©Є«¬\u00AD®Ї°±Ііґµ¶·ё№є»јЅѕї';

String cp1251(List<int> b) => String.fromCharCodes([
  for (final c in b)
    c < 0x80
        ? c
        : c >= 0xC0
        ? c - 0xC0 + 0x410
        : _cp1251.codeUnitAt(c - 0x80),
]);

/// Кодировка по метке, по содержимому, по объявлению; иначе Windows-1251, обычная для русских книг.
String decodeText(Uint8List b) {
  if (b.length > 2 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF) {
    return utf8.decode(b.sublist(3), allowMalformed: true);
  }
  if (b.length > 1 && (b[0] == 0xFF && b[1] == 0xFE || b[0] == 0xFE && b[1] == 0xFF)) {
    final d = ByteData.sublistView(b);
    final e = b[0] == 0xFF ? Endian.little : Endian.big;
    return String.fromCharCodes([for (var i = 2; i + 1 < b.length; i += 2) d.getUint16(i, e)]);
  }
  try {
    return utf8.decode(b);
  } on FormatException {
    final head = latin1.decode(b.sublist(0, b.length < 1024 ? b.length : 1024)).toLowerCase();
    return RegExp('(encoding|charset)=["\']?utf-8').hasMatch(head)
        ? utf8.decode(b, allowMalformed: true)
        : cp1251(b);
  }
}

EpubBook parseBook(Uint8List bytes, String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.zip') || n.endsWith('.fbz')) {
    final f = unzipSafe(bytes).where((f) => f.name.toLowerCase().endsWith('.fb2')).firstOrNull;
    if (f == null) throw AppError(tr('В архиве нет книги FB2.'));
    return _fb2(f.readBytes()!);
  }
  return switch (p.extension(n)) {
    '.epub' => EpubBook.parse(bytes),
    '.fb2' => _fb2(bytes),
    '.docx' => _docx(bytes),
    '.odt' => _odt(bytes),
    '.rtf' => _rtf(bytes),
    '.html' || '.htm' || '.xhtml' => _html(decodeText(bytes)),
    '.md' => _markdown(decodeText(bytes)),
    '.mobi' || '.prc' || '.azw' || '.azw3' => _mobi(bytes),
    _ => _txt(decodeText(bytes)),
  };
}

EpubBook _book(String title, List<Block> blocks, [Map<String, Uint8List> images = const {}]) {
  if (blocks.isEmpty) throw AppError(tr('В книге нет текста.'));
  return EpubBook(title, blocks, [
    for (var i = 0; i < blocks.length; i++)
      if (blocks[i].heading > 0 && blocks[i].heading < 4 && blocks[i].text.trim().isNotEmpty)
        (blocks[i].text.trim().replaceAll(RegExp(r'\s+'), ' '), i),
  ], images);
}

String? _attr(XmlElement e, String local) =>
    e.attributes.where((a) => a.name.local == local).map((a) => a.value).firstOrNull;

EpubBook _fb2(Uint8List bytes) {
  final root = XmlDocument.parse(decodeText(bytes)).rootElement;
  final images = <String, Uint8List>{};
  for (final b in root.childElements.where((e) => e.localName == 'binary')) {
    try {
      images[_attr(b, 'id') ?? ''] = base64.decode(b.innerText.replaceAll(RegExp(r'\s'), ''));
    } on FormatException {
      continue;
    }
  }
  final out = <Block>[];
  void picture(XmlElement e) {
    final id = _attr(e, 'href')?.replaceFirst('#', '');
    if (images.containsKey(id)) out.add(Block(const [], image: id));
  }

  void inline(XmlElement e, List<_Run> runs, bool bold, bool italic) {
    for (final n in e.children) {
      if (n is XmlText || n is XmlCDATA) {
        runs.add((n.value!.replaceAll(RegExp(r'\s+'), ' '), bold, italic));
      } else if (n is XmlElement) {
        if (n.localName == 'image') {
          picture(n);
        } else {
          inline(n, runs, bold || n.localName == 'strong', italic || n.localName == 'emphasis');
        }
      }
    }
  }

  void walk(XmlElement e, int depth, {bool quote = false}) {
    for (final c in e.childElements) {
      switch (c.localName) {
        case 'title':
          final runs = <_Run>[];
          for (final x in c.childElements.where((x) => x.localName == 'p')) {
            if (runs.isNotEmpty) runs.add(('\n', false, false));
            inline(x, runs, false, false);
          }
          if (runs.isNotEmpty) out.add(Block(runs, heading: depth.clamp(1, 3)));
        case 'p' || 'v' || 'subtitle' || 'text-author' || 'td' || 'th' || 'date':
          final runs = <_Run>[];
          inline(c, runs, false, c.localName == 'text-author');
          if (runs.any((r) => r.$1.trim().isNotEmpty)) {
            out.add(Block(runs, heading: c.localName == 'subtitle' ? 4 : 0, quote: quote));
          }
        case 'image':
          picture(c);
        case 'section':
          walk(c, depth + 1, quote: quote);
        default:
          walk(c, depth, quote: quote || const {'cite', 'epigraph', 'poem'}.contains(c.localName));
      }
    }
  }

  for (final b in root.childElements.where((e) => e.localName == 'body')) {
    if (_attr(b, 'name') == 'notes' && !b.childElements.any((e) => e.localName == 'title')) {
      out.add(Block([(tr('Примечания'), false, false)], heading: 1));
    }
    walk(b, 1);
  }
  final title = root.descendantElements.where((e) => e.localName == 'book-title').firstOrNull?.innerText;
  return _book(title?.trim() ?? '', out, images);
}

final _chapter = RegExp(
  r'^\s*(глава|том|часть|книга|пролог|эпилог|интерлюдия|послесловие|chapter|part|prologue|epilogue)(\s|[.:]|\d|$).{0,80}$',
  caseSensitive: false,
);

EpubBook _txt(String s) {
  final lines = s.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  final full = lines.where((l) => l.trim().isNotEmpty).toList();
  // Текст с жёсткими переносами: абзацы отделены пустой строкой, а строки примерно одной длины.
  final wrapped =
      lines.length > full.length &&
      full.every((l) => l.length < 100) &&
      full.where((l) => l.length > 50).length > full.length * 0.6;
  final out = <Block>[];
  final buf = <String>[];
  void flush() {
    if (buf.isNotEmpty) out.add(Block([(buf.join(' '), false, false)]));
    buf.clear();
  }

  for (final l in lines) {
    final t = l.trim();
    if (t.isEmpty) {
      flush();
    } else if (_chapter.hasMatch(t)) {
      flush();
      out.add(Block([(t, false, false)], heading: 2));
    } else {
      buf.add(t);
      if (!wrapped) flush();
    }
  }
  flush();
  return _book('', out);
}

EpubBook _markdown(String s) {
  final out = <Block>[];
  final buf = <String>[];
  void add(String t, {int heading = 0, bool quote = false}) {
    final runs = <_Run>[];
    var at = 0;
    final clean = t.replaceAllMapped(RegExp(r'!?\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!).replaceAll('`', '');
    for (final m in RegExp(r'(\*\*|__)(.+?)\1|\*([^*\s][^*]*)\*').allMatches(clean)) {
      if (m.start > at) runs.add((clean.substring(at, m.start), false, false));
      runs.add((m[2] ?? m[3]!, m[2] != null, m[3] != null));
      at = m.end;
    }
    if (at < clean.length) runs.add((clean.substring(at), false, false));
    if (runs.isNotEmpty) out.add(Block(runs, heading: heading, quote: quote));
  }

  void flush() {
    if (buf.isNotEmpty) add(buf.join(' '));
    buf.clear();
  }

  for (final l in const LineSplitter().convert(s)) {
    final t = l.trim();
    final h = RegExp(r'^(#{1,6})\s+(.+?)#*$').firstMatch(t);
    final item = RegExp(r'^[-*+]\s+(.+)$').firstMatch(t);
    if (t.isEmpty || RegExp(r'^([-*_]\s*){3,}$').hasMatch(t) || t.startsWith('```')) {
      flush();
    } else if (h != null) {
      flush();
      add(h[2]!.trim(), heading: h[1]!.length);
    } else if (item != null) {
      flush();
      add('• ${item[1]}');
    } else if (t.startsWith('>')) {
      flush();
      add(t.substring(1).trim(), quote: true);
    } else {
      buf.add(t);
    }
  }
  flush();
  return _book('', out);
}

EpubBook _html(String s, {Uint8List? Function(String src)? image, String title = ''}) {
  final doc = html.parse(s);
  final out = <Block>[];
  final images = <String, Uint8List>{};
  if (doc.body != null) {
    EpubBook.walk(doc.body!, out, (src) {
      Uint8List? b;
      if (src.startsWith('data:image')) {
        try {
          b = UriData.parse(src).contentAsBytes();
        } on FormatException {
          return null;
        }
      } else {
        b = image?.call(src);
      }
      if (b == null) return null;
      images[src] = b;
      return src;
    });
  }
  return _book(title.isEmpty ? doc.querySelector('title')?.text.trim() ?? '' : title, out, images);
}

Map<String, ArchiveFile> _unzip(Uint8List b) => {
  for (final f in unzipSafe(b))
    if (f.isFile) f.name: f,
};

EpubBook _docx(Uint8List bytes) {
  final zip = _unzip(bytes);
  XmlDocument? xml(String n) => zip[n] == null ? null : XmlDocument.parse(utf8.decode(zip[n]!.readBytes()!));
  final doc = xml('word/document.xml');
  if (doc == null) throw AppError(tr('Это не документ Word.'));
  final rels = {
    for (final r in xml('word/_rels/document.xml.rels')?.rootElement.childElements ?? const <XmlElement>[])
      _attr(r, 'Id'): _attr(r, 'Target'),
  };
  // «Заголовок 1» в русском Word хранится стилем с номером, поэтому смотрим на имя стиля.
  final levels = <String?, int>{
    for (final s
        in xml('word/styles.xml')?.descendantElements.where((e) => e.localName == 'style') ??
            const <XmlElement>[])
      if (RegExp(r'^heading (\d)', caseSensitive: false).firstMatch(
            s.childElements
                    .where((e) => e.localName == 'name')
                    .map((e) => _attr(e, 'val') ?? '')
                    .firstOrNull ??
                '',
          )
          case final m?)
        _attr(s, 'styleId'): int.parse(m[1]!),
  };
  final out = <Block>[];
  final images = <String, Uint8List>{};
  bool on(XmlElement r, String tag) => r.childElements
      .where((e) => e.localName == 'rPr')
      .expand((e) => e.childElements)
      .any((e) => e.localName == tag && !const {'0', 'false'}.contains(_attr(e, 'val')));
  for (final para in doc.descendantElements.where((e) => e.localName == 'p' && e.name.prefix == 'w')) {
    final runs = <_Run>[];
    final style = para.descendantElements.where((e) => e.localName == 'pStyle').firstOrNull;
    for (final r in para.descendantElements.where((e) => e.localName == 'r' && e.name.prefix == 'w')) {
      final b = on(r, 'b'), i = on(r, 'i');
      for (final c in r.childElements) {
        if (c.localName == 't') runs.add((c.innerText, b, i));
        if (c.localName == 'tab') runs.add((' ', b, i));
        if (c.localName == 'br') runs.add(('\n', b, i));
        for (final blip in c.descendantElements.where((e) => e.localName == 'blip')) {
          final file = zip['word/${rels[_attr(blip, 'embed')]}'];
          if (file == null || !isImageName(file.name)) continue;
          images[file.name] ??= file.readBytes()!;
          out.add(Block(const [], image: file.name));
        }
      }
    }
    if (runs.any((r) => r.$1.trim().isNotEmpty)) {
      out.add(Block(runs, heading: style == null ? 0 : levels[_attr(style, 'val')] ?? 0));
    }
  }
  return _book('', out, images);
}

EpubBook _odt(Uint8List bytes) {
  final f = _unzip(bytes)['content.xml'];
  if (f == null) throw AppError(tr('Это не документ ODT.'));
  final out = <Block>[];
  for (final e in XmlDocument.parse(utf8.decode(f.readBytes()!)).descendantElements) {
    if (e.name.prefix != 'text' || (e.localName != 'p' && e.localName != 'h')) continue;
    if (e.innerText.trim().isEmpty) continue;
    out.add(
      Block([
        (e.innerText, false, false),
      ], heading: e.localName == 'h' ? int.tryParse(_attr(e, 'outline-level') ?? '') ?? 1 : 0),
    );
  }
  return _book('', out);
}

EpubBook _rtf(Uint8List bytes) {
  final s = latin1.decode(bytes);
  if (!s.startsWith(r'{\rtf')) throw AppError(tr('Это не документ RTF.'));
  final out = <Block>[];
  var runs = <_Run>[];
  var text = StringBuffer();
  final raw = <int>[];
  var bold = false, italic = false, skip = false, fallback = 1, drop = 0;
  final stack = <(bool, bool, bool, int)>[];
  void bytesOut() {
    if (raw.isNotEmpty) text.write(cp1251(raw));
    raw.clear();
  }

  void run() {
    bytesOut();
    if (text.isNotEmpty) runs.add((text.toString(), bold, italic));
    text = StringBuffer();
  }

  void para() {
    run();
    if (runs.any((r) => r.$1.trim().isNotEmpty)) {
      final t = runs.map((r) => r.$1).join();
      out.add(Block(runs, heading: _chapter.hasMatch(t) ? 2 : 0));
    }
    runs = [];
  }

  const hidden = {
    'fonttbl',
    'colortbl',
    'stylesheet',
    'info',
    'pict',
    'header',
    'footer',
    'object',
    'themedata', //
    'headerl',
    'headerr',
    'footerl',
    'footerr',
    'listtable',
    'listoverridetable',
    'generator',
  };
  final token = RegExp(
    r"\\'([0-9a-fA-F]{2})|\\([a-zA-Z]+)(-?\d+)? ?|\\([^a-zA-Z])|([{}])|([^\\{}]+)",
    dotAll: true,
  );
  for (final m in token.allMatches(s)) {
    if (m[5] == '{') {
      run();
      stack.add((bold, italic, skip, fallback));
    } else if (m[5] == '}') {
      if (!skip) run();
      if (stack.isEmpty) break;
      (bold, italic, skip, fallback) = stack.removeLast();
    } else if (m[2] != null) {
      final word = m[2]!, arg = int.tryParse(m[3] ?? '');
      if (hidden.contains(word)) skip = true;
      if (skip) continue;
      switch (word) {
        case 'par' || 'sect' || 'page' || 'row':
          para();
        case 'line':
          bytesOut();
          text.write('\n');
        case 'tab' || 'cell':
          bytesOut();
          text.write(' ');
        case 'b':
          run();
          bold = arg != 0;
        case 'i':
          run();
          italic = arg != 0;
        case 'plain':
          run();
          bold = italic = false;
        case 'uc':
          fallback = arg ?? 1;
        case 'u':
          bytesOut();
          text.writeCharCode((arg ?? 0) & 0xFFFF);
          drop = fallback;
        case 'emdash':
          bytesOut();
          text.write('—');
        case 'endash':
          bytesOut();
          text.write('–');
        case 'laquo' || 'ldblquote':
          bytesOut();
          text.write('«');
        case 'raquo' || 'rdblquote':
          bytesOut();
          text.write('»');
      }
    } else if (m[4] == '*') {
      skip = true;
    } else if (!skip) {
      if (m[1] != null) {
        drop > 0 ? drop-- : raw.add(int.parse(m[1]!, radix: 16));
      } else if (m[4] != null) {
        if (m[4] == '~') raw.add(0xA0);
        if (const {r'\', '{', '}'}.contains(m[4])) raw.add(m[4]!.codeUnitAt(0));
      } else {
        var t = m[6]!.replaceAll(RegExp(r'[\r\n]'), '');
        final n = drop.clamp(0, t.length);
        t = t.substring(n);
        drop -= n;
        raw.addAll(latin1.encode(t));
      }
    }
  }
  para();
  return _book('', out);
}

/// MOBI/AZW без защиты. Сжатие HUFF/CDIC не поддерживается.
EpubBook _mobi(Uint8List b) {
  final d = ByteData.sublistView(b);
  if (b.length < 100 || latin1.decode(b.sublist(60, 68)) != 'BOOKMOBI') {
    throw AppError(tr('Это не книга MOBI.'));
  }
  final count = d.getUint16(76);
  Uint8List rec(int i) =>
      b.sublist(d.getUint32(78 + i * 8), i + 1 < count ? d.getUint32(78 + (i + 1) * 8) : b.length);
  final head = rec(0), h = ByteData.sublistView(head);
  if (h.getUint16(12) != 0) {
    throw AppError(tr('Книга защищена DRM. KoeShelf открывает только книги без защиты.'));
  }
  final compression = h.getUint16(0);
  if (compression != 1 && compression != 2) {
    throw AppError(tr('Этот вид MOBI не поддерживается. Пересохраните книгу в EPUB или FB2.'));
  }
  final hasHeader = head.length > 116 && latin1.decode(head.sublist(16, 20)) == 'MOBI';
  final headerLength = hasHeader ? h.getUint32(20) : 0;
  final flags = headerLength >= 228 && head.length > 244 ? h.getUint16(242) : 0;
  final text = BytesBuilder();
  for (var i = 1; i <= h.getUint16(8) && i < count; i++) {
    var r = rec(i);
    for (var bit = 15; bit > 0; bit--) {
      if (flags & (1 << bit) == 0) continue;
      var size = 0, shift = 0;
      for (var k = r.length - 1; k >= 0 && shift < 28; k--) {
        size |= (r[k] & 0x7F) << shift;
        shift += 7;
        if (r[k] & 0x80 != 0) break;
      }
      r = r.sublist(0, (r.length - size).clamp(0, r.length));
    }
    if (flags & 1 != 0 && r.isNotEmpty) r = r.sublist(0, (r.length - (r.last & 3) - 1).clamp(0, r.length));
    text.add(compression == 2 ? _palmDoc(r) : r);
  }
  final all = text.takeBytes();
  final encoding = hasHeader ? h.getUint32(28) : 1252;
  final s = encoding == 65001 ? utf8.decode(all, allowMalformed: true) : decodeText(all);
  final first = hasHeader ? h.getUint32(108) : 0;
  final src = RegExp(r'recindex="?(\d+)"?');
  return _html(
    // Служебные теги без закрытия вложили бы всю книгу друг в друга.
    s.replaceAll(RegExp(r'</?mbp:[^>]*>'), '<hr/>').replaceAllMapped(src, (m) => 'src="rec:${m[1]}"'),
    title: hasHeader && h.getUint32(84) + h.getUint32(88) <= head.length
        ? utf8.decode(head.sublist(h.getUint32(84), h.getUint32(84) + h.getUint32(88)), allowMalformed: true)
        : '',
    image: (name) {
      final id = name.startsWith('rec:')
          ? int.tryParse(name.substring(4))
          : int.tryParse(RegExp(r'^kindle:embed:(\w+)').firstMatch(name)?[1] ?? '', radix: 32);
      if (id == null || id < 1 || first + id - 1 >= count) return null;
      return rec(first + id - 1);
    },
  );
}

Uint8List _palmDoc(Uint8List s) {
  final out = <int>[];
  for (var i = 0; i < s.length;) {
    final c = s[i++];
    if (c >= 1 && c <= 8) {
      for (var k = 0; k < c && i < s.length; k++) {
        out.add(s[i++]);
      }
    } else if (c < 0x80) {
      out.add(c);
    } else if (c >= 0xC0) {
      out
        ..add(0x20)
        ..add(c ^ 0x80);
    } else if (i < s.length) {
      final v = c << 8 | s[i++], dist = v >> 3 & 0x7FF;
      if (dist == 0 || dist > out.length) continue;
      for (var k = 0; k < (v & 7) + 3; k++) {
        out.add(out[out.length - dist]);
      }
    }
  }
  return Uint8List.fromList(out);
}
