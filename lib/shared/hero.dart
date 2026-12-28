import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// Обложка, размытая во весь блок и уходящая в фон страницы.
class Backdrop extends StatelessWidget {
  const Backdrop(this.url, {super.key, required this.child});
  final String? url;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Stack(
      children: [
        if (url != null)
          Positioned.fill(
            // Картинка крошечная и лежит отдельным слоем, поэтому размытие считается один раз.
            child: RepaintBoundary(
              child: ClipRect(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28, tileMode: TileMode.clamp),
                  child: Cover(url, radius: 0, width: 60),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55, 1],
                colors: [c.surface.withValues(alpha: 0.55), c.surface.withValues(alpha: 0.78), c.surface],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class HeroItem {
  const HeroItem({
    required this.title,
    required this.facts,
    this.cover,
    this.text,
    required this.action,
    required this.onTap,
  });
  final String title, facts, action;
  final String? cover, text;
  final VoidCallback onTap;
}

/// Крупная витрина сверху раздела.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel(this.items, {super.key});
  final List<HeroItem> items;
  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final c = PageController();
  Timer? timer;
  int at = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 9), (_) {
      if (!mounted || !c.hasClients || !TickerMode.valuesOf(context).enabled) return;
      if (MediaQuery.disableAnimationsOf(context) || widget.items.length < 2) return;
      _to((at + 1) % widget.items.length);
    });
  }

  void _to(int i) =>
      c.animateToPage(i, duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic);

  @override
  void dispose() {
    timer?.cancel();
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context), s = Theme.of(context).colorScheme;
    return SizedBox(
      height: rowHeight(context, wide ? 372 : 252, wide ? 130 : 110),
      child: Stack(
        children: [
          Listener(
            onPointerDown: (_) => _restart(),
            child: PageView.builder(
              controller: c,
              itemCount: widget.items.length,
              onPageChanged: (i) => setState(() => at = i),
              itemBuilder: (_, i) => _slide(context, widget.items[i], wide),
            ),
          ),
          if (widget.items.length > 1)
            Positioned(
              right: pagePadding(context),
              bottom: 22,
              child: Row(
                children: [
                  for (var i = 0; i < widget.items.length; i++)
                    Semantics(
                      button: true,
                      label: widget.items[i].title,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _to(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            width: i == at ? 26 : 8,
                            height: 4,
                            decoration: BoxDecoration(
                              color: i == at ? s.primary : s.onSurface.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _slide(BuildContext context, HeroItem x, bool wide) {
    final t = Theme.of(context), p = pagePadding(context);
    return Backdrop(
      x.cover,
      child: Padding(
        padding: EdgeInsets.fromLTRB(p, wide ? 34 : 18, p, wide ? 34 : 30),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    x.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: wide ? t.textTheme.displaySmall : t.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    x.facts,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                  ),
                  if (wide && x.text != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Text(
                          x.text!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(height: 1.5),
                        ),
                      ),
                    ),
                  SizedBox(height: wide ? 22 : 14),
                  FilledButton.icon(
                    onPressed: x.onTap,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(x.action, maxLines: 1, softWrap: false, overflow: TextOverflow.fade),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Padding(
              padding: EdgeInsets.only(bottom: wide ? 18 : 24),
              child: ConstrainedBox(
                // При крупном шрифте витрина выше, но обложка не должна отбирать место у текста.
                constraints: BoxConstraints(maxWidth: wide ? 240 : 128),
                child: AspectRatio(
                  aspectRatio: 0.7,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 34, offset: Offset(0, 14))],
                    ),
                    child: Cover(x.cover, title: x.title, radius: 16, width: 260),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
