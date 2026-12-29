import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../shared/widgets.dart';
import 'book.dart';
import 'translate.dart' show PictureShown;
import '../../core/i18n.dart';

class Pages extends StatefulWidget {
  const Pages(
    this.book,
    this.controller, {
    super.key,
    required this.rtl,
    required this.onPage,
    this.wrap,
    this.end,
    this.onEnd,
  });

  /// Лист после последней страницы: оттуда открывается следующая глава.
  final Widget? end;
  final ValueChanged<bool>? onEnd;
  final ImageBook book;

  /// Что положить поверх страницы, например перевод.
  final Widget Function(int i, Widget page)? wrap;
  final PageController controller;
  final bool rtl;
  final ValueChanged<int> onPage;
  @override
  State<Pages> createState() => PagesState();
}

class PagesState extends State<Pages> {
  bool zoomed = false;
  DateTime _wheel = DateTime(0);

  void step(int d) {
    final c = widget.controller;
    final to = (c.page!.round() + d).clamp(0, widget.book.length - (widget.end == null ? 1 : 0));
    c.animateToPage(to, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
  }

  /// Колёсико листает, с Ctrl — меняет масштаб.
  void _signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || zoomed || HardwareKeyboard.instance.isControlPressed) return;
    if (e.scrollDelta.dy.abs() < 4 || DateTime.now().difference(_wheel).inMilliseconds < 180) return;
    _wheel = DateTime.now();
    step(e.scrollDelta.dy > 0 ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: _signal,
    child: PageView.builder(
      controller: widget.controller,
      reverse: widget.rtl,
      // Соседняя страница готова до того, как её начали листать.
      allowImplicitScrolling: true,
      physics: zoomed ? const NeverScrollableScrollPhysics() : null,
      onPageChanged: (i) {
        if (zoomed) setState(() => zoomed = false);
        widget.onEnd?.call(i >= widget.book.length);
        if (i < widget.book.length) widget.onPage(i);
      },
      itemCount: widget.book.length + (widget.end == null ? 0 : 1),
      itemBuilder: (_, i) => i == widget.book.length
          ? Center(child: SingleChildScrollView(child: widget.end))
          : Zoom(
              onZoom: (z) => z == zoomed ? null : setState(() => zoomed = z),
              child: Center(
                child: widget.wrap?.call(i, PageImage(widget.book, i)) ?? PageImage(widget.book, i),
              ),
            ),
    ),
  );
}

/// Масштаб щипком и двойным нажатием.
class Zoom extends StatefulWidget {
  const Zoom({super.key, required this.child, this.onZoom, this.vertical = false});
  final Widget child;
  final ValueChanged<bool>? onZoom;
  final bool vertical;
  @override
  State<Zoom> createState() => _ZoomState();
}

class _ZoomState extends State<Zoom> {
  final c = TransformationController();
  Offset tap = Offset.zero;
  bool on = false, ctrl = false;

  bool _key(KeyEvent _) {
    final now = HardwareKeyboard.instance.isControlPressed;
    if (now != ctrl) setState(() => ctrl = now);
    return false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
    c.addListener(() {
      final z = c.value.getMaxScaleOnAxis() > 1.01;
      if (z == on) return;
      setState(() => on = z);
      widget.onZoom?.call(z);
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return GestureDetector(
      onDoubleTapDown: (d) => tap = d.localPosition,
      onDoubleTap: () => c.value = on
          ? Matrix4.identity()
          : (Matrix4.identity()
              ..translateByDouble(-tap.dx * 1.2, -tap.dy * 1.2, 0, 1)
              ..scaleByDouble(2.2, 2.2, 1, 1)),
      // Пока страница не увеличена, одно движение пальца — это листание. Иначе увеличение перехватывало быстрый свайп,
      // и страница не переворачивалась. Щипок двумя пальцами от этого порога не зависит.
      child: MediaQuery(
        data: on ? media : media.copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 100000)),
        child: InteractiveViewer(
          transformationController: c,
          maxScale: 5,
          minScale: 1,
          panEnabled: on,
          // Колесо мыши листает; масштаб — с Ctrl или когда страница уже увеличена.
          scaleEnabled: defaultTargetPlatform != TargetPlatform.windows || on || ctrl && !widget.vertical,
          child: MediaQuery(data: media, child: widget.child),
        ),
      ),
    );
  }
}

class PageImage extends StatefulWidget {
  const PageImage(this.book, this.index, {super.key, this.scroll = false, this.maxWidth = 900});
  final double maxWidth;
  final ImageBook book;
  final int index;
  final bool scroll;
  @override
  State<PageImage> createState() => _PageImageState();
}

class _PageImageState extends State<PageImage> {
  late Future<Uint8List> data = widget.book.page(widget.index);

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final maxWidth = widget.maxWidth;
    final target = widget.scroll && w > maxWidth ? maxWidth : w;
    final size = widget.book.sizes[widget.index];
    final height = widget.scroll ? target * (size == null ? 1.4 : size.height / size.width) : null;
    Widget box(Widget child) => SizedBox(
      height: height,
      child: Center(child: child),
    );
    return FutureBuilder(
      future: data,
      builder: (_, s) => s.hasError
          ? box(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorText(s.error!)),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => setState(() => data = widget.book.page(widget.index)),
                    child: Text(tr('Повторить')),
                  ),
                ],
              ),
            )
          : !s.hasData
          ? box(const Loading())
          : Center(
              child: Image.memory(
                s.data!,
                semanticLabel: tr('Страница {0} из {1}', [widget.index + 1, widget.book.length]),
                width: widget.scroll ? target : null,
                height: height,
                filterQuality: FilterQuality.medium,
                fit: widget.scroll ? BoxFit.fitWidth : BoxFit.contain,
                // Декодируем под экран: иначе длинная страница занимает сотни мегабайт.
                cacheWidth: (target * MediaQuery.devicePixelRatioOf(context) * (widget.scroll ? 1 : 1.5))
                    .round(),
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, now) {
                  if (frame != null || now) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (context.mounted) PictureShown().dispatch(context);
                    });
                  }
                  return child;
                },
                errorBuilder: (_, _, _) => box(Text(tr('Страница повреждена.'))),
              ),
            ),
    );
  }
}
