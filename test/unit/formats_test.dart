import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/downloads/download_manager.dart';
import 'package:koeshelf/features/reader/book.dart';
import 'package:koeshelf/features/reader/formats.dart';

import 'reader_test.dart' show png, zip;

/// Тестовый текст в кодировке Windows-1251.
Uint8List win(String s) => Uint8List.fromList([
  for (final c in s.codeUnits)
    c < 0x80
        ? c
        : c >= 0x410 && c <= 0x44F
        ? c - 0x410 + 0xC0
        : {0x401: 0xA8, 0x451: 0xB8, 0x2014: 0x97, 0xAB: 0xAB, 0xBB: 0xBB}[c]!,
]);
Uint8List u(String s) => Uint8List.fromList(utf8.encode(s));

String fb2(String enc) =>
    '<?xml version="1.0" encoding="$enc"?>'
    '<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink">'
    '<description><title-info><book-title>Тестовая книга</book-title></title-info></description>'
    '<body><section><title><p>Глава 1</p><p>Начало</p></title><p>Ещё <strong>жирный</strong> и <emphasis>курсив</emphasis>.</p>'
    '<image l:href="#a.png"/><empty-line/><cite><p>Цитата</p></cite></section>'
    '<section><title><p>Глава 2</p></title><p>Конец — «всё».</p></section></body>'
    '<body name="notes"><section><p>Сноска</p></section></body>'
    '<binary id="a.png" content-type="image/png">${base64.encode(png)}</binary></FictionBook>';

Uint8List mobi({int compression = 1, int encryption = 0, required List<int> text}) {
  final head = Uint8List(260), h = ByteData.sublistView(head);
  h
    ..setUint16(0, compression)
    ..setUint32(4, text.length)
    ..setUint16(8, 1)
    ..setUint16(12, encryption)
    ..setUint32(20, 232)
    ..setUint32(28, 65001)
    ..setUint32(108, 2);
  head.setAll(16, latin1.encode('MOBI'));
  final recs = [head, text, png];
  final out = Uint8List(78 + recs.length * 8 + 2), d = ByteData.sublistView(out);
  out.setAll(60, latin1.encode('BOOKMOBI'));
  d.setUint16(76, recs.length);
  var at = out.length;
  for (var i = 0; i < recs.length; i++) {
    d.setUint32(78 + i * 8, at);
    at += recs[i].length;
  }
  return Uint8List.fromList([...out, for (final r in recs) ...r]);
}

void main() {
  test('FB2 в UTF-8, Windows-1251 и в архиве', () {
    for (final b in [
      parseBook(u(fb2('utf-8')), 'Книга.FB2'),
      parseBook(win(fb2('windows-1251')), 'a.fb2'),
      parseBook(zip({'a.fb2': u(fb2('utf-8'))}), 'a.fb2.zip'),
    ]) {
      expect(b.title, 'Тестовая книга');
      expect(b.chapters.map((c) => c.$1), ['Глава 1 Начало', 'Глава 2', 'Примечания']);
      expect(b.blocks[1].text, 'Ещё жирный и курсив.');
      expect(b.blocks[1].runs.where((r) => r.$2).single.$1, 'жирный');
      expect(b.blocks[1].runs.where((r) => r.$3).single.$1, 'курсив');
      expect(b.images[b.blocks[2].image], png);
      expect(b.blocks[3].quote, isTrue);
      expect(b.blocks[5].text, 'Конец — «всё».');
    }
  });

  test('TXT: главы, кодировка, жёсткие переносы', () {
    final b = parseBook(
      win('Глава 1. Тест\r\nПервый абзац.\r\nВторой абзац.\r\n\r\nЭпилог\r\nЁлка.'),
      'a.txt',
    );
    expect(b.chapters.map((c) => c.$1), ['Глава 1. Тест', 'Эпилог']);
    expect(b.blocks.last.text, 'Ёлка.');
    final line = 'слово ' * 11;
    final w = parseBook(u('$line\n$line\n$line\n\n$line\n$line\n'), 'a.txt');
    expect(w.blocks.length, 2);
    final u16 = Uint8List.fromList([0xFF, 0xFE, 0x22, 0x04]);
    expect(parseBook(u16, 'a.txt').blocks.single.text, 'Т');
    expect(() => parseBook(u(' \n '), 'a.txt'), throwsA(isA<AppError>()));
  });

  test('Markdown и HTML', () {
    final m = parseBook(u('# Тест\n\nТекст **жирный** и\nдальше\n\n- пункт\n> цитата'), 'a.md');
    expect(m.blocks.map((b) => b.text), ['Тест', 'Текст жирный и дальше', '• пункт', 'цитата']);
    final src = 'data:image/png;base64,${base64.encode(png)}';
    final h = parseBook(
      u('<title>Тест</title><h1>Раз</h1><p>Два</p><img src="$src"><img src="http://x/y.png">'),
      'a.html',
    );
    expect((h.title, h.blocks.length, h.images.length), ('Тест', 3, 1));
  });

  test('DOCX и ODT', () {
    const w = 'xmlns:w="http://w" xmlns:r="http://r" xmlns:a="http://a"';
    final d = parseBook(
      zip({
        'word/styles.xml': u(
          '<w:styles $w><w:style w:styleId="1"><w:name w:val="heading 1"/></w:style></w:styles>',
        ),
        'word/_rels/document.xml.rels': u(
          '<Relationships><Relationship Id="r1" Target="media/1.png"/></Relationships>',
        ),
        'word/media/1.png': png,
        'word/document.xml': u(
          '<w:document $w><w:body><w:p><w:pPr><w:pStyle w:val="1"/></w:pPr><w:r><w:t>Глава</w:t></w:r></w:p>'
          '<w:p><w:r><w:rPr><w:b/></w:rPr><w:t>Жир</w:t></w:r><w:r><w:rPr><w:b w:val="0"/></w:rPr><w:t>ный</w:t></w:r></w:p>'
          '<w:p><w:r><w:drawing><a:blip r:embed="r1"/></w:drawing></w:r></w:p></w:body></w:document>',
        ),
      }),
      'a.docx',
    );
    expect(d.chapters, [('Глава', 0)]);
    expect(d.blocks[1].runs, [('Жир', true, false), ('ный', false, false)]);
    expect(d.images[d.blocks[2].image], png);
    final o = parseBook(
      zip({
        'content.xml': u(
          '<o xmlns:text="t"><text:h text:outline-level="1">Глава</text:h><text:p>Тест</text:p></o>',
        ),
      }),
      'a.odt',
    );
    expect((o.chapters.length, o.blocks.last.text), (1, 'Тест'));
  });

  test('RTF: кириллица двух видов, стили, служебные группы', () {
    final b = parseBook(
      Uint8List.fromList(
        latin1.encode(
          r"{\rtf1\ansi\ansicpg1251{\fonttbl{\f0 Arial;}}{\*\generator Test;}\'d2\'e5\'f1\'f2 {\b \'e6\'e8\'f0}\par "
          r'\uc1\u1058?\u1077?\u1089?\u1090? \{x\}\par}',
        ),
      ),
      'a.rtf',
    );
    expect(b.blocks.map((x) => x.text), ['Тест жир', 'Тест {x}']);
    expect(b.blocks[0].runs.last.$2, isTrue);
  });

  test('MOBI: без сжатия, PalmDOC, картинки, DRM', () {
    const page =
        '<html><body><h1>Глава 1</h1><p>Тест</p><mbp:pagebreak/><img recindex="00001"/><p>Конец</p></body></html>';
    final b = parseBook(mobi(text: u(page)), 'a.mobi');
    expect(b.blocks.map((x) => x.text), ['Глава 1', 'Тест', '', 'Конец']);
    expect(b.images.values.single, png);
    // «abcabcabc d»: литералы, ссылка назад на 3 байта длиной 6, пробел с буквой.
    final c = mobi(compression: 2, text: [0x61, 0x62, 0x63, 0x80 | (3 << 3 >> 8), (3 << 3 & 0xFF) | 3, 0xE4]);
    expect(parseBook(c, 'a.mobi').blocks.single.text, 'abcabcabc d');
    expect(() => parseBook(mobi(text: u(page), encryption: 2), 'a.azw'), throwsA(isA<AppError>()));
  });

  test('виды файлов', () {
    expect(
      [
        for (final f in ['a.fb2', 'a.FB2.zip', 'a.docx', 'a.cbt', 'a.cbr', 'a.zip', 'a.pdf', 'a.exe'])
          mediaKind(f),
      ],
      ['epub', 'epub', 'epub', 'cbz', 'cbz', 'cbz', 'pdf', null],
    );
  });

  test('CBT открывается, RAR объясняется', () async {
    final dir = Directory.systemTemp.createTempSync('koeshelf_fmt');
    addTearDown(() => dir.deleteSync(recursive: true));
    final tar = File('${dir.path}/a.cbt')
      ..writeAsBytesSync(TarEncoder().encodeBytes(Archive()..add(ArchiveFile.bytes('1.png', png))));
    final b = await ImageBook.open(tar.path, 'cbz');
    expect(await b.page(0), png);
    expect(b.sizes[0], isNotNull);
    final rar = File('${dir.path}/a.cbr')..writeAsBytesSync(latin1.encode('Rar!....'));
    await expectLater(
      ImageBook.open(rar.path, 'cbz'),
      throwsA(isA<AppError>().having((e) => '$e', 'текст', contains('RAR'))),
    );
  });
}
