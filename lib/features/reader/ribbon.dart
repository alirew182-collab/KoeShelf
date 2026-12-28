import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../shared/smooth_scroll.dart';
import 'zoom.dart';

/// Непрерывная лента. Элементы до [start] лежат выше центра прокрутки,
/// поэтому чтение начинается точно с нужного места без расчёта высот.
class Ribbon extends StatefulWidget {
  const Ribbon({
    super.key,
    required this.start,
    required this.count,
    required this.onPage,
    required this.builder,
    required this.end,
    this.top = 0,
    this.zoom = false,
    this.auto = 0,
    this.onEnd,
    this.part = 0,
    this.gap = 0,
  });

  /// С какой доли страницы [start] начать; просвет между страницами.
  final double part, gap;
  final int start, count;
  final ValueChanged<int> onPage;
  final IndexedWidgetBuilder builder;
  final Widget end;

  /// Отступ под верхнюю панель.
  final double top;
  final bool zoom;
  final double auto;
  final VoidCallback? onEnd;
  @override
  State<Ribbon> createState() => RibbonState();
}

class RibbonState extends State<Ribbon> {
  late final controller = SmoothScrollController(initialScrollOffset: -widget.top);
  final built = <int, BuildContext>{};
  final _since = Stopwatch()..start();

  /// Доля текущей страницы, до которой дочитали.
  double part = 0;

  @override
  void initState() {
    super.initState();
    part = widget.part;
    if (part <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = built[widget.start]?.findRenderObject();
      if (box is! RenderBox || !box.hasSize || !controller.hasClients) return;
      controller.jumpTo(box.size.height * widget.part - controller.position.viewportDimension * 0.4);
    });
  }

  static const _center = ValueKey('center');

  /// Плавный сдвиг на долю экрана. false — конец или начало.
  bool screen(double part) =>
      controller.hasClients && controller.glide(controller.position.viewportDimension * part);

  /// Видна ли верхняя часть элемента [i]; если он рядом, лента сама доезжает до него.
  bool shows(int i) {
    final c = built[i], box = context.findRenderObject() as RenderBox?;
    final r = c?.mounted ?? false ? c!.findRenderObject() : null;
    if (r is! RenderBox || !r.hasSize || box == null) return false;
    final top = r.localToGlobal(Offset.zero, ancestor: box).dy;
    if (top < widget.top || top > box.size.height * 0.7) controller.glide(top - box.size.height * 0.25);
    return true;
  }

  /// Плавно подвозит долю [part] элемента [i] к линии чтения. false — элемент далеко, ленту надо открыть заново.
  bool reach(int i, double part) {
    final c = built[i], box = context.findRenderObject() as RenderBox?;
    final r = c?.mounted ?? false ? c!.findRenderObject() : null;
    if (r is! RenderBox || !r.hasSize || box == null) return false;
    final at = r.localToGlobal(Offset.zero, ancestor: box).dy + r.size.height * part;
    controller.glide(at - box.size.height * 0.4);
    return true;
  }

  void _track() {
    _since.reset();
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    if (controller.position.extentAfter < 1) {
      part = 1;
      return widget.onPage(widget.count - 1);
    }
    final mid = box.size.height * 0.4;
    for (final e in built.entries) {
      final r = e.value.mounted ? e.value.findRenderObject() : null;
      if (r is! RenderBox || !r.hasSize || !r.attached) continue;
      final top = r.localToGlobal(Offset.zero, ancestor: box).dy;
      if (top <= mid && top + r.size.height > mid) {
        part = (mid - top) / r.size.height;
        return widget.onPage(e.key);
      }
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    // Во время долгой прокрутки место отмечается дважды в секунду, а не каждый кадр.
    if (_since.elapsedMilliseconds > 500 ||
        n is ScrollEndNotification && widget.auto == 0 && _since.elapsedMilliseconds > 60) {
      _track();
    } else if (n is ScrollEndNotification) {
      _last?.cancel();
      _last = Timer(const Duration(milliseconds: 80), () => mounted ? _track() : null);
    }
    return false;
  }

  Timer? _last;

  @override
  void dispose() {
    _last?.cancel();
    controller.dispose();
    super.dispose();
  }

  Widget _item(int i) => _Tracked(
    key: ValueKey(i),
    onMount: (c) => built[i] = c,
    onUnmount: (c) {
      if (built[i] == c) built.remove(i);
    },
    child: Padding(
      padding: EdgeInsets.only(bottom: widget.gap),
      child: Builder(builder: (c) => widget.builder(c, i)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Scrollbar(
        controller: controller,
        interactive: true,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: CustomScrollView(
            center: _center,
            controller: controller,
            // Соседние страницы готовятся заранее, поэтому при прокрутке не видно пустых мест.
            scrollCacheExtent: const ScrollCacheExtent.viewport(1.5),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: widget.top)),
              SliverList.builder(itemCount: widget.start, itemBuilder: (_, i) => _item(widget.start - 1 - i)),
              SliverList.builder(
                key: _center,
                itemCount: widget.count - widget.start,
                itemBuilder: (_, i) => _item(widget.start + i),
              ),
              SliverToBoxAdapter(child: widget.end),
            ],
          ),
        ),
      ),
    );
    return MiddleScroll(
      scrollBy: MiddleScroll.of(controller),
      auto: widget.auto,
      onEnd: widget.onEnd,
      child: widget.zoom ? Zoom(vertical: true, child: list) : list,
    );
  }
}

class _Tracked extends StatefulWidget {
  const _Tracked({super.key, required this.onMount, required this.onUnmount, required this.child});
  final ValueChanged<BuildContext> onMount, onUnmount;
  final Widget child;
  @override
  State<_Tracked> createState() => _TrackedState();
}

class _TrackedState extends State<_Tracked> {
  @override
  void initState() {
    super.initState();
    widget.onMount(context);
  }

  @override
  void dispose() {
    widget.onUnmount(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
