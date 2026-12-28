import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'voice_engine.dart';

/// Уменьшенная страница: по ней узнаём цвет бумаги и где кончается облачко.
class PagePixels {
  PagePixels(this._data, this.width, this.height, this._z);
  final ByteData _data;
  final int width, height;
  final double _z;

  static Future<PagePixels> read(Uint8List image, {int side = 500}) async {
    final d = await ui.ImageDescriptor.encoded(await ui.ImmutableBuffer.fromUint8List(image));
    final full = d.width;
    final codec = await d.instantiateCodec(targetWidth: min(full, side));
    final img = (await codec.getNextFrame()).image;
    final data = (await img.toByteData())!;
    final r = PagePixels(data, img.width, img.height, img.width / full);
    img.dispose();
    codec.dispose();
    d.dispose();
    return r;
  }

  /// Самый частый цвет вокруг текста: красный, зелёный, синий.
  /// Середина ряда, а не среднее: линии рамки и рисунок рядом не красят бумагу в серый.
  (int, int, int)? paper(ui.Rect b) {
    final r = <int>[], g = <int>[], u = <int>[];
    final x0 = (b.left * _z - 3).round(), x1 = (b.right * _z + 3).round();
    final y0 = (b.top * _z - 3).round(), y1 = (b.bottom * _z + 3).round();
    void dot(int x, int y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final o = (y * width + x) * 4;
      r.add(_data.getUint8(o));
      g.add(_data.getUint8(o + 1));
      u.add(_data.getUint8(o + 2));
    }

    for (var x = x0; x <= x1; x += 2) {
      dot(x, y0);
      dot(x, y1);
    }
    for (var y = y0; y <= y1; y += 2) {
      dot(x0, y);
      dot(x1, y);
    }
    int mid(List<int> l) => (l..sort())[l.length ~/ 2];
    return r.isEmpty ? null : (mid(r), mid(g), mid(u));
  }

  /// Между строками [a] и [b] под ней одна и та же бумага, без линии рамки: это одно облачко.
  bool together(ui.Rect a, ui.Rect b) {
    final p = paper(a), q = paper(b);
    if (p == null || q == null) return false;
    int far((int, int, int) x, (int, int, int) y) =>
        max((x.$1 - y.$1).abs(), max((x.$2 - y.$2).abs(), (x.$3 - y.$3).abs()));
    if (far(p, q) > 40) return false;
    final x0 = max(0, (min(a.left, b.left) * _z).round()),
        x1 = min(width, (max(a.right, b.right) * _z).round());
    final y0 = max(0, (a.bottom * _z).round() + 1), y1 = min(height, (b.top * _z).round() - 1);
    final w = x1 - x0, h = y1 - y0;
    if (w <= 0 || h <= 0) return true;
    bool clear(int i) {
      final o = ((y0 + i ~/ w) * width + x0 + i % w) * 4;
      return far((_data.getUint8(o), _data.getUint8(o + 1), _data.getUint8(o + 2)), p) < 60;
    }

    final seen = Uint8List(w * h), next = <int>[];
    void go(int i) {
      if (seen[i] != 0) return;
      seen[i] = 1;
      if (clear(i)) next.add(i);
    }

    for (var x = 0; x < w; x++) {
      go(x);
    }
    while (next.isNotEmpty) {
      final i = next.removeLast(), x = i % w, y = i ~/ w;
      if (y == h - 1) return true;
      if (x > 0) go(i - 1);
      if (x < w - 1) go(i + 1);
      if (y > 0) go(i - w);
      go(i + w);
    }
    return false;
  }
}

/// Распознавание пропускает строку в середине крика («WHERE … YOU»), и облачко рвётся на куски.
/// Куски, между которыми та же бумага без рамки, снова становятся одной фразой.
List<List<OcrLine>> rejoin(List<List<OcrLine>> groups, bool Function(ui.Rect a, ui.Rect b) together) {
  final out = [...groups]..sort((a, b) => a.first.y.compareTo(b.first.y));
  ui.Rect box(OcrLine l) => ui.Rect.fromLTWH(l.x, l.y, l.w, l.h);
  for (var i = 0; i < out.length; i++) {
    for (var j = i + 1; j < out.length; j++) {
      final a = out[i].last, b = out[j].first, high = max(a.h, b.h), gap = b.y - a.y - a.h;
      final over = min(a.x + a.w, b.x + b.w) - max(a.x, b.x);
      // Рамки соседних строк наклонного текста заходят друг на друга: это тоже одно облачко.
      final near = gap < 0;
      if (near && b.y < a.y + a.h * 0.4) continue;
      if (gap > high * 2.2 || high > min(a.h, b.h) * (near ? 2.5 : 1.6) || over < min(a.w, b.w) * 0.6)
        continue;
      if (!together(box(a), box(b))) continue;
      out[i] = [...out[i], ...out.removeAt(j)];
      j = i;
    }
  }
  return out;
}
