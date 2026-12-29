import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../home/home_screen.dart' show readChaptersProvider, readingNow, shelfMediaProvider;
import '../player/local_player.dart';
import '../player/resume.dart';
import '../sources/sources.dart';
import '../sources/web_reads.dart';
import '../youtube/video_tile.dart';
import '../../core/i18n.dart';
import '../chapters/chapters_repository.dart';

typedef HistoryRow = ({
  WatchHistoryData h,
  VideoItem? video,
  LocalMediaData? media,
  WebPlace? site,
  AnimeVideo? anime,
});

final historyProvider = StreamProvider.autoDispose<List<HistoryRow>>((ref) {
  final db = ref.watch(dbProvider);
  final q =
      db.select(db.watchHistory).join([
          leftOuterJoin(
            db.videos,
            (const Constant('yt:') + db.videos.id).equalsExp(db.watchHistory.mediaKey),
          ),
          leftOuterJoin(db.channels, db.channels.id.equalsExp(db.videos.channelId)),
          leftOuterJoin(db.works, db.works.id.equalsExp(db.videos.workId)),
          leftOuterJoin(
            db.playbackProgress,
            db.playbackProgress.mediaKey.equalsExp(db.watchHistory.mediaKey),
          ),
          leftOuterJoin(
            db.localMedia,
            (const Constant('file:') + db.localMedia.id.cast<String>()).equalsExp(db.watchHistory.mediaKey),
          ),
          leftOuterJoin(db.webPlaces, db.webPlaces.key.equalsExp(db.watchHistory.mediaKey)),
          leftOuterJoin(
            db.animeVideos,
            (const Constant('yt:') + db.animeVideos.videoId).equalsExp(db.watchHistory.mediaKey),
          ),
        ])
        ..orderBy([OrderingTerm.desc(db.watchHistory.watchedAt)])
        ..limit(400);
  return q.watch().map(
    (l) => [
      for (final r in l)
        (
          h: r.readTable(db.watchHistory),
          video: r.readTableOrNull(db.videos) == null
              ? null
              : VideoItem(
                  r.readTable(db.videos),
                  r.readTable(db.channels),
                  work: r.readTableOrNull(db.works),
                  progress: r.readTableOrNull(db.playbackProgress),
                ),
          media: r.readTableOrNull(db.localMedia),
          site: r.readTableOrNull(db.webPlaces),
          anime: r.readTableOrNull(db.animeVideos),
        ),
    ],
  );
});

class Stats {
  const Stats(
    this.seconds,
    this.videos,
    this.works,
    this.chapters,
    this.days,
    this.week,
    this.voices,
    this.genres,
    this.read,
    this.readWeek,
  );
  final int seconds, videos, works, chapters, days;

  /// Главы, дочитанные в приложении: всего и по дням за неделю.
  final int read;
  final List<int> readWeek;

  /// Секунды за последние семь дней, сегодня — последним.
  final List<int> week;
  final List<(String, int)> voices;
  final List<String> genres;
}

final statsProvider = FutureProvider.autoDispose<Stats>((ref) async {
  ref.watch(historyProvider);
  ref.watch(dataVersionProvider);
  final db = ref.watch(dbProvider);
  Future<int> n(String sql) async => (await db.customSelect(sql).getSingle()).read<int?>('n') ?? 0;
  final rows = await db.select(db.watchHistory).get();
  final now = DateTime.now(), today = DateTime(now.year, now.month, now.day);
  final week = List.filled(7, 0);
  final days = <DateTime>{};
  for (final r in rows) {
    final d = DateTime(r.watchedAt.year, r.watchedAt.month, r.watchedAt.day);
    days.add(d);
    final ago = today.difference(d).inHours ~/ 23;
    if (ago >= 0 && ago < 7) week[6 - ago] += r.seconds;
  }
  final voices = await db
      .customSelect(
        'SELECT c.title AS t, SUM(h.seconds) AS s FROM watch_history h JOIN videos v ON h.media_key = \'yt:\' || v.id '
        'JOIN channels c ON c.id = v.channel_id GROUP BY c.id HAVING s > 0 ORDER BY s DESC LIMIT 5',
      )
      .get();
  final genres = await db
      .customSelect(
        'SELECT g.name AS t FROM library_entries l JOIN work_genres w ON w.work_id = l.work_id '
        'JOIN genres g ON g.id = w.genre_id GROUP BY g.id ORDER BY COUNT(*) DESC LIMIT 5',
      )
      .get();
  final done = await (db.select(db.chapterProgress)..where((x) => x.finished.equals(true))).get();
  final readWeek = List.filled(7, 0);
  for (var ago = 0; ago < 7; ago++) {
    final key = ChaptersRepository.readDay(DateTime(now.year, now.month, now.day - ago));
    readWeek[6 - ago] = int.tryParse(await db.syncValue(key) ?? '') ?? 0;
  }
  return Stats(
    rows.fold(0, (a, b) => a + b.seconds),
    await n('SELECT COUNT(*) AS n FROM playback_progress WHERE finished = 1'),
    await n('SELECT COUNT(*) AS n FROM library_entries'),
    await n(
      'SELECT CAST(SUM(COALESCE(chapter_watched, 0) + COALESCE(chapter_read, 0)) AS INTEGER) AS n FROM library_entries',
    ),
    days.length,
    week,
    [for (final r in voices) (r.read<String>('t'), r.read<int>('s'))],
    [for (final r in genres) r.read<String>('t')],
    done.length,
    readWeek,
  );
});

/// Достижения считаются только по данным на устройстве.
List<(String, String, double)> achievements(Stats s) => [
  (tr('Первый час'), tr('Слушать час'), s.seconds / 3600),
  (tr('Марафон'), tr('Слушать 24 часа'), s.seconds / 86400),
  (tr('Неделя с озвучкой'), tr('Слушать в 7 разных дней'), s.days / 7),
  (tr('Коллекция'), tr('25 произведений на полке'), s.works / 25),
  (tr('Сотня глав'), tr('Пройти 100 глав'), s.chapters / 100),
  (tr('Тысяча глав'), tr('Пройти 1000 глав'), s.chapters / 1000),
  (tr('Досмотрено'), tr('50 видео до конца'), s.videos / 50),
];

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('История')),
        actions: [
          IconButton(
            tooltip: tr('Очистить историю'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              if (await confirm(
                    context,
                    tr('Очистить историю?'),
                    tr(
                      'Исчезнут список просмотров и статистика времени. Отметки глав и места остановки сохранятся.',
                    ),
                    action: tr('Очистить'),
                  ) &&
                  context.mounted) {
                await guard(context, ref.read(libraryProvider).clearHistory);
              }
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          // Крупным буквам тесно в трети экрана: вкладки прокручиваются, а не обрезаются.
          isScrollable: MediaQuery.textScalerOf(context).scale(10) > 13,
          tabs: [
            Tab(text: tr('Продолжить')),
            Tab(text: tr('Просмотры')),
            Tab(text: tr('Статистика')),
          ],
        ),
      ),
      body: const TabBarView(children: [_Continue(), _History(), _StatsView()]),
    ),
  );
}

class _Continue extends ConsumerWidget {
  const _Continue();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(resumeProvider).value;
    if (l == null) return const Loading();
    final chapters = ref.watch(readChaptersProvider).value ?? const [];
    final sites = ref.watch(webReadsProvider).value ?? const <WebRead>[];
    final files = [
      for (final (m, r)
          in ref.watch(shelfMediaProvider(true)).value ?? const <(LocalMediaData, ReadingProgressData?)>[])
        if (r != null) (m, r),
    ];
    // Всё, что читают: главы, книги и сайты вместе, последнее — первым.
    final read = <(DateTime, Widget)>[
      for (final (p, c, w) in chapters)
        (
          p.updatedAt,
          ListTile(
            leading: SizedBox(
              width: 40,
              height: 56,
              child: Cover(w.coverUrl, title: w.name, radius: 6, width: 80),
            ),
            title: Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(readingNow(ref, p, c).$1),
            onTap: () => context.push(readingNow(ref, p, c).$2),
          ),
        ),
      for (final (m, r) in files)
        (
          r.updatedAt,
          ListTile(
            leading: const SizedBox(width: 40, child: Icon(Icons.menu_book_rounded)),
            title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(tr('Свой файл')),
            onTap: () => openMedia(context, ref, m),
          ),
        ),
      for (final x in sites)
        (
          x.at,
          ListTile(
            leading: const SizedBox(width: 40, child: Icon(Icons.public_rounded)),
            title: Text(x.title.isEmpty ? x.host : x.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${x.host} · ${(x.part * 100).round()}%'),
            onTap: () => openWebRead(context, x),
          ),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    if (l.isEmpty && read.isEmpty) {
      return EmptyState(
        icon: Icons.play_circle_outline_rounded,
        title: tr('Нечего продолжать'),
        text: tr('Начатые главы, книги и видео появятся здесь с того места, где вы остановились.'),
      );
    }
    return CustomScrollView(
      slivers: [
        if (read.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(tr('Читаю'))),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: pagePadding(context) - 16),
            sliver: SliverList.builder(itemCount: read.length, itemBuilder: (_, i) => read[i].$2),
          ),
        ],
        if (l.isNotEmpty) ...[
          if (read.isNotEmpty) SliverToBoxAdapter(child: SectionHeader(tr('Смотрю и слушаю'))),
          SliverPadding(
            padding: EdgeInsets.all(pagePadding(context)),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 320,
                mainAxisExtent: rowHeight(context, 236, 60),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: l.length,
              itemBuilder: (_, i) => ResumeCard(l[i], key: ValueKey(l[i].key)),
            ),
          ),
        ],
      ],
    );
  }
}

class _History extends ConsumerWidget {
  const _History();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(historyProvider).value;
    if (all == null) return const Loading();
    final l = all
        .where((r) => r.video != null || r.media != null || r.site != null || r.anime != null)
        .toList();
    if (l.isEmpty) {
      return EmptyState(icon: Icons.history_rounded, title: tr('История пуста'));
    }
    String day(int i) => DateFormat('d MMMM y', lang).format(l[i].h.watchedAt);
    return ListView.builder(
      padding: EdgeInsets.all(pagePadding(context) - 8),
      itemCount: l.length,
      itemBuilder: (_, i) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (i == 0 || day(i) != day(i - 1))
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
              child: Text(day(i), style: Theme.of(context).textTheme.titleMedium),
            ),
          if (l[i].video case final VideoItem v)
            VideoRow(v, showWork: v.work != null)
          else if (l[i].anime case final AnimeVideo a)
            ListTile(
              leading: const Icon(Icons.live_tv_outlined),
              title: Text(a.title),
              subtitle: Text('${tr('Аниме')} · ${formatDuration(l[i].h.seconds)}'),
              onTap: () => context.push('/anime/${a.animeId}?play=${a.videoId}'),
            )
          else if (l[i].site case final WebPlace w)
            ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(w.title),
              subtitle: Text('${Uri.tryParse(w.url)?.host ?? ''} · ${formatDuration(l[i].h.seconds)}'),
              onTap: () => openSource(
                context,
                query: w.query,
                source: w.source,
                url: w.url,
                anime: w.animeId,
                work: w.workId,
              ),
            )
          else
            ListTile(
              leading: const Icon(Icons.headphones_outlined),
              title: Text(l[i].media!.title),
              subtitle: Text(formatDuration(l[i].h.seconds)),
              onTap: () => openMedia(context, ref, l[i].media!),
            ),
        ],
      ),
    );
  }
}

class _StatsView extends ConsumerWidget {
  const _StatsView();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(statsProvider).value, t = Theme.of(context);
    if (s == null) return const Loading();
    String hours(int sec) => sec < 3600
        ? tr('{0} мин', [sec ~/ 60])
        : tr('{0} ч', [(sec / 3600).toStringAsFixed(1).replaceAll('.', isEn ? '.' : ',')]);
    Widget number(String v, String label) => SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(v, style: t.textTheme.headlineMedium),
          Text(label, style: t.textTheme.bodySmall),
        ],
      ),
    );
    return ListView(
      padding: EdgeInsets.all(pagePadding(context)),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 20,
          children: [
            number(hours(s.seconds), tr('прослушано')),
            number('${s.videos}', tr('видео до конца')),
            number('${s.read}', tr('глав прочитано здесь')),
            number('${s.chapters}', tr('глав отмечено')),
            number('${s.works}', tr('на полке')),
          ],
        ),
        const SizedBox(height: 32),
        Text(tr('Последние семь дней'), style: t.textTheme.titleMedium),
        const SizedBox(height: 16),
        Text(tr('Чтение, главы'), style: t.textTheme.bodyMedium),
        const SizedBox(height: 8),
        if (s.readWeek.every((n) => n == 0))
          Text(tr('За неделю вы не дочитали ни одной главы.'))
        else
          _Week(s.readWeek, (n) => '$n'),
        const SizedBox(height: 20),
        Text(tr('Озвучки, время'), style: t.textTheme.bodyMedium),
        const SizedBox(height: 8),
        if (s.week.every((n) => n == 0))
          Text(tr('За неделю вы ничего не слушали.'))
        else
          _Week(s.week, hours),
        if (s.voices.isNotEmpty) ...[
          const SizedBox(height: 32),
          Text(tr('Кого слушаете чаще'), style: t.textTheme.titleMedium),
          for (final v in s.voices)
            ListTile(contentPadding: EdgeInsets.zero, title: Text(v.$1), trailing: Text(hours(v.$2))),
        ],
        if (s.genres.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(tr('Любимые жанры'), style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(s.genres.map(tr).join(', ')),
        ],
        const SizedBox(height: 32),
        Text(tr('Достижения'), style: t.textTheme.titleMedium),
        for (final a in achievements(s))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              a.$3 >= 1 ? Icons.emoji_events_rounded : Icons.emoji_events_outlined,
              color: a.$3 >= 1 ? t.colorScheme.primary : t.colorScheme.onSurfaceVariant,
            ),
            title: Text(a.$1),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.$2),
                if (a.$3 < 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(value: a.$3, minHeight: 4),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Столбики за семь дней, сегодня — последний.
class _Week extends StatelessWidget {
  const _Week(this.days, this.label);
  final List<int> days;
  final String Function(int) label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), now = DateTime.now(), max = days.reduce((a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, n) in days.indexed)
          Expanded(
            child: Column(
              children: [
                if (n > 0) Text(label(n), style: t.textTheme.bodySmall, maxLines: 1),
                const SizedBox(height: 4),
                Container(
                  height: 90 * n / max + 2,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: i == 6 ? t.colorScheme.primary : t.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat('E', lang).format(now.subtract(Duration(days: 6 - i))),
                  style: t.textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
