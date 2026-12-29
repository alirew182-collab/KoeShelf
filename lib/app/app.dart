import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../features/ai/advise_screen.dart';
import '../features/anime/anime_catalog.dart';
import '../features/anime/anime_screen.dart';
import '../features/catalog/catalog_screen.dart';
import '../features/channels/channel_screen.dart';
import '../features/channels/channels_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/history_screen.dart';
import '../features/library/library_screen.dart';
import '../features/matching/review_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/player/dubs_screen.dart';
import '../features/player/local_player_screen.dart';
import '../features/player/mini_player.dart';
import '../features/player/watch_screen.dart';
import '../features/reader/reader_screen.dart';
import '../features/search/search_screen.dart';
import '../features/rooms/rooms_screen.dart';
import '../features/studio/guides_screen.dart';
import '../features/studio/project_screen.dart';
import '../features/studio/studio_screen.dart';
import '../features/settings/services_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/welcome_screen.dart';
import '../features/sources/sites_screen.dart';
import '../features/speech/read_aloud_screen.dart';
import '../features/sources/browser_tabs.dart';
import '../features/spaces/space_screen.dart';
import '../features/spaces/together_screen.dart';
import '../features/voices/voices_screen.dart';
import '../features/subscriptions_screen.dart';
import '../features/works/work_screen.dart';
import '../shared/smooth_scroll.dart';
import '../shared/theme.dart';
import '../shared/widgets.dart';
import 'language.dart';
import 'lock.dart';
import 'providers.dart';
import '../core/i18n.dart';
import '../features/extensions/manga_card_screen.dart';
import '../features/extensions/manga_screen.dart';
import '../features/extensions/source_screen.dart';
import '../features/extensions/source_settings.dart';
import '../features/access/access_screen.dart';
import '../features/extensions/sources_screen.dart';

class _Section {
  const _Section(this.path, this.label, this.icon, this.active);
  final String path, label;
  final IconData icon, active;
}

/// Шесть главных разделов. Остальное — внутри них, поэтому меню помещается целиком.
List<_Section> get _sections => [
  _Section('/', tr('Главная'), Icons.home_outlined, Icons.home_rounded),
  _Section('/manga', tr('Читать'), Icons.auto_stories_outlined, Icons.auto_stories_rounded),
  _Section('/anime', tr('Смотреть'), Icons.live_tv_outlined, Icons.live_tv_rounded),
  _Section('/rooms', tr('Вместе'), Icons.groups_outlined, Icons.groups_rounded),
  _Section('/library', tr('Моё'), Icons.bookmark_border_rounded, Icons.bookmark_rounded),
  _Section('/access', tr('Доступ'), Icons.shield_outlined, Icons.shield_rounded),
];

/// Только на широком экране: на телефоне студия и настройки открываются из «Моего» и с главной.
List<_Section> get _wide => [
  _Section('/studio', tr('Студия'), Icons.mic_none_rounded, Icons.mic_rounded),
  _Section('/guides', tr('Помощь'), Icons.help_outline_rounded, Icons.help_rounded),
  _Section('/settings', tr('Настройки'), Icons.settings_outlined, Icons.settings_rounded),
];

/// Какой раздел подсветить на внутреннем экране.
String sectionOf(String path, {bool wide = false}) {
  bool any(List<String> l) => l.any((p) => path == p || path.startsWith('$p/'));
  if (any(['/manga', '/sources', '/source'])) return '/manga';
  if (any(['/anime', '/dubs', '/sites', '/channels', '/channel', '/review'])) return '/anime';
  if (any(['/rooms', '/room', '/space'])) return '/rooms';
  if (path == '/access') return path;
  if (wide && any(['/studio', '/guides', '/settings'])) return path;
  if (any(['/services', '/voices', '/listen', '/notifications', '/bookmarks', '/subscriptions'])) {
    return wide && path == '/services' ? '/settings' : '/library';
  }
  if (any(['/library', '/history', '/downloads', '/subscriptions', '/studio', '/settings'])) {
    return '/library';
  }
  return '/';
}

/// Вкладки внутри раздела.
List<(String, String)> _tabs(String path) {
  final watch = [('/anime', tr('Аниме')), ('/dubs', tr('Озвучка манги')), ('/sites', tr('Сайты'))];
  // Каталог открывается с главной. «Читать» живёт отдельно и только с подключённых сайтов.
  final read = [('/catalog', tr('Каталог')), ('/reading', tr('Сайты'))];
  final mine = [
    ('/library', tr('Полка')),
    ('/history', tr('История')),
    ('/downloads', tr('Файлы')),
    ('/subscriptions', tr('Слежу')),
  ];
  return [watch, read, mine].where((l) => l.any((t) => t.$1 == path)).firstOrNull ?? const [];
}

final rootKey = GlobalKey<NavigatorState>();

GoRouter createRouter({String initial = '/'}) => GoRouter(
  navigatorKey: rootKey,
  initialLocation: initial,
  // Начальный экран выбирает само приложение, а не программа, которая его запустила.
  overridePlatformDefaultLocation: true,
  errorBuilder: (c, _) => Scaffold(
    body: EmptyState(
      icon: Icons.explore_off_outlined,
      title: tr('Такой страницы нет'),
      action: tr('На главную'),
      onAction: () => c.go('/'),
    ),
  ),
  routes: [
    ShellRoute(
      builder: (_, state, child) => _Shell(path: state.uri.path, child: child),
      routes: [
        for (final (path, screen) in <(String, Widget)>[
          ('/', const HomeScreen()),
          ('/dubs', const DubsScreen()),
          ('/anime', const AnimeCatalogScreen()),
          ('/channels', const ChannelsScreen()),
          ('/library', const LibraryScreen()),
          ('/subscriptions', const SubscriptionsScreen()),
          ('/history', const HistoryScreen()),
          ('/downloads', const DownloadsScreen()),
          ('/notifications', const NotificationsScreen()),
          ('/settings', const SettingsScreen()),
          ('/sites', const SitesScreen()),
          ('/reading', const SitesScreen(read: true)),
          ('/rooms', const TogetherScreen()),
          ('/studio', const StudioScreen()),
          ('/guides', const GuidesScreen()),
          ('/services', const ServicesScreen()),
          ('/access', const AccessScreen()),
        ])
          GoRoute(path: path, pageBuilder: (_, s) => _fade(s, screen)),
        GoRoute(
          path: '/catalog',
          pageBuilder: (_, s) => _fade(
            s,
            CatalogScreen(
              key: ValueKey(s.uri.toString()),
              genre: s.uri.queryParameters['genre'],
              sort: s.uri.queryParameters['sort'],
              dubbed: s.uri.queryParameters['dubbed'] == '1',
            ),
          ),
        ),
        GoRoute(
          path: '/manga',
          pageBuilder: (_, s) =>
              _fade(s, MangaScreen(key: ValueKey(s.uri.toString()), query: s.uri.queryParameters['q'] ?? '')),
        ),
        GoRoute(
          path: '/manga/:id',
          builder: (_, s) => MangaCardScreen(
            int.tryParse(s.pathParameters['id']!) ?? -1,
            key: ValueKey(s.uri.toString()),
            source: s.uri.queryParameters['source'],
          ),
        ),
        GoRoute(
          path: '/sources',
          pageBuilder: (_, s) =>
              _fade(s, SourcesScreen(key: ValueKey(s.uri.toString()), add: s.uri.queryParameters['add'])),
        ),
        GoRoute(
          path: '/source/:id/settings',
          builder: (_, s) => SourceSettingsScreen(
            s.pathParameters['id']!,
            login: s.uri.queryParameters['login'] == '1',
            key: ValueKey(s.uri.toString()),
          ),
        ),
        GoRoute(
          path: '/source/:id',
          builder: (_, s) => SourceScreen(
            s.pathParameters['id']!,
            key: ValueKey(s.uri.toString()),
            query: s.uri.queryParameters['q'] ?? '',
            work: int.tryParse(s.uri.queryParameters['work'] ?? ''),
          ),
        ),
        GoRoute(
          path: '/search',
          pageBuilder: (_, s) => _fade(s, SearchScreen(initial: s.uri.queryParameters['q'])),
        ),
        GoRoute(
          path: '/work/:id',
          // «К списку глав»: манга с подключённого сайта живёт в своей карточке.
          redirect: (c, s) async {
            if (s.uri.queryParameters['list'] != '1') return null;
            final id = int.tryParse(s.pathParameters['id']!) ?? -1;
            final db = ProviderScope.containerOf(c, listen: false).read(dbProvider);
            final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingleOrNull();
            return w != null && w.source.startsWith('ext:') ? '/manga/$id' : '/work/$id';
          },
          builder: (_, s) => WorkScreen(int.tryParse(s.pathParameters['id']!) ?? -1),
        ),
        GoRoute(path: '/channel/:id', builder: (_, s) => ChannelScreen(s.pathParameters['id']!)),
        GoRoute(
          path: '/advise',
          builder: (_, s) => AdviseScreen(work: int.tryParse(s.uri.queryParameters['work'] ?? '')),
        ),
        GoRoute(path: '/rooms/local', builder: (_, _) => const RoomsScreen()),
        GoRoute(path: '/room', builder: (_, _) => const RoomScreen()),
        GoRoute(
          path: '/space/:id',
          builder: (_, s) => SpaceScreen(s.pathParameters['id']!, key: ValueKey(s.pathParameters['id'])),
          routes: [
            GoRoute(path: 'settings', builder: (_, s) => SpaceSettingsScreen(s.pathParameters['id']!)),
          ],
        ),
        // Раздел «Ещё» был в прежнем меню.
        GoRoute(path: '/more', redirect: (_, _) => '/library'),
        GoRoute(path: '/review', builder: (_, _) => const ReviewScreen()),
      ],
    ),
    GoRoute(
      path: '/watch/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => WatchScreen(s.pathParameters['id']!, key: ValueKey(s.pathParameters['id'])),
    ),
    GoRoute(
      path: '/anime/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => AnimeScreen(
        s.pathParameters['id']!,
        key: ValueKey(s.pathParameters['id']),
        play: s.uri.queryParameters['play'],
      ),
    ),
    GoRoute(
      path: '/web',
      parentNavigatorKey: rootKey,
      builder: (_, s) {
        final q = s.uri.queryParameters;
        return BrowserScreen(
          query: q['q'] ?? '',
          source: q['source'],
          url: q['url'],
          anime: q['anime'],
          work: int.tryParse(q['work'] ?? ''),
          read: q['read'] == '1',
        );
      },
    ),
    GoRoute(
      path: '/bookmarks',
      parentNavigatorKey: rootKey,
      builder: (_, s) => WebShelfScreen(history: s.uri.queryParameters['tab'] == 'history'),
    ),
    GoRoute(
      path: '/studio/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => ProjectScreen(int.parse(s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/guides/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => GuideScreen(s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/listen',
      parentNavigatorKey: rootKey,
      builder: (_, s) => ReadAloudScreen(initial: s.extra as String?),
    ),
    GoRoute(
      path: '/voices',
      parentNavigatorKey: rootKey,
      builder: (_, s) =>
          VoicesScreen(pick: s.uri.queryParameters['pick'] == '1', language: s.uri.queryParameters['lang']),
    ),
    GoRoute(path: '/play', parentNavigatorKey: rootKey, builder: (_, _) => const LocalPlayerScreen()),
    GoRoute(
      path: '/read/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => ReaderScreen(
        int.tryParse(s.pathParameters['id']!) ?? -1,
        key: ValueKey(s.uri.toString()),
        at: int.tryParse(s.uri.queryParameters['p'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/chapter/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => ReaderScreen.chapter(
        s.pathParameters['id']!,
        plain: s.uri.queryParameters['plain'] == '1',
        key: ValueKey(s.uri.toString()),
        at: int.tryParse(s.uri.queryParameters['p'] ?? ''),
      ),
    ),
  ],
);

final router = createRouter();

Page<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage(
  key: s.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 160),
  transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
);

class KoeShelfApp extends ConsumerWidget {
  const KoeShelfApp({super.key, this.routerOverride});
  final GoRouter? routerOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    ref.listen(settingsProvider.select((s) => s.locale), (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) rebuildEverything(context);
      });
    });
    final accent = Color(s.accent);
    final r = routerOverride ?? router;
    // Под замком сочетания клавиш не должны менять то, что за ним.
    void go(String p) => ref.read(lockProvider) ? null : r.go(p);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => go('/search'),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () => go('/settings'),
        for (final (i, k) in const [
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
          LogicalKeyboardKey.digit3,
          LogicalKeyboardKey.digit4,
          LogicalKeyboardKey.digit5,
          LogicalKeyboardKey.digit6,
        ].indexed)
          SingleActivator(k, control: true): () => go(_sections[i].path),
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
            ref.read(lockProvider) ? null : ref.read(channelsProvider).refreshAll(force: true),
        if (Platform.isWindows)
          const SingleActivator(LogicalKeyboardKey.f11): () async =>
              windowManager.setFullScreen(!await windowManager.isFullScreen()),
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () {
          if (!ref.read(lockProvider) && r.canPop()) r.pop();
        },
      },
      child: MaterialApp.router(
        title: 'KoeShelf',
        debugShowCheckedModeBanner: false,
        locale: Locale(lang),
        supportedLocales: [for (final l in supportedLangs.keys) Locale(l)],
        localizationsDelegates: const [
          ...GlobalMaterialLocalizations.delegates,
          GlobalWidgetsLocalizations.delegate,
        ],
        theme: buildTheme(brightness: Brightness.light, accent: accent),
        darkTheme: buildTheme(brightness: Brightness.dark, accent: accent, amoled: s.theme == 'amoled'),
        themeMode: switch (s.theme) {
          'light' => ThemeMode.light,
          'system' => ThemeMode.system,
          _ => ThemeMode.dark,
        },
        scrollBehavior: const AppScrollBehavior(),
        routerDelegate: r.routerDelegate,
        routeInformationParser: r.routeInformationParser,
        routeInformationProvider: r.routeInformationProvider,
        backButtonDispatcher: ref.watch(lockBackProvider),
        builder: (context, child) {
          // Размер текста из настроек умножается на размер, выбранный в системе.
          final m = MediaQuery.of(context), k = m.textScaler.scale(1) * s.textScale;
          return MediaQuery(
            data: m.copyWith(textScaler: TextScaler.linear(k.clamp(0.8, 2.2))),
            child: !s.languageChosen
                ? const LanguageScreen()
                : s.onboarded
                ? LockGate(
                    wipe: () => wipeEverything(ref, copies: true),
                    child: RoomOverlay(navigator: r.configuration.navigatorKey, child: child!),
                  )
                : WelcomeScreen(go: r.go),
          );
        },
      ),
    );
  }
}

class _Shell extends ConsumerWidget {
  const _Shell({required this.path, required this.child});
  final String path;
  final Widget child;

  /// «Назад» на любой вкладке ведёт на Главную, и только оттуда программа закрывается.
  @override
  Widget build(BuildContext context, WidgetRef ref) => PopScope(
    canPop: path == '/',
    onPopInvokedWithResult: (done, _) => done ? null : context.go('/'),
    child: _screen(context, ref),
  );

  Widget _screen(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final wide = isWide(context), section = sectionOf(path, wide: wide), tabs = _tabs(path);
    final page = tabs.isEmpty
        ? child
        : Column(
            children: [
              _Tabs(tabs, path),
              Expanded(child: child),
            ],
          );
    if (wide) {
      final expanded = MediaQuery.sizeOf(context).width >= 1000;
      Widget tile(_Section s) => _NavTile(s, selected: section == s.path, expanded: expanded);
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              Container(
                width: expanded ? 216 : 76,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: t.colorScheme.outlineVariant)),
                ),
                child: LayoutBuilder(
                  builder: (_, box) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: max(0, box.maxHeight - 36)),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 0, 18),
                              child: Row(
                                children: [
                                  Image.asset('assets/icons/app.png', width: 32),
                                  if (expanded) ...[
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Text(
                                        'KoeShelf',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.textTheme.titleLarge,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            for (final s in _sections) tile(s),
                            tile(_wide.first),
                            const Spacer(),
                            for (final s in _wide.skip(1)) tile(s),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Theme(
                        data: t.copyWith(
                          appBarTheme: t.appBarTheme.copyWith(titleSpacing: pagePadding(context)),
                        ),
                        child: page,
                      ),
                    ),
                    AccessBar(path),
                    const RefreshBar(),
                    const MiniPlayer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: page),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AccessBar(path),
          const RefreshBar(),
          const MiniPlayer(),
          MediaQuery.withClampedTextScaling(
            // Шесть слов в ряд: крупнее они не помещаются.
            maxScaleFactor: MediaQuery.sizeOf(context).width < 400 ? 1 : 1.15,
            child: NavigationBar(
              height: 66,
              labelTextStyle: WidgetStateProperty.resolveWith(
                (s) => TextStyle(
                  fontSize: 12,
                  letterSpacing: -0.1,
                  fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              backgroundColor: t.colorScheme.surfaceContainerLow,
              selectedIndex: max(0, _sections.indexWhere((s) => s.path == section)),
              onDestinationSelected: (i) => context.go(_sections[i].path),
              destinations: [
                for (final s in _sections)
                  NavigationDestination(
                    icon: Icon(s.icon),
                    selectedIcon: Icon(s.active, color: t.colorScheme.primary),
                    label: s.label,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Вкладки раздела и, в «Моём», остальное, что принадлежит человеку.
class _Tabs extends StatelessWidget {
  const _Tabs(this.tabs, this.path);
  final List<(String, String)> tabs;
  final String path;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2).toDouble(),
    child: Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(pagePadding(context), 6, 8, 2),
            child: Row(
              children: [
                for (final (p, name) in tabs)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _InView(
                      path == p,
                      child: ChoiceChip(
                        label: Text(name),
                        selected: path == p,
                        showCheckmark: false,
                        onSelected: (_) => context.go(p),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (tabs.first.$1 == '/library')
          PopupMenuButton<String>(
            tooltip: tr('Ещё'),
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (p) => p == '/studio' ? context.go(p) : context.push(p),
            itemBuilder: (_) => [
              for (final (p, i, name) in [
                ('/studio', Icons.mic_none_rounded, tr('Студия')),
                ('/listen', Icons.record_voice_over_outlined, tr('Прочитать вслух')),
                ('/bookmarks', Icons.bookmarks_outlined, tr('Закладки сайтов')),
                ('/guides', Icons.help_outline_rounded, tr('Помощь')),
                ('/settings', Icons.settings_outlined, tr('Настройки')),
              ])
                PopupMenuItem(
                  value: p,
                  child: Row(children: [Icon(i, size: 20), const SizedBox(width: 14), Text(name)]),
                ),
            ],
          ),
        const SizedBox(width: 6),
      ],
    ),
  );
}

class _NavTile extends StatelessWidget {
  const _NavTile(this.s, {required this.selected, required this.expanded});
  final _Section s;
  final bool selected, expanded;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = selected ? c.primary : c.onSurfaceVariant;
    final icon = Icon(selected ? s.active : s.icon, color: color, size: 22);
    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: expanded ? '' : s.label,
          child: Material(
            color: selected ? c.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => context.go(s.path),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  mainAxisAlignment: expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    icon,
                    if (expanded) ...[
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          s.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected ? c.primary : c.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Тонкая полоса хода обновления каналов.
class RefreshBar extends ConsumerWidget {
  const RefreshBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ValueListenableBuilder(
    valueListenable: ref.watch(channelsProvider).state,
    builder: (context, s, _) => !s.running
        ? const SizedBox.shrink()
        : Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: Column(
              children: [
                LinearProgressIndicator(minHeight: 2, value: s.progress ?? 0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  child: Text(s.label, style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
  );
}

/// Открытая вкладка видна целиком, даже если на узком экране она не помещалась.
class _InView extends StatefulWidget {
  const _InView(this.selected, {required this.child});
  final bool selected;
  final Widget child;
  @override
  State<_InView> createState() => _InViewState();
}

class _InViewState extends State<_InView> {
  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && widget.selected) unawaited(Scrollable.ensureVisible(context, alignment: 0.5));
  });

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(_InView old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _show();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
