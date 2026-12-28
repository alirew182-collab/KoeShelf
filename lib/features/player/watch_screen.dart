import 'dart:async';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/exit.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../channels/channels_screen.dart';
import '../library/library_repository.dart';
import '../matching/edit_match.dart';
import '../matching/matcher.dart';
import '../works/work_screen.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import 'local_player.dart';
import 'sleep.dart';
import 'youtube_view.dart';
import '../../core/i18n.dart';
import '../rooms/room_client.dart';

/// Площадки автора из описания видео: там он может выкладывать файлы для скачивания.
List<({String name, String url})> authorLinks(String? description) {
  final sites = {
    't.me': 'Telegram',
    'boosty.to': 'Boosty',
    'vk.com': 'VK',
    'vk.ru': 'VK',
    'vkvideo.ru': tr('VK Видео'),
    'rutube.ru': 'Rutube',
    'dzen.ru': tr('Дзен'),
    'disk.yandex.ru': tr('Яндекс Диск'),
  };
  final seen = <String>{};
  return [
    for (final m in RegExp(r'https?://[^\s<>"«»()]+').allMatches(description ?? ''))
      if (Uri.tryParse(m[0]!.replaceAll(RegExp(r'[.,;!]+$'), '')) case final Uri u)
        if (sites[u.host.replaceFirst('www.', '')] case final String n when seen.add(n))
          (name: n, url: u.replace(scheme: 'https').toString()),
  ].take(5).toList();
}

/// Видео другого канала с той же главой или ближайшей к ней.
VideoItem sameChapter(List<VideoItem> list, Video now) {
  final at = now.chapterFrom ?? 0;
  double away(VideoItem x) {
    final from = x.video.chapterFrom, to = x.video.chapterTo ?? from;
    final season = x.video.season == now.season ? 0 : 1e6;
    if (from == null) return season + 1e5;
    return season + (at >= from && at <= to! ? 0 : (at < from ? from - at : at - to!));
  }

  return list.reduce((a, b) => away(b) < away(a) ? b : a);
}

final _itemProvider = StreamProvider.autoDispose.family<VideoItem?, String>(
  (ref, id) =>
      watchVideos(ref.watch(dbProvider), where: (v) => v.id.equals(id), limit: 1).map((l) => l.firstOrNull),
);
final _channelVideos = StreamProvider.autoDispose.family<List<VideoItem>, String>(
  (ref, id) => watchVideos(
    ref.watch(dbProvider),
    where: (v) => v.channelId.equals(id) & v.removed.equals(false),
    limit: 60,
  ),
);

class WatchScreen extends ConsumerStatefulWidget {
  const WatchScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends ConsumerState<WatchScreen> with KeepsPlace implements RoomTarget {
  final yt = YoutubeController();
  final playerKey = GlobalKey();
  late final LibraryRepository lib;
  late final bool history;
  int? start;
  int pos = 0, dur = 0, watched = 0, saved = 0;
  bool full = false;
  String? error, channel;
  VideoItem? next;

  String get key => 'yt:${widget.id}';

  @override
  void initState() {
    super.initState();
    // При закрытии экрана читать поставщиков уже поздно.
    lib = ref.read(libraryProvider);
    history = ref.read(settingsProvider).saveHistory;
    room = ref.read(roomProvider)..attach(this);
    videoSleep.stop = _sleep;
    // Локальный плеер не должен звучать поверх видео.
    unawaited(ref.read(localPlayerProvider).pause());
    unawaited(_start());
  }

  Future<void> _start() async {
    final p = await lib.progress(key);
    if (mounted) setState(() => start = p == null || p.finished ? 0 : p.positionSec);
  }

  void _sleep() => unawaited(yt.pause());

  late final RoomClient room;
  bool playing = false;
  double exact = 0;

  @override
  Map<String, Object?> get content => {
    'type': 'youtube',
    'id': widget.id,
    'title': ref.read(_itemProvider(widget.id)).value?.video.title ?? 'YouTube',
  };
  @override
  Map<String, Object?>? get position => dur == 0 ? null : {'time': exact, 'playing': playing, 'rate': 1};
  @override
  String get spot => dur == 0 ? '' : formatDuration(pos);

  @override
  Future<void> goTo(Map<String, dynamic> p, double ago) async {
    final on = p['playing'] == true;
    final to = (p['time'] as num) + (on ? ago : 0);
    if ((exact - to).abs() > 1.5) await yt.seek(to.round());
    if (on != playing) await (on ? yt.play() : yt.pause());
  }

  void _time(double p, double d, bool playing) {
    exact = p;
    this.playing = playing;
    pos = p.round();
    dur = d.round();
    if (!playing) {
      if (pos != saved && pos > 0) unawaited(_save());
      return;
    }
    watched++;
    if ((pos - saved).abs() >= 5) unawaited(_save());
  }

  Future<void> _save() {
    final w = watched;
    watched = 0;
    saved = pos;
    return lib.saveProgress(key, pos, dur > 0 ? dur : null, watched: w, history: history);
  }

  @override
  Future<void> savePlace() async {
    if (pos > 0 && pos != saved) await _save();
  }

  Future<void> _end() async {
    if (dur > 0) pos = dur;
    await _save();
    final n = next;
    if (videoSleep.atEnd) return videoSleep.set(null);
    if (!mounted || n == null || !ref.read(settingsProvider).autoNext) return;
    if (full) {
      // Следующее видео — новая страница YouTube: из полного экрана выходим сами, переход не отменяем.
      await windowManager.setFullScreen(false);
      if (!mounted) return;
      setState(() => full = false);
    }
    _open(n.video.id);
  }

  void _open(String id) => context.pushReplacement('/watch/$id');

  @override
  void dispose() {
    room.detach(this);
    videoSleep.leave(_sleep);
    if (pos > 0) unawaited(_save());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_itemProvider(widget.id));
    final item = data.value;
    if (item == null || start == null) {
      return Scaffold(
        appBar: full ? null : AppBar(),
        body: data.isLoading || start == null && item != null
            ? const Loading()
            : EmptyState(icon: Icons.videocam_off_outlined, title: tr('Видео не найдено')),
      );
    }
    final v = item.video, workId = v.workId;
    final all = workId != null
        ? ref.watch(workVideosProvider(workId)).value ?? const <VideoItem>[]
        : ref.watch(_channelVideos(v.channelId)).value ?? const <VideoItem>[];
    // Соседние видео — у того же канала: иначе озвучка сменится посреди истории.
    final own = workId == null
        ? all.reversed.toList()
        : all.where((x) => x.channel.id == v.channelId).toList();
    final i = own.indexWhere((x) => x.video.id == v.id);
    final prev = i > 0 ? own[i - 1] : null;
    next = i >= 0 && i + 1 < own.length ? own[i + 1] : null;
    // В произведении показываем главы текущего голоса, другой выбирается списком выше.
    final voice = channel ?? (workId == null ? null : v.channelId);
    final shown = voice == null ? all : all.where((x) => x.channel.id == voice).toList();
    final voices = {for (final x in all) x.channel.id: x.channel.title};

    final url = 'https://www.youtube.com/watch?v=${v.id}';
    final blocked = v.removed
        ? tr('Видео удалено или закрыто автором.')
        : !v.embeddable
        ? tr('Автор запретил показ этого видео вне YouTube.')
        : error;
    final player = blocked != null
        ? ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: EmptyState(
              compact: MediaQuery.sizeOf(context).shortestSide < 600,
              icon: Icons.play_disabled_rounded,
              title: tr('Здесь видео не показать'),
              text: blocked,
              action: tr('Открыть на YouTube'),
              onAction: () => openUrl(context, url),
              second: v.removed || !v.embeddable ? null : tr('Повторить'),
              onSecond: () => setState(() {
                if (pos > 0) start = pos;
                error = null;
              }),
            ),
          )
        : YoutubeView(
            key: playerKey,
            id: v.id,
            start: start!,
            controller: yt,
            onTime: _time,
            onEnd: _end,
            onError: (e) => setState(() => error = e),
            onFullscreen: (f) => setState(() => full = f),
          );
    if (full) return Scaffold(backgroundColor: Colors.black, body: player);

    final info = _info(item, prev);
    final list = [
      if (workId != null && voices.length > 1)
        _voices(all, v)
      else if (voices.length > 1)
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            children: [
              for (final c in voices.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(c.value),
                    showCheckmark: false,
                    selected: channel == c.key,
                    onSelected: (on) => setState(() => channel = on ? c.key : null),
                  ),
                ),
            ],
          ),
        ),
    ];
    Widget row(int k) => VideoRow(
      shown[k],
      current: shown[k].video.id == v.id,
      showWork: workId == null && shown[k].work != null,
      replace: true,
    );
    final wide = MediaQuery.sizeOf(context).width >= 1080;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): yt.toggle,
        const SingleActivator(LogicalKeyboardKey.keyK): yt.toggle,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => yt.seek((pos - _step).clamp(0, dur)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => yt.seek((pos + _step).clamp(0, dur)),
        if (next != null)
          const SingleActivator(LogicalKeyboardKey.keyN, shift: true): () => _open(next!.video.id),
        if (prev != null)
          const SingleActivator(LogicalKeyboardKey.keyP, shift: true): () => _open(prev.video.id),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(item.work?.title ?? item.channel.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              ListenableBuilder(
                listenable: videoSleep,
                builder: (_, _) => SleepMenu(
                  file: false,
                  on: videoSleep.on,
                  set: (d, atEnd) => videoSleep.set(d, atEnd: atEnd),
                ),
              ),
              IconButton(
                tooltip: tr('Открыть на YouTube'),
                icon: const Icon(Icons.open_in_new_rounded),
                onPressed: () {
                  yt.pause();
                  openUrl(context, url);
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, c) => ListView(
                          padding: const EdgeInsets.fromLTRB(28, 0, 20, 28),
                          children: [
                            SizedBox(
                              height: ((c.maxWidth - 48) * 9 / 16).clamp(200, c.maxHeight * 0.76),
                              child: player,
                            ),
                            info,
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 420,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(right: 16, bottom: 24),
                        itemCount: shown.length + list.length,
                        itemBuilder: (_, k) => k < list.length ? list[k] : row(k - list.length),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                      child: AspectRatio(aspectRatio: 16 / 9, child: player),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: shown.length + list.length + 1,
                        itemBuilder: (_, k) => k == 0
                            ? Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: info)
                            : k <= list.length
                            ? list[k - 1]
                            : row(k - 1 - list.length),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Выбор канала: включает ту же главу его голосом, а если её нет — ближайшую.
  Widget _voices(List<VideoItem> all, Video now) {
    final t = Theme.of(context);
    final by = <String, List<VideoItem>>{};
    for (final x in all) {
      by.putIfAbsent(x.channel.id, () => []).add(x);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(tr('Кто озвучивает'), style: t.textTheme.titleMedium),
        ),
        for (final e in by.entries)
          ListTile(
            selected: e.key == now.channelId,
            leading: ChannelAvatar(e.value.first.channel, size: 38),
            title: Text(e.value.first.channel.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(plural(e.value.length, 'видео', 'видео', 'видео')),
            trailing: Icon(
              e.key == now.channelId ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
              color: e.key == now.channelId ? t.colorScheme.primary : null,
            ),
            onTap: () {
              setState(() => channel = e.key);
              if (e.key != now.channelId) _open(sameChapter(e.value, now).video.id);
            },
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(tr('Главы'), style: t.textTheme.titleMedium),
        ),
      ],
    );
  }

  int get _step => ref.read(settingsProvider).seekStep;

  Widget _info(VideoItem item, VideoItem? prev) {
    final t = Theme.of(context), v = item.video;
    final ch = chapterLabel(v.chapterFrom, v.chapterTo);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(v.title, style: t.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          [
            if (ch.isNotEmpty) ch,
            if (v.publishedAt != null) formatAgo(v.publishedAt),
            if (v.viewCount != null) plural(v.viewCount!, 'просмотр', 'просмотра', 'просмотров'),
          ].join(' · '),
          style: t.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: ChannelAvatar(item.channel, size: 24),
              label: Text(item.channel.title),
              onPressed: () => context.push('/channel/${Uri.encodeComponent(v.channelId)}'),
            ),
            if (item.work case final Work w)
              ActionChip(
                avatar: const Icon(Icons.auto_stories_outlined, size: 18),
                label: Text(w.name),
                onPressed: () => context.push('/work/${w.id}'),
              )
            else
              ActionChip(
                avatar: const Icon(Icons.link_rounded, size: 18),
                label: Text(tr('Указать произведение')),
                onPressed: () => showEditMatch(context, v),
              ),
          ],
        ),
        if (authorLinks(v.description) case final links when links.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(tr('Автор также есть здесь'), style: t.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in links)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l.name),
                  onPressed: () => openUrl(context, l.url),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: prev == null ? null : () => _open(prev.video.id),
                icon: const Icon(Icons.skip_previous_rounded),
                label: FittedBox(child: Text(tr('Предыдущее'))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: next == null ? null : () => _open(next!.video.id),
                icon: const Icon(Icons.skip_next_rounded),
                label: FittedBox(child: Text(tr('Следующее'))),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
