import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:drift/drift.dart';

import '../extensions/extensions_repository.dart' show safeExtCover, safeExtUrl;
import '../../core/network/safe_image.dart' show withoutSecrets;
import '../../core/app_dir.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/text/normalize.dart';
import '../../core/i18n.dart';
import '../studio/project.dart' show Dub, Studio;

enum ConflictPolicy { newest, keepMine, takeFile }

class BackupPreview {
  const BackupPreview(this.data, this.counts, this.newWorks, this.conflicts);
  final Map<String, dynamic> data;
  final Map<String, int> counts;
  final int newWorks, conflicts;
}

/// Экспорт и импорт пользовательских данных в JSON. Ключ API в файл не попадает.
class BackupService {
  BackupService(this._db, {this.downloads});
  final AppDatabase _db;

  /// Папка загрузок приложения: только в ней файлы из копии считаются скачанными.
  final Future<Directory> Function()? downloads;
  static const version = 2, _format = 'koeshelf-backup';
  static const _privateKeys = {
    'youtube_key',
    'ai_key',
    'turn_url',
    'device_en-ru',
    'device_ru-en',
    'translator',
    'pin',
    'pin_miss',
    'turn_user',
    'turn_pass',
    'call_ok',
    // «Доступ» зависит от сети и устройства, включает его только сам человек.
    'access_on',
    // Чужая копия не должна увести новые комнаты на чужой сервер.
    'room_server',
    'access_mode',
    'access_profile',
    'access_bridge',
    'access_site',
    'access_last',
    'ai_url',
    'ai_model',
    'download_dir',
    'onboarded',
    // Согласие даёт человек, а не чужой файл.
    'adult_ok',
    // По исключённым жанрам видно, что человек читает.
    'site_hide',
    'ai_on',
    'ai_text_ok',
    'reader_translate',
    'google_ok',
    // Без истории или с ней — решает хозяин этого устройства.
    'save_history',
    'safe_search',
    'anime_mild',
    'excluded_genres',
  };

  /// Таблицы, которых в копии нет намеренно: их данные приложение получит заново
  /// или они описывают файлы и загрузки только этого устройства.
  static const skipped = {
    'download_jobs',
    'notifications',
    'sync_state',
    'work_anime',
    'chapters',
    'web_history', //
  };

  /// Таблицы, строки которых переносятся как есть. Число — ссылка на произведение, её номер в копии свой.
  Map<String, TableInfo> get _plain => {
    for (final TableInfo t in [
      _db.animeVideos,
      _db.webPlaces,
      _db.bookmarks,
      _db.chapterProgress,
      _db.dubProjects,
      _db.watchHistory,
    ])
      t.actualTableName: t,
  };

  static bool _page(String url) => RegExp('^https?://', caseSensitive: false).hasMatch(url);

  static String? _date(DateTime? d) => d?.toUtc().toIso8601String();
  static DateTime? _parse(Object? s) => s == null ? null : DateTime.tryParse('$s')?.toLocal();

  Future<String> export({bool channelsOnly = false}) async {
    if (!channelsOnly) await Studio.adopt(_db);
    final channels = await (_db.select(
      _db.channels,
    )..where((t) => t.state.isIn(['tracked', 'ignored']))).get();
    final out = <String, dynamic>{
      'format': _format,
      'version': version,
      'createdAt': _date(DateTime.now()),
      'channels': [
        for (final c in channels)
          {
            'id': c.id,
            'title': c.title,
            'handle': c.handle,
            'language': c.language, //
            'state': c.state, 'favorite': c.favorite, 'notify': c.notify,
          },
      ],
    };
    if (channelsOnly) return const JsonEncoder.withIndent(' ').convert(out);

    final lib = await _db.select(_db.libraryEntries).get();
    final entries = await _db.select(_db.collectionEntries).get();
    final subs = await _db.select(_db.subscriptions).get();
    final corr = await _db.select(_db.matchCorrections).get();
    final manualVideos = await (_db.select(_db.videos)..where((t) => t.manual.equals(true))).get();
    final need = {
      for (final l in lib) l.workId,
      for (final e in entries) e.workId,
      for (final s in subs)
        if (const {'work', 'hide', 'unlike'}.contains(s.kind)) int.parse(s.target),
      for (final c in corr) ?c.workId,
      for (final v in manualVideos) ?v.workId,
      for (final x in await _db.select(_db.webPlaces).get()) ?x.workId,
      for (final x in await _db.select(_db.chapterProgress).get()) x.workId,
      for (final x in await _db.select(_db.dubProjects).get()) ?x.workId,
      for (final x in await _db.select(_db.localMedia).get()) ?x.workId,
    };
    final files = await _db.select(_db.localMedia).get();
    final pages = {for (final p in await _db.select(_db.readingProgress).get()) p.mediaId: p};
    final played = await _db.select(_db.playbackProgress).get();
    final works = await (_db.select(_db.works)..where((t) => t.id.isIn(need))).get();
    final titles = await (_db.select(_db.workTitles)..where((t) => t.workId.isIn(need))).get();
    final ext = await (_db.select(_db.workExternalIds)..where((t) => t.workId.isIn(need))).get();
    final sources = await (_db.select(
      _db.readingSources,
    )..where((t) => t.workId.isIn(need) & t.type.equals('user'))).get();
    final genres = await (_db.select(_db.workGenres).join([
      innerJoin(_db.genres, _db.genres.id.equalsExp(_db.workGenres.genreId)),
    ])..where(_db.workGenres.workId.isIn(need))).get();
    final cols = await _db.select(_db.collections).get();
    // Группы вместо перебора: на полке в пять тысяч произведений перебор останавливал окно на минуту.
    final titlesOf = _by(titles, (t) => t.workId),
        idsOf = _by(ext, (e) => e.workId),
        sourcesOf = _by(sources, (s) => s.workId),
        genresOf = _by(genres, (g) => g.readTable(_db.workGenres).workId),
        worksOf = _by(entries, (e) => e.collectionId),
        playedOf = {for (final p in played) p.mediaKey: p};
    out.addAll({
      'works': [
        for (final w in works)
          {
            'ref': w.id,
            'title': w.title,
            'titleRu': w.titleRu,
            'titleEn': w.titleEn, //
            'titleOriginal': w.titleOriginal,
            'kind': w.kind,
            'status': w.status,
            'year': w.year,
            'author': w.author, 'artist': w.artist, 'coverUrl': w.coverUrl,
            'description': w.description,
            'descriptionEn': w.descriptionEn,
            'chapters': w.chapters,
            'source': w.source,
            'titles': [
              for (final t in titlesOf[w.id] ?? const [])
                {'value': t.value, 'lang': t.lang, 'byUser': t.byUser},
            ],
            'ids': {for (final e in idsOf[w.id] ?? const []) e.source: e.externalId},
            'genres': [
              for (final g in genresOf[w.id] ?? const [])
                {'name': g.readTable(_db.genres).name, 'kind': g.readTable(_db.genres).kind},
            ],
            'sources': [
              for (final s in sourcesOf[w.id] ?? const []) {'name': s.name, 'url': s.url},
            ],
          },
      ],
      'library': [
        for (final l in lib)
          {
            'work': l.workId,
            'status': l.status,
            'favorite': l.favorite,
            'rating': l.rating, //
            'notes': l.notes,
            'notesSpoiler': l.notesSpoiler,
            'chapterRead': l.chapterRead,
            'chapterWatched': l.chapterWatched,
            'preferredChannelId': l.preferredChannelId,
            'addedAt': _date(l.addedAt), 'updatedAt': _date(l.updatedAt),
          },
      ],
      'collections': [
        for (final c in cols)
          {
            'name': c.name,
            'works': [for (final e in worksOf[c.id] ?? const []) e.workId],
          },
      ],
      'subscriptions': [
        for (final s in subs) {'kind': s.kind, 'target': s.target},
      ],
      'corrections': [
        for (final c in corr) {'norm': c.norm, 'work': c.workId},
      ],
      'anime': [
        for (final a in await _db.select(_db.animeEntries).get())
          {
            'id': a.animeId,
            'title': a.title,
            'titleEn': a.titleEn,
            'coverUrl': a.coverUrl, //
            'status': a.status,
            'episode': a.episode,
            'total': a.total,
            'updatedAt': a.updatedAt.toIso8601String(),
          },
      ],
      'progress': [
        for (final p in played)
          if (!p.mediaKey.startsWith('file:'))
            {
              'key': p.mediaKey,
              'position': p.positionSec,
              'duration': p.durationSec, //
              'finished': p.finished, 'updatedAt': _date(p.updatedAt),
            },
      ],
      // Свои файлы сами в копию не входят: сохраняются путь, привязка и место.
      'files': [
        for (final f in files)
          {
            'ref': f.id,
            'path': f.path,
            'title': f.title,
            'kind': f.kind,
            'size': f.sizeBytes,
            'work': f.workId, //
            'chapter': f.chapter, 'downloaded': f.downloaded,
            if (pages[f.id] case final ReadingProgressData r) ...{
              'page': [r.page, r.pageCount],
              'pageAt': _date(r.updatedAt),
            },
            if (playedOf['file:${f.id}'] case final PlaybackProgressData p) ...{
              'played': [p.positionSec, p.durationSec, p.finished ? 1 : 0],
              'playedAt': _date(p.updatedAt),
            },
          },
      ],
      'videos': [
        for (final v in manualVideos)
          {
            'id': v.id,
            'channel': v.channelId,
            'title': v.title,
            'work': v.workId,
            'from': v.chapterFrom, //
            'to': v.chapterTo,
            'type': v.type,
            'language': v.language,
            'season': v.season,
            'thumbnail': v.thumbnailUrl, 'duration': v.durationSec,
          },
      ],
      'videoChannels': [
        for (final c in await (_db.select(
          _db.channels,
        )..where((t) => t.id.isIn({for (final v in manualVideos) v.channelId}))).get())
          {'id': c.id, 'title': c.title},
      ],
      'tables': {
        for (final t in _plain.entries)
          t.key: [
            for (final r in await _db.customSelect('SELECT * FROM ${t.key}').get())
              // Ключ входа из адреса страницы в файл копии не попадает.
              if (r.data case {'kind': 'web', 'target': final String url})
                {...r.data, 'target': withoutSecrets(url)}
              else
                r.data,
          ],
      },
      'settings': {
        for (final s in await _db.select(_db.settingsTable).get())
          if (!_privateKeys.contains(s.key)) s.key: s.value,
      },
    });
    return _encode(out);
  }

  // Отдельная функция: вложенная потянула бы в изолят саму базу.
  static Future<String> _encode(Map<String, dynamic> out) =>
      Isolate.run(() => const JsonEncoder.withIndent(' ').convert(out));

  static Map<int, List<T>> _by<T>(List<T> l, int Function(T) id) {
    final m = <int, List<T>>{};
    for (final x in l) {
      (m[id(x)] ??= []).add(x);
    }
    return m;
  }

  static List<Map<String, dynamic>> _list(Map<String, dynamic> d, String k) =>
      (d[k] as List? ?? const []).cast<Map<String, dynamic>>();

  /// Разбирает файл и сообщает, что изменится. Базу не трогает.
  /// Копия раз в неделю рядом с базой; хранятся три последние.
  Future<File?> auto({DateTime? now}) async {
    final dir = await Directory(p.join((await appDataDir()).path, 'backups')).create(recursive: true);
    final all = await copies(), at = now ?? DateTime.now();
    if (all.isNotEmpty && at.difference(all.first.lastModifiedSync()) < const Duration(days: 7)) return null;
    if ((await _db.select(_db.libraryEntries).get()).isEmpty &&
        (await _db.select(_db.playbackProgress).get()).isEmpty &&
        (await _db.select(_db.dubProjects).get()).isEmpty &&
        (await _db.select(_db.bookmarks).get()).isEmpty &&
        (await _db.select(_db.chapterProgress).get()).isEmpty) {
      return null;
    }
    final f = File(p.join(dir.path, 'auto-${at.toIso8601String().substring(0, 10)}.json'));
    final part = File('${f.path}.part');
    await part.writeAsString(await export(), flush: true);
    await part.rename(f.path);
    for (final old in all.skip(2)) {
      await old.delete();
    }
    return f;
  }

  /// Автоматические копии, новые первыми.
  Future<List<File>> copies() async {
    final dir = Directory(p.join((await appDataDir()).path, 'backups'));
    if (!dir.existsSync()) return const [];
    return [
      for (final f in dir.listSync().whereType<File>())
        if (RegExp(r'^auto-\d{4}-\d\d-\d\d\.json$').hasMatch(p.basename(f.path))) f,
    ]..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
  }

  Future<BackupPreview> preview(String text) async {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw AppError(tr('Файл повреждён или это не резервная копия KoeShelf.'));
    }
    if (json is! Map<String, dynamic> || json['format'] != _format) {
      throw AppError(tr('Это не резервная копия KoeShelf.'));
    }
    final made = int.tryParse('${json['version'] ?? 0}');
    if (made == null) throw AppError(tr('Файл повреждён или это не резервная копия KoeShelf.'));
    if (made > version) {
      throw AppError(tr('Копия создана более новой версией KoeShelf. Обновите приложение.'));
    }
    try {
      var fresh = 0, conflicts = 0;
      final refs = <int, int?>{};
      for (final w in _list(json, 'works')) {
        final id = refs[w['ref'] as int] = await _find(w);
        if (id == null) fresh++;
      }
      final mine = {for (final l in await _db.select(_db.libraryEntries).get()) l.workId: l};
      for (final l in _list(json, 'library')) {
        final m = mine[refs[l['work']]];
        if (m != null && (m.status != l['status'] || m.rating != l['rating'] || m.notes != l['notes'])) {
          conflicts++;
        }
      }
      return BackupPreview(
        json,
        {
          for (final k in const [
            'works',
            'library',
            'collections',
            'channels',
            'subscriptions',
            'anime',
            'progress',
          ])
            if (_list(json, k).isNotEmpty) k: _list(json, k).length,
        },
        fresh,
        conflicts,
      );
    } on TypeError {
      throw AppError(tr('В файле ошибка: данные записаны не в том формате.'));
    }
  }

  Future<int?> _find(Map<String, dynamic> w) async {
    for (final e in (w['ids'] as Map<String, dynamic>? ?? const {}).entries) {
      final r = await (_db.select(
        _db.workExternalIds,
      )..where((t) => t.source.equals(e.key) & t.externalId.equals('${e.value}'))).getSingleOrNull();
      if (r != null) return r.workId;
    }
    if ((w['ids'] as Map?)?.isNotEmpty ?? false) return null;
    // Произведения, добавленные вручную, сверяем по названию и типу.
    final r = await _db
        .customSelect(
          'SELECT w.id FROM works w JOIN work_titles t ON t.work_id = w.id WHERE t.norm = ? AND w.kind = ? LIMIT 1',
          variables: [
            Variable.withString(normalize(w['title'] as String)),
            Variable.withString(w['kind'] as String),
          ],
        )
        .getSingleOrNull();
    return r?.read<int>('id');
  }

  /// Объединяет копию с текущими данными одной транзакцией: при ошибке ничего не меняется.
  Future<void> apply(
    BackupPreview b, {
    ConflictPolicy policy = ConflictPolicy.newest,
    bool settings = false,
  }) => _db.transaction(() async {
    final d = b.data;
    final refs = <int, int>{};
    // База отвечает без пауз: раз в двадцать записей отдаём ход окну, иначе оно замирает на секунды.
    var n = 0;
    Future<void> breathe() async {
      if (++n % 20 == 0) await Future<void>.delayed(Duration.zero);
    }

    for (final w in _list(d, 'works')) {
      await breathe();
      final id =
          await _find(w) ??
          await _db
              .into(_db.works)
              .insert(
                WorksCompanion.insert(
                  title: w['title'] as String,
                  titleRu: Value(w['titleRu'] as String?),
                  titleEn: Value(w['titleEn'] as String?),
                  titleOriginal: Value(w['titleOriginal'] as String?),
                  kind: Value(w['kind'] as String),
                  status: Value(w['status'] as String?),
                  year: Value(w['year'] as int?),
                  author: Value(w['author'] as String?),
                  artist: Value(w['artist'] as String?),
                  coverUrl: Value(safeExtCover(w['coverUrl'] as String?)),
                  description: Value(w['description'] as String?),
                  descriptionEn: Value(w['descriptionEn'] as String?),
                  chapters: Value(w['chapters'] as int?),
                  source: Value(w['source'] as String? ?? 'manual'),
                ),
              );
      refs[w['ref'] as int] = id;
      for (final t in _list(w, 'titles')) {
        await _db
            .into(_db.workTitles)
            .insert(
              WorkTitlesCompanion.insert(
                workId: id,
                value: t['value'] as String,
                norm: normalize(t['value'] as String),
                lang: Value(t['lang'] as String?),
                byUser: Value(t['byUser'] as bool? ?? false),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final e in (w['ids'] as Map<String, dynamic>? ?? const {}).entries) {
        if (e.key.startsWith('ext:') && !safeExtUrl('${e.value}')) continue;
        await _db
            .into(_db.workExternalIds)
            .insert(
              WorkExternalIdsCompanion.insert(source: e.key, externalId: '${e.value}', workId: id),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final g in _list(w, 'genres')) {
        await _db
            .into(_db.genres)
            .insert(
              GenresCompanion.insert(name: g['name'] as String, kind: Value(g['kind'] as String)),
              mode: InsertMode.insertOrIgnore,
            );
        final row = await (_db.select(
          _db.genres,
        )..where((t) => t.name.equals(g['name'] as String))).getSingle();
        await _db
            .into(_db.workGenres)
            .insert(
              WorkGenresCompanion.insert(workId: id, genreId: row.id),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final s in _list(w, 'sources')) {
        if (!_page('${s['url']}')) continue;
        await _db
            .into(_db.readingSources)
            .insert(
              ReadingSourcesCompanion.insert(
                workId: id,
                name: s['name'] as String,
                url: s['url'] as String,
                type: 'user',
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
    for (final l in _list(d, 'library')) {
      await breathe();
      final id = refs[l['work']];
      if (id == null) continue;
      final mine = await (_db.select(
        _db.libraryEntries,
      )..where((t) => t.workId.equals(id))).getSingleOrNull();
      final at = _parse(l['updatedAt']) ?? DateTime.now();
      if (mine != null &&
          (policy == ConflictPolicy.keepMine ||
              policy == ConflictPolicy.newest && !at.isAfter(mine.updatedAt))) {
        continue;
      }
      await _db
          .into(_db.libraryEntries)
          .insertOnConflictUpdate(
            LibraryEntriesCompanion.insert(
              workId: Value(id),
              status: Value(l['status'] as String),
              favorite: Value(l['favorite'] as bool? ?? false),
              rating: Value(l['rating'] as int?),
              notes: Value(l['notes'] as String?),
              notesSpoiler: Value(l['notesSpoiler'] as bool? ?? false),
              chapterRead: Value((l['chapterRead'] as num?)?.toDouble()),
              chapterWatched: Value((l['chapterWatched'] as num?)?.toDouble()),
              preferredChannelId: Value(l['preferredChannelId'] as String?),
              addedAt: Value(_parse(l['addedAt']) ?? at),
              updatedAt: Value(at),
            ),
          );
    }
    for (final c in _list(d, 'collections')) {
      final name = c['name'] as String;
      final old = await (_db.select(_db.collections)..where((t) => t.name.equals(name))).getSingleOrNull();
      final id = old?.id ?? await _db.into(_db.collections).insert(CollectionsCompanion.insert(name: name));
      for (final w in (c['works'] as List).cast<int>()) {
        if (refs[w] case final int work) {
          await _db
              .into(_db.collectionEntries)
              .insert(
                CollectionEntriesCompanion.insert(collectionId: id, workId: work),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }
    }
    for (final c in _list(d, 'channels')) {
      final state = c['state'] as String? ?? 'tracked';
      await _db
          .into(_db.channels)
          .insert(
            ChannelsCompanion.insert(
              id: c['id'] as String,
              title: c['title'] as String,
              handle: Value(c['handle'] as String?),
              language: Value(c['language'] as String? ?? 'ru'),
              state: Value(state),
              favorite: Value(c['favorite'] as bool? ?? false),
              notify: Value(c['notify'] as bool? ?? true),
            ),
            // Предложенный канал становится отслеживаемым; отслеживаемый не скрывается.
            onConflict: DoUpdate(
              (_) => ChannelsCompanion(state: Value(state)),
              where: (t) => t.state.equals('candidate') | t.state.equals('external'),
            ),
          );
    }
    for (final s in _list(d, 'subscriptions')) {
      final target = const {'work', 'hide', 'unlike'}.contains(s['kind'])
          ? refs[int.parse('${s['target']}')]?.toString()
          : s['target'];
      if (target == null) continue;
      await _db
          .into(_db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(kind: s['kind'] as String, target: target as String),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final c in _list(d, 'corrections')) {
      final work = c['work'] as int?;
      if (work != null && refs[work] == null) continue;
      await _db
          .into(_db.matchCorrections)
          .insert(
            MatchCorrectionsCompanion.insert(
              norm: c['norm'] as String,
              workId: Value(work == null ? null : refs[work]),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final a in _list(d, 'anime')) {
      final id = a['id'] as String, at = _parse(a['updatedAt']) ?? DateTime.now();
      final mine = await (_db.select(_db.animeEntries)..where((t) => t.animeId.equals(id))).getSingleOrNull();
      if (mine != null && !at.isAfter(mine.updatedAt)) continue;
      await _db
          .into(_db.animeEntries)
          .insertOnConflictUpdate(
            AnimeEntriesCompanion.insert(
              animeId: id,
              title: a['title'] as String,
              titleEn: Value(a['titleEn'] as String?),
              coverUrl: Value(a['coverUrl'] as String?),
              status: Value(a['status'] as String),
              episode: Value(a['episode'] as int? ?? 0),
              total: Value(a['total'] as int?),
              updatedAt: Value(at),
            ),
          );
    }
    for (final p in _list(d, 'progress')) {
      await breathe();
      final key = p['key'] as String;
      final at = _parse(p['updatedAt']) ?? DateTime.now();
      final mine = await (_db.select(
        _db.playbackProgress,
      )..where((t) => t.mediaKey.equals(key))).getSingleOrNull();
      if (mine != null && !at.isAfter(mine.updatedAt)) continue;
      await _db
          .into(_db.playbackProgress)
          .insertOnConflictUpdate(
            PlaybackProgressCompanion.insert(
              mediaKey: key,
              positionSec: p['position'] as int,
              durationSec: Value(p['duration'] as int?),
              finished: Value(p['finished'] as bool? ?? false),
              updatedAt: Value(at),
            ),
          );
    }
    for (final c in _list(d, 'videoChannels')) {
      await _db
          .into(_db.channels)
          .insert(
            ChannelsCompanion.insert(
              id: c['id'] as String,
              title: c['title'] as String,
              state: const Value('external'),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final v in _list(d, 'videos')) {
      await breathe();
      await _db
          .into(_db.videos)
          .insert(
            VideosCompanion.insert(
              id: v['id'] as String,
              channelId: v['channel'] as String,
              title: v['title'] as String,
              workId: Value(refs[v['work']]),
              chapterFrom: Value((v['from'] as num?)?.toDouble()),
              chapterTo: Value((v['to'] as num?)?.toDouble()),
              type: Value(v['type'] as String),
              language: Value(v['language'] as String),
              season: Value(v['season'] as int?),
              thumbnailUrl: Value(v['thumbnail'] as String?),
              durationSec: Value(v['duration'] as int?),
              manual: const Value(true),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    final media = <int, int>{}, home = (await downloads?.call())?.path;
    for (final f in _list(d, 'files')) {
      final path = f['path'] as String;
      // Сетевой путь заставил бы Windows представиться чужому компьютеру.
      if (path.replaceAll('/', r'\').startsWith(r'\\')) continue;
      // Файла на этом устройстве нет — запись о нём была бы пустой карточкой.
      // Файла нет — добавлять нечего. Но если он уже в списке (диск отключён), место переносим.
      if (!(f['kind'] == 'folder' ? Directory(path).existsSync() : File(path).existsSync()) &&
          await (_db.select(_db.localMedia)..where((t) => t.path.equals(path))).getSingleOrNull() == null) {
        continue;
      }
      await _db
          .into(_db.localMedia)
          .insert(
            LocalMediaCompanion.insert(
              path: path,
              title: f['title'] as String,
              kind: f['kind'] as String,
              sizeBytes: Value(f['size'] as int?),
              workId: Value(refs[f['work']]),
              chapter: Value((f['chapter'] as num?)?.toDouble()),
              // Скачанное можно удалить вместе с файлом, поэтому чужой копии в этом не верим.
              downloaded: Value(f['downloaded'] == true && home != null && p.isWithin(home, path)),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final m = await (_db.select(_db.localMedia)..where((t) => t.path.equals(path))).getSingle();
      if (f['ref'] case final int ref) media[ref] = m.id;
      // Место в файле: побеждает более позднее.
      bool newer(DateTime? mine, DateTime? its) => mine == null || its != null && its.isAfter(mine);
      if (f['page'] case [final int page, final int count]) {
        final at = _parse(f['pageAt']);
        final mine = await (_db.select(
          _db.readingProgress,
        )..where((t) => t.mediaId.equals(m.id))).getSingleOrNull();
        if (newer(mine?.updatedAt, at)) {
          await _db
              .into(_db.readingProgress)
              .insertOnConflictUpdate(
                ReadingProgressCompanion.insert(
                  mediaId: Value(m.id),
                  page: page,
                  pageCount: count,
                  updatedAt: Value.absentIfNull(at),
                ),
              );
        }
      }
      if (f['played'] case [final int pos, final int? dur, final int done]) {
        final at = _parse(f['playedAt']);
        final mine = await (_db.select(
          _db.playbackProgress,
        )..where((t) => t.mediaKey.equals('file:${m.id}'))).getSingleOrNull();
        if (newer(mine?.updatedAt, at)) {
          await _db
              .into(_db.playbackProgress)
              .insertOnConflictUpdate(
                PlaybackProgressCompanion.insert(
                  mediaKey: 'file:${m.id}',
                  positionSec: pos,
                  durationSec: Value(dur),
                  finished: Value(done == 1),
                  updatedAt: Value.absentIfNull(at),
                ),
              );
        }
      }
    }
    final tables = d['tables'] as Map<String, dynamic>? ?? const {};
    for (final MapEntry(key: name, value: table) in _plain.entries) {
      final cols = {for (final c in table.$columns) c.name};
      for (final row in _list(tables, name)) {
        await breathe();
        final work = row['work_id'] as int?;
        if (work != null && refs[work] == null) continue;
        // История и проекты нумеруются базой: свой номер им выдаст это устройство.
        final data = {
          for (final e in row.entries)
            if (cols.contains(e.key) && e.key != 'id') e.key: e.key == 'work_id' ? refs[work] : e.value,
        };
        // Чужая копия не должна подсунуть сетевую папку или файл с диска вместо страницы.
        final target = '${data[name == 'bookmarks' ? 'target' : 'url'] ?? ''}';
        if (name == 'web_places' && !_page(target) ||
            name == 'bookmarks' &&
                !_page(target) &&
                !RegExp(r"^/(read|chapter)/[\w%.:~!*'()-]+(\?p=\d+)?$").hasMatch(target)) {
          continue;
        }
        // Номера своих файлов на другом устройстве другие: чужой номер открыл бы не ту книгу.
        final link = switch (name) {
          'bookmarks' => ('target', RegExp(r'^/read/(\d+)(.*)$')),
          'watch_history' => ('media_key', RegExp(r'^file:(\d+)(.*)$')),
          _ => null,
        };
        if (link != null) {
          final m = link.$2.firstMatch('${data[link.$1]}');
          if (m != null) {
            final to = media[int.parse(m[1]!)];
            if (to == null) continue;
            data[link.$1] = name == 'bookmarks' ? '/read/$to${m[2]}' : 'file:$to';
          }
        }
        if (name == 'dub_projects') {
          // Проект проходит ту же проверку, что и чужой архив. Путь к видео указывает на диск, которого здесь нет.
          data['data'] = (Dub.parse('${data['data']}')..video = null).toJson();
        }
        if (name == 'chapter_progress') {
          final mine = await _db
              .customSelect(
                'SELECT updated_at FROM $name WHERE chapter_id = ?',
                variables: [Variable(data['chapter_id'] as String)],
              )
              .getSingleOrNull();
          final a = data['updated_at'], b = mine?.data['updated_at'];
          if (a is Comparable && b != null && a.compareTo(b) <= 0) continue;
          if (mine != null) {
            await _db.customStatement('DELETE FROM $name WHERE chapter_id = ?', [data['chapter_id']]);
          }
        }
        if (name == 'dub_projects') {
          // Проект мог сменить название: узнаём его по папке, иначе у двух проектов был бы один звук.
          final folder = Dub.parse('${data['data']}').folder;
          final all = await _db.select(_db.dubProjects).get();
          if (folder != null && all.any((x) => Dub.parse(x.data).folder == folder)) continue;
        }
        if (name == 'watch_history' || name == 'dub_projects') {
          // Повторное восстановление той же копии не должно удваивать записи.
          final (a, b) = name == 'watch_history' ? ('media_key', 'watched_at') : ('title', 'created_at');
          final same = await _db
              .customSelect(
                'SELECT 1 FROM $name WHERE $a = ? AND $b = ?',
                variables: [Variable(data[a] as String), Variable(data[b] as Object)],
              )
              .get();
          if (same.isNotEmpty) continue;
        }
        await _db.customInsert(
          'INSERT OR IGNORE INTO $name (${data.keys.join(', ')}) VALUES (${data.keys.map((_) => '?').join(', ')})',
          variables: [for (final v in data.values) Variable(v)],
          updates: {table},
        );
      }
    }
    if (settings) {
      for (final e in (d['settings'] as Map<String, dynamic>? ?? const {}).entries) {
        if (_privateKeys.contains(e.key)) continue;
        await _db
            .into(_db.settingsTable)
            .insertOnConflictUpdate(SettingsTableCompanion.insert(key: e.key, value: '${e.value}'));
      }
    }
  });
}
