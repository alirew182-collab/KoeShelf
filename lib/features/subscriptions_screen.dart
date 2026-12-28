import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../shared/widgets.dart';
import 'catalog/remote_work.dart';
import 'catalog/works_repository.dart';
import 'channels/channels_screen.dart';
import 'home/home_screen.dart' show refreshChannels;
import 'matching/review_screen.dart';
import 'works/work_screen.dart' show subscriptionsProvider;
import 'youtube/video_tile.dart';
import 'youtube/videos_query.dart';
import '../core/i18n.dart';
import '../core/database/database.dart';

final _feedProvider = StreamProvider.autoDispose<List<VideoItem>>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.dubLanguage));
  return watchVideos(
    ref.watch(dbProvider),
    where: (v) => lang == 'all' ? v.removed.equals(false) : v.removed.equals(false) & v.language.equals(lang),
    trackedOnly: true,
    limit: 300,
  );
});
final _worksProvider = FutureProvider.autoDispose<List<WorkCard>>((ref) async {
  final s = await ref.watch(subscriptionsProvider.future);
  return ref.watch(worksProvider).byIds([
    for (final k in s)
      if (k.startsWith('work:')) int.parse(k.substring(5)),
  ]);
});

/// Лента подписок и управление тем, о чём приходят уведомления.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('Слежу')),
        actions: [
          IconButton(
            tooltip: tr('Обновить каналы'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => refreshChannels(context, ref),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          tabs: [
            Tab(text: tr('Новые видео')),
            Tab(text: tr('За чем слежу')),
          ],
        ),
      ),
      body: const TabBarView(children: [_Feed(), _Follows()]),
    ),
  );
}

class _Feed extends ConsumerWidget {
  const _Feed();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(_feedProvider).value;
    final review = ref.watch(reviewProvider).value ?? const [];
    if (l == null) return const Loading();
    if (l.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border_rounded,
        title: tr('Новых видео пока нет'),
        text:
            ref.read(channelsProvider).state.value.error ??
            ref.watch(channelTroubleProvider).value ??
            tr(
              'Каналы подключены, но список видео пока не пришёл. Нужен интернет, первый раз занимает пару минут.',
            ),
        action: tr('Попробовать снова'),
        onAction: () => refreshChannels(context, ref),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.all(pagePadding(context) - 8),
      itemCount: l.length + 1,
      itemBuilder: (_, i) => i > 0
          ? VideoRow(l[i - 1], showWork: l[i - 1].work != null)
          : review.isEmpty
          ? const SizedBox.shrink()
          : Card(
              child: ListTile(
                leading: const Icon(Icons.rule_rounded),
                title: Text(tr('Не все названия узнаны')),
                subtitle: Text(tr('Подскажите, к каким произведениям относятся эти видео')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/review'),
              ),
            ),
    );
  }
}

class _Follows extends ConsumerWidget {
  const _Follows();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(subscriptionsProvider).value ?? const {};
    final works = ref.watch(_worksProvider).value ?? const [];
    final genres = ref.watch(genresProvider).value ?? const [];
    final channels = ref.watch(channelListProvider('tracked')).value ?? const [];
    final lib = ref.read(libraryProvider), t = Theme.of(context), p = pagePadding(context);
    Widget chips(String kind, Map<String, String> items) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in items.entries)
          FilterChip(
            label: Text(e.value),
            selected: subs.contains('$kind:${e.key}'),
            onSelected: (v) => lib.subscribe(kind, e.key, v),
          ),
      ],
    );
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(s, style: t.textTheme.titleMedium),
    );
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: p),
      children: [
        head(tr('Произведения')),
        if (works.isEmpty)
          Text(tr('Нажмите колокольчик на странице произведения, чтобы узнавать о новых главах и озвучках.')),
        for (final w in works)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(width: 40, height: 56, child: Cover(w.work.coverUrl, radius: 6, width: 40)),
            title: Text(w.work.name),
            onTap: () => context.push('/work/${w.work.id}'),
            trailing: IconButton(
              tooltip: tr('Не следить'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () => lib.subscribe('work', '${w.work.id}', false),
            ),
          ),
        head(tr('Каналы')),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            channels.isEmpty
                ? tr('Подписок на каналы нет')
                : tr('Каналов: {0}, с уведомлениями: {1}', [
                    channels.length,
                    channels.where((c) => c.channel.notify).length,
                  ]),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go('/channels'),
        ),
        head(tr('Типы произведений')),
        chips('kind', {
          for (final k in const ['manhwa', 'manhua', 'manga', 'light_novel']) k: kindLabels[k]!,
        }),
        head(tr('Жанры и теги')),
        chips('genre', {for (final g in genres) g.name: tr(g.name)}),
        const SizedBox(height: 32),
      ],
    );
  }
}
