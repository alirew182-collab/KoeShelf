import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../app/settings.dart';
import '../chapters/chapters_repository.dart' show NewChapters;
import '../../core/database/database.dart';
import '../catalog/works_repository.dart';
import '../matching/matcher.dart';
import '../../core/i18n.dart';

/// Лента уведомлений в приложении и системные уведомления.
class NotificationService {
  NotificationService(this._db, this._settings);
  final AppDatabase _db;
  final AppSettings Function() _settings;
  FlutterLocalNotificationsPlugin? _plugin;

  /// Маршрут, который нужно открыть после нажатия на уведомление.
  void Function(String route)? onOpen;

  Future<void> init() async {
    if (!Platform.isAndroid && !Platform.isWindows) return;
    final p = FlutterLocalNotificationsPlugin();
    try {
      await p.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          windows: WindowsInitializationSettings(
            appName: 'KoeShelf',
            appUserModelId: 'app.koeshelf',
            guid: '7b0c3c0e-3f0a-4c55-9d53-6a1b7f5c2e91',
          ),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload case final String route when route.isNotEmpty) onOpen?.call(route);
        },
      );
      _plugin = p;
      if (Platform.isAndroid) {
        // Приложение было закрыто и открылось нажатием на уведомление.
        final d = await p.getNotificationAppLaunchDetails();
        final to = d?.didNotificationLaunchApp ?? false ? d?.notificationResponse?.payload : null;
        if (to != null && to.isNotEmpty) onOpen?.call(to);
      }
    } catch (_) {
      // Система не поддерживает уведомления: лента внутри приложения продолжит работать.
    }
  }

  Future<bool> requestPermission() async =>
      await _plugin
          ?.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission() ??
      true;

  static bool inQuietHours(int hour, int from, int to) =>
      from == to ? false : (from < to ? hour >= from && hour < to : hour >= from || hour < to);

  Future<void> _add(String key, String kind, String title, String body, String? route) => _db
      .into(_db.notifications)
      .insert(
        NotificationsCompanion.insert(
          dedupeKey: key,
          kind: kind,
          title: title,
          body: body,
          route: Value(route),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Записи старше месяца убираются сами.
  Future<void> clean() async {
    final old = DateTime.now().subtract(const Duration(days: 30));
    await (_db.delete(_db.notifications)..where((t) => t.createdAt.isSmallerThanValue(old))).go();
  }

  /// Создаёт записи о новых видео с учётом подписок и настроек.
  /// [only] — видео, которых раньше не было: повторно прочитанная лента новой их не делает.
  Future<void> publishNewVideos(Set<String> channels, {required DateTime since, Set<String>? only}) async {
    if (channels.isEmpty) return;
    final s = _settings();
    final rows =
        await (_db.select(_db.videos).join([
              innerJoin(_db.channels, _db.channels.id.equalsExp(_db.videos.channelId)),
              leftOuterJoin(_db.works, _db.works.id.equalsExp(_db.videos.workId)),
              leftOuterJoin(_db.libraryEntries, _db.libraryEntries.workId.equalsExp(_db.videos.workId)),
            ])..where(
              _db.videos.channelId.isIn(channels) &
                  _db.videos.fetchedAt.isBiggerOrEqualValue(since.subtract(const Duration(seconds: 1))) &
                  _db.videos.publishedAt.isBiggerThanValue(since.subtract(const Duration(days: 14))),
            ))
            .get();
    final subs = {for (final x in await _db.select(_db.subscriptions).get()) '${x.kind}:${x.target}'};
    for (final r in rows) {
      final v = r.readTable(_db.videos), c = r.readTable(_db.channels);
      final w = r.readTableOrNull(_db.works), l = r.readTableOrNull(_db.libraryEntries);
      if (s.dubLanguage != 'all' && v.language != s.dubLanguage) continue;
      if (only != null && !only.contains(v.id)) continue;
      if (v.type == 'review' || v.type == 'other') continue;
      var followed = w != null && (subs.contains('work:${w.id}') || (l?.favorite ?? false));
      if (w != null && !followed) {
        followed = subs.contains('kind:${w.kind}');
        if (!followed && subs.any((e) => e.startsWith('genre:'))) {
          final g = await _db
              .customSelect(
                'SELECT g.name FROM genres g JOIN work_genres wg ON wg.genre_id = g.id WHERE wg.work_id = ?',
                variables: [Variable.withInt(w.id)],
              )
              .get();
          followed = g.any((e) => subs.contains('genre:${e.read<String>('name')}'));
        }
      }
      final favorite = c.favorite || (l?.favorite ?? false);
      if (s.favoritesOnly ? !favorite : !(followed || c.notify)) continue;
      final ch = chapterLabel(v.chapterFrom, v.chapterTo);
      final range = (v.chapterTo ?? 0) - (v.chapterFrom ?? 0);
      final kind = w == null
          ? 'channel'
          : range >= 30
          ? 'compilation'
          : 'dub';
      await _add(
        'video:${v.id}',
        kind,
        w?.name ?? c.title,
        w == null
            ? v.title
            : '${kind == 'compilation' ? tr('Новый сборник') : tr('Новая озвучка')}'
                  '${ch.isEmpty ? '' : ' · $ch'} · ${c.title}',
        '/watch/${v.id}',
      );
    }
    await flush();
  }

  Future<void> publishEpisodes(List<NewEpisodes> list) async {
    for (final e in list) {
      await _add(
        'anime:${e.animeId}:${e.aired}',
        'anime',
        e.title,
        tr('Вышла серия {0}{1}', [e.aired, e.finished ? tr('. Сезон завершён') : '']),
        '/anime/${e.animeId}',
      );
    }
    if (list.isNotEmpty) await flush();
  }

  /// Новые главы произведений, за которыми следят.
  Future<void> publishChapters(List<NewChapters> list) async {
    for (final c in list) {
      await _add(
        'chapters:${c.workId}:${c.last}',
        'chapter',
        c.title,
        c.count == 1
            ? tr('Вышла глава {0}', [c.last])
            : tr('Новых глав: {0}, последняя — {1}', [c.count, c.last]),
        '/work/${c.workId}',
      );
    }
    if (list.isNotEmpty) await flush();
  }

  Future<void> publishError(String text) async {
    // Одна запись в день: новые числа обновляют её, а не добавляют ещё одну.
    final key = 'error:${DateTime.now().toIso8601String().substring(0, 10)}';
    await (_db.update(_db.notifications)..where((t) => t.dedupeKey.equals(key))).write(
      NotificationsCompanion(body: Value(text), createdAt: Value(DateTime.now())),
    );
    await _add(key, 'error', tr('Обновление не завершено'), text, null);
  }

  Future<void> publishDownload(int id, String title, {String? error}) async {
    await _add(
      'download:$id:${error ?? 'ok'}:${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
      'download',
      error == null ? tr('Загрузка завершена') : tr('Загрузка не удалась'),
      error == null ? title : '$title: $error',
      '/downloads',
    );
    await flush();
  }

  /// Показывает системные уведомления. В тихие часы записи ждут следующего вызова.
  Future<void> flush() async {
    final s = _settings();
    final p = _plugin;
    if (!s.notifications || p == null) return;
    if (s.quiet && inQuietHours(DateTime.now().hour, s.quietFrom, s.quietTo)) return;
    final list = await (_db.select(
      _db.notifications,
    )..where((t) => t.shown.equals(false) & t.read.equals(false) & t.kind.equals('error').not())).get();
    if (list.isEmpty) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'updates',
        tr('Новые озвучки'),
        channelDescription: tr('Новые главы, сборники и завершённые загрузки'),
        groupKey: 'app.koeshelf.updates',
      ),
      windows: WindowsNotificationDetails(),
    );
    if (s.digest || list.length > 4) {
      await p.show(
        id: 0,
        title: tr('Новых событий: {0}', [list.length]),
        body: list.take(4).map((e) => e.title).toSet().join(', '),
        notificationDetails: details,
        payload: '/notifications',
      );
    } else {
      for (final n in list) {
        await p.show(
          id: n.id,
          title: n.title,
          body: n.body,
          notificationDetails: details,
          payload: n.route ?? '/notifications',
        );
      }
    }
    await (_db.update(_db.notifications)..where((t) => t.id.isIn(list.map((e) => e.id)))).write(
      const NotificationsCompanion(shown: Value(true)),
    );
  }
}
