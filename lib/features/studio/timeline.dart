import 'dart:isolate';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/i18n.dart';
import '../../shared/format.dart';
import 'project.dart';
import 'wav.dart';

/// Шкала времени: дорожка на каждого персонажа, куски двигаются мышью или пальцем.
class Timeline extends StatefulWidget {
  const Timeline({
    super.key,
    required this.editor,
    required this.at,
    required this.onSeek,
    required this.onOpen,
    this.selected,
  });
  final DubEditor editor;

  /// Текущее место, мс.
  final int at;
  final ValueChanged<int> onSeek;
  final ValueChanged<Line> onOpen;
  final int? selected;
  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline> {
  final scroll = ScrollController();
  double scale = 60; // точек на секунду
  Line? moving;
  double moved = 0;
  static const _row = 44.0, _head = 24.0;

  @override
  void didUpdateWidget(Timeline old) {
    super.didUpdateWidget(old);
    // Место воспроизведения не уходит за край.
    if (old.at != widget.at && scroll.hasClients) {
      final x = widget.at / 1000 * scale, v = scroll.position.viewportDimension;
      if (x < scroll.offset || x > scroll.offset + v - 40) {
        scroll.jumpTo((x - 60).clamp(0, scroll.position.maxScrollExtent));
      }
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.editor.dub, c = Theme.of(context).colorScheme;
    final total = max(d.end + 10000, 30000) / 1000 * scale, bad = d.overlaps;
    final small = Theme.of(context).textTheme.bodySmall!;
    return Row(
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: tr('Крупнее'),
              icon: const Icon(Icons.zoom_in_rounded),
              onPressed: () => setState(() => scale = min(240, scale * 1.5)),
            ),
            IconButton(
              tooltip: tr('Мельче'),
              icon: const Icon(Icons.zoom_out_rounded),
              onPressed: () => setState(() => scale = max(6, scale / 1.5)),
            ),
          ],
        ),
        Expanded(
          child: Scrollbar(
            controller: scroll,
            child: SingleChildScrollView(
              controller: scroll,
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: SizedBox(
                  width: total,
                  height: _head + _row * d.roles.length + 14,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (e) => widget.onSeek((e.localPosition.dx / scale * 1000).round()),
                          child: CustomPaint(
                            painter: _Ruler(scale, c.outlineVariant, small, d.roles.length, _row, _head),
                          ),
                        ),
                      ),
                      for (final l in d.lines)
                        Positioned(
                          left: l.start / 1000 * scale + (moving == l ? moved : 0),
                          top: _head + _row * max(0, d.roles.indexWhere((r) => r.id == l.role)) + 3,
                          width: max(8, l.length / 1000 * scale),
                          height: _row - 6,
                          child: _clip(l, d.roleOf(l), bad.contains(l.id), c),
                        ),
                      Positioned(
                        left: widget.at / 1000 * scale,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(child: Container(width: 2, color: c.primary)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _clip(Line l, Role r, bool bad, ColorScheme c) => Semantics(
    button: true,
    label: '${r.name}: ${l.text}, ${formatDuration(l.start ~/ 1000)}',
    child: GestureDetector(
      onTap: () => widget.onOpen(l),
      onHorizontalDragStart: (_) => setState(() {
        moving = l;
        moved = 0;
      }),
      onHorizontalDragUpdate: (e) => setState(() => moved += e.delta.dx),
      onHorizontalDragEnd: (_) {
        final ms = (moved / scale * 1000).round();
        setState(() => moving = null);
        widget.editor.edit(() {
          l.start = max(0, l.start + ms);
          widget.editor.dub.sort();
        });
      },
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: Color(r.color).withValues(alpha: l.file == null ? 0.18 : 0.42),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: bad
                ? c.error
                : widget.selected == l.id
                ? c.primary
                : Color(r.color),
            width: bad || widget.selected == l.id ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            if (l.file != null)
              Positioned.fill(
                child: Waveform(p.join(widget.editor.dir, l.file), l.from, l.length, l.full, c.onSurface),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Text(
                l.text.isEmpty ? (l.kind == 'import' ? tr('Музыка и звуки') : '') : l.text,
                maxLines: 1,
                overflow: TextOverflow.clip,
                softWrap: false,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Ruler extends CustomPainter {
  _Ruler(this.scale, this.line, this.text, this.rows, this.row, this.head);
  final double scale, row, head;
  final Color line;
  final TextStyle text;
  final int rows;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = line;
    final step = const [1, 2, 5, 10, 30, 60, 120].firstWhere((s) => s * scale >= 56, orElse: () => 300);
    // Рисуем только видимое: у часового проекта подписей были бы тысячи.
    final clip = canvas.getLocalClipBounds();
    for (
      var s = max(0, clip.left / scale ~/ step) * step;
      s * scale < min(size.width, clip.right);
      s += step
    ) {
      canvas.drawLine(Offset(s * scale, head - 6), Offset(s * scale, size.height), paint);
      TextPainter(
          text: TextSpan(text: formatDuration(s), style: text),
          textDirection: TextDirection.ltr,
        )
        ..layout()
        ..paint(canvas, Offset(s * scale + 4, 2));
    }
    for (var i = 0; i <= rows; i++) {
      canvas.drawLine(Offset(0, head + row * i), Offset(size.width, head + row * i), paint);
    }
  }

  @override
  bool shouldRepaint(_Ruler o) => o.scale != scale || o.rows != rows || o.line != line;
}

/// Форма волны. Считается один раз на файл и живёт, пока открыта программа.
class Waveform extends StatelessWidget {
  const Waveform(this.path, this.from, this.length, this.full, this.color, {super.key});
  final String path;
  final int from, length, full;
  final Color color;
  static final _cache = <String, Future<List<double>>>{};

  static Future<List<double>> of(String path) {
    if (_cache.length > 400) _cache.clear();
    return _cache[path] ??= Isolate.run(() => visibleWave(measureWav(path, bars: 400).wave))
        .catchError((_) => const <double>[]);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: of(path),
    builder: (_, s) => CustomPaint(
      painter: _Wave(
        s.data ?? const [],
        full == 0 ? 0 : from / full,
        full == 0 ? 1 : (from + length) / full,
        color,
      ),
    ),
  );
}

class _Wave extends CustomPainter {
  _Wave(this.wave, this.a, this.b, this.color);
  final List<double> wave;
  final double a, b;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (wave.isEmpty) return;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = 1.5;
    final n = (size.width / 3).clamp(1, 400).floor();
    for (var i = 0; i < n; i++) {
      final at = ((a + (b - a) * i / n) * wave.length).floor().clamp(0, wave.length - 1);
      final h = max(1.0, wave[at] * size.height * 0.46);
      final x = size.width * i / n;
      canvas.drawLine(Offset(x, size.height / 2 - h), Offset(x, size.height / 2 + h), paint);
    }
  }

  @override
  bool shouldRepaint(_Wave o) => o.wave != wave || o.a != a || o.b != b || o.color != color;
}
