import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../catalog/works_repository.dart';
import '../anime/anime_library.dart';
import 'library_repository.dart';
import '../../core/i18n.dart';

final collectionsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(libraryProvider).watchCollections(),
);

/// Записи полки вместе с карточками; [collection] — id коллекции или null для всей полки.
final libraryCardsProvider = StreamProvider.autoDispose.family<List<WorkCard>, int?>((ref, collection) {
  final db = ref.watch(dbProvider), repo = ref.watch(worksProvider);
  final Stream<List<int>> ids = collection == null
      ? db.select(db.libraryEntries).map((e) => e.workId).watch()
      : (db.select(
          db.collectionEntries,
        )..where((t) => t.collectionId.equals(collection))).map((e) => e.workId).watch();
  return ids.asyncMap(repo.byIds);
});

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String? status;
  bool favorite = false, anime = false;
  Collection? collection;
  String sort = 'updated';

  static Map<String, String> get _sorts => {
    'updated': tr('Недавние изменения'),
    'title': tr('По названию'),
    'rating': tr('По моей оценке'),
    'progress': tr('По прогрессу'),
    'new': tr('Есть новые главы'),
  };

  static double _done(LibraryEntry? e) =>
      [e?.chapterWatched ?? 0, e?.chapterRead ?? 0].reduce((a, b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context);
    final data = ref.watch(libraryCardsProvider(collection?.id));
    final collections = ref.watch(collectionsProvider).value ?? const <Collection>[];
    final all = data.value ?? const <WorkCard>[];
    final list = all
        .where(
          (c) =>
              (status == null || c.library?.status == status) &&
              (!favorite || (c.library?.favorite ?? false)),
        )
        .toList();
    int fresh(WorkCard c) => (c.maxDubbed ?? 0) > (c.library?.chapterWatched ?? 0) && c.dubs > 0 ? 1 : 0;
    list.sort(
      (a, b) => switch (sort) {
        'title' => a.work.name.toLowerCase().compareTo(b.work.name.toLowerCase()),
        'rating' => (b.library?.rating ?? 0).compareTo(a.library?.rating ?? 0),
        'progress' => _done(b.library).compareTo(_done(a.library)),
        'new' => fresh(b).compareTo(fresh(a)),
        _ => (b.library?.updatedAt ?? DateTime(0)).compareTo(a.library?.updatedAt ?? DateTime(0)),
      },
    );
    Widget chip(String label, bool on, void Function(bool) f) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        showCheckmark: false,
        selected: on,
        onSelected: (v) => setState(() => f(v)),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(collection?.name ?? tr('Полка')),
        leading: collection == null
            ? null
            : IconButton(
                tooltip: tr('Вся полка'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => collection = null),
              ),
        actions: [
          if (!anime && list.isNotEmpty)
            IconButton(
              tooltip: tr('Перенести несколько'),
              icon: const Icon(Icons.checklist_rounded),
              onPressed: () => _move(list),
            ),
          if (!anime)
            PopupMenuButton<String>(
              tooltip: tr('Сортировка'),
              icon: const Icon(Icons.swap_vert_rounded),
              initialValue: sort,
              onSelected: (v) => setState(() => sort = v),
              itemBuilder: (_) => [
                for (final e in _sorts.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
              ],
            ),
          if (collection != null)
            PopupMenuButton<String>(
              onSelected: (v) async {
                final c = collection!, lib = ref.read(libraryProvider);
                if (v == 'rename') {
                  final n = await askText(context, tr('Название коллекции'), initial: c.name);
                  if (n == null || n.isEmpty || !context.mounted) return;
                  final ok = await guard(context, () async {
                    await lib.renameCollection(c.id, n);
                    return true;
                  });
                  if (ok != null && mounted) setState(() => collection = c.copyWith(name: n));
                } else if (await confirm(
                  context,
                  tr('Удалить коллекцию «{0}»?', [c.name]),
                  tr('Произведения останутся на полке.'),
                  action: tr('Удалить'),
                )) {
                  await lib.deleteCollection(c.id);
                  setState(() => collection = null);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'rename', child: Text(tr('Переименовать'))),
                PopupMenuItem(value: 'delete', child: Text(tr('Удалить коллекцию'))),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          if (collection == null)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: p, vertical: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      direction: MediaQuery.textScalerOf(context).scale(1) > 1.2
                          ? Axis.vertical
                          : Axis.horizontal,
                      segments: [
                        ButtonSegment(value: false, label: Text(tr('Чтение и озвучки'))),
                        ButtonSegment(value: true, label: Text(tr('Аниме'))),
                      ],
                      selected: {anime},
                      onSelectionChanged: (v) => setState(() {
                        anime = v.first;
                        status = null;
                      }),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.bookmarks_outlined, size: 18),
                      label: Text(tr('Закладки')),
                      onPressed: () => context.push('/bookmarks'),
                    ),
                  ],
                ),
              ),
            ),
          if (collection == null && anime)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: p),
                child: Wrap(
                  runSpacing: 6,
                  children: [
                    for (final s in animeStatuses.entries)
                      chip(s.value, status == s.key, (v) => status = v ? s.key : null),
                  ],
                ),
              ),
            ),
          // На пустой полке отбирать нечего.
          if (collection == null && !anime && (all.isNotEmpty || collections.isNotEmpty)) ...[
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: p, vertical: 4),
                  children: [
                    chip(tr('Любимое'), favorite, (v) => favorite = v),
                    for (final s in libraryStatuses.entries)
                      if (status == s.key || all.any((c) => c.library?.status == s.key))
                        chip(
                          '${s.value} ${all.where((c) => c.library?.status == s.key).length}',
                          status == s.key,
                          (v) => status = v ? s.key : null,
                        ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: p, vertical: 6),
                  children: [
                    for (final c in collections)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.folder_outlined, size: 18),
                          label: Text(c.name),
                          onPressed: () => setState(() => collection = c),
                        ),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: Text(tr('Новая коллекция')),
                      onPressed: () async {
                        final n = await askText(
                          context,
                          tr('Новая коллекция'),
                          hint: tr('Название'),
                          action: tr('Создать'),
                        );
                        if (n != null && n.isNotEmpty && context.mounted) {
                          await guard(context, () => ref.read(libraryProvider).createCollection(n));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (anime)
            AnimeShelfGrid(status)
          else if (data.isLoading)
            const SliverFillRemaining(child: Loading())
          else if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: all.isEmpty
                  ? EmptyState(
                      icon: Icons.shelves,
                      title: collection == null ? tr('Полка пока пустая') : tr('В коллекции пусто'),
                      text: tr(
                        'Откройте произведение и добавьте его. Прогресс, оценки и заметки хранятся на устройстве.',
                      ),
                      action: tr('Открыть каталог'),
                      onAction: () => context.go('/catalog'),
                    )
                  : EmptyState(
                      icon: Icons.filter_alt_off_outlined,
                      title: tr('С таким фильтром ничего нет'),
                      action: tr('Показать всё'),
                      onAction: () => setState(() {
                        status = null;
                        favorite = false;
                      }),
                    ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(p, 12, p, 32),
              sliver: SliverGrid.builder(
                gridDelegate: workGrid(context),
                itemCount: list.length,
                itemBuilder: (_, i) => WorkTile(list[i], reason: _reason(list[i])),
              ),
            ),
        ],
      ),
    );
  }

  /// Переносит отмеченные произведения в другой список.
  Future<void> _move(List<WorkCard> list) async {
    final picked = <int>{};
    String to = 'planned';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(tr('Перенести несколько')),
          content: SizedBox(
            width: 460,
            height: 460,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: to,
                  decoration: InputDecoration(labelText: tr('В список')),
                  items: [
                    for (final e in libraryStatuses.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => to = v!,
                ),
                CheckboxListTile(
                  value: picked.length == list.length,
                  title: Text(tr('Отметить все')),
                  onChanged: (v) =>
                      set(() => v! ? picked.addAll([for (final x in list) x.work.id]) : picked.clear()),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) => CheckboxListTile(
                      value: picked.contains(list[i].work.id),
                      title: Text(list[i].work.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onChanged: (v) =>
                          set(() => v! ? picked.add(list[i].work.id) : picked.remove(list[i].work.id)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Отмена'))),
            FilledButton(
              onPressed: picked.isEmpty ? null : () => Navigator.pop(c, true),
              child: Text(tr('Перенести')),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final db = ref.read(dbProvider), before = {for (final x in list) x.work.id: x.library?.status};
    await (db.update(db.libraryEntries)..where((t) => t.workId.isIn(picked))).write(
      LibraryEntriesCompanion(status: Value(to), updatedAt: Value(DateTime.now())),
    );
    if (!mounted) return;
    toast(
      context,
      tr('Перенесено: {0}', [picked.length]),
      undo: () => db.transaction(() async {
        for (final id in picked) {
          final old = before[id];
          if (old == null) continue;
          await (db.update(
            db.libraryEntries,
          )..where((t) => t.workId.equals(id))).write(LibraryEntriesCompanion(status: Value(old)));
        }
      }),
    );
  }

  static String? _reason(WorkCard c) {
    final e = c.library;
    if (e == null) return null;
    return [
      libraryStatuses[e.status]!,
      if (e.chapterWatched != null) tr('слушаю {0}', [formatChapter(e.chapterWatched!)]),
      if (e.chapterRead != null) tr('читаю {0}', [formatChapter(e.chapterRead!)]),
      if (e.rating != null) tr('оценка {0}', [e.rating]),
    ].join(' · ');
  }
}
