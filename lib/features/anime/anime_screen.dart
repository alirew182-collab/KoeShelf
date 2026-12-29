import 'dart:async';

import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, StringExpressionOperators, innerJoin;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'anime_library.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/exit.dart';
import '../../shared/format.dart';
import '../../shared/hero.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import '../catalog/shikimori_api.dart';
import '../library/library_repository.dart';
import '../player/local_player.dart';
import '../player/youtube_view.dart';
import '../sources/sources.dart';
import '../youtube/youtube_api.dart';
import '../../core/i18n.dart';

final animeProvider = FutureProvider.autoDispose.family<AnimeDetails?, String>((ref, id) async {
  final d = await ref.watch(shikimoriProvider).anime(id);
  if (!isEn || d == null) return d;
  // Описания Shikimori только русские, английские берём из Kitsu.
  return d.withDescription(await ref.watch(kitsuProvider).synopsis(id));
});

/// Недосмотренная серия на сайте: место, с которого её можно продолжить.
final _placeProvider = StreamProvider.autoDispose.family<WebPlace?, (String, int)>((ref, k) {
  final db = ref.watch(dbProvider);
  final q =
      db.select(db.webPlaces).join([
          innerJoin(db.playbackProgress, db.playbackProgress.mediaKey.equalsExp(db.webPlaces.key)),
        ])
        ..where(
          db.webPlaces.animeId.equals(k.$1) &
              // Место могли сохранить на другом языке приложения.
              (db.webPlaces.query.like('% ${k.$2} серия') | db.webPlaces.query.like('% episode ${k.$2}')) &
              db.playbackProgress.finished.equals(false),
        )
        ..orderBy([OrderingTerm.desc(db.playbackProgress.updatedAt)])
        ..limit(1);
  return q.watch().map((l) => l.firstOrNull?.readTable(db.webPlaces));
});
final _episodesProvider = StreamProvider.autoDispose.family<List<AnimeVideo>, String>((ref, id) {
  final db = ref.watch(dbProvider);
  return (db.select(db.animeVideos)
        ..where((t) => t.animeId.equals(id))
        ..orderBy([(t) => OrderingTerm(expression: t.addedAt)]))
      .watch();
});

String animeFacts(RemoteAnime a) => [
  ?animeKindLabels[a.kind],
  if (a.year != null) '${a.year}',
  if (a.score != null) tr('оценка {0}', [a.score!.toStringAsFixed(1).replaceAll('.', isEn ? '.' : ',')]),
  animeProgress(status: a.status, episodes: a.episodes, aired: a.aired, nextAt: a.nextAt),
].join(' · ');

/// Аниме по произведению: встроенный плеер YouTube, онлайн-кинотеатры, свои серии.
class AnimeScreen extends ConsumerStatefulWidget {
  const AnimeScreen(this.id, {super.key, this.play});
  final String id;

  /// Серия, которую включить сразу.
  final String? play;
  @override
  ConsumerState<AnimeScreen> createState() => _AnimeScreenState();
}

class _AnimeScreenState extends ConsumerState<AnimeScreen> with KeepsPlace {
  final yt = YoutubeController();

  /// Новый у каждого видео: по прежнему ключу плеер остался бы со старой страницей.
  var playerKey = GlobalKey();
  late final LibraryRepository lib;
  late final bool history;
  String? video, error;
  int start = 0, pos = 0, dur = 0, saved = 0, watched = 0;
  bool full = false, searching = false;
  List<YtVideo>? found;

  /// Серия, которую только что открывали: после возвращения спросим, посмотрели ли её.
  int? opened;
  bool whole = false;

  /// Выбранная шестидесятка серий.
  int part = 0;

  @override
  void initState() {
    super.initState();
    lib = ref.read(libraryProvider);
    history = ref.read(settingsProvider).saveHistory;
    if (widget.play case final String id) unawaited(_play(id));
  }

  @override
  Future<void> savePlace() => _save();

  Future<void> _play(String id) async {
    unawaited(_save());
    unawaited(ref.read(localPlayerProvider).pause());
    final p = await lib.progress('yt:$id');
    if (!mounted) return;
    setState(() {
      video = id;
      playerKey = GlobalKey();
      error = null;
      start = p == null || p.finished ? 0 : p.positionSec;
      pos = dur = saved = watched = 0;
    });
  }

  Future<void> _save() async {
    if (video == null || pos == 0) return;
    final w = watched;
    watched = 0;
    saved = pos;
    await lib.saveProgress('yt:$video', pos, dur > 0 ? dur : null, watched: w, history: history);
  }

  void _time(double p, double d, bool playing) {
    pos = p.round();
    dur = d.round();
    if (playing) watched++;
    if (playing ? (pos - saved).abs() >= 5 : pos != saved) unawaited(_save());
  }

  @override
  void dispose() {
    unawaited(_save());
    super.dispose();
  }

  Future<void> _add(String id, String title) {
    final db = ref.read(dbProvider);
    return db
        .into(db.animeVideos)
        .insertOnConflictUpdate(AnimeVideosCompanion.insert(animeId: widget.id, videoId: id, title: title));
  }

  Future<void> _addLink() async {
    final u = await askText(
      context,
      tr('Серия с YouTube'),
      hint: 'https://www.youtube.com/watch?v=…',
      help: tr('Видео сохранится в списке и будет открываться прямо здесь.'),
      action: tr('Добавить'),
    );
    if (u == null || u.isEmpty || !mounted) return;
    await guard(context, () async {
      final r = YtRef.parse(u);
      if (r is! YtVideoId) throw AppError(tr('Это не ссылка на видео YouTube.'));
      await _add(r.id, (await ref.read(youtubeProvider).oembed(r.id)).title);
      await _play(r.id);
    });
  }

  /// С ключом показываем список сразу, без ключа — страницу поиска YouTube внутри приложения.
  Future<void> _search(String title) async {
    final q = tr('{0} аниме серия на русском', [title]), api = ref.read(youtubeProvider);
    if (!api.hasKey) {
      return openSource(context, query: q, source: 'youtube', anime: widget.id);
    }
    setState(() => searching = true);
    await guard(context, () async {
      final hits = await api.search(q, language: lang);
      final list = await api.videos([for (final h in hits) h.id]);
      found = [
        for (final v in list)
          if (v.embeddable && (v.durationSec ?? 0) >= 600) v,
      ];
    });
    if (mounted) setState(() => searching = false);
  }

  /// Открывает серию на выбранном сайте. Страница кинотеатра известна — идём прямо на неё.
  void _watch(AnimeDetails d, {int? episode, WatchSource? on}) {
    final s = ref.read(settingsProvider), source = on ?? currentSource(s);
    if (episode != null) {
      ref.read(settingsProvider.notifier).set('ep_${widget.id}', episode);
      setState(() => opened = episode);
    }
    unawaited(yt.pause());
    openSource(
      context,
      source: source.id,
      url: d.services.where((x) => x.name == source.name).firstOrNull?.url,
      query: [
        d.anime.label,
        if (episode != null) tr('{0} серия', [episode]) else tr('аниме'),
      ].join(' '),
      anime: widget.id,
    );
  }

  Future<void> _seen(RemoteAnime a, int n) async {
    final l = ref.read(animeLibraryProvider);
    if (await l.entry(a.id).first == null) await l.put(a, 'watching');
    await l.setEpisode(a.id, n);
    if (mounted) setState(() => opened = null);
  }

  Widget _about(String text, TextStyle style) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, maxLines: whole ? null : 5, overflow: whole ? null : TextOverflow.ellipsis, style: style),
      if (text.length > 220)
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => setState(() => whole = !whole),
          child: Text(whole ? tr('Свернуть') : tr('Читать полностью')),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(animeProvider(widget.id));
    final d = data.value;
    final mine = ref.watch(_episodesProvider(widget.id)).value ?? const <AnimeVideo>[];
    final t = Theme.of(context), p = pagePadding(context);
    final player = video == null
        ? null
        : error != null
        ? ColoredBox(
            color: t.colorScheme.surfaceContainerLow,
            child: EmptyState(
              compact: true,
              icon: Icons.play_disabled_rounded,
              title: tr('Здесь видео не показать'),
              text: error,
              action: tr('Открыть на YouTube'),
              onAction: () => openUrl(context, 'https://www.youtube.com/watch?v=$video'),
              second: tr('Повторить'),
              onSecond: () => _play(video!),
            ),
          )
        : YoutubeView(
            key: playerKey,
            id: video!,
            start: start,
            controller: yt,
            onTime: _time,
            onEnd: () => unawaited(_save()),
            onError: (e) => setState(() => error = e),
            onFullscreen: (f) => setState(() => full = f),
          );
    if (full && player != null) return Scaffold(backgroundColor: Colors.black, body: player);

    Widget tile(String id, String title, String sub, {Widget? trailing}) => ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: p),
      selected: id == video,
      leading: SizedBox(
        width: 96,
        height: 54,
        child: Cover('https://i.ytimg.com/vi/$id/mqdefault.jpg', radius: 6, width: 160),
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: sub.isEmpty ? null : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing,
      onTap: () => _play(id),
    );
    Widget text(String s) => Padding(
      padding: EdgeInsets.symmetric(horizontal: p),
      child: Text(s, style: t.textTheme.bodyMedium),
    );

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.space): yt.toggle},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              video == null ? '' : d?.anime.title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: Column(
            children: [
              if (player != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                  child: AspectRatio(aspectRatio: 16 / 9, child: player),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 32),
                  children: [
                    if (d != null) _head(d),
                    if (d != null && _count(d.anime) > 0) _episodes(d),
                    SectionHeader(tr('Мои видео с YouTube')),
                    for (final v in mine)
                      tile(
                        v.videoId,
                        v.title,
                        tr('Добавлено вами'),
                        trailing: IconButton(
                          tooltip: tr('Убрать'),
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () async {
                            final db = ref.read(dbProvider);
                            await (db.delete(
                              db.animeVideos,
                            )..where((x) => x.animeId.equals(v.animeId) & x.videoId.equals(v.videoId))).go();
                            if (context.mounted) {
                              toast(
                                context,
                                tr('Видео убрано.'),
                                undo: () => db.into(db.animeVideos).insertOnConflictUpdate(v),
                              );
                            }
                          },
                        ),
                      ),
                    if (mine.isEmpty)
                      text(
                        tr(
                          'Найдите серию на YouTube и нажмите «Сохранить» или вставьте ссылку: она останется здесь и продолжится с того же места.',
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(p, 12, p, 0),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (d != null)
                            FilledButton.icon(
                              onPressed: searching ? null : () => _search(d.anime.title),
                              icon: const Icon(Icons.search_rounded),
                              label: Text(searching ? tr('Ищу…') : tr('Найти на YouTube')),
                            ),
                          OutlinedButton.icon(
                            onPressed: _addLink,
                            icon: const Icon(Icons.add_link_rounded),
                            label: Text(tr('Вставить ссылку')),
                          ),
                        ],
                      ),
                    ),
                    if (found case final List<YtVideo> list) ...[
                      SectionHeader(tr('Нашлось на YouTube')),
                      if (list.isEmpty) text(tr('Длинных видео с разрешённым показом не нашлось.')),
                      for (final v in list)
                        tile(
                          v.id,
                          v.title,
                          [
                            v.channelTitle,
                            if (v.durationSec != null) formatDuration(v.durationSec!),
                          ].join(' · '),
                          trailing: IconButton(
                            tooltip: tr('Сохранить в серии'),
                            icon: const Icon(Icons.playlist_add_rounded),
                            onPressed: () =>
                                guard(context, () => _add(v.id, v.title), done: tr('Сохранено.')),
                          ),
                        ),
                    ],
                    if (data.isLoading) const SizedBox(height: 120, child: Loading()),
                    if (data.hasError)
                      EmptyState(
                        compact: true,
                        icon: Icons.cloud_off_rounded,
                        title: tr('Не удалось загрузить сведения'),
                        text: errorText(data.error!),
                        action: tr('Повторить'),
                        onAction: () => ref.invalidate(animeProvider(widget.id)),
                      ),
                    if (d != null && d.seasons.isNotEmpty) ...[
                      SectionHeader(tr('Сезоны и фильмы')),
                      for (final s in d.seasons.take(20))
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(horizontal: p),
                          leading: SizedBox(
                            width: 40,
                            height: 56,
                            child: Cover(s.coverUrl, title: s.label, radius: 6, width: 40),
                          ),
                          title: Text(s.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text(animeFacts(s)),
                          onTap: () => context.pushReplacement('/anime/${s.id}'),
                        ),
                    ],
                    if (d != null && d.services.isNotEmpty) ...[
                      SectionHeader(tr('Онлайн-кинотеатры')),
                      for (final s in d.services)
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(horizontal: p),
                          leading: const Icon(Icons.live_tv_rounded),
                          title: Text(s.name),
                          subtitle: Text(tr('Страница этого аниме. Может понадобиться подписка')),
                          trailing: const Icon(Icons.play_arrow_rounded),
                          onTap: () => openSource(context, query: d.anime.title, url: s.url),
                        ),
                    ],
                    if (d != null && d.videos.isNotEmpty) ...[
                      SectionHeader(tr('Трейлеры и клипы')),
                      for (final v in d.videos.take(12)) tile(v.id, v.title, v.kind),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Сколько серий показать: у выходящего — вышедшие, у завершённого — все.
  static int _count(RemoteAnime a) =>
      (a.status == 'ongoing' ? a.aired : a.episodes ?? a.aired) ?? (a.kind == 'movie' ? 1 : 0);

  Widget _head(AnimeDetails d) {
    final t = Theme.of(context), p = pagePadding(context), wide = isWide(context);
    final s = ref.watch(settingsProvider), source = currentSource(s);
    final a = d.anime, count = _count(a);
    // Счёт один — на полке. Открытая по ошибке старая серия его не сбивает.
    final done = ref.watch(animeEntryProvider(widget.id)).value?.episode ?? 0;
    final last = done > 0 ? done + 1 : s.lastEpisode(widget.id);
    // Все серии посмотрены: предлагаем начать сначала.
    final all = count > 1 && done >= count;
    final ep = count > 1 ? (last == 0 || all ? 1 : last.clamp(1, count)) : null;
    final place = ep == null ? null : ref.watch(_placeProvider((widget.id, ep))).value;
    final cover = DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 12))],
      ),
      child: AspectRatio(
        aspectRatio: 0.7,
        child: Cover(a.posterUrl ?? a.coverUrl, title: a.label, radius: 16, width: 230),
      ),
    );
    return Backdrop(
      a.posterUrl ?? a.coverUrl,
      child: Padding(
        padding: EdgeInsets.fromLTRB(p, wide ? 36 : 20, p, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: wide ? 230 : 112, child: cover),
            SizedBox(width: wide ? 32 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.label, style: wide ? t.textTheme.headlineMedium : t.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '${animeFacts(a)} · ${a.age == null
                        ? tr('возраст неизвестен')
                        : a.age == 0
                        ? tr('для всех')
                        : '${a.age}+'}',
                    style: TextStyle(color: t.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (a.status != 'anons')
                        FilledButton.icon(
                          onPressed: () => place == null
                              ? _watch(d, episode: ep)
                              : () {
                                  setState(() => opened = ep);
                                  openSource(
                                    context,
                                    query: place.query,
                                    source: place.source,
                                    url: place.url,
                                    anime: widget.id,
                                  );
                                }(),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            all
                                ? tr('Смотреть заново')
                                : place != null
                                ? tr('Продолжить: серия {0}', [ep])
                                // Без прямой страницы сайт откроется на поиске: обещать просмотр нечестно.
                                : ep != null &&
                                      (last > 0 ||
                                          !d.services.any(
                                            (x) => x.name == currentSource(ref.watch(settingsProvider)).name,
                                          ))
                                ? tr('Найти серию {0}', [ep])
                                : tr('Смотреть'),
                          ),
                        ),
                      if (d.videos.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => _play(d.videos.first.id),
                          icon: const Icon(Icons.movie_outlined),
                          label: Text(d.videos.first.kind),
                        ),
                    ],
                  ),
                  if (opened case final int n when n > done)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(tr('Серию {0} посмотрели?', [n])),
                          OutlinedButton(
                            onPressed: () => guard(context, () => _seen(a, n)),
                            child: Text(n < count ? tr('Да, дальше серия {0}', [n + 1]) : tr('Да')),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  AnimeShelf(a),
                  if (wide) ...[
                    const SizedBox(height: 20),
                    Text(tr('Где смотреть: {0}', [source.name]), style: t.textTheme.titleSmall),
                    const SizedBox(height: 10),
                    const SourceChips(),
                  ],
                  if (wide && d.description != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: _about(d.description!, const TextStyle(height: 1.55)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _episodes(AnimeDetails d) {
    final t = Theme.of(context), p = pagePadding(context), wide = isWide(context);
    final n = _count(d.anime), done = ref.watch(animeEntryProvider(widget.id)).value?.episode ?? 0;
    final last = done > 0 ? done + 1 : ref.watch(settingsProvider).lastEpisode(widget.id);
    final from = part * _part, to = (from + _part).clamp(0, n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!wide) ...[
          SectionHeader(tr('Где смотреть')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: const SourceChips(),
          ),
          if (d.description != null)
            Padding(
              padding: EdgeInsets.fromLTRB(p, 18, p, 0),
              child: _about(d.description!, const TextStyle(height: 1.5)),
            ),
        ],
        SectionHeader(n == 1 ? tr('Фильм') : tr('Серии · {0}', [n])),
        if (n > _part)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(p, 0, p, 10),
              children: [
                for (var i = 0; i * _part < n; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${i * _part + 1}–${((i + 1) * _part).clamp(0, n)}'),
                      showCheckmark: false,
                      selected: i == part,
                      onSelected: (_) => setState(() => part = i),
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: p),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var e = from + 1; e <= to; e++)
                Tooltip(
                  message: tr('Серия {0}', [e]),
                  child: Material(
                    color: e == last ? t.colorScheme.primary : t.colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: t.colorScheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _watch(d, episode: n == 1 ? null : e),
                      child: SizedBox(
                        width: 58,
                        height: 48,
                        child: Center(
                          child: Text(
                            '$e',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: e == last
                                  ? t.colorScheme.onPrimary
                                  : e < last
                                  ? t.colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static const _part = 60;
}
