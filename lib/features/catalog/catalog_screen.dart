import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../shared/widgets.dart';
import '../channels/channels_screen.dart';
import 'add_work.dart';
import 'remote_work.dart';
import 'works_repository.dart';
import '../../core/i18n.dart';

Map<String, String> get sortLabels => {
  'popularity': tr('По популярности'),
  'score': tr('По оценке'),
  'title': tr('По названию'),
  'updated': tr('По новым озвучкам'),
  'added': tr('По дате добавления'),
  'dubs': tr('По числу озвучек'),
  'chapters': tr('По числу глав'),
  'progress': tr('По моему прогрессу'),
};

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key, this.genre, this.sort, this.dubbed = false});
  final String? genre, sort;
  final bool dubbed;
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  static const _page = 60;
  late var filter = CatalogFilter(
    kinds: const {},
    genres: {?widget.genre},
    sort: sortLabels.containsKey(widget.sort) ? widget.sort! : 'popularity',
    hasDub: widget.dubbed,
  );
  var items = <WorkCard>[];
  int remotePage = 0, epoch = 0;
  bool loading = false, localEnd = false, remoteEnd = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _reset(filter);
  }

  void _reset(CatalogFilter f) {
    epoch++;
    filter = f;
    items = [];
    remotePage = 0;
    localEnd = remoteEnd = loading = false;
    error = null;
    _more();
  }

  /// Сначала локальные записи, затем следующая страница из сети.
  Future<void> _more() async {
    if (loading || (localEnd && remoteEnd)) return;
    final e = epoch, had = items.length;
    setState(() {
      loading = true;
      error = null;
    });
    final repo = ref.read(worksProvider);
    try {
      var next = await repo.query(filter, limit: _page, offset: items.length);
      if (e != epoch || !mounted) return;
      if (next.length < _page && !remoteEnd) {
        setState(() => items = _merge(items, next));
        final n = await repo.fetchPage(filter, ++remotePage);
        if (e != epoch || !mounted) return;
        remoteEnd = n == 0;
        // Новые записи могут встать в середину: перечитываем показанное.
        next = await repo.query(filter, limit: items.length + _page);
        if (e != epoch || !mounted) return;
        items = next;
        localEnd = remoteEnd;
      } else {
        items = _merge(items, next);
        localEnd = next.length < _page;
      }
    } catch (x) {
      if (e != epoch) return;
      error = errorText(x);
      remotePage = remotePage > 0 ? remotePage - 1 : 0;
      remoteEnd = localEnd = true;
    }
    if (!mounted) return;
    setState(() => loading = false);
    if (error == null && items.length > had) _fill();
  }

  /// Большое окно вмещает страницу целиком: прокрутки нет, поэтому догружаем сами.
  void _fill() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients && scroll.position.extentAfter < 900) _more();
  });

  final scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  static List<WorkCard> _merge(List<WorkCard> a, List<WorkCard> b) {
    final seen = {for (final x in a) x.work.id};
    return [...a, ...b.where((x) => seen.add(x.work.id))];
  }

  void _set(CatalogFilter f) => setState(() => _reset(f));

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Каталог')),
        actions: [
          IconButton(
            tooltip: tr('Поиск'),
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
          Badge(
            isLabelVisible: filter.activeCount > 0,
            label: Text('${filter.activeCount}'),
            offset: const Offset(-4, 4),
            child: IconButton(
              tooltip: tr('Фильтры'),
              icon: const Icon(Icons.tune_rounded),
              onPressed: () async {
                final f = await showModalBottomSheet<CatalogFilter>(
                  context: context,
                  isScrollControlled: true,
                  useRootNavigator: true,
                  builder: (_) => FilterSheet(filter),
                );
                if (f != null) _set(f);
              },
            ),
          ),
          PopupMenuButton<String>(
            tooltip: tr('Ещё'),
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (v) => v == '+' ? showAddWork(context) : _set(filter.copy(sort: v)),
            itemBuilder: (_) => [
              PopupMenuItem(value: '+', child: Text(tr('Добавить произведение'))),
              const PopupMenuDivider(),
              PopupMenuItem(enabled: false, child: Text(tr('Сортировка'))),
              for (final e in sortLabels.entries)
                CheckedPopupMenuItem(value: e.key, checked: e.key == filter.sort, child: Text(e.value)),
            ],
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: p, vertical: 6),
              children: [
                for (final k in const ['manhwa', 'manhua', 'manga', 'light_novel'])
                  _chip(kindLabels[k]!, filter.kinds.contains(k), () {
                    final s = {...filter.kinds};
                    s.contains(k) ? s.remove(k) : s.add(k);
                    _set(filter.copy(kinds: s));
                  }),
                _chip(tr('С озвучкой'), filter.hasDub, () => _set(filter.copy(hasDub: !filter.hasDub))),
                _chip(tr('С аниме'), filter.hasAnime, () => _set(filter.copy(hasAnime: !filter.hasAnime))),
                for (final g in filter.genres)
                  _chip(tr(g), true, () => _set(filter.copy(genres: {...filter.genres}..remove(g)))),
                for (final g in filter.excluded)
                  _chip(
                    tr('без: {0}', [tr(g)]),
                    true,
                    () => _set(filter.copy(excluded: {...filter.excluded}..remove(g))),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: items.isEmpty && !loading
          ? EmptyState(
              icon: error == null ? Icons.search_off_rounded : Icons.cloud_off_outlined,
              title: error == null ? tr('Ничего не нашлось') : tr('Каталог не загрузился'),
              text:
                  error ??
                  (filter.hasDub
                      ? tr('Озвучки появятся здесь, когда вы подпишетесь на каналы.')
                      : tr('Смягчите фильтры или найдите произведение по названию.')),
              action: error != null
                  ? tr('Повторить')
                  : filter.hasDub
                  ? tr('К каналам')
                  : tr('Сбросить фильтры'),
              onAction: () => error == null && filter.hasDub
                  ? context.go('/channels')
                  : _set(error != null ? filter : const CatalogFilter()),
            )
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 900) {
                  WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _more() : null);
                }
                return false;
              },
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(p, 10, p, 0),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.push('/advise'),
                            icon: const Icon(Icons.auto_awesome_rounded),
                            label: Text(tr('Подобрать для меня')),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(p, 12, p, 16),
                    sliver: SliverGrid.builder(
                      gridDelegate: workGrid(context),
                      itemCount: items.length,
                      itemBuilder: (_, i) => WorkTile(items[i]),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: loading
                          ? const SizedBox(height: 60, child: Loading())
                          : error != null
                          ? Column(
                              children: [
                                Text(tr('Показано сохранённое. {0}', [error]), textAlign: TextAlign.center),
                                TextButton(
                                  onPressed: () {
                                    remoteEnd = localEnd = false;
                                    _more();
                                  },
                                  child: Text(tr('Загрузить ещё')),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: FilterChip(label: Text(label), selected: on, showCheckmark: false, onSelected: (_) => tap()),
  );
}

extension on CatalogFilter {
  CatalogFilter copy({
    Set<String>? kinds,
    Set<String>? genres,
    Set<String>? excluded,
    bool? hasDub,
    bool? hasAnime,
    String? sort,
  }) => CatalogFilter(
    kinds: kinds ?? this.kinds,
    genres: genres ?? this.genres,
    excluded: excluded ?? this.excluded,
    hasDub: hasDub ?? this.hasDub,
    hasAnime: hasAnime ?? this.hasAnime,
    sort: sort ?? this.sort,
    yearFrom: yearFrom,
    yearTo: yearTo,
    status: status,
    channelId: channelId,
    language: language,
    sourceName: sourceName,
    hasNew: hasNew,
    hasLocal: hasLocal,
    minMinutes: minMinutes,
  );
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet(this.initial, {super.key});
  final CatalogFilter initial;
  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late var kinds = {...widget.initial.kinds};
  late var genres = {...widget.initial.genres};
  late var excluded = {...widget.initial.excluded};
  late var years = RangeValues(
    (widget.initial.yearFrom ?? _min).toDouble(),
    (widget.initial.yearTo ?? _max).toDouble(),
  );
  late String? status = widget.initial.status;
  late String? channel = widget.initial.channelId;
  late String? language = widget.initial.language;
  late String? source = widget.initial.sourceName;
  late int? minutes = widget.initial.minMinutes;
  late bool hasDub = widget.initial.hasDub,
      hasNew = widget.initial.hasNew,
      hasLocal = widget.initial.hasLocal;
  static const _min = 1980;
  static final _max = DateTime.now().year;

  CatalogFilter get _result => CatalogFilter(
    kinds: kinds,
    genres: genres,
    excluded: excluded,
    yearFrom: years.start.round() == _min ? null : years.start.round(),
    yearTo: years.end.round() == _max ? null : years.end.round(),
    status: status,
    channelId: channel,
    language: language,
    sourceName: source,
    hasDub: hasDub,
    hasAnime: widget.initial.hasAnime,
    hasNew: hasNew,
    hasLocal: hasLocal,
    minMinutes: minutes,
    sort: widget.initial.sort,
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final all = ref.watch(genresProvider).value ?? const [];
    final channels = ref.watch(channelListProvider('tracked')).value ?? const [];
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(s, style: t.textTheme.titleMedium),
    );
    Widget drop<T>(String label, T? value, Map<T, String> items, void Function(T?) set) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DropdownButtonFormField<T?>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          DropdownMenuItem(child: Text(tr('Не важно'))),
          for (final e in items.entries)
            DropdownMenuItem(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => setState(() => set(v)),
      ),
    );
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text(tr('Фильтры'), style: t.textTheme.titleLarge)),
                IconButton(
                  tooltip: tr('Закрыть'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                head(tr('Тип')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in kindLabels.entries)
                      FilterChip(
                        label: Text(e.value),
                        showCheckmark: false,
                        selected: kinds.contains(e.key),
                        onSelected: (v) => setState(() => v ? kinds.add(e.key) : kinds.remove(e.key)),
                      ),
                  ],
                ),
                head(tr('Жанры и теги')),
                Text(
                  tr('Нажмите один раз, чтобы искать с жанром, второй — чтобы исключить.'),
                  style: t.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                if (all.isEmpty) Text(tr('Список появится после первой загрузки каталога.')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in all)
                      FilterChip(
                        label: Text(
                          tr(g.name),
                          style: excluded.contains(g.name)
                              ? TextStyle(color: t.colorScheme.error, decoration: TextDecoration.lineThrough)
                              : null,
                        ),
                        showCheckmark: false,
                        selected: genres.contains(g.name),
                        onSelected: (_) => setState(() {
                          if (genres.remove(g.name)) {
                            excluded.add(g.name);
                          } else if (!excluded.remove(g.name)) {
                            genres.add(g.name);
                          }
                        }),
                      ),
                  ],
                ),
                head(tr('Год: {0}–{1}', [years.start.round(), years.end.round()])),
                RangeSlider(
                  values: years,
                  min: _min.toDouble(),
                  max: _max.toDouble(),
                  divisions: _max - _min,
                  onChanged: (v) => setState(() => years = v),
                ),
                drop(tr('Статус'), status, workStatusLabels, (v) => status = v),
                head(tr('Озвучка')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Есть озвучка')),
                  value: hasDub,
                  onChanged: (v) => setState(() => hasDub = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Есть главы, которых я не слышал')),
                  value: hasNew,
                  onChanged: (v) => setState(() => hasNew = v),
                ),
                drop(tr('Канал'), channel, {
                  for (final c in channels) c.channel.id: c.channel.title,
                }, (v) => channel = v),
                drop(tr('Язык озвучки'), language, {
                  'ru': tr('Русский'),
                  'en': tr('Английский'),
                }, (v) => language = v),
                drop(tr('Длительность видео'), minutes, {
                  30: tr('От 30 минут'),
                  60: tr('От часа'),
                  180: tr('От 3 часов'),
                  600: tr('От 10 часов'),
                }, (v) => minutes = v),
                head(tr('Чтение')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Есть файл на устройстве')),
                  value: hasLocal,
                  onChanged: (v) => setState(() => hasLocal = v),
                ),
                drop(tr('Где почитать'), source, {
                  for (final s in [
                    'Remanga',
                    'MangaLib',
                    'RanobeLib',
                    'ReadManga',
                    'Senkuro',
                    'MangaHub',
                    'РуРанобэ',
                    'WEBTOON',
                  ])
                    s: tr(s),
                }, (v) => source = v),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, CatalogFilter(sort: widget.initial.sort)),
                    child: Text(tr('Сбросить')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _result),
                    child: Text(tr('Показать')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
