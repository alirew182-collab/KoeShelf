import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/route.dart';
import '../../shared/widgets.dart';
import '../access/access.dart';
import 'engine.dart';
import 'proven.dart';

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

/// Сайт отказал приложению целиком: повторять незачем, нужен другой сайт.
bool refused(Object? e) => e is AppError && const {'check', 'webview', 'http403', 'http503'}.contains(e.code);

/// Манга со скачанными главами: её читают и без интернета.
final savedMangaProvider = StreamProvider.autoDispose((ref) => ref.watch(extensionsProvider).watchSaved());

/// Почему сайт не открылся и что с этим сделать: войти, пройти проверку или повторить.
class SourceTrouble extends ConsumerStatefulWidget {
  const SourceTrouble(
    this.error,
    this.source, {
    super.key,
    required this.onRetry,
    this.compact = false,
    this.manga,
    this.onList,
  });
  final Object error;
  final ExtSource source;
  final VoidCallback onRetry;
  final bool compact;

  /// Что человек хотел прочитать: это же можно поискать на другом сайте.
  final String? manga;

  /// Дорога к списку глав, если не открылась одна глава.
  final VoidCallback? onList;

  @override
  ConsumerState<SourceTrouble> createState() => _SourceTroubleState();
}

class _SourceTroubleState extends ConsumerState<SourceTrouble> {
  Object get error => widget.error;
  ExtSource get source => widget.source;
  bool get compact => widget.compact;
  String? get manga => widget.manga;

  @override
  void initState() {
    super.initState();
    NetRoute.opened.addListener(_opened);
  }

  @override
  void dispose() {
    NetRoute.opened.removeListener(_opened);
    super.dispose();
  }

  /// «Доступ» подключился: человек вернётся уже к открытому сайту.
  void _opened() => scheduleMicrotask(() => mounted ? widget.onRetry() : null);

  /// К «Доступу», который сразу проверит и этот сайт.
  Future<void> _access() async {
    if (source.home case final h? when h.startsWith('https:') && ref.read(accessProvider).site.isEmpty) {
      await ref.read(settingsProvider.notifier).set('access_site', h);
    }
    if (mounted) context.go('/access');
  }

  /// Отказал сам сайт, повторять незачем: то же открываем там, где приложение пускают.
  void _elsewhere(BuildContext context) {
    final all = ProviderScope.containerOf(context, listen: false).read(extensionsProvider).sources;
    final other = all.any((s) => s.id != source.id && !s.adult && !asksCheck(s.pkg));
    if (!other) return unawaited(context.push('/sources'));
    context.go(Uri(path: '/manga', queryParameters: {'q': ?manga}).toString());
  }

  @override
  Widget build(BuildContext context) {
    final onRetry = widget.onRetry, onList = widget.onList;
    final e = error, code = e is AppError ? e.code : '', detail = e is AppError ? e.detail : '';
    final web = source.home != null;
    Future<void> then(Future<void> Function() f) async {
      await f();
      if (context.mounted) onRetry();
    }

    final on = ref.watch(settingsProvider).raw['access_on'] == '1';
    // Адреса Tor и VPN многие сайты не пускают. ByeDPI адрес не меняет, а проверку сайт устроил бы и без «Доступа».
    if (on && refused(e) && code != 'webview' && !NetRoute.sameAddress && !asksCheck(source.pkg)) {
      return EmptyState(
        compact: compact,
        icon: Icons.shield_outlined,
        title: tr('Сайт не пускает через «Доступ»'),
        text: needsAccess(source.pkg)
            ? tr('Так бывает с Tor и VPN. Выберите в «Доступе» другой способ, например ByeDPI.')
            : tr('Так бывает с Tor и VPN. Отключите «Доступ» или выберите в нём другой способ.'),
        action: tr('Открыть «Доступ»'),
        onAction: () => context.go('/access'),
        second: manga == null ? tr('Повторить') : tr('Найти на другом сайте'),
        onSecond: manga == null ? widget.onRetry : () => _elsewhere(context),
      );
    }
    final (title, icon, action, run) = switch (code) {
      'login' => (
        tr('Нужно войти на сайт'),
        Icons.login_rounded,
        tr('Войти в аккаунт'),
        () => then(() => context.push('${sourceSettingsRoute(source)}?login=1')),
      ),
      _ when refused(e) && web => (
        tr('Этот сайт не пускает приложение'),
        Icons.public_rounded,
        manga == null ? tr('Выбрать другой сайт') : tr('Найти на другом сайте'),
        () => _elsewhere(context),
      ),
      'licensed' => (tr('Здесь это не прочитать'), Icons.menu_book_outlined, tr('Повторить'), onRetry),
      'missing' => (
        tr('Сайт не подключён'),
        Icons.extension_off_outlined,
        tr('Подключить сайт'),
        () => context.push('/sources'),
      ),
      'paid' || 'nopages' => (
        code == 'paid' ? tr('Глава закрыта на сайте') : tr('Страниц нет'),
        code == 'paid' ? Icons.lock_outline_rounded : Icons.menu_book_outlined,
        onList == null ? tr('Повторить') : tr('К списку глав'),
        onList ?? onRetry,
      ),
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
    // Сеть пропала, а на устройстве есть скачанное: предлагаем его, а не браузер, который тоже не откроется.
    final local = code == 'net' && (ref.watch(savedMangaProvider).value ?? const []).isNotEmpty;
    // Молчащий сайт чаще всего закрыт провайдером: «Доступ» это лечит.
    final open = code == 'net' && !local;
    // Входить ради одной манги хочет не каждый: её же ищем там, где вход не нужен.
    final free = code == 'login' && manga != null;
    final own = action == tr('Повторить'), away = code != 'login' && !own;
    return EmptyState(
      compact: compact,
      icon: icon,
      title: title,
      // Свои слова сайта помогают, когда причина необычная.
      text: code.isEmpty
          ? errorText(e)
          : code == 'source' && detail.isNotEmpty && detail != 'null'
          ? '${errorText(e)}\n\n${tr('Ответ сайта: {0}', [detail.length > 160 ? '${detail.substring(0, 160)}…' : detail])}'
          : extError(code, detail).message,
      action: action,
      onAction: run,
      second: local
          ? tr('Читать скачанное')
          : open
          ? (on ? tr('Сменить способ') : tr('Включить «Доступ»'))
          : own || away
          ? (web ? tr('Открыть этот сайт') : null)
          : free
          ? tr('Найти на другом сайте')
          : tr('Повторить'),
      onSecond: local
          ? () => context.go('/downloads')
          : open
          ? _access
          : away
          ? () => then(() => visitSite(context, source))
          : own
          ? () => visitSite(context, source)
          : free
          ? () => _elsewhere(context)
          : onRetry,
    );
  }
}
