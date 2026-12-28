import 'dart:math';

import 'package:drift/drift.dart';

import '../../app/settings.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';

class Recommendation {
  const Recommendation(this.workId, this.score, this.reasons);
  final int workId;
  final double score;
  final List<String> reasons;
  String get text => reasons.isEmpty
      ? tr('Похоже на вашу полку')
      : tr('Рекомендовано, потому что вам нравятся {0}', [
          _join([for (final g in reasons) tr(g)]),
        ]);
  static String _join(List<String> r) =>
      r.length == 1 ? r.first : tr('{0} и {1}', [r.sublist(0, r.length - 1).join(', '), r.last]);
}

/// Локальные рекомендации: профиль жанров по TF-IDF и взвешенное сходство Жаккара.
List<Recommendation> recommend({
  required Map<int, Set<String>> genres,
  required Map<int, double> liked,
  required Set<int> exclude,
  Set<String> excludedGenres = const {},
  Map<int, double> boost = const {},
  int limit = 20,
}) {
  final df = <String, int>{};
  for (final g in genres.values) {
    for (final x in g) {
      df[x] = (df[x] ?? 0) + 1;
    }
  }
  double idf(String g) => log((genres.length + 1) / ((df[g] ?? 0) + 1)) + 1;
  final profile = <String, double>{};
  for (final MapEntry(key: id, value: w) in liked.entries) {
    for (final g in genres[id] ?? const <String>{}) {
      profile[g] = (profile[g] ?? 0) + w * idf(g);
    }
  }
  profile.removeWhere((_, v) => v <= 0);
  if (profile.isEmpty) return const [];
  final norm = profile.values.reduce(max);
  final out = <Recommendation>[];
  for (final MapEntry(key: id, value: g) in genres.entries) {
    if (exclude.contains(id) || g.isEmpty || g.any(excludedGenres.contains)) continue;
    var inter = 0.0, union = 0.0;
    for (final x in {...g, ...profile.keys}) {
      final a = (profile[x] ?? 0) / norm, b = g.contains(x) ? 1.0 : 0.0;
      inter += min(a, b);
      union += max(a, b);
    }
    final s = inter / union + (boost[id] ?? 0);
    if (inter <= 0) continue;
    final why = g.where(profile.containsKey).toList()..sort((a, b) => profile[b]!.compareTo(profile[a]!));
    out.add(Recommendation(id, s, why.take(3).toList()));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out.take(limit).toList();
}

/// Что человек просил не показывать.
Future<({Set<int> hide, Set<int> unlike})> hiddenWorks(AppDatabase db) async {
  final l = await (db.select(db.subscriptions)..where((t) => t.kind.isIn(['hide', 'unlike']))).get();
  Set<int> of(String kind) => {
    for (final s in l)
      if (s.kind == kind) ?int.tryParse(s.target),
  };
  return (hide: of('hide'), unlike: of('unlike'));
}

Future<List<Recommendation>> loadRecommendations(AppDatabase db, AppSettings s, {int limit = 20}) async {
  if (!s.recommend) return const [];
  final since = DateTime.fromMillisecondsSinceEpoch(s.recommendationsSince);
  final liked = <int, double>{}, lib = await db.select(db.libraryEntries).get();
  for (final l in lib) {
    if (l.updatedAt.isBefore(since)) continue;
    var w = switch (l.status) {
      'watching' || 'reading' => 1.0,
      'watched' || 'read' => 1.2,
      'planned' => 0.5,
      'dropped' => -1.0,
      _ => 0.2,
    };
    if (l.favorite) w += 1.5;
    if (l.rating != null) w += (l.rating! - 6) / 3;
    liked[l.workId] = w;
  }
  final seen = await db
      .customSelect(
        "SELECT v.work_id AS w, SUM(h.seconds) AS s FROM watch_history h JOIN videos v ON 'yt:' || v.id = h.media_key "
        'WHERE v.work_id IS NOT NULL AND h.watched_at >= ? GROUP BY v.work_id',
        variables: [Variable.withDateTime(since)],
      )
      .get();
  for (final r in seen) {
    final id = r.read<int>('w');
    liked[id] = (liked[id] ?? 0) + min(r.read<int>('s') / 3600, 1.5);
  }
  final away = await hiddenWorks(db);
  // «Не похоже на моё» отталкивает от жанров этого произведения, «Скрыть» — только убирает его.
  for (final id in away.unlike) {
    liked[id] = -1;
  }
  final genres = <int, Set<String>>{};
  for (final r
      in await db
          .customSelect(
            'SELECT wg.work_id AS w, g.name AS g FROM work_genres wg JOIN genres g ON g.id = wg.genre_id',
          )
          .get()) {
    genres.putIfAbsent(r.read<int>('w'), () => {}).add(r.read<String>('g'));
  }
  // Приоритет произведениям, которые можно сразу слушать на нужном языке у любимых каналов.
  final boost = <int, double>{};
  for (final r
      in await db
          .customSelect(
            'SELECT v.work_id AS w, MAX(c.favorite) AS f, '
            "MAX(CASE WHEN v.language = ? THEN 1 ELSE 0 END) AS l FROM videos v JOIN channels c ON c.id = v.channel_id "
            'WHERE v.work_id IS NOT NULL AND v.removed = 0 GROUP BY v.work_id',
            variables: [Variable.withString(s.dubLanguage)],
          )
          .get()) {
    boost[r.read<int>('w')] = 0.05 + r.read<int>('l') * 0.1 + r.read<int>('f') * 0.1;
  }
  return recommend(
    genres: genres,
    liked: liked,
    exclude: {for (final l in lib) l.workId, ...liked.keys, ...away.hide},
    excludedGenres: s.excludedGenres.toSet(),
    boost: boost,
    limit: limit,
  );
}
