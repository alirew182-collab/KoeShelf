import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import '../catalog/works_repository.dart';
import '../chapters/chapters_list.dart';
import '../downloads/downloads_screen.dart';
import '../library/library_repository.dart';
import '../matching/edit_match.dart';
import '../matching/matcher.dart' hide chapterLabel;
import '../player/local_player.dart';
import '../reader/translate.dart';
import '../sources/sources.dart';
import '../spaces/together_screen.dart' show readTogether;
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import '../../core/i18n.dart';

class WorkDetails {
  const WorkDetails(this.work, this.titles, this.genres, this.sources, this.media, this.ext, this.anime);
  final List<WorkAnimeData> anime;
  final Work work;
  final List<WorkTitle> titles;
  final List<Genre> genres;
  final List<ReadingSource> sources;
  final List<LocalMediaData> media;
  final Map<String, String> ext;
}

/// Докуда дошла озвучка и выходит ли она ещё.
String dubProgress(Work w, List<VideoItem> videos, {DateTime? now}) {
  final seasons = {for (final v in videos) ?v.video.season};
  // У сезонов своя нумерация глав, поэтому общий итог по главам считаем только без них.
  final to = seasons.isNotEmpty
      ? null
      : videos
            .map((v) => v.video.chapterTo)
            .nonNulls
            .fold<double?>(null, (a, b) => a == null || b > a ? b : a);
  final total = w.chapters;
  if (to != null && total != null && w.status == 'released' && to >= total) {
    return tr('Озвучено полностью: {0}', [plural(total, 'глава', 'главы', 'глав')]);
  }
  final last = videos
      .map((v) => v.video.publishedAt)
      .nonNulls
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
  final active = last != null && (now ?? DateTime.now()).difference(last).inDays <= 45;
  return [
    if (seasons.isNotEmpty) tr('Сезонов с озвучкой: {0}', [seasons.length]),
    if (to != null)
      tr('Озвучено до главы {0}{1}', [
        formatChapter(to),
        total == null ? '' : tr(' из {0}', [total]),
      ]),
    if (active)
      tr('озвучка продолжается')
    else if (last != null)
      tr('новых видео нет с {0}', [shortDate(last)]),
  ].join(' · ');
}

final workDetailsProvider = StreamProvider.autoDispose.family<WorkDetails?, int>((ref, id) {
  final db = ref.watch(dbProvider);
  Future<WorkDetails?> load() async {
    final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (w == null) return null;
    final g = await (db.select(db.workGenres).join([
      innerJoin(db.genres, db.genres.id.equalsExp(db.workGenres.genreId)),
    ])..where(db.workGenres.workId.equals(id))).get();
    return WorkDetails(
      w,
      await (db.select(db.workTitles)..where((t) => t.workId.equals(id))).get(),
      [for (final r in g) r.readTable(db.genres)],
      await (db.select(db.readingSources)..where((t) => t.workId.equals(id))).get(),
      await (db.select(db.localMedia)..where((t) => t.workId.equals(id))).get(),
      {
        for (final e in await (db.select(db.workExternalIds)..where((t) => t.workId.equals(id))).get())
          e.source: e.externalId,
      },
      await (db.select(db.workAnime)
            ..where((t) => t.workId.equals(id))
            ..orderBy([(t) => OrderingTerm(expression: t.year)]))
          .get(),
    );
  }

  Stream<WorkDetails?> stream() async* {
    yield await load();
    await for (final _ in db.tableUpdates(
      TableUpdateQuery.onAllTables([
        db.works,
        db.workTitles,
        db.workGenres,
        db.readingSources,
        db.localMedia,
        db.workAnime,
      ]),
    )) {
      yield await load();
    }
  }

  return stream();
});
final workVideosProvider = StreamProvider.autoDispose.family<List<VideoItem>, int>(
  (ref, id) => watchVideos(
    ref.watch(dbProvider),
    where: (v) => v.workId.equals(id) & v.removed.equals(false),
    order: (v) => [
      OrderingTerm(expression: v.season),
      OrderingTerm(expression: v.chapterFrom),
      OrderingTerm(expression: v.publishedAt),
    ],
    limit: 2000,
  ),
);
final entryProvider = StreamProvider.autoDispose.family<LibraryEntry?, int>(
  (ref, id) => ref.watch(libraryProvider).watchEntry(id),
);
final subscriptionsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(libraryProvider).watchSubscriptions(),
);
final _similarProvider = FutureProvider.autoDispose.family<List<WorkCard>, int>(
  (ref, id) => ref.watch(worksProvider).similar(id),
);

class WorkScreen extends ConsumerStatefulWidget {
  const WorkScreen(this.id, {super.key});
  final int id;
  @override
  ConsumerState<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends ConsumerState<WorkScreen> {
  final _readingKey = GlobalKey(), _sourcesKey = GlobalKey();
  String? channel, language;
  String sort = 'chapter';
  bool long = false, busy = false, wholeText = false, spoiler = false;

  int get id => widget.id;
  int? season;

  @override
  void initState() {
    super.initState();
    // Нет сети — остаются сохранённые данные.
    ref.read(worksProvider).refreshIfStale(id).ignore();
    if (isEn) ref.read(chaptersProvider).fillEnglish(id).ignore();
  }

  LibraryRepository get lib => ref.read(libraryProvider);

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workDetailsProvider(id));
    final d = data.value;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: data.isLoading
            ? const Loading()
            : EmptyState(icon: Icons.menu_book_outlined, title: tr('Произведение не найдено')),
      );
    }
    final w = d.work, p = pagePadding(context);
    final wide = isWide(context) || MediaQuery.orientationOf(context) == Orientation.landscape;
    final videos = ref.watch(workVideosProvider(id)).value ?? const <VideoItem>[];
    final entry = ref.watch(entryProvider(id)).value;
    final subs = ref.watch(subscriptionsProvider).value ?? const {};
    final following = subs.contains('work:$id');
    final cover = AspectRatio(
      aspectRatio: 0.7,
      child: Cover(w.coverUrl, title: w.name, radius: 14, width: 420),
    );
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: following ? tr('Не следить за новым') : tr('Следить за новыми главами и озвучками'),
            icon: Icon(following ? Icons.notifications_active_rounded : Icons.notification_add_outlined),
            onPressed: () => guard(
              context,
              () => lib.subscribe('work', '$id', !following),
              done: following ? tr('Подписка отключена.') : tr('Сообщим о новых главах и озвучках.'),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _menu(v, w),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'together', child: Text(tr('Читать и смотреть вместе'))),
              if (w.source == 'shikimori')
                PopupMenuItem(value: 'refresh', child: Text(tr('Обновить данные'))),
              PopupMenuItem(value: 'video', child: Text(tr('Добавить видео по ссылке'))),
              PopupMenuItem(value: 'title', child: Text(tr('Добавить название'))),
              PopupMenuItem(value: 'collection', child: Text(tr('Коллекции'))),
              // Карточку из общего каталога убирают с полки, а не стирают вместе с оценкой и местом.
              if (!const {'shikimori', 'mangadex', 'mdx'}.contains(w.source))
                PopupMenuItem(value: 'delete', child: Text(tr('Удалить карточку'))),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: busy ? const LinearProgressIndicator(minHeight: 2) : const SizedBox(height: 2),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(p, 4, p, 0),
            sliver: SliverToBoxAdapter(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: isWide(context) ? 272 : 180, child: cover),
                        const SizedBox(width: 32),
                        Expanded(child: _info(d, videos, entry)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(child: SizedBox(width: 176, child: cover)),
                        const SizedBox(height: 14),
                        _info(d, videos, entry),
                      ],
                    ),
            ),
          ),
          SliverToBoxAdapter(key: _readingKey, child: ChaptersList(w)),
          ..._dubs(d, videos, entry),
          if (d.anime.isNotEmpty) SliverToBoxAdapter(child: _anime(d)),
          SliverToBoxAdapter(key: _sourcesKey, child: _reading(d)),
          if (d.media.any((m) => {'video', 'audio'}.contains(m.kind))) SliverToBoxAdapter(child: _offline(d)),
          SliverToBoxAdapter(child: _similar()),
          SliverToBoxAdapter(child: _details(d, entry)),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Future<void> _merge() async {
    final to = await pickWork(context);
    if (to == null || !mounted) return;
    await guard(context, () => ref.read(matchingProvider).merge(id, to), done: tr('Озвучки перенесены.'));
    if (mounted) context.pushReplacement('/work/$to');
  }

  Future<void> _menu(String v, Work w) async {
    switch (v) {
      case 'together':
        await readTogether(context, ref);
      case 'refresh':
        setState(() => busy = true);
        await guard(context, () => ref.read(worksProvider).refresh(id), done: tr('Данные обновлены.'));
        if (mounted) setState(() => busy = false);
      case 'video':
        final u = await askText(
          context,
          tr('Видео с YouTube'),
          hint: 'https://www.youtube.com/watch?v=…',
          action: tr('Добавить'),
        );
        if (u == null || u.isEmpty || !mounted) return;
        await guard(
          context,
          () => ref.read(channelsProvider).addVideo(u, workId: id),
          done: tr('Видео добавлено.'),
        );
      case 'title':
        final t = await askText(
          context,
          tr('Ещё одно название'),
          help: tr('По нему будут находиться поиск и новые озвучки.'),
          action: tr('Добавить'),
        );
        if (t == null || t.isEmpty || !mounted) return;
        await guard(context, () async {
          await ref.read(worksProvider).addTitle(id, t, byUser: true);
          await ref.read(matchingProvider).run();
        }, done: tr('Название добавлено.'));
      case 'collection':
        await showDialog<void>(context: context, builder: (_) => _CollectionsDialog(id));
      case 'delete':
        final ok = await confirm(
          context,
          tr('Удалить «{0}»?', [w.name]),
          tr('Исчезнут ваша оценка, заметки и прогресс этого произведения. Видео и файлы останутся.'),
          action: tr('Удалить'),
        );
        if (!ok || !mounted) return;
        await guard(context, () => ref.read(worksProvider).delete(id));
        if (mounted && context.canPop()) context.pop();
    }
  }

  Widget _info(WorkDetails d, List<VideoItem> videos, LibraryEntry? e) {
    final w = d.work, t = Theme.of(context);
    final facts = [
      kindLabels[w.kind] ?? w.kind,
      if (w.year != null) '${w.year}',
      ?workStatusLabels[w.status],
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(w.name, style: t.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(facts, style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ..._main(d, videos, e),
            MenuAnchor(
              builder: (_, c, _) => OutlinedButton.icon(
                onPressed: () => c.isOpen ? c.close() : c.open(),
                icon: Icon(e == null ? Icons.add_rounded : Icons.check_rounded),
                label: Text(e == null ? tr('На полку') : libraryStatuses[e.status]!),
              ),
              menuChildren: [
                for (final s in libraryStatuses.entries)
                  MenuItemButton(
                    leadingIcon: Icon(e?.status == s.key ? Icons.check_rounded : null),
                    onPressed: () => lib.save(id, LibraryEntriesCompanion(status: Value(s.key))),
                    child: Text(s.value),
                  ),
                if (e != null)
                  MenuItemButton(
                    onPressed: () async {
                      if (await confirm(
                        context,
                        tr('Убрать с полки?'),
                        tr('Оценка, заметки и отметки глав будут удалены.'),
                        action: tr('Убрать'),
                      )) {
                        await lib.remove(id);
                      }
                    },
                    child: Text(tr('Убрать с полки')),
                  ),
              ],
            ),
            IconButton.outlined(
              tooltip: e?.favorite ?? false ? tr('Убрать из любимого') : tr('В любимое'),
              isSelected: e?.favorite ?? false,
              icon: const Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded, color: t.colorScheme.primary),
              style: IconButton.styleFrom(
                minimumSize: const Size(46, 46),
                backgroundColor: Colors.transparent,
              ),
              onPressed: () =>
                  lib.save(id, LibraryEntriesCompanion(favorite: Value(!(e?.favorite ?? false)))),
            ),
          ],
        ),
        if (w.source == 'video') ...[
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(tr('Карточка создана по названию видео')),
              subtitle: Text(tr('В каталоге такого названия нет. Если знаете произведение, объедините их.')),
              trailing: TextButton(onPressed: _merge, child: Text(tr('Объединить'))),
            ),
          ),
        ],
        if (w.about != null) ...[
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Text(
              w.about!,
              maxLines: wholeText ? null : 3,
              overflow: wholeText ? null : TextOverflow.ellipsis,
              style: const TextStyle(height: 1.55),
            ),
          ),
          if (w.about!.length > 160)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => wholeText = !wholeText),
              child: Text(wholeText ? tr('Свернуть') : tr('Читать полностью')),
            ),
        ],
      ],
    );
  }

  void _to(GlobalKey k) => Scrollable.ensureVisible(
    k.currentContext!,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );

  /// Одна главная кнопка: начать, продолжить или честно сказать, что читать здесь нечего.
  List<Widget> _main(WorkDetails d, List<VideoItem> videos, LibraryEntry? e) {
    final s = ref.watch(settingsProvider), text = {'light_novel', 'novel'}.contains(d.work.kind);
    var chapters = ref.watch(chapterListProvider((id, s.contentLanguage))).value ?? const <Chapter>[];
    final english = chapters.isEmpty && s.contentLanguage != 'en';
    var read = ref.watch(chapterProgressProvider(id)).value ?? const <String, ChapterProgressData>{};
    final second = otherLanguage(s.contentLanguage);
    if (s.canTranslate && second.isNotEmpty) {
      final other = ref.watch(chapterListProvider((id, second))).value ?? const <Chapter>[];
      read = sharedProgress(chapters, other, read);
      chapters = withTranslated(chapters, other, read: read);
    } else if (english) {
      chapters = ref.watch(chapterListProvider((id, 'en'))).value ?? const <Chapter>[];
    }
    final searching = !text && ref.watch(chaptersSearching(id));
    final file = d.media.where((m) => !{'video', 'audio'}.contains(m.kind)).firstOrNull;
    final next = nextChapter(chapters, read), video = _next(videos, e);
    final outside = chapters.where((c) => c.externalUrl != null).firstOrNull;

    Widget big(IconData i, String name, VoidCallback? f) => FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size(150, 52)),
      onPressed: f,
      icon: Icon(i),
      label: Text(name),
    );
    String listen() => video!.progress != null && !video.progress!.finished
        ? tr('Слушать с {0}', [formatDuration(video.progress!.positionSec)])
        : tr('Слушать');
    void play() => context.push('/watch/${video!.video.id}');

    final Widget main;
    var reading = true;
    if (next != null) {
      final p = read[next.id];
      main = big(
        Icons.menu_book_rounded,
        p != null && !p.finished
            ? tr('Продолжить: {0}', [chapterLabel(next)])
            : p != null
            ? tr('Читать заново')
            : read.values.any((x) => x.finished)
            ? tr('Читать: {0}', [chapterLabel(next)])
            : next.number == null
            ? tr('Читать: {0}', [chapterLabel(next)])
            : s.canTranslate && next.language != s.contentLanguage
            ? tr('Читать с переводом')
            : english
            ? tr('Читать на английском')
            : tr('Читать'),
        () => openChapter(context, ref, next, force: p == null),
      );
    } else if (file != null) {
      main = big(Icons.menu_book_rounded, tr('Читать'), () => openMedia(context, ref, file));
    } else if (searching && video == null) {
      main = big(Icons.hourglass_empty_rounded, tr('Ищем главы…'), null);
    } else if (outside != null) {
      main = big(
        Icons.public_rounded,
        english ? tr('Читать на английском, на сайте издателя') : tr('Читать на сайте издателя'),
        () => openSource(context, source: 'web', query: '', url: outside.externalUrl!, work: id),
      );
    } else if (video != null) {
      reading = false;
      main = big(Icons.headphones_rounded, listen(), play);
    } else {
      main = big(Icons.travel_explore_rounded, tr('Найти, где читать'), () => _to(_sourcesKey));
    }
    // Есть только короткая история на одну главу: саму мангу ищут на сайтах ниже, это и есть главное.
    final short = next != null && !chapters.any((c) => c.number != null);
    return [
      if (short) big(Icons.travel_explore_rounded, tr('Найти, где читать'), () => _to(_sourcesKey)) else main,
      if (short)
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: () => openChapter(context, ref, next),
          child: Text(tr('Короткая история, 1 глава')),
        ),
      if (reading && video != null)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: play,
          icon: const Icon(Icons.headphones_rounded),
          label: Text(listen()),
        ),
      if (d.anime.isNotEmpty)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: () => context.push('/anime/${d.anime.first.animeId}'),
          icon: const Icon(Icons.live_tv_rounded),
          label: Text(tr('Смотреть аниме')),
        ),
    ];
  }

  /// То, что нужно не всем: другие названия, авторы, оценка, заметки, источники.
  Widget _details(WorkDetails d, LibraryEntry? e) {
    final w = d.work, t = Theme.of(context), p = pagePadding(context);
    final alt = d.titles.where((x) => x.value != w.name).map((x) => x.value).toList();
    return ExpansionTile(
      tilePadding: EdgeInsets.symmetric(horizontal: p),
      shape: const Border(),
      title: Text(tr('Подробнее'), style: t.textTheme.titleLarge),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (alt.isNotEmpty) Text(tr('Другие названия: {0}', [alt.take(6).join(' / ')])),
              if (kindCountry[w.kind] case final String c) Text(c),
              if (w.chapters != null) Text(plural(w.chapters!, 'глава', 'главы', 'глав')),
              if (w.score != null)
                Text(tr('{0} на Shikimori', [w.score!.toStringAsFixed(1).replaceAll('.', isEn ? '.' : ',')])),
              // Каталог хранит имена авторов по-русски: в английском режиме их не показываем.
              if ((w.author != null || w.artist != null) &&
                  !(isEn && RegExp('[а-яё]', caseSensitive: false).hasMatch('${w.author}${w.artist}')))
                Text(
                  [
                    if (w.author != null) tr('Автор: {0}', [w.author]),
                    if (w.artist != null && w.artist != w.author) tr('Художник: {0}', [w.artist]),
                  ].join('   '),
                ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 28,
                runSpacing: 12,
                children: [
                  _Rating(e?.rating, (r) => lib.save(id, LibraryEntriesCompanion(rating: Value(r)))),
                  _Counter(
                    tr('Прослушано глав'),
                    e?.chapterWatched,
                    (v) => lib.save(id, LibraryEntriesCompanion(chapterWatched: Value(v))),
                  ),
                  _Counter(
                    tr('Прочитано глав'),
                    e?.chapterRead,
                    (v) => lib.save(id, LibraryEntriesCompanion(chapterRead: Value(v))),
                  ),
                ],
              ),
              if (d.genres.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in d.genres)
                      ActionChip(
                        label: Text(tr(g.name)),
                        onPressed: () => context.go('/catalog?genre=${Uri.encodeQueryComponent(g.name)}'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        _notes(e),
        _search(d),
        _origin(d),
      ],
    );
  }

  /// Что включить: недосмотренное, затем следующая глава у выбранного канала.
  VideoItem? _next(List<VideoItem> videos, LibraryEntry? e) {
    if (videos.isEmpty) return null;
    final started = videos.where((v) => v.progress != null && !v.progress!.finished).toList()
      ..sort((a, b) => b.progress!.updatedAt.compareTo(a.progress!.updatedAt));
    if (started.isNotEmpty) return started.first;
    final done = e?.chapterWatched ?? 0;
    final lang = ref.read(settingsProvider).dubLanguage;
    final rest =
        videos.where((v) => !(v.progress?.finished ?? false) && (v.video.chapterTo ?? 1e9) > done).toList()
          ..sort((a, b) {
            int rank(VideoItem v) =>
                (v.channel.id == e?.preferredChannelId ? 0 : 2) +
                (v.video.language == lang ? 0 : 4) +
                (v.video.type == 'dub' ? 0 : 1);
            final r = rank(a).compareTo(rank(b));
            return r != 0 ? r : (a.video.chapterFrom ?? 0).compareTo(b.video.chapterFrom ?? 0);
          });
    return rest.firstOrNull;
  }

  List<Widget> _dubs(WorkDetails d, List<VideoItem> videos, LibraryEntry? e) {
    final p = pagePadding(context), t = Theme.of(context);
    final channels = {for (final v in videos) v.channel.id: v.channel.title};
    var list = videos
        .where(
          (v) =>
              (channel == null || v.channel.id == channel) &&
              (language == null || v.video.language == language) &&
              (season == null || v.video.season == season) &&
              (!long || (v.video.durationSec ?? 0) >= 3600),
        )
        .toList();
    if (sort == 'date') {
      list.sort((a, b) => (b.video.publishedAt ?? DateTime(0)).compareTo(a.video.publishedAt ?? DateTime(0)));
    }
    if (sort == 'duration') {
      list.sort((a, b) => (b.video.durationSec ?? 0).compareTo(a.video.durationSec ?? 0));
    }
    // Нумерация глав у сезонов своя, поэтому пропуски считаем только без сезонов.
    final ranges = list.where((v) => v.video.chapterFrom != null && v.video.season == null);
    final gaps = chapterGaps([
      for (final v in ranges) (from: v.video.chapterFrom!, to: v.video.chapterTo ?? v.video.chapterFrom!),
    ]);
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          videos.isEmpty ? tr('Озвучка') : tr('Озвучка · {0}', [videos.length]),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: tr('Искать озвучку на YouTube'),
                icon: const Icon(Icons.smart_display_outlined),
                onPressed: () => openYoutube(context, _dubQuery(d), work: id),
              ),
              if (videos.isNotEmpty)
                PopupMenuButton<String>(
                  tooltip: tr('Порядок'),
                  icon: const Icon(Icons.swap_vert_rounded),
                  initialValue: sort,
                  onSelected: (v) => setState(() => sort = v),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'chapter', child: Text(tr('По главам'))),
                    PopupMenuItem(value: 'date', child: Text(tr('Сначала новые'))),
                    PopupMenuItem(value: 'duration', child: Text(tr('Сначала длинные'))),
                  ],
                ),
            ],
          ),
        ),
      ),
      if (videos.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: Text(
              d.anime.isNotEmpty
                  ? tr('Озвучки пока нет, зато есть аниме по этой истории.')
                  : tr(
                      '«{0}» лучше почитать, чем смотреть: ни озвучки, ни аниме не нашлось. Когда озвучку выпустят, она появится здесь.',
                      [d.work.name],
                    ),
            ),
          ),
        )
      else ...[
        SliverToBoxAdapter(
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: p, vertical: 4),
              children: [
                if (channels.length > 1)
                  for (final c in channels.entries)
                    _filter(c.value, channel == c.key, (v) => channel = v ? c.key : null),
                if (videos.any((v) => v.video.language != videos.first.video.language))
                  for (final l in {'ru': tr('Русский'), 'en': tr('Английский')}.entries)
                    _filter(l.value, language == l.key, (v) => language = v ? l.key : null),
                for (final n in ({for (final v in videos) ?v.video.season}.toList()..sort()))
                  _filter(tr('{0} сезон', [n]), season == n, (v) => season = v ? n : null),
                _filter(tr('Дольше часа'), long, (v) => long = v),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(p, 4, p, 4),
            child: Text(dubProgress(d.work, videos), style: t.textTheme.bodyMedium),
          ),
        ),
        if (gaps.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(p, 4, p, 8),
              child: Text(
                tr('Возможно, пропущены главы: {0}. Их может не быть только среди найденных озвучек.', [
                  gaps
                      .take(6)
                      .map(
                        (g) => g.from == g.to
                            ? formatChapter(g.from)
                            : '${formatChapter(g.from)}–${formatChapter(g.to)}',
                      )
                      .join(', '),
                ]),
                style: t.textTheme.bodySmall,
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: p - 8),
          sliver: SliverList.builder(itemCount: list.length, itemBuilder: (_, i) => VideoRow(list[i])),
        ),
      ],
    ];
  }

  String _dubQuery(WorkDetails d) =>
      tr('{0} озвучка {1}', [d.work.name, (kindLabels[d.work.kind] ?? '').toLowerCase()]).trim();

  /// Поиск озвучки на сайтах прямо в приложении. Видео с YouTube можно сохранить в карточку.
  Widget _search(WorkDetails d) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeader(tr('Найти озвучку на сайте')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
        child: SourceChips(
          onOpen: (s) => openSource(context, source: s.id, query: _dubQuery(d), work: id),
        ),
      ),
    ],
  );

  Widget _anime(WorkDetails d) {
    final p = pagePadding(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(tr('Аниме')),
        for (final a in d.anime)
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: p, vertical: 4),
            leading: SizedBox(
              width: 44,
              height: 62,
              child: Cover(a.coverUrl, title: isEn ? a.titleEn ?? a.title : a.title, radius: 6, width: 44),
            ),
            title: Text(isEn ? a.titleEn ?? a.title : a.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                ?animeKindLabels[a.kind],
                if (a.year != null) '${a.year}',
                animeProgress(
                  status: a.status,
                  episodes: a.episodes,
                  aired: a.episodesAired,
                  nextAt: a.nextEpisodeAt,
                ),
              ].join(' · '),
            ),
            trailing: const Icon(Icons.play_circle_outline_rounded),
            onTap: () => context.push('/anime/${a.animeId}'),
          ),
      ],
    );
  }

  /// Свои видео и аудио этого произведения: открываются без интернета.
  Widget _offline(WorkDetails d) {
    final p = pagePadding(context);
    final files = d.media.where((m) => {'video', 'audio'}.contains(m.kind)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          tr('Офлайн'),
          trailing: TextButton.icon(
            onPressed: () => importFiles(context, ref, workId: id),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Файл')),
          ),
        ),
        if (files.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: Text(
              tr('Добавьте видео, аудио или книгу с устройства, и они откроются здесь без интернета.'),
            ),
          ),
        for (final m in files)
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: p),
            leading: Icon(m.kind == 'video' ? Icons.movie_outlined : Icons.headphones_rounded),
            title: Text(m.title),
            subtitle: Text(tr('Файл на устройстве')),
            onTap: () => openMedia(context, ref, m, playlist: files),
          ),
      ],
    );
  }

  Widget _filter(String label, bool on, void Function(bool) set) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: FilterChip(
      label: Text(label),
      selected: on,
      showCheckmark: false,
      onSelected: (v) => setState(() => set(v)),
    ),
  );

  Widget _reading(WorkDetails d) {
    final p = pagePadding(context), t = Theme.of(context);
    int rank(ReadingSource s) => (s.language == lang ? 0 : 2) + (s.type == 'user' ? -1 : 0);
    final list = [...d.sources]..sort((a, b) => rank(a).compareTo(rank(b)));
    final langs = {'ru': tr('русский'), 'en': tr('английский'), 'ko': tr('корейский'), 'ja': tr('японский')};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          tr('Где ещё читать'),
          trailing: TextButton.icon(
            onPressed: () async {
              final u = await askText(context, tr('Своя ссылка'), hint: 'https://…', action: tr('Добавить'));
              if (u != null && u.isNotEmpty && mounted) {
                await guard(
                  context,
                  () => ref.read(worksProvider).addSource(id, '', u),
                  done: tr('Ссылка добавлена.'),
                );
              }
            },
            icon: const Icon(Icons.add_link_rounded),
            label: Text(tr('Добавить')),
          ),
        ),
        for (final m in d.media.where((m) => !{'video', 'audio'}.contains(m.kind)))
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: p),
            leading: const Icon(Icons.offline_pin_outlined),
            title: Text(m.title),
            subtitle: Text(tr('Файл на устройстве')),
            onTap: () => openMedia(context, ref, m),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(p, 0, p, 10),
          child: Text(tr('Выберите сайт — откроем на нём поиск этой истории.')),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(p, 0, p, 10),
          child: SourceChips(
            read: true,
            onOpen: (s) => openSource(
              context,
              source: s.id,
              query: s.id == 'web'
                  ? tr('{0} читать на русском', [d.work.name])
                  : s.latin
                  ? d.work.titleEn ?? d.work.title
                  : d.work.name,
              work: id,
            ),
          ),
        ),
        for (final s in list)
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: p),
            leading: Icon(switch (s.type) {
              'official' => Icons.verified_outlined,
              'user' => Icons.link_rounded,
              _ => Icons.public_rounded,
            }),
            title: Text(s.name),
            subtitle: Text(
              [
                switch (s.type) {
                  'official' => tr('официальная страница'),
                  'user' => tr('ваша ссылка'),
                  _ => tr('сайт-каталог'),
                },
                if (s.language != null) langs[s.language] ?? s.language!,
                tr('условия доступа не проверены'),
                tr('ссылка от {0}', [shortDate(s.checkedAt)]),
              ].join(' · '),
              style: t.textTheme.bodySmall,
            ),
            trailing: s.type == 'user'
                ? IconButton(
                    tooltip: tr('Удалить ссылку'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      final db = ref.read(dbProvider);
                      (db.delete(db.readingSources)..where((x) => x.id.equals(s.id))).go();
                    },
                  )
                : IconButton(
                    tooltip: tr('Открыть в другом браузере'),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    onPressed: () => openUrl(context, s.url),
                  ),
            onTap: () => openSource(context, source: 'web', query: '', url: s.url, work: id),
          ),
      ],
    );
  }

  Widget _notes(LibraryEntry? e) {
    final p = pagePadding(context),
        hidden = (e?.notesSpoiler ?? false) && !spoiler && ref.watch(settingsProvider).hideSpoilers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          tr('Мои заметки'),
          trailing: TextButton(
            onPressed: () async {
              final v = await askText(context, tr('Заметка'), initial: e?.notes ?? '', lines: 6);
              if (v != null) {
                await lib.save(id, LibraryEntriesCompanion(notes: Value(v.isEmpty ? null : v)));
              }
            },
            child: Text(e?.notes == null ? tr('Написать') : tr('Изменить')),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: p),
          child: e?.notes == null
              ? Text(tr('Заметки видны только вам.'), style: Theme.of(context).textTheme.bodySmall)
              : hidden
              ? OutlinedButton(
                  onPressed: () => setState(() => spoiler = true),
                  child: Text(tr('Показать заметку со спойлером')),
                )
              : Text(e!.notes!, style: const TextStyle(height: 1.5)),
        ),
        if (e?.notes != null)
          CheckboxListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: p),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(tr('Есть спойлер')),
            value: e!.notesSpoiler,
            onChanged: (v) => lib.save(id, LibraryEntriesCompanion(notesSpoiler: Value(v!))),
          ),
      ],
    );
  }

  Widget _similar() {
    final l = ref.watch(_similarProvider(id)).value ?? const [];
    final more = Padding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), l.isEmpty ? 24 : 12, pagePadding(context), 0),
      child: OutlinedButton.icon(
        onPressed: () => context.push('/advise?work=$id'),
        icon: const Icon(Icons.auto_awesome_rounded),
        label: Text(tr('Подобрать похожее')),
      ),
    );
    if (l.isEmpty) return Align(alignment: Alignment.centerLeft, child: more);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(tr('Похожее')),
        SizedBox(
          height: isWide(context) ? 330 : 268,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
            itemCount: l.length,
            separatorBuilder: (_, _) => const SizedBox(width: 16),
            itemBuilder: (_, i) => SizedBox(width: isWide(context) ? 176 : 138, child: WorkTile(l[i])),
          ),
        ),
        more,
      ],
    );
  }

  Widget _origin(WorkDetails d) {
    final links = {
      if (d.ext['shikimori'] case final String i) 'Shikimori': 'https://shikimori.io/mangas/$i',
      if (d.ext['mangadex'] case final String i) 'MangaDex': 'https://mangadex.org/title/$i',
      if (d.ext['mal'] case final String i) 'MyAnimeList': 'https://myanimelist.net/manga/$i',
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), 28, pagePadding(context), 0),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Text(
            links.isEmpty
                ? tr('Добавлено вами')
                : tr('Данные обновлены {0}. Источники:', [shortDate(d.work.updatedAt)]),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          for (final l in links.entries)
            TextButton(onPressed: () => openUrl(context, l.value), child: Text(l.key)),
        ],
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating(this.value, this.onChanged);
  final int? value;
  final ValueChanged<int?> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr('Моя оценка'), style: Theme.of(context).textTheme.bodySmall),
      PopupMenuButton<int>(
        tooltip: tr('Поставить оценку'),
        onSelected: (v) => onChanged(v == 0 ? null : v),
        itemBuilder: (_) => [
          for (var i = 10; i > 0; i--) PopupMenuItem(value: i, child: Text('$i')),
          PopupMenuItem(value: 0, child: Text(tr('Без оценки'))),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            value == null ? tr('Поставить') : tr('{0} из 10', [value]),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    ],
  );
}

class _Counter extends StatelessWidget {
  const _Counter(this.label, this.value, this.onChanged);
  final String label;
  final double? value;
  final ValueChanged<double?> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: tr('Меньше'),
            icon: const Icon(Icons.remove_rounded),
            onPressed: (value ?? 0) <= 0 ? null : () => onChanged(value! - 1 <= 0 ? null : value! - 1),
          ),
          InkWell(
            onTap: () async {
              final s = await askText(
                context,
                label,
                initial: value == null ? '' : formatChapter(value!),
                hint: tr('Номер главы'),
              );
              if (s == null) return;
              final d = double.tryParse(s.replaceAll(',', '.'));
              if (s.isEmpty || d != null && d >= 0) onChanged(d);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Text(
                value == null ? '0' : formatChapter(value!),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: tr('Больше'),
            icon: const Icon(Icons.add_rounded),
            onPressed: () => onChanged((value ?? 0).floorToDouble() + 1),
          ),
        ],
      ),
    ],
  );
}

class _CollectionsDialog extends ConsumerWidget {
  const _CollectionsDialog(this.workId);
  final int workId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    return AlertDialog(
      title: Text(tr('Коллекции')),
      content: SizedBox(
        width: 380,
        child: StreamBuilder(
          stream: lib.watchCollections(),
          builder: (_, all) => StreamBuilder(
            stream: lib.watchWorkCollections(workId),
            builder: (_, mine) => ListView(
              shrinkWrap: true,
              children: [
                for (final c in all.data ?? const <Collection>[])
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                    value: mine.data?.contains(c.id) ?? false,
                    onChanged: (v) => lib.setInCollection(c.id, workId, v!),
                  ),
                if (all.data?.isEmpty ?? false) Text(tr('Коллекций пока нет.')),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final n = await askText(
              context,
              tr('Новая коллекция'),
              hint: tr('Название'),
              action: tr('Создать'),
            );
            if (n != null && n.isNotEmpty && context.mounted) {
              await guard(
                context,
                () async => lib.setInCollection(await lib.createCollection(n), workId, true),
              );
            }
          },
          child: Text(tr('Новая коллекция')),
        ),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Готово'))),
      ],
    );
  }
}
