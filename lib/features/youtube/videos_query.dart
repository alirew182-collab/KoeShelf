import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import 'video_tile.dart';

/// Видео вместе с каналом, произведением и прогрессом.
Stream<List<VideoItem>> watchVideos(
  AppDatabase db, {
  Expression<bool> Function($VideosTable v)? where,
  List<OrderingTerm> Function($VideosTable v)? order,
  int limit = 500,
  bool trackedOnly = false,
}) {
  final v = db.videos;
  final q = db.select(v).join([
    innerJoin(db.channels, db.channels.id.equalsExp(v.channelId)),
    leftOuterJoin(db.works, db.works.id.equalsExp(v.workId)),
    leftOuterJoin(db.playbackProgress, db.playbackProgress.mediaKey.equalsExp(const Constant('yt:') + v.id)),
  ]);
  if (where != null) q.where(where(v));
  // Видео, сохранённое вручную, видно и без подписки на канал.
  if (trackedOnly) q.where(db.channels.state.isIn(['tracked', 'external']));
  q
    ..orderBy(
      order?.call(v) ??
          [
            // Без ключа у добавленного вручную видео нет даты выхода: считаем датой день добавления.
            OrderingTerm.desc(coalesce([v.publishedAt, v.fetchedAt])),
          ],
    )
    ..limit(limit);
  return q.watch().map(
    (rows) => [
      for (final r in rows)
        VideoItem(
          r.readTable(v),
          r.readTable(db.channels),
          work: r.readTableOrNull(db.works),
          progress: r.readTableOrNull(db.playbackProgress),
        ),
    ],
  );
}
