import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import '../../core/text/normalize.dart';
import '../ai/ai_client.dart';
import '../catalog/works_repository.dart';
import 'matcher.dart';
import 'title_parser.dart';

/// Связывает видео с произведениями: правки пользователя → локальная база → Shikimori.
class MatchingService {
  MatchingService(this._db, this._works, [this._ai]);
  final AppDatabase _db;
  final WorksRepository _works;
  final AiClient? _ai;

  Future<TitleMatcher> _matcher() async => TitleMatcher([
    for (final r
        in await _db
            .customSelect(
              // Карточка из видео уступает настоящему произведению с тем же названием.
              "SELECT t.work_id, t.norm FROM work_titles t JOIN works w ON w.id = t.work_id WHERE w.source <> 'video' "
              "OR NOT EXISTS (SELECT 1 FROM work_titles o JOIN works x ON x.id = o.work_id "
              "WHERE o.norm = t.norm AND x.source <> 'video')",
            )
            .get())
      TitleRef(r.read<int>('work_id'), r.read<String>('norm')),
  ]);

  /// Видео, которые человек сам добавил как озвучку: разбор названия этого не отменяет.
  Set<String> _picked = const {};

  static bool _notDub(ParsedTitle p) => p.type == 'review' || p.type == 'other';

  /// Заполняет поля разбора у ещё не разобранных видео и сопоставляет их.
  /// [onlineLimit] ограничивает число запросов к каталогу за один проход.
  Future<int> run({int onlineLimit = 0, void Function(int done, int total)? onProgress}) async {
    final q = _db.select(_db.videos).join([
      innerJoin(_db.channels, _db.channels.id.equalsExp(_db.videos.channelId)),
    ])..where(_db.videos.manual.equals(false) & _db.videos.workId.isNull());
    final rows = await q.get();
    if (rows.isEmpty) return 0;
    _picked = {
      for (final r in await (_db.select(_db.syncState)..where((t) => t.key.like('picked:%'))).get())
        r.key.substring(7),
    };
    var matcher = await _matcher();
    final corrections = {for (final c in await _db.select(_db.matchCorrections).get()) c.norm: c.workId};
    var matched = 0;
    final unknown = <String, List<(Video, ParsedTitle)>>{};

    await _db.batch((b) {
      for (final r in rows) {
        final v = r.readTable(_db.videos);
        final p = parseTitle(
          v.title,
          description: v.description ?? '',
          channelTitle: r.readTable(_db.channels).title,
        );
        final key = normalize(p.title ?? '');
        if (corrections.containsKey(key)) {
          final id = corrections[key];
          if (id != null) matched++;
          b.update(
            _db.videos,
            _parsed(p, v, MatchResult(id ?? 0, id == null ? 0 : 1)),
            where: (t) => t.id.equals(v.id) & t.manual.equals(false),
          );
          continue;
        }
        final skip = _notDub(p) && !_picked.contains(v.id);
        final m = skip ? null : matcher.match(p.candidates);
        if (m?.auto ?? false) matched++;
        b.update(_db.videos, _parsed(p, v, m), where: (t) => t.id.equals(v.id) & t.manual.equals(false));
        if (!(m?.auto ?? false) && key.length > 4 && !skip) {
          unknown.putIfAbsent(key, () => []).add((v, p));
        }
      }
    });

    if (onlineLimit > 0 && (_ai?.ready ?? false)) {
      matched += await _askAi(unknown, onProgress);
      matcher = await _matcher();
    }

    // Неизвестные названия ищем в каталоге; неудачи помним 14 дней, чтобы не повторять запросы.
    var budget = onlineLimit, done = 0;
    final now = DateTime.now();
    // Сначала то, у чего видны главы и больше видео: там польза от запроса выше.
    int weight(List<(Video, ParsedTitle)> l) => l.length + (l.any((x) => x.$2.from != null) ? 1000 : 0);
    final queue = unknown.entries.toList()..sort((a, b) => weight(b.value).compareTo(weight(a.value)));
    for (final MapEntry(key: key, value: items) in queue) {
      if (budget <= 0) break;
      final seen = int.tryParse(await _db.syncValue('lookup:$key') ?? '');
      if (seen != null && now.millisecondsSinceEpoch - seen < const Duration(days: 14).inMilliseconds) {
        continue;
      }
      budget--;
      onProgress?.call(++done, unknown.length < onlineLimit ? unknown.length : onlineLimit);
      final ids = await _works.searchOnline(items.first.$2.title!);
      await _db.setSyncValue('lookup:$key', '${now.millisecondsSinceEpoch}');
      if (ids.isNotEmpty) matcher = await _matcher();
      // Каналы часто придумывают названия сами. Тогда серия получает свою карточку.
      final known = ids.isNotEmpty && items.any((x) => matcher.match(x.$2.candidates) != null);
      final (first, title) = items.first;
      final own = known || title.from == null ? null : await _works.addFromVideo(first, title.title!);
      for (final (v, p) in items) {
        final m = own != null ? MatchResult(own, 1) : matcher.match(p.candidates);
        if (m == null) continue;
        if (m.auto) matched++;
        await (_db.update(
          _db.videos,
        )..where((t) => t.id.equals(v.id) & t.manual.equals(false))).write(_parsed(p, v, m));
      }
    }
    return matched;
  }

  /// Спрашивает нейросеть о названиях, которых нет в базе, и сверяет её ответ с каталогом.
  /// Узнанное убирается из [unknown]. Сбой нейросети обычному поиску не мешает.
  Future<int> _askAi(
    Map<String, List<(Video, ParsedTitle)>> unknown,
    void Function(int done, int total)? onProgress,
  ) async {
    final asked = {
      for (final r in await (_db.select(_db.syncState)..where((t) => t.key.like('ai:%'))).get())
        r.key.substring(3),
    };
    // Карточки, созданные из названия видео, тоже стоит узнать по-настоящему.
    final cards = await _db
        .customSelect(
          "SELECT w.id AS id, MIN(v.title) AS t FROM works w JOIN videos v ON v.work_id = w.id "
          "WHERE w.source = 'video' AND v.manual = 0 GROUP BY w.id ORDER BY COUNT(*) DESC LIMIT 200",
        )
        .get();
    final queue = <(String key, String title, int? card)>[
      for (final e in unknown.entries)
        if (!asked.contains(e.key)) (e.key, e.value.first.$1.title, null),
      for (final r in cards)
        if (!asked.contains('card${r.read<int>('id')}'))
          ('card${r.read<int>('id')}', r.read<String>('t'), r.read<int>('id')),
    ].take(100).toList();
    var matched = 0, done = 0;
    for (var i = 0; i < queue.length; i += 25) {
      final part = queue.skip(i).take(25).toList();
      final Map<int, AiGuess> got;
      try {
        got = await _ai!.identify([for (final q in part) q.$2]);
      } catch (_) {
        return matched;
      }
      for (final (n, q) in part.indexed) {
        onProgress?.call(++done, queue.length);
        final g = got[n];
        MatchResult? m;
        if (g != null && g.sure >= 0.5) {
          try {
            m = await _verify(g);
          } catch (_) {
            // Каталог недоступен: спросим в другой раз.
            continue;
          }
        }
        await _db.setSyncValue('ai:${q.$1}', m == null ? '-' : '${m.workId}');
        if (m == null) continue;
        if (q.$3 case final int card) {
          if (m.auto) await merge(card, m.workId);
          continue;
        }
        for (final (v, p) in unknown[q.$1]!) {
          await (_db.update(
            _db.videos,
          )..where((t) => t.id.equals(v.id) & t.manual.equals(false))).write(_parsed(p, v, m));
        }
        if (m.auto) {
          matched += unknown[q.$1]!.length;
          // Новые серии с тем же названием узнаются без нейросети.
          await _db
              .into(_db.matchCorrections)
              .insertOnConflictUpdate(MatchCorrectionsCompanion.insert(norm: q.$1, workId: Value(m.workId)));
        }
        unknown.remove(q.$1);
      }
    }
    return matched;
  }

  /// Ищет названное нейросетью в базе и каталоге. Сомнительное остаётся предложением.
  Future<MatchResult?> _verify(AiGuess g) async {
    final id = await _works.resolve(g.titles);
    return id == null ? null : MatchResult(id, g.sure >= 0.95 ? 0.95 : autoThreshold - 0.02);
  }

  VideosCompanion _parsed(ParsedTitle p, Video v, MatchResult? m) => VideosCompanion(
    type: Value(_picked.contains(v.id) && _notDub(p) ? 'dub' : p.type),
    language: _picked.contains(v.id) ? const Value.absent() : Value(p.language),
    parsedTitle: Value(p.title),
    chapterFrom: Value(p.from),
    chapterTo: Value(p.to),
    season: Value(p.season),
    part: Value(p.part),
    workId: Value(m != null && m.auto ? m.workId : null),
    // Прежнее предложение (например, от нейросети) остаётся, пока не найдено лучшее.
    suggestedWorkId: m == null ? const Value.absent() : Value(m.suggest ? m.workId : null),
    confidence: m == null ? const Value.absent() : Value(m.confidence),
  );

  /// Правка пользователя. Запоминается и применяется к другим видео с тем же названием.
  /// То же, что [assign], но возвращает действие, которое вернёт всё как было.
  Future<Future<void> Function()> assignWithUndo(Video v, int? workId) async {
    final key = normalize(v.parsedTitle ?? '');
    final before =
        await (_db.select(_db.videos)..where(
              (t) =>
                  t.id.equals(v.id) |
                  (v.parsedTitle == null
                      ? const Constant(false)
                      : t.parsedTitle.equals(v.parsedTitle!) & t.manual.equals(false)),
            ))
            .get();
    final old = await (_db.select(_db.matchCorrections)..where((t) => t.norm.equals(key))).getSingleOrNull();
    await assign(v, workId);
    return () => _db.transaction(() async {
      for (final x in before) {
        await (_db.update(_db.videos)..where((t) => t.id.equals(x.id))).write(
          VideosCompanion(
            workId: Value(x.workId),
            suggestedWorkId: Value(x.suggestedWorkId),
            confidence: Value(x.confidence),
            manual: Value(x.manual),
          ),
        );
      }
      await (_db.delete(_db.matchCorrections)..where((t) => t.norm.equals(key))).go();
      if (old != null) await _db.into(_db.matchCorrections).insert(old);
    });
  }

  Future<void> assign(Video v, int? workId) => _db.transaction(() async {
    final key = normalize(v.parsedTitle ?? '');
    if (key.isNotEmpty) {
      await _db
          .into(_db.matchCorrections)
          .insertOnConflictUpdate(MatchCorrectionsCompanion.insert(norm: key, workId: Value(workId)));
      await (_db.update(
        _db.videos,
      )..where((t) => t.parsedTitle.equals(v.parsedTitle!) & t.manual.equals(false))).write(
        VideosCompanion(
          workId: Value(workId),
          suggestedWorkId: const Value(null),
          confidence: Value(workId == null ? 0 : 1),
        ),
      );
    }
    await (_db.update(_db.videos)..where((t) => t.id.equals(v.id))).write(
      VideosCompanion(
        workId: Value(workId),
        suggestedWorkId: const Value(null),
        confidence: Value(workId == null ? 0 : 1),
        manual: const Value(true),
      ),
    );
  });

  /// Переносит всё из карточки [from] в произведение [to] и удаляет карточку.
  Future<void> merge(int from, int to) => _db.transaction(() async {
    if (from == to) return;
    final keys =
        await (_db.selectOnly(_db.videos, distinct: true)
              ..addColumns([_db.videos.parsedTitle])
              ..where(_db.videos.workId.equals(from) & _db.videos.parsedTitle.isNotNull()))
            .map((r) => normalize(r.read(_db.videos.parsedTitle)!))
            .get();
    for (final k in keys.toSet()) {
      await _db
          .into(_db.matchCorrections)
          .insertOnConflictUpdate(MatchCorrectionsCompanion.insert(norm: k, workId: Value(to)));
    }
    await _joinEntries(from, to);
    for (final t in const [
      'web_places',
      'chapter_progress',
      'chapters',
      'dub_projects',
      'videos',
      'local_media',
      'download_jobs',
      'match_corrections',
      'library_entries', //
      'collection_entries', 'reading_sources',
    ]) {
      // Где запись у целевого произведения уже есть, остаётся она.
      await _db.customUpdate(
        'UPDATE OR IGNORE $t SET work_id = ? WHERE work_id = ?',
        variables: [Variable.withInt(to), Variable.withInt(from)],
        updates: _db.allTables.where((x) => x.actualTableName == t).toSet(),
      );
    }
    await _db.customUpdate(
      "UPDATE OR IGNORE subscriptions SET target = ? WHERE kind = 'work' AND target = ?",
      variables: [Variable.withString('$to'), Variable.withString('$from')],
      updates: {_db.subscriptions},
    );
    await (_db.delete(
      _db.subscriptions,
    )..where((s) => s.kind.equals('work') & s.target.equals('$from'))).go();
    await _works.delete(from);
  });

  /// Обе карточки на полке: из двух записей складывается одна, заметки сохраняются обе.
  Future<void> _joinEntries(int from, int to) async {
    Future<LibraryEntry?> entry(int id) =>
        (_db.select(_db.libraryEntries)..where((t) => t.workId.equals(id))).getSingleOrNull();
    final a = await entry(from), b = await entry(to);
    if (a == null || b == null) return;
    double? larger(double? x, double? y) => x == null ? y : (y == null || x > y ? x : y);
    final notes = {?b.notes, ?a.notes}.where((n) => n.trim().isNotEmpty).join('\n\n');
    await (_db.update(_db.libraryEntries)..where((t) => t.workId.equals(to))).write(
      LibraryEntriesCompanion(
        favorite: Value(a.favorite || b.favorite),
        rating: Value(b.rating ?? a.rating),
        notes: Value(notes.isEmpty ? null : notes),
        notesSpoiler: Value(a.notesSpoiler || b.notesSpoiler),
        chapterRead: Value(larger(a.chapterRead, b.chapterRead)),
        chapterWatched: Value(larger(a.chapterWatched, b.chapterWatched)),
        preferredChannelId: Value(b.preferredChannelId ?? a.preferredChannelId),
      ),
    );
  }

  /// Правка глав, языка и типа одного видео.
  Future<void> edit(
    Video v, {
    required double? from,
    required double? to,
    required String language,
    required String type,
  }) => (_db.update(_db.videos)..where((t) => t.id.equals(v.id))).write(
    VideosCompanion(
      chapterFrom: Value(from),
      chapterTo: Value(to ?? from),
      language: Value(language),
      type: Value(type),
      manual: const Value(true),
    ),
  );
}
