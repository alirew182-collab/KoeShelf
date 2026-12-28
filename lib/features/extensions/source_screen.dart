import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'engine.dart';
import 'source_filters.dart';

/// Каталог одного источника: популярное, новое, поиск и его собственные фильтры.
/// С [work] экран выбирает, откуда читать это произведение.
class SourceScreen extends ConsumerStatefulWidget {
  const SourceScreen(this.id, {super.key, this.query = '', this.work});
  final String id, query;
  final int? work;
  @override
  ConsumerState<SourceScreen> createState() => _SourceScreenState();
}

class _SourceScreenState extends ConsumerState<SourceScreen> {
  late final _text = TextEditingController(text: widget.query);
  late var mode = widget.query.isEmpty ? ExtList.popular : ExtList.search;
  ExtSource? source;
  List<ExtFilter>? filters;
  var items = <ExtManga>[];
  int page = 0, epoch = 0;
  bool loading = false, end = false, opening = false;
  String? error;

  @override
  void initState() {
    super.initState();
    ref.read(extensionsProvider).load().then((_) {
      if (!mounted) return;
      setState(() => source = ref.read(extensionsProvider).source(widget.id));
      if (source != null) _reset();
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
    setState(() {
      mode = m ?? mode;
      items = [];
      page = 0;
      end = loading = false;
      error = null;
    });
    _more();
  }

  Future<void> _more() async {
    if (loading || end) return;
    final e = epoch;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await ref
          .read(extensionsProvider)
          .list(
            widget.id,
            mode,
            page: page + 1,
            query: _text.text.trim(),
            filters: mode == ExtList.search ? filters : null,
          );
      if (e != epoch || !mounted) return;
      final seen = {for (final m in items) m.url};
      final fresh = r.items.where((m) => seen.add(m.url)).toList();
      items = [...items, ...fresh];
      page++;
      // Источник, который повторяет последнюю страницу, иначе крутил бы её вечно.
      end = !r.more || fresh.isEmpty;
    } catch (x) {
      if (e != epoch || !mounted) return;
      error = errorText(x);
    }
    setState(() => loading = false);
    if (error == null && !end) _fill();
  }

  /// Большое окно вмещает страницу целиком: прокрутки нет, поэтому догружаем сами.
  void _fill() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients && scroll.position.extentAfter < 900) _more();
  });

  final scroll = ScrollController();

  void _search() {
    final asked = _text.text.trim().isNotEmpty || filters != null;
    _reset(asked ? ExtList.search : ExtList.popular);
  }

  Future<void> _filter() async {
    final now = filters ?? await guard(context, () => ref.read(extensionEngineProvider).filters(widget.id));
    if (now == null || !mounted) return;
    if (now.isEmpty) return toast(context, tr('У этого источника нет фильтров.'));
    final f = await showSourceFilters(context, now);
    if (f == null || !mounted) return;
    filters = f;
    _reset(ExtList.search);
  }

  Future<void> _open(ExtManga m) async {
    if (opening) return;
    setState(() => opening = true);
    final repo = ref.read(extensionsProvider), work = widget.work;
    final id = await guard(context, () async {
      if (work == null) return repo.open(m);
      await repo.link(work, m);
      return work;
    });
    if (!mounted) return;
    setState(() => opening = false);
    if (id == null) return;
    work == null ? context.push('/work/$id') : context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), s = source;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Источник'))),
        body: EmptyState(
          icon: Icons.extension_off_outlined,
          title: tr('Этот источник не подключён'),
          action: tr('К источникам'),
          onAction: () => context.go('/sources'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.work == null ? s.name : tr('Выберите произведение')),
        actions: [
          IconButton(tooltip: tr('Фильтры'), icon: const Icon(Icons.tune_rounded), onPressed: _filter),
          if (s.home case final h?)
            IconButton(
              tooltip: tr('Открыть сайт'),
              icon: const Icon(Icons.public_rounded),
              onPressed: () =>
                  context.push(Uri(path: '/web', queryParameters: {'url': h, 'read': '1'}).toString()),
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
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 900 && error == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _more() : null);
          }
          return false;
        },
        child: CustomScrollView(
          controller: scroll,
          slivers: [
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
                        suffixIcon: IconButton(
                          tooltip: tr('Очистить'),
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _text.clear();
                            filters = null;
                            _reset(ExtList.popular);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(tr('Популярное')),
                          selected: mode == ExtList.popular,
                          onSelected: (_) => _reset(ExtList.popular),
                        ),
                        if (s.latest)
                          ChoiceChip(
                            label: Text(tr('Новое')),
                            selected: mode == ExtList.latest,
                            onSelected: (_) => _reset(ExtList.latest),
                          ),
                        if (mode == ExtList.search)
                          ChoiceChip(label: Text(tr('Найденное')), selected: true, onSelected: (_) {}),
                      ],
                    ),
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
                    ? EmptyState(
                        compact: items.isNotEmpty,
                        icon: Icons.cloud_off_outlined,
                        title: tr('Источник не ответил'),
                        text: error,
                        action: tr('Повторить'),
                        onAction: _more,
                      )
                    : items.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        title: tr('Ничего не нашлось'),
                        text: tr('Попробуйте название на другом языке или часть названия.'),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
            if (id != null && context.mounted) unawaited(context.push('/work/$id'));
          },
        ),
      ),
    ),
  );
}
