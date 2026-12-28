import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import '../catalog/shikimori_api.dart';
import '../catalog/works_repository.dart' show NewEpisodes;

Map<String, String> get animeStatuses => {
  'watching': tr('Смотрю'),
  'planned': tr('В планах'),
  'watched': tr('Просмотрено'),
  'paused': tr('На паузе'),
  'dropped': tr('Брошено'),
};

/// Аниме на полке: список и счёт по сериям.
class AnimeLibrary {
  AnimeLibrary(this._db);
  final AppDatabase _db;

  Stream<List<AnimeEntry>> watch() =>
      (_db.select(_db.animeEntries)..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).watch();
  Stream<AnimeEntry?> entry(String id) =>
      (_db.select(_db.animeEntries)..where((t) => t.animeId.equals(id))).watchSingleOrNull();

  Future<AnimeEntry?> _get(String id) =>
      (_db.select(_db.animeEntries)..where((t) => t.animeId.equals(id))).getSingleOrNull();

  /// Добавляет аниме или меняет его список.
  Future<void> put(RemoteAnime a, String status) async {
    final old = await _get(a.id), total = a.episodes ?? (a.kind == 'movie' ? 1 : null);
    await _db
        .into(_db.animeEntries)
        .insertOnConflictUpdate(
          AnimeEntriesCompanion.insert(
            animeId: a.id,
            title: a.title,
            titleEn: Value(a.name),
            coverUrl: Value(a.posterUrl ?? a.coverUrl),
            status: Value(status),
            episode: Value(status == 'watched' ? total ?? old?.episode ?? 0 : old?.episode ?? 0),
            total: Value(total),
            aired: Value(a.aired),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  /// Отмечает серию просмотренной; последняя серия закрывает аниме.
  Future<void> setEpisode(String id, int n) async {
    final e = await _get(id);
    if (e == null || n < 0 || e.total != null && n > e.total!) return;
    final done = e.total != null && n == e.total;
    await (_db.update(_db.animeEntries)..where((t) => t.animeId.equals(id))).write(
      AnimeEntriesCompanion(
        episode: Value(n),
        status: Value(
          done
              ? 'watched'
              : (e.status == 'watched' || e.status == 'planned')
              ? 'watching'
              : e.status,
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> remove(String id) => (_db.delete(_db.animeEntries)..where((t) => t.animeId.equals(id))).go();
  Future<void> restore(AnimeEntry e) => _db.into(_db.animeEntries).insertOnConflictUpdate(e);

  /// Проверяет не чаще раза в 12 часов, вышли ли новые серии у того, что смотрят или собираются.
  Future<List<NewEpisodes>> refresh(ShikimoriApi api) async {
    final old = DateTime.now().subtract(const Duration(hours: 12));
    final list =
        await (_db.select(_db.animeEntries)
              ..where((t) => t.status.isIn(['watching', 'planned']) & t.checkedAt.isSmallerThanValue(old))
              ..orderBy([(t) => OrderingTerm.asc(t.checkedAt)])
              ..limit(20))
            .get();
    final out = <NewEpisodes>[];
    for (final e in list) {
      final a = (await api.anime(e.animeId))?.anime;
      if (a == null) continue;
      await (_db.update(_db.animeEntries)..where((t) => t.animeId.equals(e.animeId))).write(
        AnimeEntriesCompanion(
          aired: Value(a.aired),
          total: Value(a.episodes ?? e.total),
          checkedAt: Value(DateTime.now()),
        ),
      );
      if (e.aired != null && (a.aired ?? 0) > e.aired!) {
        out.add((animeId: e.animeId, title: e.name, aired: a.aired!, finished: a.status == 'released'));
      }
    }
    return out;
  }
}

final animeLibraryProvider = Provider((ref) => AnimeLibrary(ref.watch(dbProvider)));
final animeEntriesProvider = StreamProvider.autoDispose((ref) => ref.watch(animeLibraryProvider).watch());
final animeEntryProvider = StreamProvider.autoDispose.family<AnimeEntry?, String>(
  (ref, id) => ref.watch(animeLibraryProvider).entry(id),
);

/// Список и счётчик серий на странице аниме.
class AnimeShelf extends ConsumerWidget {
  const AnimeShelf(this.a, {super.key});
  final RemoteAnime a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(animeEntryProvider(a.id)).value, lib = ref.read(animeLibraryProvider);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MenuAnchor(
          builder: (_, c, _) => OutlinedButton.icon(
            onPressed: () => c.isOpen ? c.close() : c.open(),
            icon: Icon(e == null ? Icons.add_rounded : Icons.check_rounded),
            label: Text(e == null ? tr('На полку') : animeStatuses[e.status] ?? e.status),
          ),
          menuChildren: [
            for (final s in animeStatuses.entries)
              MenuItemButton(onPressed: () => guard(context, () => lib.put(a, s.key)), child: Text(s.value)),
            if (e != null)
              MenuItemButton(
                onPressed: () async {
                  await lib.remove(a.id);
                  if (context.mounted) {
                    toast(context, tr('Убрано с полки.'), undo: () => lib.restore(e));
                  }
                },
                child: Text(tr('Убрать с полки')),
              ),
          ],
        ),
        if (e != null) ...[
          IconButton(
            tooltip: tr('На серию меньше'),
            icon: const Icon(Icons.remove_rounded),
            onPressed: e.episode > 0 ? () => lib.setEpisode(a.id, e.episode - 1) : null,
          ),
          Text(animeCount(e)),
          IconButton(
            tooltip: tr('Серия просмотрена'),
            icon: const Icon(Icons.add_rounded),
            onPressed: e.total == null || e.episode < e.total!
                ? () => lib.setEpisode(a.id, e.episode + 1)
                : null,
          ),
        ],
      ],
    );
  }
}

String animeCount(AnimeEntry e) => e.total == null
    ? tr('Просмотрено серий: {0}', [e.episode])
    : tr('Просмотрено серий: {0} из {1}', [e.episode, e.total]);

/// Аниме в разделе «Полка».
class AnimeShelfGrid extends ConsumerWidget {
  const AnimeShelfGrid(this.status, {super.key});
  final String? status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(animeEntriesProvider).value;
    if (all == null) return const SliverFillRemaining(child: Loading());
    final l = [
      for (final e in all)
        if (status == null || e.status == status) e,
    ];
    if (l.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.live_tv_outlined,
          title: all.isEmpty ? tr('Аниме пока нет') : tr('С таким фильтром ничего нет'),
          text: all.isEmpty ? tr('Откройте аниме и нажмите «На полку»: здесь появится счёт серий.') : null,
          action: all.isEmpty ? tr('Открыть аниме') : null,
          onAction: all.isEmpty ? () => context.go('/anime') : null,
        ),
      );
    }
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(pagePadding(context), 12, pagePadding(context), 32),
      sliver: SliverGrid.builder(
        gridDelegate: workGrid(context),
        itemCount: l.length,
        itemBuilder: (_, i) {
          final e = l[i], fresh = (e.aired ?? 0) - e.episode;
          return PosterTile(
            title: e.name,
            cover: e.coverUrl,
            sub: '${animeStatuses[e.status] ?? e.status} · ${animeCount(e)}',
            subLines: 2,
            badge: e.status == 'watching' && fresh > 0
                ? Badge2(icon: Icons.fiber_new_rounded, text: tr('ещё {0}', [fresh]))
                : null,
            onTap: () => context.push('/anime/${e.animeId}'),
          );
        },
      ),
    );
  }
}
