import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'engine.dart';
import 'source_filters.dart';
import 'tag_rules.dart';
import 'source_trouble.dart';

String mangaRoute(int work, String source) => '/manga/$work?source=$source';

/// Каталог одного источника: популярное, новое, поиск и его собственные фильтры.
/// С [work] экран выбирает, откуда читать это произведение.
class SourceScreen extends ConsumerStatefulWidget {
  const SourceScreen(this.id, {super.key, this.query = '', this.work, this.top = const []});
  final String id, query;
  final int? work;

  /// Что стоит над каталогом, когда он встроен в «Читать»: языки и выбор сайта. Тогда своей шапки у экрана нет.
  final List<Widget> top;
  @override
  ConsumerState<SourceScreen> createState() => _SourceScreenState();
}

class _SourceScreenState extends ConsumerState<SourceScreen> {
  late final _text = TextEditingController(text: widget.query);
  late var mode = widget.query.isEmpty ? ExtList.popular : ExtList.search;
  ExtSource? source;
  List<ExtFilter>? filters, clean;

  bool get inside => widget.top.isNotEmpty;
  int get used => (filters == null ? 0 : changedFilters(filters!)) + rules.count;

  /// Что убирает сама программа. Запоминается для каждого сайта.
  late var rules = TagRules.read(ref.read(settingsProvider).raw[TagRules.setting], widget.id);
  Future<void> _keep(TagRules r) {
    rules = r;
    final s = ref.read(settingsProvider);
    return ref
        .read(settingsProvider.notifier)
        .set(TagRules.setting, r.write(s.raw[TagRules.setting], widget.id));
  }

  /// Скрыто, не проверено (сайт не назвал жанры), пустых страниц подряд.
  int hidden = 0, unsure = 0, failed = 0, dry = 0;

  /// Карточек спрошено без прокрутки и отказов подряд: сайт не должен получать сотни запросов разом.
  int asks = 0, misses = 0;
  bool get blocked => misses > 7;

  /// На сайтах 18+ карточку сверяем до показа и без фильтров: запретное не должно мелькнуть даже обложкой.
  bool get strict => source?.adult == true;
  final _seen = <String>{};

  /// Адреса работ из исключённых разделов: их назвал сам сайт.
  final _out = <String>{};

  /// Много страниц, где почти всё исключено: дальше ищем только по просьбе.
  bool get paused => !end && (dry >= 4 || asks >= 120 || strict && blocked);

  /// Что ушло сайту и что осталось проверить самим.
  List<ExtFilter>? sent;
  late TagRules rest = rules;

  /// Слова, по которым показан список: набранное без «Найти» следующую страницу не меняет.
  String asked = '';

  /// Популярное и новое сайт отдаёт без фильтров и слов: не делаем вид, что они учтены.
  void _plain(ExtList m) {
    filters = null;
    _text.clear();
    _reset(m);
  }

  var items = <ExtManga>[];
  int page = 0, epoch = 0;
  bool loading = false, end = false, opening = false, asking = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  void _begin() {
    ref.read(extensionsProvider).load().then((_) {
      if (!mounted) return;
      setState(() => source = ref.read(extensionsProvider).source(widget.id));
      if (source == null) return;
      _reset();
      // Первая просьба лишь запускает загрузку жанров на стороне сайта: к нажатию «Фильтры» они уже будут.
      ref.read(extensionEngineProvider).filters(widget.id).ignore();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _reset([ExtList? m]) {
    epoch++;
    asked = _text.text.trim();
    final give = (m ?? mode) == ExtList.search && (filters ?? clean) != null
        ? rules.give(filters ?? clean!)
        : null;
    sent = give?.list;
    // Вместе со словами многие сайты свои фильтры не учитывают: проверяем сами.
    rest = asked.isEmpty ? give?.rest ?? rules : rules;
    setState(() {
      mode = m ?? mode;
      items = [];
      _seen.clear();
      _out.clear();
      _parts = null;
      page = hidden = unsure = failed = dry = asks = misses = 0;
      end = loading = false;
      error = null;
    });
    _more();
  }

  Future<void> _more() async {
    if (loading || end || paused) return;
    final e = epoch;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await ref
          .read(extensionsProvider)
          .list(widget.id, mode, page: page + 1, query: asked, filters: mode == ExtList.search ? sent : null);
      if (e != epoch || !mounted) return;
      final fresh = r.items.where((m) => _seen.add(m.url)).toList(), had = items.length;
      await _subtract(fresh);
      if (e != epoch || !mounted || !await _sift(fresh, e)) return;
      page++;
      dry = items.length > had ? 0 : dry + 1;
      // Источник, который повторяет последнюю страницу, иначе крутил бы её вечно.
      end = !r.more || fresh.isEmpty;
    } catch (x) {
      if (e != epoch || !mounted) return;
      error = x;
    }
    setState(() => loading = false);
    if (error == null && !end) _fill();
  }

  /// Разделы, которые сайт отдаёт честно. null — ещё не проверяли.
  Set<String>? _parts;

  /// Карточка не всегда называет свой раздел. Поэтому спрашиваем у сайта и сами исключённые разделы.
  Future<void> _subtract(List<ExtManga> fresh) async {
    final tags = (_parts ?? rules.tags.take(6)).toList(), n = page + 1, e = epoch, words = asked;
    if (tags.isEmpty || fresh.isEmpty || blocked) return;
    final repo = ref.read(extensionsProvider);
    Future<Set<String>?> urls(List<ExtFilter> f) async {
      asks++;
      try {
        final r = await repo
            .list(widget.id, ExtList.search, page: n, query: words, filters: f)
            .timeout(const Duration(seconds: 20));
        return {for (final m in r.items) m.url};
      } catch (_) {
        return null;
      }
    }

    try {
      final engine = ref.read(extensionEngineProvider);
      var base = clean ??= await engine.filters(widget.id);
      // Жанры приходят позже: первый ответ мог быть без них.
      if (tags.any((t) => TagRules.only(base, t) == null)) base = clean = await engine.filters(widget.id);
      final only = {for (final t in tags) t: ?TagRules.only(base, t)};
      if (only.isEmpty) return;
      final got = await Future.wait([
        // Обычный список рядом: сайт, который пункта не понял, пришлёт на просьбу почти то же самое.
        _parts == null ? urls([for (final f in base) copyFilter(f, clean: true)]) : Future.value(null),
        for (final f in only.values) urls(f),
      ]);
      if (e != epoch || !mounted) return;
      if (_parts == null) {
        final plain = got[0];
        if (plain == null) return;
        _parts = {
          for (final (i, t) in only.keys.indexed)
            if (got[i + 1] case final l?
                when l.where(plain.contains).length < .8 * max(l.length, plain.length))
              t,
        };
      }
      for (final (i, t) in only.keys.indexed) {
        if (_parts!.contains(t)) _out.addAll(got[i + 1] ?? const {});
      }
      // Сайт обещал исключить сам, а исключённое осталось: дальше проверяем всё.
      if (fresh.any((m) => _out.contains(m.url))) rest = rules;
    } catch (_) {
      // Останется проверка по карточкам.
    }
  }

  /// Показывает работы по мере проверки. false — список за это время сменили.
  Future<bool> _sift(List<ExtManga> l, int e) async {
    final engine = ref.read(extensionEngineProvider);
    for (var i = 0; i < l.length; i += 4) {
      // Не каждый сайт исключает честно: первые восемь работ сверяем всегда.
      final r = page == 0 && i < 8 ? rules : rest;
      final part = l.sublist(i, min(i + 4, l.length));
      // Жанры не нужны, если исключать нечего или всё ясно по названию.
      final ask = [
        for (final m in part)
          (!r.isEmpty || strict) &&
              !_out.contains(m.url) &&
              r.hides(m.title, null) != true &&
              (!blocked || TagMemory.has(m)),
      ];
      final known = [for (final m in part) TagMemory.has(m)];
      asks += part.indexed.where((x) => ask[x.$1] && !TagMemory.has(x.$2)).length;
      final genres = await Future.wait([
        for (final (k, m) in part.indexed)
          ask[k] ? TagMemory.of(engine, m) : Future<List<String>?>.value(m.genres.isEmpty ? null : m.genres),
      ]);
      if (e != epoch || !mounted) return false;
      final pass = <ExtManga>[];
      for (final (k, m) in part.indexed) {
        // Ответ из памяти не значит, что сайт снова отвечает.
        if (ask[k] && !known[k]) misses = genres[k] == null ? misses + 1 : 0;
        final no = _out.contains(m.url) ? true : r.hides(m.title, genres[k]);
        // Запретное скрываем молча и всегда: к выбору человека это не относится.
        if (TagRules().hides(m.title, genres[k]) == true) continue;
        if (no == true) {
          hidden++;
          rest = rules;
          continue;
        }
        if (strict && genres[k] == null) {
          failed++;
          continue;
        }
        pass.add(m);
        if (no == null && rest.hides(m.title, genres[k]) == null) genres[k] == null ? failed++ : unsure++;
      }
      setState(() => items = [...items, ...pass]);
    }
    return true;
  }

  /// Большое окно вмещает страницу целиком: прокрутки нет, поэтому догружаем сами.
  void _fill() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients && scroll.position.extentAfter < 900) _more();
  });

  final scroll = ScrollController();

  void _search() {
    // Если сайт умеет исключать сам, спрашиваем его: так быстрее, чем проверять каждую работу.
    final own = clean != null && rules.give(clean!).rest.count < rules.count;
    final any = _text.text.trim().isNotEmpty || filters != null || own;
    _reset(any ? ExtList.search : (mode == ExtList.latest ? mode : ExtList.popular));
  }

  Future<void> _filter() async {
    if (asking) return;
    setState(() => asking = true);
    clean ??= await guard(context, () => ref.read(extensionEngineProvider).filters(widget.id));
    if (!mounted) return;
    setState(() => asking = false);
    final base = clean;
    if (base == null) return;
    final f = await showSourceFilters(
      context,
      filters == null ? base : carryFilters(filters!, base).list,
      rules.copy(),
      reload: ({bool quiet = false}) async {
        Future<List<ExtFilter>> ask() => ref.read(extensionEngineProvider).filters(widget.id);
        final l = quiet
            ? await ask().then<List<ExtFilter>?>((l) => l, onError: (_) => null)
            : await guard(context, ask);
        if (l != null) clean = l;
        return l;
      },
    );
    if (f == null || !mounted) return;
    filters = changedFilters(f.filters) == 0 ? null : f.filters;
    await _keep(f.rules);
    if (mounted) _search();
  }

  Future<void> _open(ExtManga m) async {
    if (opening) return;
    setState(() => opening = true);
    final repo = ref.read(extensionsProvider), work = widget.work;
    final id = await guard(context, () async {
      // Список жанров не называл: проверяем до открытия.
      if (source?.adult == true || source?.mixed == true) {
        final g = await TagMemory.of(ref.read(extensionEngineProvider), m);
        if (TagRules().hides(m.title, g) == true) throw extError('never', '');
      }
      if (work == null) return repo.open(m);
      await repo.link(work, m);
      return work;
    });
    if (!mounted) return;
    setState(() => opening = false);
    if (id == null) return;
    work == null ? context.push(mangaRoute(id, m.source)) : context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), s = source;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Сайт'))),
        body: EmptyState(
          icon: Icons.extension_off_outlined,
          title: tr('Этот сайт не подключён'),
          action: tr('Подключить сайт'),
          onAction: () async {
            await context.push('/sources');
            if (mounted) _begin();
          },
        ),
      );
    }
    final body = _catalog(p, s);
    if (inside) return body;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.work == null ? s.name : tr('Выберите произведение')),
        actions: [
          IconButton(
            tooltip: tr('Вход и настройки сайта'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(sourceSettingsRoute(s)),
          ),
          const SizedBox(width: 8),
        ],
        bottom: opening
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: body,
    );
  }

  Widget _catalog(double p, ExtSource s) => NotificationListener<ScrollNotification>(
    onNotification: (n) {
      if (n is ScrollUpdateNotification && n.metrics.axis == Axis.vertical) asks = 0;
      if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 900 && error == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _more() : null);
      }
      return false;
    },
    child: CustomScrollView(
      controller: scroll,
      slivers: [
        for (final w in widget.top) SliverToBoxAdapter(child: w),
        if (inside && opening) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(p, 12, p, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _text,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: tr('Искать в «{0}»', [s.name]),
                    prefixIcon: const Icon(Icons.search_rounded),
                    // Крестик стирает только слова: у фильтров есть своя кнопка «Сбросить».
                    suffixIcon: ValueListenableBuilder(
                      valueListenable: _text,
                      builder: (_, v, _) => v.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: tr('Очистить'),
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _text.clear();
                                _search();
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: asking ? null : _filter,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(used == 0 ? tr('Фильтры') : tr('Фильтры: {0}', [used])),
                    ),
                    if (used > 0)
                      TextButton(
                        onPressed: () {
                          filters = null;
                          _keep(TagRules());
                          _search();
                        },
                        child: Text(tr('Сбросить')),
                      ),
                    if (inside)
                      IconButton(
                        tooltip: tr('Вход и настройки сайта'),
                        icon: const Icon(Icons.settings_outlined),
                        onPressed: () => context.push(sourceSettingsRoute(s)),
                      ),
                    ChoiceChip(
                      label: Text(tr('Популярное')),
                      selected: mode == ExtList.popular,
                      onSelected: (_) => _plain(ExtList.popular),
                    ),
                    if (s.latest)
                      ChoiceChip(
                        label: Text(tr('Новое')),
                        selected: mode == ExtList.latest,
                        onSelected: (_) => _plain(ExtList.latest),
                      ),
                    if (mode == ExtList.search)
                      ChoiceChip(label: Text(tr('Найденное')), selected: true, onSelected: (_) {}),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (hidden + unsure + failed > 0)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(p, 0, p, 12),
            sliver: SliverToBoxAdapter(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    [
                      if (hidden > 0) tr('Скрыто: {0}.', [hidden]),
                      if (failed > 0)
                        tr(
                          strict
                              ? 'Не удалось проверить, поэтому не показано: {0}.'
                              : 'Не удалось проверить, показано как есть: {0}.',
                          [failed],
                        ),
                      if (unsure > 0)
                        tr('Сайт не назвал жанры или тип, поэтому показано как есть: {0}.', [unsure]),
                    ].join(' '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (blocked) TextButton(onPressed: _reset, child: Text(tr('Повторить'))),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: p),
          sliver: SliverGrid.builder(
            gridDelegate: workGrid(context),
            itemCount: items.length,
            itemBuilder: (_, i) => PosterTile(
              title: items[i].title,
              cover: items[i].cover,
              sub: '',
              onTap: () => _open(items[i]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? SourceTrouble(error!, s, onRetry: _more, compact: items.isNotEmpty)
                : paused
                ? EmptyState(
                    icon: blocked ? Icons.cloud_off_outlined : Icons.filter_alt_off_outlined,
                    title: blocked
                        ? tr('Сайт перестал отвечать на проверку')
                        : dry >= 4 && hidden > 0
                        ? tr('Почти всё здесь скрыто вашими фильтрами')
                        : tr('Показать ещё?'),
                    text: blocked
                        ? tr('Непроверенное с сайтов 18+ мы не показываем. Подождите минуту и продолжите.')
                        : dry >= 4 && hidden > 0
                        ? tr('Просмотрено страниц: {0}. Можно искать дальше или исключить меньше.', [page])
                        : tr(
                            'Программа проверила много работ подряд и остановилась, чтобы не нагружать сайт.',
                          ),
                    action: tr('Искать дальше'),
                    onAction: () {
                      dry = asks = misses = 0;
                      _more();
                    },
                  )
                : items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: hidden > 0
                        ? tr('Всё найденное скрыто вашими фильтрами')
                        : failed > 0
                        ? tr('Не удалось проверить найденное')
                        : tr('Ничего не нашлось'),
                    text: hidden > 0
                        ? tr('Откройте «Фильтры» и уберите что-нибудь из исключённого.')
                        : failed > 0
                        ? tr('Сайт не ответил. Проверьте интернет и попробуйте ещё раз.')
                        : tr('Попробуйте название на другом языке или часть названия.'),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    ),
  );
}

/// Полоса найденного в источнике для общего поиска.
class SourceStrip extends ConsumerWidget {
  const SourceStrip(this.items, {super.key});
  final List<ExtManga> items;
  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    height: rowHeight(context, 262, 60),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
      itemCount: items.length.clamp(0, 20),
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (_, i) => SizedBox(
        width: 140,
        child: PosterTile(
          title: items[i].title,
          cover: items[i].cover,
          sub: '',
          onTap: () async {
            final id = await guard(context, () => ref.read(extensionsProvider).open(items[i]));
            if (id != null && context.mounted) unawaited(context.push(mangaRoute(id, items[i].source)));
          },
        ),
      ),
    ),
  );
}
