import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../app_dir.dart';
import 'tables.dart';

export 'tables.dart' show AnimeEntryText, WorkText;

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Works,
    WorkTitles,
    WorkExternalIds,
    Genres,
    WorkGenres,
    WorkAnime,
    AnimeVideos,
    WebPlaces,
    Chapters,
    ChapterProgress,
    Bookmarks,
    WebHistory,
    DubProjects,
    Channels,
    Videos,
    MatchCorrections,
    LibraryEntries,
    AnimeEntries,
    Collections,
    CollectionEntries,
    PlaybackProgress,
    WatchHistory,
    LocalMedia,
    ReadingProgress,
    DownloadJobs,
    ReadingSources,
    Subscriptions,
    Notifications,
    SettingsTable,
    SyncState,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'koeshelf',
              native: const DriftNativeOptions(databaseDirectory: appDataDir, shareAcrossIsolates: true),
            ),
      );

  @override
  int get schemaVersion => version;
  static const version = 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Каждый шаг — одна транзакция: если процесс убьют посередине, база останется прежней.
    onCreate: (m) => transaction(() async {
      // Прежние версии создавали базу без транзакции и могли оборваться: создаём только недостающее.
      final have = {
        for (final r in await customSelect('SELECT name FROM sqlite_master').get()) r.read<String>('name'),
      };
      for (final e in allSchemaEntities) {
        if (!have.contains(e.entityName)) await m.create(e);
      }
      await _titleIndex();
    }),
    onUpgrade: (m, from, _) => transaction(() async {
      // Прежние версии могли оборваться посередине, поэтому каждый шаг сначала смотрит, что уже есть.
      Future<bool> has(String kind, String name) async => (await customSelect(
        'SELECT 1 FROM sqlite_master WHERE type = ? AND name = ?',
        variables: [Variable(kind), Variable(name)],
      ).get()).isNotEmpty;
      Future<void> table(TableInfo<Table, dynamic> t) async {
        if (!await has('table', t.actualTableName)) await m.createTable(t);
      }

      Future<void> column(TableInfo<Table, dynamic> t, GeneratedColumn c) async {
        final l = await customSelect('PRAGMA table_info("${t.actualTableName}")').get();
        if (!l.any((r) => r.read<String>('name') == c.name)) await m.addColumn(t, c);
      }

      if (from < 2) {
        await table(workAnime);
        await table(animeVideos);
      }
      if (from < 3) await table(webPlaces);
      if (from < 4) {
        await column(works, works.descriptionEn);
        await column(workAnime, workAnime.titleEn);
        for (final t in <TableInfo<Table, dynamic>>[
          chapters,
          chapterProgress,
          bookmarks,
          webHistory,
          dubProjects,
        ]) {
          await table(t);
        }
        for (final i in [chaptersWork, webHistoryAt]) {
          if (!await has('index', i.entityName)) await m.createIndex(i);
        }
      }
      if (from < 5) await table(animeEntries);
    }),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );

  /// Полнотекстовый индекс названий; триггеры держат его в согласии с таблицей.
  Future<void> _titleIndex() async {
    await customStatement(
      "CREATE VIRTUAL TABLE IF NOT EXISTS title_fts USING fts5(norm, content='work_titles', "
      "content_rowid='id', tokenize='unicode61')",
    );
    await customStatement(
      'CREATE TRIGGER IF NOT EXISTS titles_ai AFTER INSERT ON work_titles BEGIN '
      'INSERT INTO title_fts(rowid, norm) VALUES (new.id, new.norm); END',
    );
    await customStatement(
      'CREATE TRIGGER IF NOT EXISTS titles_ad AFTER DELETE ON work_titles BEGIN '
      "INSERT INTO title_fts(title_fts, rowid, norm) VALUES ('delete', old.id, old.norm); END",
    );
    await customStatement(
      'CREATE TRIGGER IF NOT EXISTS titles_au AFTER UPDATE ON work_titles BEGIN '
      "INSERT INTO title_fts(title_fts, rowid, norm) VALUES ('delete', old.id, old.norm); "
      'INSERT INTO title_fts(rowid, norm) VALUES (new.id, new.norm); END',
    );
  }

  Future<String?> syncValue(String key) async =>
      (await (select(syncState)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  /// Удаляет все записи. Файлы пользователя на диске не затрагиваются.
  /// Файл базы сжимается, иначе удалённые ключи и адреса ещё читались бы в нём.
  Future<void> wipe() async {
    await customStatement('PRAGMA secure_delete = ON');
    await transaction(() async {
      await customStatement('PRAGMA defer_foreign_keys = ON');
      for (final t in allTables) {
        await delete(t).go();
      }
    });
    await customStatement('VACUUM');
    await customSelect('PRAGMA wal_checkpoint(TRUNCATE)').get();
  }

  Future<void> setSyncValue(String key, String value) => into(syncState).insertOnConflictUpdate(
    SyncStateCompanion.insert(key: key, value: value, updatedAt: Value(DateTime.now())),
  );
}
