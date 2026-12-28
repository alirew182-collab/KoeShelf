import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import '../../core/i18n.dart';

Map<String, String> get libraryStatuses => {
  'watching': tr('Смотрю'),
  'reading': tr('Читаю'),
  'planned': tr('В планах'),
  'watched': tr('Просмотрено'),
  'read': tr('Прочитано'),
  'paused': tr('На паузе'),
  'dropped': tr('Брошено'),
};

class LibraryRepository {
  LibraryRepository(this._db);
  final AppDatabase _db;

  Stream<LibraryEntry?> watchEntry(int workId) =>
      (_db.select(_db.libraryEntries)..where((t) => t.workId.equals(workId))).watchSingleOrNull();

  Future<void> save(int workId, LibraryEntriesCompanion c) => _db.transaction(() async {
    final row = c.copyWith(workId: Value(workId), updatedAt: Value(DateTime.now()));
    await _db.into(_db.libraryEntries).insert(row, onConflict: DoUpdate((_) => row));
  });

  Future<void> remove(int workId) =>
      (_db.delete(_db.libraryEntries)..where((t) => t.workId.equals(workId))).go();

  // Коллекции
  Stream<List<Collection>> watchCollections() =>
      (_db.select(_db.collections)..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  Future<int> createCollection(String name) =>
      _db.into(_db.collections).insert(CollectionsCompanion.insert(name: name.trim()));
  Future<void> renameCollection(int id, String name) => (_db.update(
    _db.collections,
  )..where((t) => t.id.equals(id))).write(CollectionsCompanion(name: Value(name.trim())));
  Future<void> deleteCollection(int id) => (_db.delete(_db.collections)..where((t) => t.id.equals(id))).go();
  Stream<Set<int>> watchWorkCollections(int workId) => (_db.select(
    _db.collectionEntries,
  )..where((t) => t.workId.equals(workId))).watch().map((l) => {for (final e in l) e.collectionId});
  Future<void> setInCollection(int collectionId, int workId, bool on) => on
      ? _db
            .into(_db.collectionEntries)
            .insert(
              CollectionEntriesCompanion.insert(collectionId: collectionId, workId: workId),
              mode: InsertMode.insertOrIgnore,
            )
      : (_db.delete(
          _db.collectionEntries,
        )..where((t) => t.collectionId.equals(collectionId) & t.workId.equals(workId))).go();

  // Прогресс просмотра
  /// Досмотрено, если осталось меньше 5 % и не больше трёх минут: у озвучек на шесть часов
  /// пять процентов — это ещё целая серия.
  static bool isFinished(int pos, int? dur) =>
      dur != null && dur > 0 && pos >= dur * 0.95 && dur - pos <= 180;

  Future<PlaybackProgressData?> progress(String key) =>
      (_db.select(_db.playbackProgress)..where((t) => t.mediaKey.equals(key))).getSingleOrNull();

  Future<void> saveProgress(String key, int pos, int? dur, {int watched = 0, bool history = true}) =>
      _db.transaction(() async {
        final done = isFinished(pos, dur);
        final row = PlaybackProgressCompanion.insert(
          mediaKey: key,
          positionSec: pos,
          durationSec: Value(dur),
          finished: Value(done),
          updatedAt: Value(DateTime.now()),
        );
        await _db.into(_db.playbackProgress).insertOnConflictUpdate(row);
        if (key.startsWith('yt:')) {
          final v = await (_db.select(
            _db.videos,
          )..where((t) => t.id.equals(key.substring(3)))).getSingleOrNull();
          if (v != null && v.durationSec == null && dur != null && dur > 0) {
            await (_db.update(
              _db.videos,
            )..where((t) => t.id.equals(v.id))).write(VideosCompanion(durationSec: Value(dur)));
          }
          if (done && v?.workId != null && v?.chapterTo != null) {
            await _advance(v!.workId!, v.chapterTo!, v.channelId);
          }
        }
        if (!history || watched <= 0) return;
        final day = DateTime.now().subtract(const Duration(hours: 6));
        final last =
            await (_db.select(_db.watchHistory)
                  ..where((t) => t.mediaKey.equals(key) & t.watchedAt.isBiggerThanValue(day))
                  ..limit(1))
                .getSingleOrNull();
        if (last == null) {
          await _db
              .into(_db.watchHistory)
              .insert(WatchHistoryCompanion.insert(mediaKey: key, seconds: Value(watched)));
        } else {
          await (_db.update(_db.watchHistory)..where((t) => t.id.equals(last.id))).write(
            WatchHistoryCompanion(watchedAt: Value(DateTime.now()), seconds: Value(last.seconds + watched)),
          );
        }
      });

  Future<void> _advance(int workId, double chapter, String channel) async {
    final e = await (_db.select(_db.libraryEntries)..where((t) => t.workId.equals(workId))).getSingleOrNull();
    if ((e?.chapterWatched ?? -1) >= chapter) return;
    await save(
      workId,
      LibraryEntriesCompanion(
        status: e == null || e.status == 'planned' ? const Value('watching') : const Value.absent(),
        chapterWatched: Value(chapter),
        preferredChannelId: Value(channel),
      ),
    );
  }

  /// Отметка видео просмотренным или нет вручную.
  Future<void> markVideo(Video v, bool done) async {
    if (!done) {
      await (_db.delete(_db.playbackProgress)..where((t) => t.mediaKey.equals('yt:${v.id}'))).go();
      return;
    }
    final d = v.durationSec ?? 1;
    await saveProgress('yt:${v.id}', d, d, history: false);
  }

  Future<void> clearHistory() async {
    await _db.delete(_db.watchHistory).go();
    await _db.setSyncValue('recent_searches', '[]');
  }

  // Подписки
  Stream<Set<String>> watchSubscriptions() =>
      _db.select(_db.subscriptions).watch().map((l) => {for (final s in l) '${s.kind}:${s.target}'});
  Future<void> subscribe(String kind, String target, bool on) => on
      ? _db
            .into(_db.subscriptions)
            .insert(
              SubscriptionsCompanion.insert(kind: kind, target: target),
              mode: InsertMode.insertOrIgnore,
            )
      : (_db.delete(_db.subscriptions)..where((t) => t.kind.equals(kind) & t.target.equals(target))).go();
}
