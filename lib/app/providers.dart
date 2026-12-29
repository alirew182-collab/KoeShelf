import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database.dart';
import '../core/network/http.dart';
import '../features/reader/languages.dart' show otherLanguage;
import '../features/ai/ai_client.dart';
import '../features/backup/backup_service.dart';
import '../features/anime/anime_library.dart';
import '../features/catalog/kitsu_api.dart';
import '../features/catalog/mangadex_api.dart';
import '../features/catalog/shikimori_api.dart';
import '../features/catalog/works_repository.dart';
import '../features/chapters/chapters_repository.dart';
import '../features/channels/channels_repository.dart';
import '../features/extensions/android_engine.dart';
import '../features/extensions/engine.dart';
import '../features/extensions/extensions_repository.dart';
import '../features/extensions/suwayomi_engine.dart';
import '../shared/widgets.dart' show extImages;
import '../features/downloads/download_manager.dart';
import '../features/library/library_repository.dart';
import '../features/matching/matching_service.dart';
import '../features/notifications/notification_service.dart';
import '../features/youtube/youtube_api.dart';
import 'settings.dart';

final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
final dioProvider = Provider<Dio>((_) => createDio());

final shikimoriProvider = Provider((ref) => ShikimoriApi(ref.watch(dioProvider)));
final kitsuProvider = Provider((ref) => KitsuApi(ref.watch(dioProvider)));
final mangadexProvider = Provider((ref) => MangaDexApi(ref.watch(dioProvider)));
final worksProvider = Provider(
  (ref) => WorksRepository(
    ref.watch(dbProvider),
    ref.watch(shikimoriProvider),
    ref.watch(mangadexProvider),
    () => ref.read(settingsProvider),
  ),
);
final extensionEngineProvider = Provider<ExtensionEngine>(
  (ref) => Platform.isWindows ? SuwayomiEngine(ref.watch(dioProvider)) : AndroidEngine(),
);
final extensionsProvider = Provider((ref) {
  final r = ExtensionsRepository(
    ref.watch(dbProvider),
    ref.watch(worksProvider),
    ref.watch(extensionEngineProvider),
    own: () => ref.read(settingsProvider).contentLanguage,
    fetch: (url) async =>
        (await ref.read(dioProvider).get<List<int>>(url, options: Options(responseType: ResponseType.bytes)))
            .data!,
  );
  extImages = r.image;
  ref.onDispose(r.dispose);
  return r;
});
final chaptersProvider = Provider((ref) {
  final r = ChaptersRepository(
    ref.watch(dbProvider),
    ref.watch(worksProvider),
    ref.watch(dioProvider),
    ref.watch(mangadexProvider),
    ext: extensionsPossible ? ref.watch(extensionsProvider) : null,
    online: () => ref.read(downloadsProvider).allowed(),
  );
  ref.onDispose(r.close);
  return r;
});
final libraryProvider = Provider((ref) => LibraryRepository(ref.watch(dbProvider)));
final youtubeProvider = Provider(
  (ref) => YoutubeApi(ref.watch(dioProvider), ref.watch(dbProvider), () => ref.read(settingsProvider)),
);
final aiProvider = Provider((ref) => AiClient(ref.watch(dioProvider), () => ref.read(settingsProvider)));
final matchingProvider = Provider(
  (ref) => MatchingService(ref.watch(dbProvider), ref.watch(worksProvider), ref.watch(aiProvider)),
);
final notifierProvider = Provider(
  (ref) => NotificationService(ref.watch(dbProvider), () => ref.read(settingsProvider)),
);
final channelsProvider = Provider(
  (ref) =>
      ChannelsRepository(
          ref.watch(dbProvider),
          ref.watch(youtubeProvider),
          ref.watch(matchingProvider),
          ref.watch(notifierProvider),
          () => ref.read(settingsProvider),
        )
        ..onRefresh = () async {
          final n = ref.read(notifierProvider);
          Object? failed;
          // Каталог аниме недоступен — главы и серии всё равно проверяются, и наоборот.
          Future<void> each(Future<void> Function() f) async {
            try {
              await f();
            } catch (e) {
              failed ??= e;
            }
          }

          await each(
            () async => n.publishEpisodes([
              ...await ref.read(animeLibraryProvider).refresh(ref.read(shikimoriProvider)),
              ...await ref.read(worksProvider).refreshTracked(),
            ]),
          );
          await each(() async {
            final s = ref.read(settingsProvider), other = otherLanguage(s.contentLanguage);
            await n.publishChapters(
              await ref
                  .read(chaptersProvider)
                  .refreshFollowed(
                    s.contentLanguage,
                    also: other.isNotEmpty && s.canTranslate && s.raw['reader_translate'] != '0'
                        ? other
                        : null,
                  ),
            );
          });
          if (failed case final Object e) throw e;
        },
);
final downloadsProvider = Provider((ref) {
  final m = DownloadManager(
    ref.watch(dbProvider),
    ref.watch(dioProvider),
    () => ref.read(settingsProvider),
    ref.watch(notifierProvider),
  );
  ref.onDispose(m.dispose);
  return m;
});

final unreadProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(dbProvider);
  return db
      .customSelect('SELECT COUNT(*) AS n FROM notifications WHERE read = 0', readsFrom: {db.notifications})
      .watchSingle()
      .map((r) => r.read<int>('n'));
});
final genresProvider = StreamProvider.autoDispose((ref) => ref.watch(worksProvider).watchGenres());

/// Меняется при любом изменении данных, от которых зависят карточки и подборки.
final dataVersionProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(dbProvider);
  var n = 0;
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.works,
          db.videos,
          db.libraryEntries,
          db.localMedia,
          db.channels,
          db.playbackProgress,
        ]),
      )
      .map((_) => ++n);
});

final backupProvider = Provider(
  (ref) => BackupService(ref.watch(dbProvider), downloads: ref.read(downloadsProvider).targetDir),
);

/// Почему каналы не отвечают: последняя настоящая причина, она переживает перезапуск.
final channelTroubleProvider = StreamProvider.autoDispose<String?>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.channels)
        ..where((t) => t.lastError.isNotNull())
        ..limit(1))
      .watch()
      .map((l) => l.firstOrNull?.lastError);
});
