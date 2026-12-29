import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui show ImmutableBuffer;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/errors.dart';
import '../core/links.dart';
import '../core/network/http.dart';
import '../core/network/safe_image.dart' show checkSize, rawSize;
import '../features/catalog/remote_work.dart';
import '../features/catalog/works_repository.dart';
import 'format.dart';
import '../core/i18n.dart';
import '../core/database/database.dart';
import '../core/network/route.dart';

/// Обложки хранятся до 30 дней; предел объёма задаётся в настройках.
final coverCache = CacheManager(
  Config('covers', stalePeriod: const Duration(days: 30), maxNrOfCacheObjects: 3000),
);

/// Кто умеет получить картинку подключённого источника. Ставится при запуске.
Future<Uint8List> Function(String url)? extImages;

/// Обложка источника: сначала из общего запаса обложек, потом через расширение.
class ExtImage extends ImageProvider<ExtImage> {
  const ExtImage(this.url);
  final String url;
  @override
  Future<ExtImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(ExtImage key, ImageDecoderCallback decode) => MultiFrameImageStreamCompleter(
    codec: () async {
      final had = await coverCache.getFileFromCache(url);
      var b = await had?.file.readAsBytes();
      if (b == null) {
        final load = extImages;
        if (load == null) throw StateError('ext');
        b = await load(url);
        await coverCache.putFile(url, b, maxAge: const Duration(days: 30));
      }
      return decode(await ui.ImmutableBuffer.fromUint8List(b));
    }(),
    scale: 1,
  );
  @override
  bool operator ==(Object other) => other is ExtImage && other.url == url;
  @override
  int get hashCode => url.hashCode;
}

/// Удаляет самые старые обложки сверх предела. Нужная обложка загрузится снова.
Future<int> trimCovers(int mb, {Directory? at}) async {
  final dir = at ?? Directory(p.join((await getTemporaryDirectory()).path, 'covers'));
  if (!dir.existsSync()) return 0;
  final l = [for (final f in dir.listSync(recursive: true).whereType<File>()) (f, f.statSync())]
    ..sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
  var left = mb * 1024 * 1024, freed = 0;
  for (final (f, s) in l) {
    left -= s.size;
    if (left >= 0) continue;
    try {
      f.deleteSync();
      freed += s.size;
    } on FileSystemException {
      // Обложка открыта прямо сейчас — уберём в следующий раз.
    }
  }
  return freed;
}

/// Высота ряда с подписями: при крупном системном шрифте растёт та её часть, что занята текстом.
double rowHeight(BuildContext c, double height, double text) =>
    height - text + MediaQuery.textScalerOf(c).scale(text);

bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 840;
double pagePadding(BuildContext c) => isWide(c) ? 36 : 16;

class Cover extends StatelessWidget {
  const Cover(
    this.url, {
    super.key,
    this.title = '',
    this.radius = 10,
    this.fit = BoxFit.cover,
    this.width = 320,
  });
  final String? url;
  final String title;
  final double radius;
  final BoxFit fit;

  /// Ширина декодирования в логических пикселях: в памяти держим миниатюру, а не оригинал.
  final double width;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final blank = Container(
      color: s.surfaceContainerHigh,
      alignment: Alignment.bottomLeft,
      padding: const EdgeInsets.all(10),
      child: Text(
        title,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: s.onSurfaceVariant, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? SizedBox.expand(child: blank)
          : url!.startsWith('ext://')
          ? Image(
              image: ResizeImage(
                ExtImage(url!),
                width: (width * MediaQuery.devicePixelRatioOf(context)).round(),
                policy: ResizeImagePolicy.fit,
              ),
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              frameBuilder: (_, child, frame, now) =>
                  now || frame != null ? child : ColoredBox(color: s.surfaceContainerHigh, child: child),
              errorBuilder: (_, _, _) => SizedBox.expand(child: blank),
            )
          : CachedNetworkImage(
              imageUrl: url!,
              cacheManager: coverCache,
              httpHeaders: const {'User-Agent': userAgent},
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              memCacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (_, _) => ColoredBox(color: s.surfaceContainerHigh),
              errorWidget: (_, _, _) => blank,
            ),
    );
  }
}

/// Обложка с подписью. Под мышью приподнимается и получает рамку.
class PosterTile extends StatefulWidget {
  const PosterTile({
    super.key,
    required this.title,
    required this.sub,
    required this.onTap,
    this.cover,
    this.badge,
    this.corner,
    this.subLines = 1,
  });
  final String title, sub;
  final String? cover;
  final Widget? badge, corner;
  final int subLines;
  final VoidCallback onTap;
  @override
  State<PosterTile> createState() => _PosterTileState();
}

class _PosterTileState extends State<PosterTile> {
  bool over = false;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Semantics(
      button: true,
      label: widget.title,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        onHover: (v) => setState(() => over = v),
        onFocusChange: (v) => setState(() => over = v),
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(0, over ? -4 : 0, 0),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: over ? t.colorScheme.primary : t.colorScheme.onSurface.withValues(alpha: 0.07),
                    width: over ? 1.5 : 1,
                  ),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: over
                      ? const [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 12))]
                      : const [],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Cover(widget.cover, title: widget.title, radius: 14, width: 200),
                    if (widget.badge != null) Positioned(left: 8, bottom: 8, child: widget.badge!),
                    if (widget.corner != null) Positioned(right: 8, top: 8, child: widget.corner!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Одинаковая высота подписи держит обложки ряда вровень.
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.subLines == 1 ? 58 : 74),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.sub,
                    maxLines: widget.subLines,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WorkTile extends StatelessWidget {
  const WorkTile(this.card, {super.key, this.reason});
  final WorkCard card;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final w = card.work;
    return PosterTile(
      title: w.name,
      cover: w.coverUrl,
      sub: reason ?? [kindLabels[w.kind] ?? w.kind, if (w.year != null) '${w.year}'].join(' · '),
      subLines: reason == null ? 1 : 2,
      badge: card.dubs == 0
          ? null
          : Badge2(
              icon: Icons.graphic_eq_rounded,
              text: card.maxDubbed == null ? '${card.dubs}' : tr('до {0}', [formatChapter(card.maxDubbed!)]),
            ),
      corner: card.library?.favorite ?? false ? const Badge2(icon: Icons.favorite_rounded) : null,
      // Манга с подключённого сайта открывается своей карточкой.
      onTap: () => context.push(w.source.startsWith('ext:') ? '/manga/${w.id}' : '/work/${w.id}'),
    );
  }
}

/// Небольшая плашка поверх обложки.
class Badge2 extends StatelessWidget {
  const Badge2({super.key, this.icon, this.text});
  final IconData? icon;
  final String? text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xE60B0C0F), borderRadius: BorderRadius.circular(8)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Icon(icon, size: 13, color: const Color(0xFFF1F1F4)),
        if (icon != null && text != null) const SizedBox(width: 4),
        if (text != null)
          Text(
            text!,
            style: const TextStyle(color: Color(0xFFF1F1F4), fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
      ],
    ),
  );
}

SliverGridDelegate workGrid(BuildContext c) => SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: isWide(c) ? 196 : 176,
  mainAxisExtent: rowHeight(c, isWide(c) ? 340 : 306, 60),
  crossAxisSpacing: 16,
  mainAxisSpacing: 20,
);

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onMore, this.trailing});
  final String title;
  final VoidCallback? onMore;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(pagePadding(context), 34, pagePadding(context) - 8, 14),
    child: Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        ?trailing,
        if (onMore != null) TextButton(onPressed: onMore, child: Text(tr('Все'))),
      ],
    ),
  );
}

/// Пустое состояние или ошибка с действием.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.action,
    this.onAction,
    this.second,
    this.onSecond,
    this.compact = false,
  });

  /// Без значка и с малыми отступами — для невысоких областей.
  final bool compact;
  final IconData icon;
  final String title;
  final String? text, action, second;
  final VoidCallback? onAction, onSecond;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 12 : 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact) ...[
                Icon(icon, size: 40, color: t.colorScheme.primary),
                const SizedBox(height: 16),
              ],
              Text(title, style: t.textTheme.titleMedium, textAlign: TextAlign.center),
              if (text != null) ...[
                const SizedBox(height: 8),
                Text(
                  text!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.colorScheme.onSurfaceVariant, height: 1.45),
                ),
              ],
              if (action != null) ...[
                SizedBox(height: compact ? 12 : 20),
                FilledButton(onPressed: onAction, child: Text(action!)),
              ],
              if (second != null) TextButton(onPressed: onSecond, child: Text(second!)),
            ],
          ),
        ),
      ),
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3)));
}

void toast(BuildContext context, String text, {VoidCallback? undo, String? label, VoidCallback? onLabel}) {
  final act = undo ?? onLabel, name = label ?? tr('Вернуть как было');
  final time = Duration(seconds: act == null ? 4 : 9);
  _above?.remove();
  _above = null;
  // Обычное сообщение живёт на странице, и открытый снизу лист закрыл бы его собой.
  if (ModalRoute.of(context) case PopupRoute(isActive: true)) {
    late final OverlayEntry e;
    void close() {
      if (_above != e) return;
      _above = null;
      e.remove();
    }

    _above = e = OverlayEntry(
      builder: (_) => _Above(text: text, time: time, label: name, act: act, close: close),
    );
    return Overlay.of(context, rootOverlay: true).insert(e);
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: time,
        persist: false,
        action: act == null ? null : SnackBarAction(label: name, onPressed: act),
      ),
    );
}

OverlayEntry? _above;

/// Сообщение поверх открытого листа или окна: сверху, чтобы не закрыть его кнопки.
class _Above extends StatefulWidget {
  const _Above({
    required this.text,
    required this.time,
    required this.label,
    required this.act,
    required this.close,
  });
  final String text, label;
  final Duration time;
  final VoidCallback? act;
  final VoidCallback close;
  @override
  State<_Above> createState() => _AboveState();
}

class _AboveState extends State<_Above> {
  late final _t = Timer(widget.time, widget.close);

  @override
  void initState() {
    super.initState();
    _t;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Material(
                color: c.inverseSurface,
                elevation: 6,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(widget.text, style: TextStyle(color: c.onInverseSurface)),
                      if (widget.act != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            style: TextButton.styleFrom(foregroundColor: c.inversePrimary),
                            onPressed: () {
                              widget.close();
                              widget.act!();
                            },
                            child: Text(widget.label),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Выполняет действие, показывая ошибку понятным текстом.
Future<T?> guard<T>(BuildContext context, Future<T> Function() f, {String? done}) async {
  try {
    final r = await f();
    if (done != null && context.mounted) toast(context, done);
    return r;
  } catch (e, st) {
    if (kDebugMode && e is! AppError) debugPrint('$e\n$st');
    if (context.mounted) {
      final mic = e is AppError && e.code == 'mic' && Platform.isAndroid;
      toast(
        context,
        errorText(e),
        label: mic ? tr('Открыть настройки') : null,
        onLabel: mic ? () => unawaited(openAppSettings()) : null,
      );
    }
    return null;
  }
}

/// Полный экран видео с сайта. Страница под ним остаётся на месте: если её убрать,
/// сайт решит, что его свернули, и поставит видео на паузу.
Route<void> videoRoute(Widget view) => PageRouteBuilder<void>(
  opaque: false,
  transitionDuration: Duration.zero,
  reverseTransitionDuration: Duration.zero,
  pageBuilder: (_, _, _) => ColoredBox(color: Colors.black, child: view),
);

Future<void> openUrl(BuildContext context, String url) => guard(context, () async {
  final u = Uri.tryParse(url);
  // Ссылка со стороны не должна запускать программы: только обычные страницы.
  if (u == null || !(u.isScheme('https') || u.isScheme('http'))) {
    throw AppError(tr('Эта ссылка ведёт не на сайт, поэтому не открыта.'));
  }
  // Обычный браузер о «Доступе» не знает: человек решает сам.
  if (NetRoute.port != null &&
      !await confirm(
        context,
        tr('Открыть в обычном браузере?'),
        tr('Он откроет страницу напрямую, мимо «Доступа»: провайдер и сайт увидят ваш адрес.'),
        action: tr('Открыть'),
      )) {
    return;
  }
  final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
  if (!ok) throw AppError(tr('Не удалось открыть ссылку.'));
});

Future<bool> confirm(BuildContext context, String title, String text, {required String action}) async =>
    await askYesNo(context, title, text, action: action) ?? false;

/// То же, но видно, что человек закрыл окно, не ответив.
Future<bool?> askYesNo(BuildContext context, String title, String text, {required String action}) =>
    showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Отмена'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );

/// Диалог с одним полем ввода.
Future<String?> askText(
  BuildContext context,
  String title, {
  String initial = '',
  String? hint,
  String? help,
  String? action,
  int lines = 1,
}) => showDialog<String>(
  context: context,
  builder: (_) => _AskText(title, initial, hint, help, action ?? tr('Сохранить'), lines),
);

class _AskText extends StatefulWidget {
  const _AskText(this.title, this.initial, this.hint, this.help, this.action, this.lines);
  final String title, initial, action;
  final String? hint, help;
  final int lines;
  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final c = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _ok() => Navigator.pop(context, c.text.trim());
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: TextField(
        controller: c,
        autofocus: true,
        minLines: widget.lines,
        maxLines: widget.lines,
        onSubmitted: widget.lines == 1 ? (_) => _ok() : null,
        decoration: InputDecoration(hintText: widget.hint, helperText: widget.help, helperMaxLines: 4),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: _ok, child: Text(widget.action)),
    ],
  );
}

/// Картинка из файла человека: сначала узнаём размер, и только потом раскрываем.
class CheckedImage extends StatefulWidget {
  const CheckedImage({super.key, required this.load, required this.image});
  final Future<Uint8List> Function() load;
  final Widget Function() image;
  @override
  State<CheckedImage> createState() => _CheckedImageState();
}

class _CheckedImageState extends State<CheckedImage> {
  late final Future<void> _ok = _check();

  Future<void> _check() async {
    final s = await rawSize(await widget.load());
    checkSize(s.width, s.height);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ok,
    builder: (_, s) => s.hasError
        ? Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              s.error is AppError ? errorText(s.error!) : tr('Картинка повреждена.'),
              textAlign: TextAlign.center,
            ),
          )
        : s.connectionState == ConnectionState.done
        ? widget.image()
        : const SizedBox(height: 120),
  );
}
