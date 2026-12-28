import 'package:cached_network_image/cached_network_image.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../sources/sources.dart';
import '../../features/matching/matcher.dart';
import 'local_player.dart';
import '../../core/i18n.dart';

/// Недосмотренное: озвучка, серия аниме, видео на сайте или свой файл.
class ResumeItem {
  const ResumeItem({
    required this.key,
    required this.title,
    required this.note,
    required this.position,
    this.duration,
    this.image,
    this.icon = Icons.play_circle_outline_rounded,
    this.route,
    this.file,
    this.place,
    this.at,
  });
  final String key, title, note;
  final int position;
  final int? duration;
  final String? image, route;
  final IconData icon;
  final LocalMediaData? file;
  final WebPlace? place;

  /// Когда смотрели в последний раз.
  final DateTime? at;

  double? get part => (duration ?? 0) > 0 ? (position / duration!).clamp(0, 1).toDouble() : null;
  String get left => (duration ?? 0) > position
      ? tr('с {0}, осталось {1}', [formatDuration(position), formatDuration(duration! - position)])
      : tr('с {0}', [formatDuration(position)]);

  Future<void> open(BuildContext context, WidgetRef ref) async {
    if (file != null) return openMedia(context, ref, file!);
    if (place case final WebPlace w) {
      return openSource(
        context,
        query: w.query,
        source: w.source,
        url: w.url,
        anime: w.animeId,
        work: w.workId,
      );
    }
    await context.push(route!);
  }
}

/// Всё, что начато и не досмотрено, новое первым.
Stream<List<ResumeItem>> watchResume(AppDatabase db, {int limit = 30}) {
  final p = db.playbackProgress;
  final q =
      db.select(p).join([
          leftOuterJoin(db.videos, (const Constant('yt:') + db.videos.id).equalsExp(p.mediaKey)),
          leftOuterJoin(db.channels, db.channels.id.equalsExp(db.videos.channelId)),
          leftOuterJoin(db.works, db.works.id.equalsExp(db.videos.workId)),
          leftOuterJoin(
            db.animeVideos,
            (const Constant('yt:') + db.animeVideos.videoId).equalsExp(p.mediaKey),
          ),
          leftOuterJoin(
            db.localMedia,
            (const Constant('file:') + db.localMedia.id.cast<String>()).equalsExp(p.mediaKey),
          ),
          leftOuterJoin(db.webPlaces, db.webPlaces.key.equalsExp(p.mediaKey)),
        ])
        ..where(
          p.finished.equals(false) &
              p.positionSec.isBiggerOrEqualValue(10) &
              // Записи без карточки отсеиваются до предела, иначе они вытесняют настоящие.
              (db.videos.id.isNotNull() |
                  db.animeVideos.videoId.isNotNull() |
                  db.localMedia.id.isNotNull() |
                  db.webPlaces.key.isNotNull()),
        )
        ..orderBy([OrderingTerm.desc(p.updatedAt)])
        ..limit(limit);
  return q.watch().map((rows) {
    final seen = <String>{};
    return [
      for (final r in rows)
        if (_item(db, r) case final ResumeItem x when seen.add(x.key)) x,
    ];
  });
}

ResumeItem? _item(AppDatabase db, TypedResult r) {
  final p = r.readTable(db.playbackProgress);
  if (r.readTableOrNull(db.videos) case final Video v) {
    final ch = chapterLabel(v.chapterFrom, v.chapterTo);
    return ResumeItem(
      key: p.mediaKey,
      title: r.readTableOrNull(db.works)?.name ?? v.parsedTitle ?? v.title,
      note: [if (ch.isNotEmpty) ch, ?r.readTableOrNull(db.channels)?.title].join(' · '),
      at: p.updatedAt,
      position: p.positionSec,
      duration: p.durationSec,
      image: v.thumbnailUrl ?? 'https://i.ytimg.com/vi/${v.id}/hqdefault.jpg',
      route: '/watch/${v.id}',
    );
  }
  if (r.readTableOrNull(db.animeVideos) case final AnimeVideo a) {
    return ResumeItem(
      key: p.mediaKey,
      title: a.title,
      note: tr('Аниме'),
      at: p.updatedAt,
      position: p.positionSec,
      duration: p.durationSec,
      image: 'https://i.ytimg.com/vi/${a.videoId}/hqdefault.jpg',
      route: '/anime/${a.animeId}?play=${a.videoId}',
    );
  }
  if (r.readTableOrNull(db.webPlaces) case final WebPlace w) {
    return ResumeItem(
      key: p.mediaKey,
      title: w.title,
      note: Uri.tryParse(w.url)?.host.replaceFirst('www.', '') ?? tr('Сайт'),
      at: p.updatedAt,
      position: p.positionSec,
      duration: p.durationSec,
      image: w.imageUrl,
      icon: Icons.language_rounded,
      place: w,
    );
  }
  if (r.readTableOrNull(db.localMedia) case final LocalMediaData m) {
    return ResumeItem(
      key: p.mediaKey,
      title: m.title,
      note: m.kind == 'video' ? tr('Своё видео') : tr('Свой звук'),
      at: p.updatedAt,
      position: p.positionSec,
      duration: p.durationSec,
      icon: m.kind == 'video' ? Icons.movie_outlined : Icons.headphones_outlined,
      file: m,
    );
  }
  return null;
}

final resumeProvider = StreamProvider.autoDispose((ref) => watchResume(ref.watch(dbProvider)));

/// Убирает видео из «Продолжить»: место забывается, само видео остаётся.
Future<void> forgetResume(AppDatabase db, String key) => db.transaction(() async {
  await (db.delete(db.playbackProgress)..where((t) => t.mediaKey.equals(key))).go();
  await (db.delete(db.webPlaces)..where((t) => t.key.equals(key))).go();
});

class ResumeCard extends ConsumerWidget {
  const ResumeCard(this.item, {super.key});
  final ResumeItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context), c = t.colorScheme;
    final empty = ColoredBox(
      color: c.surfaceContainerHigh,
      child: Center(child: Icon(item.icon, size: 40, color: c.primary)),
    );
    return Semantics(
      button: true,
      label: tr('Продолжить: {0}, {1}', [item.title, item.left]),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => item.open(context, ref),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.image case final String u)
                      CachedNetworkImage(
                        imageUrl: u,
                        fit: BoxFit.cover,
                        memCacheWidth: 640,
                        placeholder: (_, _) => empty,
                        errorWidget: (_, _, _) => empty,
                      )
                    else
                      empty,
                    Center(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(color: Color(0xB3000000), shape: BoxShape.circle),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(Icons.play_arrow_rounded, color: c.primary, size: 30),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: IconButton(
                        tooltip: tr('Убрать из списка'),
                        style: IconButton.styleFrom(backgroundColor: const Color(0x99000000)),
                        icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                        onPressed: () => forgetResume(ref.read(dbProvider), item.key),
                      ),
                    ),
                    if (item.part case final double v)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: LinearProgressIndicator(
                          value: v,
                          minHeight: 4,
                          backgroundColor: const Color(0x99000000),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.titleSmall),
            Text(
              [if (item.note.isNotEmpty) item.note, item.left].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
