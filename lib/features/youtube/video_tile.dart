import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../matching/edit_match.dart';
import '../matching/matcher.dart';
import '../../core/i18n.dart';

Map<String, String> get videoTypeLabels => {
  'dub': tr('Озвучка'),
  'recap': tr('Пересказ'),
  'audiobook': tr('Аудиокнига'),
  'review': tr('Обзор'),
  'other': tr('Другое'),
};

class VideoItem {
  const VideoItem(this.video, this.channel, {this.work, this.progress});
  final Video video;
  final Channel channel;
  final Work? work;
  final PlaybackProgressData? progress;
}

double? progressValue(PlaybackProgressData? p) => p == null
    ? null
    : p.finished
    ? 1
    : p.durationSec == null || p.durationSec == 0
    ? null
    : (p.positionSec / p.durationSec!).clamp(0, 1);

/// Превью 16:9 с длительностью и полосой прогресса.
class VideoThumb extends StatelessWidget {
  const VideoThumb(this.item, {super.key});
  final VideoItem item;
  @override
  Widget build(BuildContext context) {
    final p = progressValue(item.progress), d = formatDuration(item.video.durationSec);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Cover(item.video.thumbnailUrl, radius: 8),
          if (d.isNotEmpty) Positioned(right: 6, bottom: 8, child: Badge2(text: d)),
          if (p != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                child: LinearProgressIndicator(
                  value: p,
                  minHeight: 4,
                  backgroundColor: const Color(0x99000000),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Строка списка видео. [showWork] — показывать произведение вместо канала.
class VideoRow extends ConsumerWidget {
  const VideoRow(this.item, {super.key, this.showWork = false, this.current = false, this.replace = false});
  final VideoItem item;
  final bool showWork, current;

  /// В плеере новое видео заменяет текущее, чтобы не копить экраны.
  final bool replace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context), v = item.video;
    final ch = chapterLabel(v.chapterFrom, v.chapterTo);
    final head = [
      if (v.season != null) tr('Сезон {0}', [v.season]),
      if (v.part != null) tr('Часть {0}', [v.part]),
      if (ch.isNotEmpty) ch,
    ].join(' · ');
    final meta = [
      showWork ? item.work?.title : item.channel.title,
      if (v.type != 'dub') videoTypeLabels[v.type],
      if (v.language == 'en') tr('английский'),
      formatAgo(v.publishedAt),
    ].nonNulls.where((e) => e.isNotEmpty).join(' · ');
    final done = item.progress?.finished ?? false;
    return Material(
      color: current ? t.colorScheme.secondaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: current
            ? null
            : () => replace ? context.pushReplacement('/watch/${v.id}') : context.push('/watch/${v.id}'),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              SizedBox(width: isWide(context) ? 176 : 132, child: VideoThumb(item)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      head.isEmpty ? v.title : head,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.textTheme.titleSmall!.copyWith(
                        color: done ? t.colorScheme.onSurfaceVariant : null,
                      ),
                    ),
                    if (head.isNotEmpty)
                      Text(
                        v.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.bodySmall,
                      ),
                    const SizedBox(height: 3),
                    Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.bodySmall),
                    if (v.removed)
                      Text(
                        tr('Удалено с YouTube'),
                        style: TextStyle(color: t.colorScheme.error, fontSize: 12),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: tr('Действия'),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'done',
                    child: Text(done ? tr('Снять отметку') : tr('Отметить просмотренным')),
                  ),
                  PopupMenuItem(value: 'edit', child: Text(tr('Исправить данные'))),
                  PopupMenuItem(value: 'channel', child: Text(tr('Страница канала'))),
                  PopupMenuItem(value: 'open', child: Text(tr('Открыть в YouTube'))),
                ],
                onSelected: (a) => switch (a) {
                  'done' => ref.read(libraryProvider).markVideo(v, !done),
                  'edit' => showEditMatch(context, v),
                  'channel' => context.push('/channel/${Uri.encodeComponent(v.channelId)}'),
                  _ => openUrl(context, 'https://www.youtube.com/watch?v=${v.id}'),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Карточка видео для горизонтальных лент.
class VideoCard extends StatelessWidget {
  const VideoCard(this.item, {super.key});
  final VideoItem item;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), v = item.video;
    final ch = chapterLabel(v.chapterFrom, v.chapterTo);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/watch/${v.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VideoThumb(item),
          const SizedBox(height: 8),
          Text(
            item.work?.title ?? v.parsedTitle ?? v.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.titleSmall,
          ),
          Text(
            [if (ch.isNotEmpty) ch, item.channel.title].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
