import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Колёсико и клавиши двигают страницу плавно, а не рывками.
class SmoothScrollController extends ScrollController {
  SmoothScrollController({super.initialScrollOffset});

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _SmoothPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
  );

  /// false, если дальше некуда.
  bool glide(double delta) => hasClients && (position as _SmoothPosition).glide(delta);
}

class _SmoothPosition extends ScrollPositionWithSingleContext {
  _SmoothPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
  });
  double? _target;

  bool glide(double delta) {
    // Частые щелчки складываются: конечная точка считается от прошлой цели.
    final from = activity is DrivenScrollActivity ? _target ?? pixels : pixels;
    final to = (from + delta).clamp(minScrollExtent, math.max(minScrollExtent, maxScrollExtent)).toDouble();
    if ((to - pixels).abs() < 0.5) return false;
    _target = to;
    animateTo(to, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
    return true;
  }

  @override
  void pointerScroll(double delta) {
    // Тачпад сам присылает мелкие плавные шаги.
    if (delta.abs() < 20) return super.pointerScroll(delta);
    glide(delta);
  }
}

/// Прокрутка нажатием на колёсико, как в браузере: нажать и вести мышь или держать и вести.
/// [auto] — скорость самостоятельной прокрутки в точках за секунду.
class MiddleScroll extends StatefulWidget {
  const MiddleScroll({super.key, required this.scrollBy, required this.child, this.auto = 0, this.onEnd});

  /// Сдвигает содержимое; false — дальше некуда.
  final bool Function(double dy) scrollBy;
  final double auto;
  final VoidCallback? onEnd;
  final Widget child;

  static bool Function(double) of(ScrollController c) => (dy) {
    if (!c.hasClients) return false;
    final p = c.positions.last;
    if (p.axis != Axis.vertical || !p.hasContentDimensions || p.maxScrollExtent <= p.minScrollExtent) {
      return false;
    }
    if (dy == 0) return true;
    final to = (p.pixels + dy).clamp(p.minScrollExtent, p.maxScrollExtent);
    if (to == p.pixels) return false;
    p.jumpTo(to);
    return true;
  };

  /// Точек в секунду при отклонении [d] от места нажатия.
  static double speed(double d) =>
      d.abs() < 14 ? 0 : d.sign * math.min(6000, 3 * math.pow(d.abs() - 14, 1.25).toDouble());

  @override
  State<MiddleScroll> createState() => _MiddleScrollState();
}

class _MiddleScrollState extends State<MiddleScroll> with SingleTickerProviderStateMixin {
  /// Вложенные списки: нажатие забирает внутренний.
  static int? _claimed;
  late final Ticker ticker = createTicker(_tick);
  Offset? anchor;
  double velocity = 0;
  Duration last = Duration.zero, pressed = Duration.zero;
  int touches = 0;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(MiddleScroll old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = anchor != null || widget.auto > 0;
    if (run && !ticker.isActive) {
      last = Duration.zero;
      ticker.start();
    } else if (!run && ticker.isActive) {
      ticker.stop();
    }
  }

  void _tick(Duration now) {
    final dt = last == Duration.zero ? 0.0 : (now - last).inMicroseconds / 1e6;
    last = now;
    final v = anchor != null ? velocity : (touches > 0 ? 0.0 : widget.auto);
    if (v == 0 || dt == 0) return;
    if (!widget.scrollBy(v * math.min(dt, 0.05)) && anchor == null) widget.onEnd?.call();
  }

  void _stop() {
    setState(() => anchor = null);
    velocity = 0;
    _sync();
  }

  void _down(PointerDownEvent e) {
    touches++;
    if (anchor != null) return _stop();
    if (e.kind != PointerDeviceKind.mouse || e.buttons != kMiddleMouseButton || _claimed == e.pointer) return;
    if (!widget.scrollBy(0)) return;
    _claimed = e.pointer;
    pressed = e.timeStamp;
    velocity = 0;
    setState(() => anchor = e.localPosition);
    _sync();
  }

  void _move(PointerEvent e) {
    if (anchor != null) velocity = MiddleScroll.speed(e.localPosition.dy - anchor!.dy);
  }

  void _up(PointerEvent e) {
    if (touches > 0) touches--;
    // Держали и вели — отпускание останавливает; короткий щелчок оставляет режим включённым.
    if (anchor != null && e.timeStamp - pressed > const Duration(milliseconds: 300)) _stop();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerHover: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (anchor != null)
          Positioned(
            left: anchor!.dx - 18,
            top: anchor!.dy - 18,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xCC222428), shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.unfold_more_rounded, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Все списки приложения: перетаскивание мышью и прокрутка нажатием на колёсико.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();
  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    final inner = super.buildOverscrollIndicator(context, child, details);
    final c = details.controller;
    return c == null || axisDirectionToAxis(details.direction) == Axis.horizontal
        ? inner
        : MiddleScroll(scrollBy: MiddleScroll.of(c), child: inner);
  }
}
