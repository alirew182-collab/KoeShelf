import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/format.dart';
import '../../shared/hero.dart';
import '../../shared/widgets.dart';
import '../anime/anime_catalog.dart';
import '../catalog/remote_work.dart';
import '../catalog/works_repository.dart';
import '../channels/channels_repository.dart';
import '../channels/channels_screen.dart';
import '../chapters/chapters_list.dart' show chapterLabel;
import '../downloads/downloads_screen.dart' show importFiles;
import '../sources/sources.dart';
import '../sources/web_reads.dart';
import '../spaces/spaces.dart';
import '../studio/project.dart';
import '../player/local_player.dart';
import '../player/resume.dart';
import '../recommendations/recommender.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import '../../core/i18n.dart';

Map<String, String> get homeBlocks => {
  'continue': tr('Продолжить смотреть'),
  'reading': tr('Мои книги и файлы'),
  'chapters': tr('Продолжить читать'),
  'followed': tr('Новые озвучки с моей полки'),
  'new': tr('Новые озвучки'),
  'popular': tr('Популярные озвучки недели'),
  'recommended': tr('Рекомендации'),
  'works': tr('Популярное в каталоге'),
  'anime': tr('Аниме: сейчас выходит'),
  'added': tr('Недавно добавленное'),
  'offline': tr('Работает без интернета'),
  'favorites': tr('Любимые каналы'),
  'sites': tr('Мои сайты'),
  'projects': tr('Проекты студии'),
};

/// Порядок блоков с учётом настроек; новые блоки попадают в конец.
List<String> orderedBlocks(List<String> saved) => [
  ...saved.where(homeBlocks.containsKey),
  ...homeBlocks.keys.where((k) => !saved.contains(k)),
];

Expression<bool> _dubs($VideosTable v, String lang) {
  final e = v.type.isIn(['dub', 'audiobook', 'recap']) & v.removed.equals(false);
  return lang == 'all' ? e : e & v.language.equals(lang);
}

final _videosProvider = StreamProvider.autoDispose.family<List<VideoItem>, String>((ref, block) {
  final db = ref.watch(dbProvider);
  final lang = ref.watch(settingsProvider.select((s) => s.dubLanguage));
  return switch (block) {
    'followed' => watchVideos(
      db,
      where: (v) =>
          _dubs(v, lang) &
          v.workId.isInQuery(
            db.selectOnly(db.libraryEntries)
              ..addColumns([db.libraryEntries.workId])
              ..where(db.libraryEntries.status.isIn(['watching', 'reading', 'planned'])),
          ),
      limit: 20,
    ).map((l) => l.where((e) => !(e.progress?.finished ?? false)).toList()),
    // Просмотры — данные самого YouTube; без них видео в блок не попадает.
    'popular' => watchVideos(
      db,
      where: (v) =>
          _dubs(v, lang) &
          v.viewCount.isNotNull() &
          v.publishedAt.isBiggerThanValue(DateTime.now().subtract(const Duration(days: 7))),
      order: (v) => [OrderingTerm.desc(v.viewCount)],
      limit: 20,
    ),
    _ => watchVideos(db, where: (v) => _dubs(v, lang), limit: 24, trackedOnly: true),
  };
});
final _worksProvider = FutureProvider.autoDispose.family<List<(WorkCard, String?)>, String>((
  ref,
  block,
) async {
  ref.watch(dataVersionProvider);
  final repo = ref.watch(worksProvider);
  if (block == 'recommended') {
    final r = await loadRecommendations(ref.watch(dbProvider), ref.watch(settingsProvider));
    final cards = await repo.byIds([for (final x in r) x.workId]);
    final why = {for (final x in r) x.workId: x.text};
    return [for (final c in cards) (c, why[c.work.id])];
  }
  final list = await repo.query(CatalogFilter(sort: block == 'added' ? 'added' : 'popularity'), limit: 20);
  final away = await hiddenWorks(ref.watch(dbProvider));
  return [
    for (final c in list)
      if (!away.hide.contains(c.work.id) && !away.unlike.contains(c.work.id)) (c, null),
  ];
});
final readChaptersProvider = StreamProvider.autoDispose<List<(ChapterProgressData, Chapter, Work)>>((ref) {
  final db = ref.watch(dbProvider);
  final q =
      db.select(db.chapterProgress).join([
          innerJoin(db.chapters, db.chapters.id.equalsExp(db.chapterProgress.chapterId)),
          innerJoin(db.works, db.works.id.equalsExp(db.chapterProgress.workId)),
        ])
        // Несколько глав отмечены разом — последней считается старшая.
        ..orderBy([OrderingTerm.desc(db.chapterProgress.updatedAt), OrderingTerm.desc(db.chapters.sort)])
        ..limit(60);
  return q.watch().map((l) {
    // Одна карточка на произведение: последняя открытая глава.
    final seen = <int>{};
    return [
      for (final r in l)
        if (seen.add(r.readTable(db.works).id))
          (r.readTable(db.chapterProgress), r.readTable(db.chapters), r.readTable(db.works)),
    ];
  });
});

/// Что читать после дочитанной главы.
final afterChapterProvider = FutureProvider.autoDispose.family<Chapter?, Chapter>(
  (ref, c) async =>
      (await ref
              .watch(chaptersProvider)
              .around(
                c,
                own: ref.watch(settingsProvider.select((s) => s.canTranslate ? s.contentLanguage : null)),
              ))
          .next,
);

/// Подпись и адрес: дочитанная глава предлагает следующую.
(String, String) readingNow(WidgetRef ref, ChapterProgressData p, Chapter c) =>
    _reading(p, c, p.finished ? ref.watch(afterChapterProvider(c)).value : null);

(String, String) _reading(ChapterProgressData p, Chapter c, Chapter? next) => !p.finished
    ? (
        '${chapterLabel(c)} · ${tr('страница {0} из {1}', [p.page + 1, p.pageCount])}',
        '/chapter/${Uri.encodeComponent(c.id)}',
      )
    : next == null || next.externalUrl != null
    ? ('${chapterLabel(c)} · ${tr('прочитано')}', '/work/${c.workId}?list=1')
    : (tr('Дальше: {0}', [chapterLabel(next)]), '/chapter/${Uri.encodeComponent(next.id)}');
final _projectsProvider = StreamProvider.autoDispose((ref) => ref.watch(studioProvider).watch());
final shelfMediaProvider = StreamProvider.autoDispose
    .family<List<(LocalMediaData, ReadingProgressData?)>, bool>((ref, reading) {
      final db = ref.watch(dbProvider);
      final q = db.select(db.localMedia).join([
        leftOuterJoin(db.readingProgress, db.readingProgress.mediaId.equalsExp(db.localMedia.id)),
      ]);
      if (reading) {
        q
          ..where(db.readingProgress.mediaId.isNotNull())
          ..orderBy([OrderingTerm.desc(db.readingProgress.updatedAt)]);
      } else {
        q.orderBy([OrderingTerm.desc(db.localMedia.addedAt)]);
      }
      q.limit(20);
      return q.watch().map(
        (l) => [for (final r in l) (r.readTable(db.localMedia), r.readTableOrNull(db.readingProgress))],
      );
    });

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? error;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _ensureCatalog();
  }

  /// При первом запуске каталог пуст: берём первую страницу популярного.
  Future<void> _ensureCatalog() async {
    final repo = ref.read(worksProvider);
    if ((await repo.query(const CatalogFilter(), limit: 1)).isNotEmpty || !mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await repo.fetchPage(const CatalogFilter(kinds: {'manhwa', 'manhua', 'manga'}), 1);
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider), unread = ref.watch(unreadProvider).value ?? 0;
    final blocks = orderedBlocks(s.homeOrder).where((b) => !s.homeHidden.contains(b)).toList();
    final last = ref.watch(_lastProvider);
    // Продолжение и новое — сразу под началом, советы и каталог — ниже кнопок.
    const first = {'continue', 'chapters', 'reading', 'followed', 'new'};
    final wide = isWide(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Главная')),
        actions: [
          IconButton(
            tooltip: tr('Уведомления'),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            onPressed: () => context.push('/notifications'),
          ),
          if (!wide) ...[
            IconButton(
              tooltip: tr('Помощь'),
              icon: const Icon(Icons.help_outline_rounded),
              onPressed: () => context.push('/guides'),
            ),
            IconButton(
              tooltip: tr('Настройки'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push('/settings'),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshChannels(context, ref),
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _SearchBox()),
            if (last != null) SliverToBoxAdapter(child: _ContinueCard(last)),
            const SliverToBoxAdapter(child: _LiveRooms()),
            if (last == null) const SliverToBoxAdapter(child: _Start()),
            for (final b in blocks.where(first.contains)) SliverToBoxAdapter(child: _Block(b)),
            if (last != null) const SliverToBoxAdapter(child: _Start(small: true)),
            if (error != null)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: tr('Каталог не загрузился'),
                  text: tr('{0} Свои файлы открываются и без интернета.', [error]),
                  action: tr('Повторить'),
                  onAction: _ensureCatalog,
                ),
              ),
            if (loading)
              const SliverToBoxAdapter(
                child: Padding(padding: EdgeInsets.all(40), child: Loading()),
              ),
            const SliverToBoxAdapter(child: _Hero()),
            for (final b in blocks.where((b) => !first.contains(b))) SliverToBoxAdapter(child: _Block(b)),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }
}

/// Последнее, что человек читал, смотрел или слушал.
typedef _Last = ({
  String title,
  String note,
  String? cover,
  IconData icon,
  int? work,

  /// Ключ просмотра: такую запись можно убрать прямо с карточки.
  String? key,
  void Function(BuildContext, WidgetRef) open,
});

final _lastProvider = Provider.autoDispose<_Last?>((ref) {
  final all = <(DateTime, _Last)>[
    for (final x in (ref.watch(resumeProvider).value ?? const <ResumeItem>[]).take(1))
      (
        x.at ?? DateTime(2000),
        (
          title: x.title,
          note: [x.note, x.left].join(' · '),
          cover: x.image,
          icon: x.icon,
          work: null,
          key: x.key,
          open: x.open,
        ),
      ),
    for (final (p, c, w) in (ref.watch(readChaptersProvider).value ?? const []).take(1))
      (
        p.updatedAt,
        (
          title: w.name,
          note: _reading(p, c, p.finished ? ref.watch(afterChapterProvider(c)).value : null).$1,
          cover: w.coverUrl,
          icon: Icons.menu_book_rounded,
          work: w.id,
          key: null,
          open: (context, ref) =>
              context.push(_reading(p, c, p.finished ? ref.read(afterChapterProvider(c)).value : null).$2),
        ),
      ),
    for (final (m, p) in (ref.watch(shelfMediaProvider(true)).value ?? const []).take(1))
      if (p != null)
        (
          p.updatedAt,
          (
            title: m.title,
            note: tr('Свой файл'),
            cover: null,
            icon: Icons.menu_book_rounded,
            work: null,
            key: null,
            open: (context, ref) => openMedia(context, ref, m),
          ),
        ),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  return all.firstOrNull?.$2;
});

class _SearchBox extends StatelessWidget {
  const _SearchBox();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), 4, pagePadding(context), 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Semantics(
            button: true,
            child: Material(
              color: c.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/search'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: c.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr('Найти мангу, аниме или книгу'),
                          style: TextStyle(color: c.onSurfaceVariant, fontSize: 16),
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

/// Одно касание — и человек там, где остановился.
class _ContinueCard extends ConsumerWidget {
  const _ContinueCard(this.last);
  final _Last last;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), 0, pagePadding(context), 18),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Card(
            clipBehavior: Clip.antiAlias,
            color: t.colorScheme.primaryContainer,
            child: InkWell(
              onTap: () => last.open(context, ref),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 64,
                        height: 88,
                        child: last.cover == null
                            ? ColoredBox(
                                color: t.colorScheme.surfaceContainerHigh,
                                child: Icon(last.icon, size: 30),
                              )
                            : Cover(last.cover),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            last.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(last.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.play_arrow_rounded, color: t.colorScheme.primary),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  tr('Продолжить'),
                                  style: TextStyle(fontWeight: FontWeight.w700, color: t.colorScheme.primary),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (last.key case final key?)
                      IconButton(
                        tooltip: tr('Убрать из списка'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => forgetResume(ref.read(dbProvider), key),
                      ),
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

/// Комнаты друзей, открытые прямо сейчас.
class _LiveRooms extends ConsumerWidget {
  const _LiveRooms();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(spacesProvider);
    final live = [
      for (final s in hub.spaces)
        if (s.active)
          for (final r in s.doc!.rooms)
            if (s.liveIn(r.id) case final LiveRoom l when l.people > 0) (s, r, l),
    ];
    return Column(
      children: [
        for (final (s, r, l) in live.take(3))
          Padding(
            padding: EdgeInsets.fromLTRB(pagePadding(context), 0, pagePadding(context), 12),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.groups_rounded),
                title: Text(tr('Сейчас вместе: {0}', [s.name])),
                subtitle: Text(
                  [
                    r.title,
                    plural(l.people, 'участник', 'участника', 'участников'),
                    if (l.title.isNotEmpty) l.title,
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/space/${s.id}'),
              ),
            ),
          ),
      ],
    );
  }
}

/// Четыре главных дела. [small] — когда человеку уже есть что продолжить.
class _Start extends ConsumerWidget {
  const _Start({this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context), wide = isWide(context);
    final list = [
      (Icons.auto_stories_rounded, tr('Читать'), tr('Манга и манхва'), '/manga'),
      (Icons.live_tv_rounded, tr('Смотреть'), tr('Аниме и видео'), '/anime'),
      (Icons.groups_rounded, tr('Вместе'), tr('С друзьями'), '/rooms'),
      (Icons.mic_rounded, tr('Озвучить'), tr('Своим голосом'), '/studio'),
    ];
    Widget tile((IconData, String, String, String) x) => Semantics(
      button: true,
      child: Material(
        color: t.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: t.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(x.$4),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 8 : 14, vertical: small ? 12 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(x.$1, size: small ? 24 : 32, color: t.colorScheme.primary),
                const SizedBox(height: 8),
                // Одно слово: при крупном тексте уменьшается, но не рвётся пополам.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    x.$2,
                    style: small ? t.textTheme.titleSmall!.copyWith(fontSize: 12.5) : t.textTheme.titleLarge,
                  ),
                ),
                if (!small) Text(x.$3, style: t.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
    // При крупном шрифте слова не помещаются по четыре в ряд.
    final columns = wide || small && MediaQuery.textScalerOf(context).scale(1) < 1.3 ? 4 : 2;
    return Padding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), 4, pagePadding(context), 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 4; i += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var k = i; k < i + columns; k++) ...[
                      if (k > i) const SizedBox(width: 10),
                      Expanded(child: tile(list[k])),
                    ],
                  ],
                ),
              ),
            ),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/catalog'),
                icon: const Icon(Icons.grid_view_rounded),
                label: Text(tr('Каталог')),
              ),
              TextButton.icon(
                onPressed: () => importFiles(context, ref),
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(tr('Открыть свой файл')),
              ),
              TextButton.icon(
                onPressed: () => context.push('/advise'),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(tr('Подобрать для меня')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> refreshChannels(BuildContext context, WidgetRef ref) async {
  final c = ref.read(channelsProvider);
  await c.refreshAll(force: true);
  if (context.mounted && c.state.value.error != null) toast(context, c.state.value.error!);
}

/// Витрина: популярное из каталога.
class _Hero extends ConsumerWidget {
  const _Hero();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(_worksProvider('works')).value ?? const <(WorkCard, String?)>[];
    if (l.isEmpty) return const SizedBox.shrink();
    // Сначала то, что уже можно слушать.
    final top = [...l.where((x) => x.$1.dubs > 0), ...l.where((x) => x.$1.dubs == 0)].take(6);
    return HeroCarousel([
      for (final (c, _) in top)
        HeroItem(
          title: c.work.name,
          facts: [
            kindLabels[c.work.kind] ?? c.work.kind,
            if (c.work.year != null) '${c.work.year}',
            ?workStatusLabels[c.work.status],
            if (c.dubs > 0) plural(c.dubs, 'озвучка', 'озвучки', 'озвучек'),
          ].join(' · '),
          text: c.work.about,
          cover: c.work.coverUrl,
          action: c.dubs > 0 ? tr('Слушать') : tr('Открыть'),
          onTap: () => context.push('/work/${c.work.id}'),
        ),
    ]);
  }
}

class _Block extends ConsumerWidget {
  const _Block(this.id);
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = homeBlocks[id]!;
    switch (id) {
      case 'continue':
        // Самое свежее уже стоит в большой карточке сверху.
        final top = ref.watch(_lastProvider);
        final l = [
          for (final x in ref.watch(resumeProvider).value ?? const <ResumeItem>[])
            if (top?.key != x.key) x,
        ];
        if (l.isEmpty) return const SizedBox.shrink();
        final w = isWide(context) ? 288.0 : 232.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title, onMore: () => context.go('/history')),
            SizedBox(
              height: rowHeight(context, w * 9 / 16 + 56, 46),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
                itemCount: l.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => SizedBox(
                  width: w,
                  child: ResumeCard(l[i], key: ValueKey(l[i].key)),
                ),
              ),
            ),
          ],
        );
      case 'followed' || 'new' || 'popular':
        return _videoRow(
          context,
          title,
          ref.watch(_videosProvider(id)).value ?? const [],
          more: id == 'followed' ? '/subscriptions' : '/dubs',
        );
      case 'reading' || 'offline':
        final l = ref.watch(shelfMediaProvider(id == 'reading')).value ?? const [];
        if (l.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title, onMore: () => context.go('/downloads')),
            SizedBox(
              height: rowHeight(context, 84, 64),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
                itemCount: l.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _MediaCard(l[i].$1, l[i].$2),
              ),
            ),
          ],
        );
      case 'chapters':
        final l = ref.watch(readChaptersProvider).value ?? const [];
        final top = ref.watch(_lastProvider)?.work;
        final sites = ref.watch(webReadsProvider).value ?? const <WebRead>[];
        return _cards(context, title, '/history', [
          for (final x in sites.take(4))
            _HomeCard(
              icon: Icons.menu_book_rounded,
              title: x.title.isEmpty ? x.host : x.title,
              sub: '${x.host} · ${(x.part * 100).round()}%',
              onTap: () => openWebRead(context, x),
            ),
          // Эта история уже стоит большой карточкой сверху.
          for (final (p, c, w) in l.where((x) => x.$3.id != top).take(12))
            _HomeCard(
              icon: Icons.menu_book_rounded,
              cover: w.coverUrl,
              title: w.name,
              sub: readingNow(ref, p, c).$1,
              onTap: () => context.push(readingNow(ref, p, c).$2),
            ),
        ]);
      case 'sites':
        final l = ref.watch(settingsProvider.select((s) => s.customSources));
        return _cards(context, title, '/sites', [
          for (final x in l)
            _HomeCard(
              icon: Icons.language_rounded,
              title: x['name'] ?? '',
              sub: Uri.tryParse(x['url'] ?? '')?.host ?? '',
              onTap: () => openSource(context, query: '', source: x['url']!, url: x['last'] ?? x['url']),
            ),
        ]);
      case 'projects':
        final l = ref.watch(_projectsProvider).value ?? const [];
        return _cards(context, title, '/studio', [
          for (final x in l.take(12))
            _HomeCard(
              icon: Icons.mic_rounded,
              title: x.title,
              sub: formatAgo(x.updatedAt),
              onTap: () => context.push('/studio/${x.id}'),
            ),
        ]);
      case 'anime':
        return AnimeRow(title, animeRows.values.first, onMore: () => context.go('/anime'));
      case 'favorites':
        final l = (ref.watch(channelListProvider('tracked')).value ?? const <ChannelStats>[])
            .where((c) => c.channel.favorite)
            .toList();
        if (l.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title, onMore: () => context.go('/channels')),
            SizedBox(
              height: rowHeight(context, 112, 40),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pagePadding(context) - 4),
                itemCount: l.length,
                itemBuilder: (_, i) => InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => context.push('/channel/${Uri.encodeComponent(l[i].channel.id)}'),
                  child: SizedBox(
                    width: 100,
                    child: Column(
                      children: [
                        ChannelAvatar(l[i].channel, size: 64),
                        const SizedBox(height: 8),
                        Text(l[i].channel.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      default:
        final l = ref.watch(_worksProvider(id)).value ?? const [];
        if (l.isEmpty) return const SizedBox.shrink();
        final h = isWide(context) ? 330.0 : 268.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title,
              onMore: id == 'recommended'
                  ? null
                  : () => context.go(id == 'added' ? '/catalog?sort=added' : '/catalog'),
            ),
            SizedBox(
              height: rowHeight(context, h + (id == 'recommended' ? 16 : 0), id == 'recommended' ? 72 : 56),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
                itemCount: l.length,
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (_, i) => SizedBox(
                  width: isWide(context) ? 176 : 138,
                  child: Stack(
                    children: [
                      Tooltip(
                        message: l[i].$2 ?? '',
                        child: WorkTile(l[i].$1, reason: l[i].$2),
                      ),
                      if (id == 'recommended') Positioned(top: 2, right: 2, child: _NotThis(l[i].$1.work)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _cards(BuildContext context, String title, String more, List<Widget> cards) => cards.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title, onMore: () => context.go(more)),
            SizedBox(
              height: rowHeight(context, 84, 64),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
                itemCount: cards.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => cards[i],
              ),
            ),
          ],
        );

  Widget _videoRow(BuildContext context, String title, List<VideoItem> l, {String? more}) {
    if (l.isEmpty) return const SizedBox.shrink();
    final w = isWide(context) ? 288.0 : 232.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title, onMore: more == null ? null : () => context.go(more)),
        SizedBox(
          height: rowHeight(context, w * 9 / 16 + 56, 46),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
            itemCount: l.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) => SizedBox(width: w, child: VideoCard(l[i])),
          ),
        ),
      ],
    );
  }
}

const mediaIcons = {
  'video': Icons.movie_outlined,
  'audio': Icons.headphones_outlined,
  'cbz': Icons.collections_bookmark_outlined,
  'folder': Icons.photo_library_outlined,
  'pdf': Icons.picture_as_pdf_outlined,
  'epub': Icons.menu_book_outlined,
};

class _MediaCard extends ConsumerWidget {
  const _MediaCard(this.m, this.p);
  final LocalMediaData m;
  final ReadingProgressData? p;
  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    width: 260,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openMedia(context, ref, m),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(mediaIcons[m.kind], color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (p != null)
                      Text(
                        tr('Страница {0} из {1}', [p!.page + 1, p!.pageCount]),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// «Скрыть» и «Не похоже на моё» у рекомендации.
class _NotThis extends ConsumerWidget {
  const _NotThis(this.w);
  final Work w;
  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: tr('Не то?'),
    style: IconButton.styleFrom(backgroundColor: const Color(0xCC0B0C0F), foregroundColor: Colors.white),
    icon: const Icon(Icons.more_vert_rounded, size: 18),
    onSelected: (kind) async {
      final lib = ref.read(libraryProvider), box = ProviderScope.containerOf(context);
      await lib.subscribe(kind, '${w.id}', true);
      box.invalidate(_worksProvider);
      if (!context.mounted) return;
      toast(
        context,
        kind == 'hide' ? tr('«{0}» скрыто.', [w.name]) : tr('Похожего станет меньше.'),
        undo: () async {
          await lib.subscribe(kind, '${w.id}', false);
          box.invalidate(_worksProvider);
        },
      );
    },
    itemBuilder: (_) => [
      PopupMenuItem(value: 'hide', child: Text(tr('Скрыть это'))),
      PopupMenuItem(value: 'unlike', child: Text(tr('Не похоже на то, что я люблю'))),
    ],
  );
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.icon,
    required this.title,
    required this.sub,
    required this.onTap,
    this.cover,
  });
  final IconData icon;
  final String title, sub;
  final String? cover;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SizedBox(
      width: 280,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (cover != null)
                  SizedBox(width: 42, height: 60, child: Cover(cover, radius: 6, width: 42))
                else
                  Icon(icon, color: t.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.titleSmall,
                      ),
                      Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
