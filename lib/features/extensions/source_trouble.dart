import 'dart:io' show Platform;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'engine.dart';

/// Сайты, которые открывают ради входа или проверки: браузер представляется так же, как расширение,
/// иначе сайт не узнает того, кто только что вошёл.
final visitedFor = <String>{};
const extensionAgent =
    'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Mobile Safari/537.36';

Future<void> visitSite(BuildContext context, ExtSource s) {
  final h = s.home!;
  if (Platform.isAndroid) visitedFor.add(Uri.parse(h).host);
  return context.push(Uri(path: '/web', queryParameters: {'url': h, 'read': '1'}).toString());
}

String sourceSettingsRoute(ExtSource s) => '/source/${s.id}/settings';

/// Почему сайт не открылся и что с этим сделать: войти, пройти проверку или повторить.
class SourceTrouble extends StatelessWidget {
  const SourceTrouble(this.error, this.source, {super.key, required this.onRetry, this.compact = false});
  final Object error;
  final ExtSource source;
  final VoidCallback onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final e = error, code = e is AppError ? e.code : '', detail = e is AppError ? e.detail : '';
    final web = source.home != null;
    Future<void> then(Future<void> Function() f) async {
      await f();
      if (context.mounted) onRetry();
    }

    final (title, icon, action, run) = switch (code) {
      'login' => (
        tr('Нужно войти на сайт'),
        Icons.login_rounded,
        tr('Войти в аккаунт'),
        () => then(() => context.push('${sourceSettingsRoute(source)}?login=1')),
      ),
      'check' || 'webview' || 'http403' || 'http503' when web => (
        tr('Откройте сайт сами'),
        Icons.public_rounded,
        tr('Открыть этот сайт'),
        () => then(() => visitSite(context, source)),
      ),
      'licensed' => (tr('Здесь это не прочитать'), Icons.menu_book_outlined, tr('Повторить'), onRetry),
      'empty' => (tr('Глав пока нет'), Icons.menu_book_outlined, tr('Повторить'), onRetry),
      'http404' ||
      'http429' ||
      'old' ||
      'broken' ||
      'gone' ||
      'big' ||
      'source' => (tr('Не получилось открыть'), Icons.error_outline_rounded, tr('Повторить'), onRetry),
      _ => (tr('Сайт не ответил'), Icons.cloud_off_outlined, tr('Повторить'), onRetry),
    };
    final own = action == tr('Повторить');
    return EmptyState(
      compact: compact,
      icon: icon,
      title: title,
      // Свои слова сайта помогают, когда причина необычная.
      text: code == 'source' && detail.isNotEmpty && detail != 'null'
          ? '${errorText(e)}\n\n${tr('Ответ сайта: {0}', [detail.length > 160 ? '${detail.substring(0, 160)}…' : detail])}'
          : errorText(e),
      action: action,
      onAction: run,
      second: own ? (web ? tr('Открыть этот сайт') : null) : tr('Повторить'),
      onSecond: own ? () => visitSite(context, source) : onRetry,
    );
  }
}
