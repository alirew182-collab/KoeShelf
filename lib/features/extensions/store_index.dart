import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

/// Что список говорит о сайте: на каких языках он читается и какой у него адрес.
typedef SiteInfo = ({List<String> langs, String home});

String baseLang(String code) => switch (code.toLowerCase().split('-').first) {
  'multi' || 'other' || '' => 'all',
  final c => c,
};

/// Разбирает `index.pb`: protobuf, обычно сжатый. Движки отдают только один язык на расширение, а здесь они все.
Map<String, SiteInfo> readStoreIndex(List<int> raw) {
  final zipped = raw.length > 2 && raw[0] == 0x1f && raw[1] == 0x8b;
  final b = Uint8List.fromList(zipped ? gzip.decode(raw) : raw);
  final out = <String, SiteInfo>{};
  for (final list in _fields(b, 101)) {
    for (final e in _fields(list, 1)) {
      final pkg = _text(e, 2), langs = <String>{};
      if (pkg.isEmpty) continue;
      var home = '';
      for (final s in _fields(e, 8)) {
        langs.add(baseLang(_text(s, 3)));
        if (home.isEmpty) home = _text(s, 4);
      }
      out[pkg] = (langs: langs.toList(), home: Uri.tryParse(home)?.host ?? '');
    }
  }
  return out;
}

String _text(Uint8List b, int field) {
  final x = _fields(b, field).firstOrNull;
  return x == null ? '' : utf8.decode(x, allowMalformed: true);
}

/// Вложенные сообщения и строки поля [field]; остальные поля пропускаются.
Iterable<Uint8List> _fields(Uint8List b, int field) sync* {
  var i = 0;
  int number() {
    var r = 0, shift = 0;
    while (true) {
      if (i >= b.length || shift > 63) throw const FormatException('Список сайтов повреждён');
      final x = b[i++];
      r |= (x & 127) << shift;
      if (x < 128) return r;
      shift += 7;
    }
  }

  while (i < b.length) {
    final tag = number();
    switch (tag & 7) {
      case 0:
        number();
      case 1:
        i += 8;
      case 2:
        final n = number();
        if (n < 0 || i + n > b.length) throw const FormatException('Список сайтов повреждён');
        if (tag >> 3 == field) yield Uint8List.sublistView(b, i, i + n);
        i += n;
      case 5:
        i += 4;
      default:
        throw const FormatException('Список сайтов повреждён');
    }
  }
}
