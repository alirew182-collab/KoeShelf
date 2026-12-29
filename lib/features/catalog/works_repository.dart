import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../../app/settings.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/text/normalize.dart';
import 'mangadex_api.dart';
import 'remote_work.dart';
import 'shikimori_api.dart';
import '../../core/i18n.dart';

typedef NewEpisodes = ({String animeId, String title, int aired, bool finished});

/// Карточка произведения для списков.
class WorkCard {
  const WorkCard(this.work, {this.dubs = 0, this.library, this.maxDubbed});
  final Work work;
  final int dubs;
  final double? maxDubbed;
  final LibraryEntry? library;
}

class CatalogFilter {
  const CatalogFilter({
    this.kinds = const {},
    this.genres = const {},
    this.excluded = const {},
    this.yearFrom,
    this.yearTo,
    this.status,
    this.channelId,
    this.language,
    this.sourceName,
    this.hasDub = false,
    this.hasNew = false,
    this.hasLocal = false,
    this.hasAnime = false,
    this.minMinutes,
    this.sort = 'popularity',
  });
  final Set<String> kinds, genres, excluded;
  final int? yearFrom, yearTo, minMinutes;
  final String? status, channelId, language, sourceName;
  final bool hasDub, hasNew, hasLocal, hasAnime;

  /// popularity, title, updated, added, dubs, chapters, progress, score.
  final String sort;

  int get activeCount =>
      kinds.length +
      genres.length +
      excluded.length +
      [yearFrom ?? yearTo, status, channelId, language, sourceName, minMinutes].nonNulls.length +
      [hasDub, hasNew, hasLocal, hasAnime].where((e) => e).length;

  /// Такой фильтр зависит только от локальных данных, сервер его не поймёт.
  bool get localOnly =>
      hasDub ||
      hasNew ||
      hasLocal ||
      hasAnime ||
      channelId != null ||
      language != null ||
      sourceName != null ||
      minMinutes != null;

  @override
  bool operator ==(Object other) => other is CatalogFilter && other._key == _key;
  @override
  int get hashCode => _key.hashCode;
  String get _key =>
      '$kinds$genres$excluded$yearFrom-$yearTo $status $channelId $language $sourceName '
      '$hasDub$hasNew$hasLocal$hasAnime$minMinutes$sort';
}

class WorksRepository {
  WorksRepository(this.db, this._shiki, this._mdx, this._settings);
  final AppDatabase db;
  final ShikimoriApi _shiki;
  final MangaDexApi _mdx;
  final AppSettings Function() _settings;

  /// Теги, которых нет в справочнике Shikimori, выводятся из русского описания и названия.
  static final _keywordTags = {
    'Мурим': RegExp('мурим|цзянху|улинь'),
    'Культивация': RegExp('культивац|культиватор|совершенствующ'),
    'Система': RegExp(r'систем[аыу]\s+(?:уровн|прокач|квест|задан|игрок)|окно статус|системн\S+ окн'),
    'Регрессия': RegExp('регресс|верну(?:лся|лась|ться) в прошл|назад во времени'),
    'Реинкарнация': RegExp('реинкарн|перерожд|переродил|перевоплоти'),
    'Попаданцы': RegExp('попаданц|попад(?:ает|ает в|ала) в (?:другой|иной|параллельный) мир|в другом мире'),
    'Прокачка': RegExp('прокач|поднятие уровн|повы(?:сить|шать|шение) уров'),
    'Подземелья': RegExp('подземель|данж'),
    'Академия': RegExp('академи'),
    'ЛитРПГ': RegExp('литрпг|игров(?:ой|ая|ую) систем|внутри игры|мир[а-я]* игры'),
    'Магия': RegExp(r'(?<!\S)маги(?:я|и|ю|ей|ческ)|волшебств'),
  };
  static Set<String> deriveTags(String text) {
    final t = text.toLowerCase().replaceAll('ё', 'е');
    return {
      for (final e in _keywordTags.entries)
        if (e.value.hasMatch(t)) e.key,
    };
  }

  /// Сохраняет произведение и связанные данные. Правки пользователя не трогает.
  Future<int> upsert(RemoteWork r) => db.transaction(() async {
    final ids = {r.source: r.externalId, if (r.malId != null && r.malId != '0') 'mal': r.malId!};
    int? id;
    for (final e in ids.entries) {
      id ??= (await (db.select(
        db.workExternalIds,
      )..where((t) => t.source.equals(e.key) & t.externalId.equals(e.value))).getSingleOrNull())?.workId;
    }
    Value<T> v<T>(T? x) => x == null ? const Value.absent() : Value(x);
    final row = WorksCompanion(
      title: Value(r.title),
      titleRu: v(r.titleRu),
      titleEn: v(r.titleEn),
      titleOriginal: v(r.titleOriginal),
      kind: Value(r.kind),
      status: v(r.status),
      year: v(r.year),
      author: v(r.author),
      artist: v(r.artist),
      coverUrl: v(r.coverUrl),
      description: v(r.description),
      descriptionEn: v(r.descriptionEn),
      score: v(r.score),
      chapters: v(r.chapters),
      popularityRank: v(r.popularityRank),
      source: Value(r.source),
      updatedAt: Value(DateTime.now()),
    );
    if (id == null) {
      id = await db.into(db.works).insert(row);
    } else {
      final old = await (db.select(db.works)..where((t) => t.id.equals(id!))).getSingle();
      // Запасной каталог не перезаписывает данные основного.
      if (!(old.source == 'shikimori' && r.source != 'shikimori')) {
        await (db.update(db.works)..where((t) => t.id.equals(id!))).write(row);
      }
    }
    for (final e in ids.entries) {
      await db
          .into(db.workExternalIds)
          .insert(
            WorkExternalIdsCompanion.insert(source: e.key, externalId: e.value, workId: id),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final (t, lang) in [
      (r.title, 'ru'),
      (r.titleRu, 'ru'),
      (r.titleEn, 'en'),
      (r.titleOriginal, 'orig'),
      for (final s in r.synonyms) (s, hasCyrillic(s) ? 'ru' : 'en'),
    ]) {
      if (t != null) await addTitle(id, t, lang: lang);
    }
    final genres = {
      for (final g in r.genres) g.name: (g.kind, g.shikimoriId),
      for (final t in deriveTags('${r.title} ${r.description ?? ''}')) t: ('tag', null),
    };
    for (final MapEntry(key: name, value: (kind, sid)) in genres.entries) {
      final gid = await _genre(name, kind, sid);
      await db
          .into(db.workGenres)
          .insert(
            WorkGenresCompanion.insert(workId: id, genreId: gid),
            mode: InsertMode.insertOrIgnore,
          );
    }
    for (final a in r.anime) {
      await db
          .into(db.workAnime)
          .insertOnConflictUpdate(
            WorkAnimeCompanion.insert(
              workId: id,
              animeId: a.id,
              title: a.title,
              titleEn: Value(a.name),
              kind: Value(a.kind),
              status: Value(a.status),
              episodes: Value(a.episodes),
              episodesAired: Value(a.aired),
              nextEpisodeAt: Value(a.nextAt),
              year: Value(a.year),
              coverUrl: Value(a.coverUrl),
            ),
          );
    }
    for (final l in r.links) {
      await db
          .into(db.readingSources)
          .insert(
            ReadingSourcesCompanion.insert(
              workId: id,
              name: l.name,
              url: l.url,
              language: Value(l.language),
              type: l.type,
            ),
            onConflict: DoUpdate(
              (_) => ReadingSourcesCompanion(checkedAt: Value(DateTime.now())),
              target: [db.readingSources.workId, db.readingSources.url],
            ),
          );
    }
    return id;
  });

  Future<int> _genre(String name, String kind, String? sid) async {
    final g = await (db.select(db.genres)..where((t) => t.name.equals(name))).getSingleOrNull();
    if (g != null) {
      if (g.shikimoriId == null && sid != null) {
        await (db.update(
          db.genres,
        )..where((t) => t.id.equals(g.id))).write(GenresCompanion(shikimoriId: Value(sid)));
      }
      return g.id;
    }
    return db
        .into(db.genres)
        .insert(GenresCompanion.insert(name: name, kind: Value(kind), shikimoriId: Value(sid)));
  }

  Future<void> addTitle(int workId, String title, {String? lang, bool byUser = false}) async {
    final n = normalize(title);
    if (n.isEmpty) return;
    await db
        .into(db.workTitles)
        .insert(
          WorkTitlesCompanion.insert(
            workId: workId,
            value: title.trim(),
            norm: n,
            lang: Value(lang ?? (hasCyrillic(title) ? 'ru' : 'en')),
            byUser: Value(byUser),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Ручное добавление, работает без интернета.
  /// Карточка озвучки, которой нет в каталогах: название и превью берутся из видео.
  Future<int> addFromVideo(Video v, String title) async {
    final raw = v.title.toLowerCase();
    final id = await addManual(
      title: tidyTitle(title),
      kind: raw.contains('ранобэ') || raw.contains('ранобе') || raw.contains('новелл')
          ? 'light_novel'
          : raw.contains('маньхуа')
          ? 'manhua'
          : raw.contains('манхв')
          ? 'manhwa'
          : 'manga',
    );
    await (db.update(db.works)..where((t) => t.id.equals(id))).write(
      WorksCompanion(source: const Value('video'), coverUrl: Value(v.thumbnailUrl)),
    );
    return id;
  }

  Future<int> addManual({
    required String title,
    required String kind,
    String? altTitle,
    String? description,
    Iterable<String> genres = const [],
  }) async {
    final id = await db
        .into(db.works)
        .insert(
          WorksCompanion.insert(
            title: title.trim(),
            titleRu: Value(hasCyrillic(title) ? title.trim() : null),
            kind: Value(kind),
            description: Value(description),
          ),
        );
    await addTitle(id, title, byUser: true);
    if (altTitle != null && altTitle.trim().isNotEmpty) await addTitle(id, altTitle, byUser: true);
    for (final g in genres) {
      await db
          .into(db.workGenres)
          .insert(WorkGenresCompanion.insert(workId: id, genreId: await _genre(g, 'tag', null)));
    }
    return id;
  }

  // ---------- Каталог ----------

  /// Загружает страницу каталога из сети и сохраняет её. Возвращает число полученных записей.
  Future<int> fetchPage(CatalogFilter f, int page) async {
    if (f.localOnly) return 0;
    Future<List<String>> sids(Set<String> names) async => [
      for (final g in await (db.select(db.genres)..where((t) => t.name.isIn(names))).get()) ?g.shikimoriId,
    ];
    final g = await sids(f.genres);
    if (g.length < f.genres.length) return 0; // Тег есть только локально.
    final list = await _shiki.browse(
      page: page,
      order: switch (f.sort) {
        'title' => 'name',
        'score' => 'ranked',
        'added' => 'id_desc',
        _ => 'popularity',
      },
      kind: f.kinds.isEmpty ? null : f.kinds.join(','),
      status: f.status,
      season: f.yearFrom == null && f.yearTo == null
          ? null
          : '${f.yearFrom ?? 1950}_${f.yearTo ?? DateTime.now().year}',
      genres: g,
      excluded: await sids(f.excluded),
    );
    for (final w in list) {
      await upsert(w);
    }
    return list.length;
  }

  static const _cardSql = '''
SELECT w.*, 
 (SELECT COUNT(*) FROM videos v WHERE v.work_id = w.id AND v.removed = 0) AS dubs,
 (SELECT MAX(v.chapter_to) FROM videos v WHERE v.work_id = w.id AND v.removed = 0) AS max_dubbed
FROM works w LEFT JOIN library_entries l ON l.work_id = w.id''';

  Future<List<WorkCard>> _cards(String tail, List<Variable> vars) async {
    final rows = await db.customSelect('$_cardSql $tail', variables: vars).get();
    final ids = [for (final r in rows) r.read<int>('id')];
    final lib = {
      for (final l in await (db.select(db.libraryEntries)..where((t) => t.workId.isIn(ids))).get())
        l.workId: l,
    };
    return [
      for (final r in rows)
        WorkCard(
          db.works.map(r.data),
          dubs: r.read<int>('dubs'),
          maxDubbed: r.readNullable<double>('max_dubbed'),
          library: lib[r.read<int>('id')],
        ),
    ];
  }

  Future<List<WorkCard>> query(CatalogFilter f, {int limit = 60, int offset = 0}) {
    final w = <String>[], v = <Variable>[];
    String marks(Iterable<String> xs) {
      v.addAll(xs.map(Variable.withString));
      return List.filled(xs.length, '?').join(',');
    }

    // Манга с подключённых сайтов живёт в «Читать» и в общий каталог не попадает.
    w.add("w.source NOT LIKE 'ext:%'");
    if (f.kinds.isNotEmpty) w.add('w.kind IN (${marks(f.kinds)})');
    for (final g in f.genres) {
      v.add(Variable.withString(g));
      w.add(
        'EXISTS(SELECT 1 FROM work_genres wg JOIN genres g ON g.id = wg.genre_id '
        'WHERE wg.work_id = w.id AND g.name = ?)',
      );
    }
    final ex = {...f.excluded, ..._settings().excludedGenres}.difference(f.genres);
    if (ex.isNotEmpty) {
      w.add(
        'NOT EXISTS(SELECT 1 FROM work_genres wg JOIN genres g ON g.id = wg.genre_id '
        'WHERE wg.work_id = w.id AND g.name IN (${marks(ex)}))',
      );
    }
    void cond(String sql, Object? x) {
      if (x == null) return;
      v.add(x is int ? Variable.withInt(x) : Variable.withString('$x'));
      w.add(sql);
    }

    cond('w.year >= ?', f.yearFrom);
    cond('w.year <= ?', f.yearTo);
    cond('w.status = ?', f.status);
    const vid = 'EXISTS(SELECT 1 FROM videos v WHERE v.work_id = w.id AND v.removed = 0';
    if (f.hasDub) w.add('$vid)');
    cond('$vid AND v.channel_id = ?)', f.channelId);
    cond('$vid AND v.language = ?)', f.language);
    cond('$vid AND v.duration_sec >= ?)', f.minMinutes == null ? null : f.minMinutes! * 60);
    cond('EXISTS(SELECT 1 FROM reading_sources s WHERE s.work_id = w.id AND s.name = ?)', f.sourceName);
    if (f.hasAnime) w.add('EXISTS(SELECT 1 FROM work_anime a WHERE a.work_id = w.id)');
    if (f.hasLocal) w.add('EXISTS(SELECT 1 FROM local_media m WHERE m.work_id = w.id)');
    if (f.hasNew) w.add('$vid AND v.chapter_to > COALESCE(l.chapter_watched, 0))');
    final order = switch (f.sort) {
      'title' => 'w.title COLLATE NOCASE',
      'updated' => '(SELECT MAX(v.published_at) FROM videos v WHERE v.work_id = w.id) DESC NULLS LAST, w.updated_at DESC',
      'added' => 'w.added_at DESC, w.id DESC',
      'dubs' => 'dubs DESC, w.title',
      'chapters' => 'COALESCE(w.chapters, max_dubbed) DESC NULLS LAST',
      'progress' => 'MAX(COALESCE(l.chapter_watched,0), COALESCE(l.chapter_read,0)) DESC, w.title',
      'score' => 'w.score DESC NULLS LAST',
      _ => 'w.popularity_rank ASC NULLS LAST, w.score DESC NULLS LAST',
    };
    return _cards(
      '${w.isEmpty ? '' : 'WHERE ${w.join(' AND ')}'} ORDER BY $order LIMIT $limit OFFSET $offset',
      v,
    );
  }

  Future<List<WorkCard>> byIds(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final c = await _cards('WHERE w.id IN (${ids.join(',')})', const []);
    final pos = {for (final (i, id) in ids.indexed) id: i};
    return c..sort((a, b) => pos[a.work.id]!.compareTo(pos[b.work.id]!));
  }

  /// Похожие по жанрам.
  Future<List<WorkCard>> similar(int id) async {
    final rows = await db
        .customSelect(
          // Жаккар по жанрам: общие / (мои + его − общие).
          'SELECT o.work_id AS id, COUNT(*) * 1.0 / ((SELECT COUNT(*) FROM work_genres WHERE work_id = ?1) + '
          '(SELECT COUNT(*) FROM work_genres x WHERE x.work_id = o.work_id) - COUNT(*)) AS s '
          'FROM work_genres m JOIN work_genres o ON o.genre_id = m.genre_id AND o.work_id <> ?1 '
          'WHERE m.work_id = ?1 GROUP BY o.work_id HAVING COUNT(*) > 1 ORDER BY s DESC LIMIT 14',
          variables: [Variable.withInt(id)],
        )
        .get();
    return byIds([for (final r in rows) r.read<int>('id')]);
  }

  // ---------- Поиск ----------

  /// Локальный поиск: FTS5 по началу слов, затем нечёткое сравнение с опечатками и транслитом.
  Future<List<WorkCard>> searchLocal(String query, {int limit = 40}) async {
    final q = normalize(query);
    if (q.isEmpty) return const [];
    final score = <int, double>{};
    void put(int id, double s) {
      if (s > (score[id] ?? 0)) score[id] = s;
    }

    final fts = await db
        .customSelect(
          'SELECT t.work_id, t.norm FROM title_fts f JOIN work_titles t ON t.id = f.rowid '
          'WHERE title_fts MATCH ? LIMIT 300',
          variables: [Variable.withString(q.split(' ').map((w) => '"$w"*').join(' '))],
        )
        .get();
    for (final r in fts) {
      put(r.read<int>('work_id'), searchScore(q, r.read<String>('norm')));
    }
    if (score.length < 8 && q.length > 2) {
      final rows = await db.customSelect('SELECT work_id, norm FROM work_titles').get();
      final l = [for (final r in rows) (r.read<int>('work_id'), r.read<String>('norm'))];
      // Большую библиотеку перебирает другой поток: окно не замирает.
      for (final (id, s) in l.length < 2000 ? fuzzy(q, l) : await _apart(q, l)) {
        put(id, s);
      }
    }
    // Поиск по жанру и тегу.
    final tagged = await db
        .customSelect(
          'SELECT wg.work_id, g.name FROM genres g JOIN work_genres wg ON wg.genre_id = g.id LIMIT 20000',
        )
        .get();
    for (final r in tagged) {
      if (normalize(r.read<String>('name')) == q) put(r.read<int>('work_id'), 0.5);
    }
    final ids = score.keys.toList()..sort((a, b) => score[b]!.compareTo(score[a]!));
    return byIds(ids.take(limit).toList());
  }

  /// Поиск в сети; найденное сохраняется и становится доступно офлайн.
  Future<List<int>> searchOnline(String query, {CancelToken? cancel}) async {
    var list = await _shiki.search(query, cancel: cancel);
    if (list.isEmpty && _settings().mangadexFallback) {
      list = await _mdx.search(query, cancel: cancel);
    }
    return [for (final w in list) await upsert(w)];
  }

  /// Находит настоящее произведение по его названиям: сначала в базе, потом в сети.
  /// Не совпало название — возвращает null, похожее не подставляет.
  Future<int?> resolve(List<String> titles) async {
    Future<int?> local() async {
      for (final t in titles) {
        final rows = await db
            .customSelect(
              "SELECT DISTINCT t.work_id AS id FROM work_titles t JOIN works w ON w.id = t.work_id "
              "WHERE t.norm = ? AND w.source <> 'video'",
              variables: [Variable.withString(normalize(t))],
            )
            .get();
        if (rows.length == 1) return rows.first.read<int>('id');
      }
      return null;
    }

    final known = await local();
    if (known != null) return known;
    for (final t in titles.take(2)) {
      final ids = await searchOnline(t);
      if (ids.isEmpty) continue;
      final exact = await local();
      if (exact != null) return exact;
      // Небольшая разница в написании допустима, другое число в названии — нет.
      for (final id in ids) {
        final names = await (db.select(db.workTitles)..where((x) => x.workId.equals(id))).get();
        for (final a in titles.map(normalize)) {
          if (names.any((x) => sameNumbers(a, x.norm) && similarity(a, x.norm) >= 0.85)) return id;
        }
      }
    }
    return null;
  }

  /// Английское описание из MangaDex. Берётся только у того же произведения.
  Future<String?> englishDescription(Work w) async {
    final ext = {
      for (final e in await (db.select(db.workExternalIds)..where((t) => t.workId.equals(w.id))).get())
        e.source: e.externalId,
    };
    final mal = ext['mal'] ?? ext['shikimori'];
    for (final r in await _mdx.search(w.titleEn ?? w.title, limit: 10)) {
      if (r.externalId == ext['mangadex'] || mal != null && r.malId == mal) return r.descriptionEn;
    }
    return null;
  }

  /// Обновляет метаданные произведения.
  Future<void> refresh(int id) async {
    final ext = await (db.select(
      db.workExternalIds,
    )..where((t) => t.workId.equals(id) & t.source.equals('shikimori'))).getSingleOrNull();
    if (ext == null) throw AppError(tr('У произведения нет карточки в Shikimori.'));
    final r = await _shiki.byId(ext.externalId);
    if (r == null) throw AppError(tr('Карточка больше недоступна в Shikimori.'));
    await upsert(r);
  }

  /// Тихо обновляет открытую карточку, если данным больше суток.
  Future<void> refreshIfStale(int id) async {
    final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (w == null || w.source != 'shikimori') return;
    if (DateTime.now().difference(w.updatedAt) < const Duration(hours: 24)) return;
    await refresh(id);
  }

  /// Обновляет статусы и серии того, за чем следит пользователь. Возвращает вышедшие серии.
  Future<List<NewEpisodes>> refreshTracked() async {
    final rows = await db
        .customSelect(
          "SELECT e.external_id AS ext FROM works w JOIN work_external_ids e ON e.work_id = w.id AND e.source = 'shikimori' "
          'WHERE w.updated_at < ? AND ($_tracked '
          "OR EXISTS(SELECT 1 FROM work_anime a WHERE a.work_id = w.id AND a.status IN ('ongoing','anons'))) "
          'ORDER BY w.updated_at LIMIT 50',
          variables: [Variable.withDateTime(DateTime.now().subtract(const Duration(hours: 12)))],
        )
        .get();
    if (rows.isEmpty) return const [];
    final before = {for (final a in await db.select(db.workAnime).get()) a.animeId: a.episodesAired ?? 0};
    final ids = <int>[
      for (final w in await _shiki.byIds([for (final r in rows) r.read<String>('ext')])) await upsert(w),
    ];
    final followed = {
      for (final r in await db.customSelect('SELECT w.id FROM works w WHERE $_tracked').get())
        r.read<int>('id'),
    };
    final seen = <String>{};
    return [
      for (final a in await (db.select(db.workAnime)..where((t) => t.workId.isIn(ids))).get())
        if (followed.contains(a.workId) &&
            before.containsKey(a.animeId) &&
            (a.episodesAired ?? 0) > before[a.animeId]! &&
            seen.add(a.animeId))
          (
            animeId: a.animeId,
            title: isEn ? a.titleEn ?? a.title : a.title,
            aired: a.episodesAired!,
            finished: a.status == 'released',
          ),
    ];
  }

  static Future<List<(int, double)>> _apart(String q, List<(int, String)> l) =>
      Isolate.run(() => fuzzy(q, l));

  /// Похожие названия, с опечатками и транслитом.
  static List<(int, double)> fuzzy(String q, List<(int, String)> l) {
    final tq = transliterate(q), out = <(int, double)>[];
    for (final (id, n) in l) {
      var s = searchScore(q, n);
      if (s < 0.8) {
        final t = searchScore(tq, transliterate(n)) * 0.95;
        if (t > s) s = t;
      }
      if (s >= 0.55) out.add((id, s));
    }
    return out;
  }

  static const _tracked =
      '(EXISTS(SELECT 1 FROM library_entries l WHERE l.work_id = w.id) OR '
      "EXISTS(SELECT 1 FROM subscriptions s WHERE s.kind = 'work' AND s.target = CAST(w.id AS TEXT)))";

  Stream<List<Genre>> watchGenres() =>
      (db.select(db.genres)..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();

  Future<void> delete(int id) => (db.delete(db.works)..where((t) => t.id.equals(id))).go();

  Future<void> addSource(int workId, String name, String url) async {
    final u = Uri.tryParse(url.trim());
    if (u == null || !(u.isScheme('http') || u.isScheme('https')) || u.host.isEmpty) {
      throw AppError(tr('Нужна полная ссылка, начиная с https://'));
    }
    await db
        .into(db.readingSources)
        .insert(
          ReadingSourcesCompanion.insert(
            workId: workId,
            name: name.trim().isEmpty ? u.host : name.trim(),
            url: u.toString(),
            type: 'user',
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
