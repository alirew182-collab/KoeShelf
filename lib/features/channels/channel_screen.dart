import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import '../sources/sources.dart';
import 'channels_screen.dart';
import '../../core/i18n.dart';

final _channelProvider = StreamProvider.autoDispose.family<Channel?, String>((ref, id) {
  final db = ref.watch(dbProvider);
  return (db.select(db.channels)..where((t) => t.id.equals(id))).watchSingleOrNull();
});
final _videosProvider = StreamProvider.autoDispose.family<List<VideoItem>, String>(
  (ref, id) => watchVideos(ref.watch(dbProvider), where: (v) => v.channelId.equals(id), limit: 2000),
);

class ChannelScreen extends ConsumerStatefulWidget {
  const ChannelScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends ConsumerState<ChannelScreen> {
  String query = '';
  bool busy = false;

  Future<void> _refresh({bool older = false}) async {
    setState(() => busy = true);
    await guard(context, () async {
      await ref.read(channelsProvider).refreshChannel(widget.id, older: older);
      await ref.read(matchingProvider).run(onlineLimit: 25);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), p = pagePadding(context);
    final data = ref.watch(_channelProvider(widget.id));
    final c = data.value;
    if (c == null) {
      return Scaffold(
        appBar: AppBar(),
        body: data.isLoading
            ? const Loading()
            : EmptyState(icon: Icons.person_off_outlined, title: tr('Канал не найден')),
      );
    }
    final all = ref.watch(_videosProvider(widget.id)).value ?? const <VideoItem>[];
    final q = query.toLowerCase();
    final list = q.isEmpty
        ? all
        : all.where((v) => '${v.video.title} ${v.work?.title ?? ''}'.toLowerCase().contains(q)).toList();
    final repo = ref.read(channelsProvider), tracked = c.state == 'tracked';
    final hasKey = ref.watch(settingsProvider).youtubeKey.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr('Открыть на YouTube'),
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => openUrl(
              context,
              c.id.startsWith('UC')
                  ? 'https://www.youtube.com/channel/${c.id}'
                  : 'https://www.youtube.com/${c.id}',
            ),
          ),
          if (c.id.startsWith('UC'))
            IconButton(
              tooltip: tr('Обновить'),
              icon: const Icon(Icons.refresh_rounded),
              onPressed: busy ? null : _refresh,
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
            padding: EdgeInsets.symmetric(horizontal: p),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    ChannelAvatar(c, size: 76),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.title, style: t.textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                            [
                              ?c.handle,
                              plural(all.length, 'видео', 'видео', 'видео'),
                              plural(
                                all.map((v) => v.work?.id).nonNulls.toSet().length,
                                'произведение',
                                'произведения',
                                'произведений',
                              ),
                              if (c.checkedAt != null) tr('проверен {0}', [formatAgo(c.checkedAt)]),
                            ].join(' · '),
                            style: t.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (c.id.startsWith('UC'))
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (tracked)
                        OutlinedButton.icon(
                          onPressed: () => repo.setState(c.id, 'candidate'),
                          icon: const Icon(Icons.check_rounded),
                          label: Text(tr('Вы подписаны')),
                        )
                      else
                        FilledButton.icon(
                          onPressed: () => followChannel(context, ref, c),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(tr('Подписаться')),
                        ),
                      if (tracked) ...[
                        OutlinedButton.icon(
                          onPressed: () => repo.update(c.id, ChannelsCompanion(notify: Value(!c.notify))),
                          icon: Icon(
                            c.notify ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                          ),
                          label: Text(c.notify ? tr('Уведомления включены') : tr('Уведомления выключены')),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => repo.update(c.id, ChannelsCompanion(favorite: Value(!c.favorite))),
                          icon: Icon(c.favorite ? Icons.star_rounded : Icons.star_border_rounded),
                          label: Text(c.favorite ? tr('Любимый') : tr('В любимые')),
                        ),
                      ],
                    ],
                  ),
                if (c.lastError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(c.lastError!, style: TextStyle(color: t.colorScheme.error)),
                  ),
                const SizedBox(height: 18),
                TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    hintText: tr('Найти среди видео канала'),
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.video_library_outlined,
                title: query.isEmpty ? tr('Видео ещё не загружены') : tr('Нет таких видео'),
                action: query.isEmpty && c.id.startsWith('UC') ? tr('Загрузить') : null,
                onAction: _refresh,
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: p - 8),
            sliver: SliverList.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => VideoRow(list[i], showWork: list[i].work != null),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: hasKey && c.backfillToken != null && c.backfillToken!.isNotEmpty
                    ? OutlinedButton(
                        onPressed: busy ? null : () => _refresh(older: true),
                        child: Text(tr('Загрузить старые видео')),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => openSource(
                          context,
                          query: '',
                          source: 'youtube',
                          url: c.id.startsWith('UC')
                              ? 'https://www.youtube.com/channel/${c.id}/videos'
                              : 'https://www.youtube.com/${c.id}/videos',
                        ),
                        icon: const Icon(Icons.smart_display_outlined),
                        label: Text(tr('Все видео канала на YouTube')),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
