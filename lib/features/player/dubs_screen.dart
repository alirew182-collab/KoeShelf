import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/widgets.dart';
import '../channels/channels_screen.dart';
import '../home/home_screen.dart' show refreshChannels;
import '../sources/sources.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import '../../core/i18n.dart';

Map<String, String> get dubKinds => {
  'manhwa': tr('Манхва'),
  'manhua': tr('Маньхуа'),
  'manga': tr('Манга'),
  'novel': tr('Ранобэ'),
};

/// Тип истории: по карточке произведения, а без неё — по словам в названии видео.
String? dubKind(VideoItem x) {
  switch (x.work?.kind) {
    case 'manhwa':
      return 'manhwa';
    case 'manhua':
      return 'manhua';
    case 'light_novel' || 'novel':
      return 'novel';
    case 'manga' || 'one_shot' || 'doujin':
      return 'manga';
  }
  final t = x.video.title.toLowerCase();
  if (t.contains('манхв')) return 'manhwa';
  if (t.contains('маньхуа') || t.contains('манхуа')) return 'manhua';
  if (t.contains('ранобэ') || t.contains('ранобе') || t.contains('новелл')) return 'novel';
  if (t.contains('манг')) return 'manga';
  return null;
}

final _allDubs = StreamProvider.autoDispose<List<VideoItem>>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.dubLanguage));
  return watchVideos(
    ref.watch(dbProvider),
    where: (v) {
      final e = v.type.isIn(['dub', 'audiobook', 'recap']) & v.removed.equals(false);
      return lang == 'all' ? e : e & v.language.equals(lang);
    },
    trackedOnly: true,
    limit: 2000,
  );
});

/// Раздел «Озвучки»: сначала тип истории и канал, затем видео во встроенном плеере.
class DubsScreen extends ConsumerStatefulWidget {
  const DubsScreen({super.key});
  @override
  ConsumerState<DubsScreen> createState() => _DubsScreenState();
}

class _DubsScreenState extends ConsumerState<DubsScreen> {
  String? kind, channel;
  String find = '';

  /// Ищет дальше на самом YouTube, прямо в приложении.
  void _youtube() => openYoutube(
    context,
    [
      if (find.isNotEmpty) find,
      tr('озвучка'),
      (dubKinds[kind] ?? (find.isEmpty ? tr('манхвы') : '')).toLowerCase(),
    ].where((x) => x.isNotEmpty).join(' '),
  );

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context);
    final data = ref.watch(_allDubs), all = data.value ?? const <VideoItem>[];
    final typed = kind == null ? all : all.where((x) => dubKind(x) == kind).toList();
    final voices = <String, (Channel, int)>{};
    for (final x in typed) {
      voices[x.channel.id] = (x.channel, (voices[x.channel.id]?.$2 ?? 0) + 1);
    }
    // У выбранного канала может не быть видео этого типа — тогда показываем всех.
    final voice = voices.containsKey(channel) ? channel : null;
    final q = find.toLowerCase();
    final list = typed
        .where(
          (x) =>
              (voice == null || x.channel.id == voice) &&
              (q.isEmpty ||
                  x.video.title.toLowerCase().contains(q) ||
                  (x.work?.title.toLowerCase().contains(q) ?? false)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Озвучка манги')),
        actions: [
          IconButton(
            tooltip: tr('Искать на YouTube'),
            icon: const Icon(Icons.smart_display_outlined),
            onPressed: _youtube,
          ),
          IconButton(
            tooltip: tr('Обновить каналы'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => refreshChannels(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: data.isLoading
          ? const Loading()
          : all.isEmpty
          ? EmptyState(
              icon: Icons.graphic_eq_rounded,
              title: tr('Видео ещё не загрузились'),
              text:
                  ref.read(channelsProvider).state.value.error ??
                  ref.watch(channelTroubleProvider).value ??
                  tr(
                    'Каналы подключены, но список видео пока не пришёл. Нужен интернет, первый раз занимает пару минут.',
                  ),
              action: tr('Попробовать снова'),
              onAction: () => refreshChannels(context, ref),
            )
          : RefreshIndicator(
              onRefresh: () => refreshChannels(context, ref),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(p, 4, p, 12),
                    sliver: SliverToBoxAdapter(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: tr('Найти озвучку по названию'),
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                        textInputAction: TextInputAction.search,
                        onChanged: (v) => setState(() => find = v.trim()),
                        onSubmitted: (_) => list.isEmpty ? _youtube() : null,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: p),
                    sliver: SliverToBoxAdapter(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final k in <String?, String>{null: tr('Всё'), ...dubKinds}.entries)
                            ChoiceChip(
                              label: Text(k.value),
                              showCheckmark: false,
                              selected: kind == k.key,
                              onSelected: (_) => setState(() => kind = k.key),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: SectionHeader(tr('Кто озвучивает'))),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: rowHeight(context, 118, 40),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: p - 4),
                        children: [
                          _Voice(
                            label: tr('Все'),
                            count: typed.length,
                            selected: voice == null,
                            onTap: () => setState(() => channel = null),
                          ),
                          for (final v in voices.values.toList()..sort((a, b) => b.$2.compareTo(a.$2)))
                            _Voice(
                              label: v.$1.title,
                              channel: v.$1,
                              count: v.$2,
                              selected: voice == v.$1.id,
                              onTap: () => setState(() => channel = v.$1.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      voice == null ? tr('Свежие видео') : voices[voice]!.$1.title,
                      trailing: voice == null
                          ? null
                          : TextButton(
                              onPressed: () => context.push('/channel/${Uri.encodeComponent(voice)}'),
                              child: Text(tr('О канале')),
                            ),
                    ),
                  ),
                  if (list.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: tr('Ничего не нашлось'),
                        text: tr('Среди подключённых каналов такого нет. Поищите на самом YouTube.'),
                        action: tr('Искать на YouTube'),
                        onAction: _youtube,
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(p, 0, p, 32),
                    sliver: SliverLayoutBuilder(
                      builder: (_, c) {
                        final n = (c.crossAxisExtent / 300).ceil().clamp(1, 6);
                        final w = (c.crossAxisExtent - (n - 1) * 18) / n;
                        return SliverGrid.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: n,
                            crossAxisSpacing: 18,
                            mainAxisSpacing: 18,
                            mainAxisExtent: w * 9 / 16 + MediaQuery.textScalerOf(context).scale(52) + 8,
                          ),
                          itemCount: list.length,
                          itemBuilder: (_, i) => VideoCard(list[i]),
                        );
                      },
                    ),
                  ),
                  if (kind != null && all.length > typed.length)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(p, 0, p, 32),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          tr(
                            'Если тип не указан ни в карточке, ни в названии видео, оно есть только во вкладке «Всё».',
                          ),
                          style: t.textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Voice extends StatelessWidget {
  const _Voice({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.channel,
  });
  final String label;
  final Channel? channel;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 98,
          child: Column(
            children: [
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? c.primary : Colors.transparent, width: 2),
                ),
                child: channel != null
                    ? ChannelAvatar(channel!, size: 54)
                    : CircleAvatar(
                        radius: 27,
                        backgroundColor: c.surfaceContainerHigh,
                        child: Icon(Icons.graphic_eq_rounded, color: c.primary),
                      ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
              ),
              Text('$count', style: t.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
