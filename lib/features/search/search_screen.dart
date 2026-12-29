import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../extensions/languages.dart';
import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/text/normalize.dart';
import '../../shared/widgets.dart';
import '../anime/anime_catalog.dart' show AnimeStrip;
import '../catalog/add_work.dart';
import '../catalog/remote_work.dart' show RemoteAnime;
import '../extensions/engine.dart';
import '../extensions/extensions_repository.dart' show extensionsPossible;
import '../extensions/source_screen.dart' show SourceStrip;
import '../player/local_player.dart' show openMedia;
import '../catalog/works_repository.dart';
import '../channels/channels_screen.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import '../../core/i18n.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final text = TextEditingController(text: widget.initial);
  Timer? timer;
  CancelToken? cancel;
  int epoch = 0;
  var works = <WorkCard>[];
  var videos = <VideoItem>[];
  var channels = <Channel>[];
  var anime = <RemoteAnime>[];
  var files = <LocalMediaData>[];
  var recent = <String>[];
  var found = <(ExtSource, List<ExtManga>)>[];
  StreamSubscription<(ExtSource, List<ExtManga>, Object?)>? _ext;
  bool online = false;

  /// Подключённые сайты ещё отвечают.
  bool asking = false;
  String? error;

  AppDatabase get db => ref.read(dbProvider);

  @override
  void initState() {
    super.initState();
    _loadRecent();
    if (widget.initial?.isNotEmpty ?? false) _search();
  }

  @override
  void dispose() {
    timer?.cancel();
    cancel?.cancel();
    _ext?.cancel();
    text.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final raw = await db.syncValue('recent_searches');
    if (mounted && raw != null) setState(() => recent = (jsonDecode(raw) as List).cast());
  }

  Future<void> _remember(String q) async {
    if (!ref.read(settingsProvider).saveHistory) return;
    recent = [q, ...recent.where((e) => e != q)].take(12).toList();
    await db.setSyncValue('recent_searches', jsonEncode(recent));
  }

  void _changed(String _) {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 280), _search);
  }

  Future<void> _search() async {
    final q = text.text.trim(), e = ++epoch;
    cancel?.cancel();
    unawaited(_ext?.cancel());
    if (q.isEmpty) {
      return setState(() {
        found = [];
        works = [];
        videos = [];
        channels = [];
        anime = [];
        files = [];
        online = asking = false;
        error = null;
      });
    }
    final repo = ref.read(worksProvider);
    // «Берсерк 25» и «Берсерк глава 25»: число — номер главы.
    final m = RegExp(r'^(.*?)\s*(?:глав[аы]|гл\.?)?\s*(\d{1,4})$', caseSensitive: false).firstMatch(q);
    final chapter = double.tryParse(m?[2] ?? '');
    final name = m == null || m[1]!.trim().isEmpty ? q : m[1]!.trim();
    var local = await repo.searchLocal(q);
    if (local.isEmpty && name != q) local = await repo.searchLocal(name);
    final n = normalize(q);
    final ch = (await (db.select(db.channels)..where((t) => t.state.equals('ignored').not())).get())
        .where((c) => searchScore(n, normalize(c.title)) >= 0.7)
        .take(8)
        .toList();
    final own = (await db.select(db.localMedia).get())
        .where((m) => searchScore(n, normalize(m.title)) >= 0.7)
        .take(12)
        .toList();
    final ids = [for (final w in local.take(5)) w.work.id];
    // SQLite различает большие и маленькие русские буквы, поэтому названия сравниваем сами.
    String low(String s) => s.toLowerCase().replaceAll('ё', 'е');
    final titles =
        await (db.selectOnly(db.videos)
              ..addColumns([db.videos.id, db.videos.title])
              ..where(db.videos.removed.equals(false))
              ..orderBy([OrderingTerm.desc(db.videos.publishedAt)]))
            .get();
    final want = low(q);
    final named = [
      for (final r in titles)
        if (low(r.read(db.videos.title)!).contains(want)) r.read(db.videos.id)!,
    ].take(40).toList();
    final vids = await watchVideos(
      db,
      where: (v) {
        final byChapter = chapter == null
            ? null
            : v.workId.isIn(ids) &
                  v.chapterFrom.isSmallerOrEqualValue(chapter) &
                  v.chapterTo.isBiggerOrEqualValue(chapter);
        final byTitle = v.id.isIn(named);
        return v.removed.equals(false) & (byChapter == null ? byTitle : byChapter | byTitle);
      },
      limit: 20,
    ).first;
    if (e != epoch || !mounted) return;
    setState(() {
      works = local;
      channels = ch;
      files = own;
      anime = [];
      found = [];
      videos = vids;
      error = null;
      online = q.length > 2;
      asking = false;
    });
    if (q.length <= 2) return;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (e != epoch || !mounted) return;
    cancel = CancelToken();
    // Подключённые источники отвечают каждый в своё время и остальных не ждут.
    if (extensionsPossible) {
      asking = true;
      _ext = ref
          .read(extensionsProvider)
          .searchAll(
            name,
            where: (s) => !s.adult && fitsLangs([s.lang], ref.read(settingsProvider).mangaLangs),
          )
          .listen(
            (r) {
              if (e == epoch && mounted && r.$2.isNotEmpty) setState(() => found = [...found, (r.$1, r.$2)]);
            },
            onError: (Object _) {},
            onDone: () => e == epoch && mounted ? setState(() => asking = false) : null,
          );
    }
    // Аниме ищется рядом: его ошибка не прячет найденные книги.
    final films = ref
        .read(shikimoriProvider)
        .animes(search: name, cancel: cancel)
        .then(
          (l) => e == epoch && mounted ? setState(() => anime = l.take(20).toList()) : null,
          onError: (Object _) {},
        );
    try {
      final ids = await repo.searchOnline(name, cancel: cancel);
      if (e != epoch || !mounted) return;
      final fresh = await repo.searchLocal(name);
      final seen = {for (final w in fresh) w.work.id};
      final rest = await repo.byIds(ids.where((i) => !seen.contains(i)).toList());
      if (e != epoch || !mounted) return;
      setState(() => works = [...fresh, ...rest]);
      await _remember(q);
    } catch (x) {
      if (x is DioException && x.type == DioExceptionType.cancel) return;
      if (e == epoch && mounted) setState(() => error = errorText(x));
    }
    await films;
    if (e == epoch && mounted) setState(() => online = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context);
    // На телефоне аниме не прячется под десятью рядами книг.
    final first = anime.isEmpty || isWide(context) ? works.length : 6;
    Widget grid(Iterable<WorkCard> l) => SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
      sliver: SliverGrid(
        gridDelegate: workGrid(context),
        delegate: SliverChildListDelegate([for (final w in l) WorkTile(w)]),
      ),
    );
    final empty =
        works.isEmpty &&
        videos.isEmpty &&
        channels.isEmpty &&
        anime.isEmpty &&
        files.isEmpty &&
        found.isEmpty;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(p, 16, p, 8),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: text,
                autofocus: widget.initial == null,
                textInputAction: TextInputAction.search,
                onChanged: _changed,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: tr('Манга, аниме, книга или канал'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: tr('Очистить'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      text.clear();
                      _search();
                    },
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: online || asking ? const LinearProgressIndicator(minHeight: 2) : const SizedBox(height: 2),
          ),
          if (error != null && !empty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(p, 10, p, 0),
                child: Text(
                  tr('Показано сохранённое на устройстве. {0}', [error]),
                  style: t.textTheme.bodySmall,
                ),
              ),
            ),
          if (text.text.trim().isEmpty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: p, vertical: 12),
              sliver: SliverList.list(
                children: [
                  if (recent.isNotEmpty)
                    Row(
                      children: [
                        Expanded(child: Text(tr('Недавние запросы'), style: t.textTheme.titleMedium)),
                        TextButton(
                          onPressed: () async {
                            await db.setSyncValue('recent_searches', '[]');
                            setState(() => recent = []);
                          },
                          child: Text(tr('Очистить')),
                        ),
                      ],
                    ),
                  for (final r in recent)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history_rounded),
                      title: Text(r),
                      onTap: () {
                        text.text = r;
                        _search();
                      },
                    ),
                  if (recent.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: EmptyState(
                        icon: Icons.travel_explore_rounded,
                        title: tr('Что ищем?'),
                        text: tr(
                          'Найдём, что читать, смотреть и слушать. Опечатки не мешают, а «Берсерк 25» найдёт озвучку с 25-й главой.',
                        ),
                      ),
                    ),
                ],
              ),
            )
          else if (empty && !online && !asking && error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.cloud_off_rounded,
                title: tr('Поиск в интернете не удался'),
                text: tr('{0} На устройстве такого названия тоже нет.', [error]),
                action: tr('Повторить'),
                onAction: _search,
              ),
            )
          else if (empty && !online && !asking)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: tr('Ничего не нашлось'),
                text: tr('Попробуйте другое название или добавьте произведение сами.'),
                action: tr('Добавить вручную'),
                onAction: () => showAddWork(context, title: text.text.trim()),
              ),
            ),
          if (channels.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(tr('Каналы'))),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: p),
                  children: [
                    for (final c in channels)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: ChannelAvatar(c, size: 24),
                          label: Text(c.title),
                          onPressed: () => context.push('/channel/${Uri.encodeComponent(c.id)}'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (works.isNotEmpty) SliverToBoxAdapter(child: SectionHeader(tr('Произведения'))),
          if (works.isNotEmpty) grid(works.take(first)),
          if (anime.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(tr('Аниме'))),
            SliverToBoxAdapter(child: AnimeStrip(anime)),
          ],
          if (works.length > first) ...[
            SliverToBoxAdapter(child: SectionHeader(tr('Ещё произведения'))),
            grid(works.skip(first)),
          ],
          for (final (s, l) in found) ...[
            SliverToBoxAdapter(
              child: SectionHeader(
                tr('На сайте «{0}»', [s.name]),
                onMore: () =>
                    context.push(Uri(path: '/source/${s.id}', queryParameters: {'q': text.text}).toString()),
              ),
            ),
            SliverToBoxAdapter(child: SourceStrip(l)),
          ],
          if (files.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(tr('Мои файлы'))),
            SliverList.list(
              children: [
                for (final m in files)
                  ListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: p),
                    leading: Icon(
                      const {'video', 'audio'}.contains(m.kind)
                          ? Icons.play_circle_outline_rounded
                          : Icons.menu_book_rounded,
                    ),
                    title: Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => openMedia(context, ref, m),
                  ),
              ],
            ),
          ],
          if (videos.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(tr('Озвучки'))),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: p - 8),
              sliver: SliverList.builder(
                itemCount: videos.length,
                itemBuilder: (_, i) => VideoRow(videos[i], showWork: videos[i].work != null),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}
