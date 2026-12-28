import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive_io.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../core/errors.dart';
import '../../core/network/safe_image.dart' show checkSize;
import '../downloads/download_manager.dart' show imageExt;
import 'formats.dart';
import '../../core/i18n.dart';

/// Сравнение имён «как в проводнике»: 2.jpg раньше 10.jpg.
int naturalCompare(String a, String b) {
  final r = RegExp(r'\d+|\D+');
  final x = r.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final y = r.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final m = BigInt.tryParse(x[i]), n = BigInt.tryParse(y[i]);
    final c = m != null && n != null ? m.compareTo(n) : x[i].compareTo(y[i]);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

bool isImageName(String name) =>
    imageExt.contains(p.extension(name).replaceFirst('.', '').toLowerCase()) &&
    !p.basename(name).startsWith('.') &&
    !name.startsWith('__MACOSX');

/// Страницы-картинки. Каждая распаковывается только при показе и вне потока интерфейса,
/// чтобы прокрутка не дёргалась.
abstract class ImageBook {
  int get length;
  Future<Uint8List> read(int i);

  /// Настоящие размеры страниц: место под них известно до показа, и лента не прыгает.
  final sizes = <int, ui.Size>{};
  final _cache = <int, Uint8List>{};

  Future<Uint8List> page(int i) async {
    final hit = _cache.remove(i);
    if (hit != null) return _cache[i] = hit;
    final b = await read(i);
    if (!sizes.containsKey(i)) {
      try {
        final d = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List(b));
        final size = ui.Size(d.width.toDouble(), d.height.toDouble());
        d.dispose();
        checkSize(size.width, size.height);
        sizes[i] = size;
      } on AppError {
        rethrow;
      } catch (_) {
        throw AppError(tr('Страница повреждена.'));
      }
    }
    _cache[i] = b;
    if (_cache.length > 8) _cache.remove(_cache.keys.first);
    return b;
  }

  void close() => _cache.clear();

  static Future<ImageBook> open(String path, String kind) async {
    if (kind == 'folder') {
      final files =
          Directory(path)
              .listSync()
              .whereType<File>()
              .where((f) => isImageName(f.path))
              .map((f) => f.path)
              .toList()
            ..sort(naturalCompare);
      if (files.isEmpty) throw AppError(tr('В папке нет картинок.'));
      return _FolderBook(files);
    }
    final names = await Isolate.run(() => _names(path));
    if (names.isEmpty) throw AppError(tr('В архиве нет картинок.'));
    return _ArchiveBook(path, names);
  }

  static List<String> _names(String path) => _archive(
    path,
    (a) => [
      for (final f in a.files)
        if (f.isFile && isImageName(f.name)) f.name,
    ]..sort(naturalCompare),
  );

  static T _archive<T>(String path, T Function(Archive) use) {
    final input = InputFileStream(path);
    try {
      final head = input.readBytes(4).toUint8List();
      input.reset();
      if (String.fromCharCodes(head) == 'Rar!') {
        throw AppError(tr('Внутри архив RAR, он не поддерживается. Пересохраните файл в CBZ.'));
      }
      final zip = head.length == 4 && head[0] == 0x50 && head[1] == 0x4B;
      return use(zip ? ZipDecoder().decodeStream(input) : TarDecoder().decodeStream(input));
    } on AppError {
      rethrow;
    } catch (_) {
      throw AppError(tr('Архив повреждён или это не CBZ.'));
    } finally {
      input.closeSync();
    }
  }
}

/// Страницы главы из сети. Читается одна страница, следующие две готовятся заранее.
class NetBook extends ImageBook {
  NetBook(this.urls, this._load, this._renew);
  List<String> urls;
  final Future<Uint8List> Function(String url) _load;

  /// Адреса страниц живут 15 минут: после отказа берутся новые.
  final Future<List<String>> Function() _renew;
  final _pending = <int, Future<Uint8List>>{};

  @override
  int get length => urls.length;

  @override
  Future<Uint8List> page(int i) async {
    final b = await super.page(i);
    for (final n in [i + 1, i + 2]) {
      if (n < length && !_cache.containsKey(n)) super.page(n).ignore();
    }
    return b;
  }

  @override
  Future<Uint8List> read(int i) => _pending[i] ??= _get(i).whenComplete(() {
    // Без return: remove отдаёт это же ожидание, и страница ждала бы саму себя.
    _pending.remove(i);
  });

  Future<Uint8List> _get(int i) async {
    try {
      return await _load(urls[i]);
    } catch (_) {
      final fresh = await _renew();
      if (fresh.length == urls.length) urls = fresh;
      return _load(urls[i]);
    }
  }
}

class _FolderBook extends ImageBook {
  _FolderBook(this.files);
  final List<String> files;
  @override
  int get length => files.length;
  @override
  Future<Uint8List> read(int i) => File(files[i]).readAsBytes();
}

class _ArchiveBook extends ImageBook {
  _ArchiveBook(this.path, this.names);
  final String path;
  final List<String> names;
  static const _maxPage = 80 << 20;

  @override
  int get length => names.length;
  @override
  Future<Uint8List> read(int i) => _extract(path, names[i]);

  /// Отдельная функция, чтобы в изолят уходили только путь и имя.
  static Future<Uint8List> _extract(String path, String name) => Isolate.run(
    () => ImageBook._archive(path, (a) {
      final f = a.files.firstWhere((f) => f.name == name);
      if (f.size > _maxPage) throw AppError(tr('Страница слишком большая.'));
      return f.readBytes() ?? (throw AppError(tr('Страница повреждена.')));
    }),
  );
}

/// Кусок текста книги. [image] — путь внутри архива.
class Block {
  const Block(this.runs, {this.heading = 0, this.image, this.quote = false});
  final List<(String text, bool bold, bool italic)> runs;
  final int heading;
  final String? image;
  final bool quote;
  String get text => runs.map((r) => r.$1).join();
}

/// Книга с текстом: EPUB, FB2 и другие форматы сводятся к одному виду.
class EpubBook {
  const EpubBook(this.title, this.blocks, this.chapters, this.images);
  final String title;
  final List<Block> blocks;

  /// Оглавление: название и номер блока.
  final List<(String, int)> chapters;
  final Map<String, Uint8List> images;

  static Future<EpubBook> open(String path) => Isolate.run(() {
    try {
      return parseBook(File(path).readAsBytesSync(), path);
    } on AppError {
      rethrow;
    } catch (_) {
      throw AppError(tr('Книга повреждена или формат не распознан.'));
    }
  });

  static EpubBook parse(Uint8List bytes) {
    final files = {
      for (final f in unzipSafe(bytes))
        if (f.isFile) f.name: f,
    };
    String read(String name) {
      final b = files[name]?.readBytes();
      if (b == null) throw AppError(tr('Книга повреждена: нет нужного файла.'));
      return utf8.decode(b, allowMalformed: true);
    }

    if (files.containsKey('META-INF/encryption.xml') &&
        read('META-INF/encryption.xml').contains('EncryptedData')) {
      // Встроенные шрифты тоже бывают «зашифрованы»; закрыт ли текст, видно по его адресам.
      final enc = XmlDocument.parse(read('META-INF/encryption.xml'));
      final uris = enc.descendantElements
          .where((e) => e.localName == 'CipherReference')
          .map((e) => e.getAttribute('URI') ?? '');
      if (uris.any((u) => RegExp(r'\.x?html?$').hasMatch(u))) {
        throw AppError(tr('Книга защищена DRM. KoeShelf открывает только книги без защиты.'));
      }
    }
    final opfPath = XmlDocument.parse(read('META-INF/container.xml')).descendantElements
        .firstWhere((e) => e.localName == 'rootfile')
        .getAttribute('full-path')!;
    final base = p.url.dirname(opfPath);
    String at(String from, String href) {
      var clean = href.split('#').first;
      try {
        clean = Uri.decodeFull(clean);
      } catch (_) {
        // «100%.png»: знак процента без кода, берём как написано.
      }
      return p.url.normalize(from == '.' ? clean : p.url.join(from, clean));
    }

    final opf = XmlDocument.parse(read(opfPath));
    Iterable<XmlElement> all(String n) => opf.descendantElements.where((e) => e.localName == n);
    final items = {for (final i in all('item')) i.getAttribute('id'): at(base, i.getAttribute('href') ?? '')};
    final blocks = <Block>[];
    final chapters = <(String, int)>[];
    final images = <String, Uint8List>{};
    for (final ref in all('itemref')) {
      final path = items[ref.getAttribute('idref')];
      if (path == null || !files.containsKey(path)) continue;
      final start = blocks.length;
      final body = html.parse(read(path)).body;
      if (body == null) continue;
      walk(body, blocks, (src) {
        final name = at(p.url.dirname(path), src);
        if (!files.containsKey(name) || !isImageName(name)) return null;
        images[name] ??= files[name]!.readBytes()!;
        return name;
      });
      if (blocks.length == start) continue;
      final head = blocks.skip(start).where((b) => b.heading > 0 && b.text.trim().isNotEmpty).firstOrNull;
      if (head != null) chapters.add((head.text.trim(), start));
    }
    if (blocks.isEmpty) throw AppError(tr('В книге нет текста.'));
    return EpubBook(all('title').firstOrNull?.innerText.trim() ?? '', blocks, chapters, images);
  }

  static const _block = {
    'p',
    'div',
    'section',
    'article',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'li',
    'blockquote',
    'ul',
    'ol', //
    'table',
    'tr',
    'figure',
    'header',
    'footer',
    'aside',
    'main',
    'pre',
    'hr',
    'body',
    'dl',
    'dt',
    'dd',
  };

  static void walk(dom.Element root, List<Block> out, String? Function(String) image) {
    var runs = <(String, bool, bool)>[];
    void flush(int heading, bool quote) {
      if (runs.map((r) => r.$1).join().trim().isNotEmpty) {
        out.add(Block(runs, heading: heading, quote: quote));
      }
      runs = [];
    }

    void visit(dom.Node n, int heading, bool quote, bool bold, bool italic) {
      if (n is dom.Text) {
        final t = n.data.replaceAll(RegExp(r'\s+'), ' ');
        if (t.isNotEmpty && !(runs.isEmpty && t == ' ')) {
          runs.add((runs.isEmpty ? t.trimLeft() : t, bold, italic));
        }
        return;
      }
      if (n is! dom.Element) return;
      final tag = n.localName ?? '';
      if (tag == 'script' || tag == 'style' || tag == 'head') return;
      if (tag == 'br') return runs.add(('\n', bold, italic));
      if (tag == 'img' || tag == 'image') {
        final src =
            n.attributes['src'] ??
            n.attributes.entries.where((e) => '${e.key}'.endsWith('href')).map((e) => e.value).firstOrNull;
        final path = src == null ? null : image(src);
        flush(heading, quote);
        if (path != null) out.add(Block(const [], image: path));
        return;
      }
      final isBlock = _block.contains(tag);
      final h = RegExp(r'^h([1-6])$').firstMatch(tag);
      if (isBlock) flush(heading, quote);
      final nh = h == null ? heading : int.parse(h[1]!), nq = quote || tag == 'blockquote';
      if (tag == 'li') runs.add(('• ', bold, italic));
      for (final c in n.nodes) {
        visit(c, nh, nq, bold || tag == 'b' || tag == 'strong', italic || tag == 'i' || tag == 'em');
      }
      if (isBlock) flush(nh, nq);
    }

    visit(root, 0, false, false, false);
  }
}

/// Файлы архива книги. Маленький архив может разжаться в гигабайты и съесть всю память, поэтому есть предел.
List<ArchiveFile> unzipSafe(Uint8List bytes) {
  final l = ZipDecoder().decodeBytes(bytes).files;
  if (l.length > 20000 ||
      l.any((f) => f.size > 64 * 1024 * 1024) ||
      l.fold(0, (n, f) => n + f.size) > 300 * 1024 * 1024) {
    throw AppError(tr('Книга внутри слишком большая. Похоже, файл повреждён или опасен.'));
  }
  return l;
}
