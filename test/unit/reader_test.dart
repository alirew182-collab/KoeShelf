import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/reader/book.dart';

/// Прозрачный PNG 1×1.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

Uint8List zip(Map<String, List<int>> files) {
  final a = Archive();
  for (final e in files.entries) {
    a.addFile(ArchiveFile.bytes(e.key, e.value));
  }
  return ZipEncoder().encodeBytes(a);
}

Uint8List epub({String? encryption}) => zip({
  'META-INF/container.xml': utf8.encode(
    '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
    '<rootfile full-path="OPS/book.opf"/></rootfiles></container>',
  ),
  if (encryption != null) 'META-INF/encryption.xml': utf8.encode(encryption),
  'OPS/book.opf': utf8.encode(
    '<package xmlns="http://www.idpf.org/2007/opf" xmlns:dc="http://purl.org/dc/elements/1.1/">'
    '<metadata><dc:title>Тестовая книга</dc:title></metadata><manifest>'
    '<item id="b" href="text/two.xhtml"/><item id="a" href="text/one%201.xhtml"/></manifest>'
    '<spine><itemref idref="a"/><itemref idref="b"/></spine></package>',
  ),
  'OPS/text/one 1.xhtml': utf8.encode(
    '<html><body><h1>Глава 1</h1><p>Первый <b>жирный</b> абзац.</p><img src="../img/1.png"/>'
    '<script>alert(1)</script></body></html>',
  ),
  'OPS/text/two.xhtml': utf8.encode('<html><body><h2>Глава 2</h2><div>Второй<br/>абзац</div></body></html>'),
  'OPS/img/1.png': png,
});

void main() {
  test('страницы идут в естественном порядке', () {
    final l = ['p10.jpg', 'p2.jpg', 'P1.jpg', 'a/03.png']..sort(naturalCompare);
    expect(l, ['a/03.png', 'P1.jpg', 'p2.jpg', 'p10.jpg']);
  });

  test('CBZ: только картинки, без служебных файлов', () async {
    final dir = Directory.systemTemp.createTempSync('koeshelf_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/t.cbz')
      ..writeAsBytesSync(
        zip({
          '10.png': png,
          '2.png': png,
          '__MACOSX/2.png': png,
          'info.xml': [1],
          '.x.png': png,
        }),
      );
    final b = await ImageBook.open(f.path, 'cbz');
    expect(b.length, 2);
    expect(await b.page(0), png);
    expect(await b.page(0), png, reason: 'повторное чтение после выгрузки');
    b.close();
    final bad = File('${dir.path}/bad.cbz')..writeAsStringSync('не архив');
    await expectLater(ImageBook.open(bad.path, 'cbz'), throwsA(isA<AppError>()));
  });

  test('EPUB: порядок из spine, заголовки, картинки', () {
    final b = EpubBook.parse(epub());
    expect(b.title, 'Тестовая книга');
    expect(b.chapters, [('Глава 1', 0), ('Глава 2', 3)]);
    expect(b.blocks[1].text, 'Первый жирный абзац.');
    expect(b.blocks[1].runs.any((r) => r.$2 && r.$1 == 'жирный'), isTrue);
    expect(b.blocks[2].image, 'OPS/img/1.png');
    expect(b.blocks.last.text, 'Второй\nабзац');
    expect(b.blocks.any((x) => x.text.contains('alert')), isFalse);
  });

  test('EPUB с DRM не открывается', () {
    final e = epub(
      encryption: '<encryption><EncryptedData><CipherData><CipherReference URI="OPS/text/two.xhtml"/></CipherData></EncryptedData></encryption>',
    );
    expect(() => EpubBook.parse(e), throwsA(isA<AppError>()));
  });
}
