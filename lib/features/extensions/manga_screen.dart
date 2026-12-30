import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../../core/database/tables.dart';
import 'engine.dart';
import 'tag_rules.dart';
import 'source_screen.dart';
import 'source_trouble.dart';
import 'languages.dart';
import 'store_index.dart';

final _readingProvider = StreamProvider.autoDispose((ref) => ref.watch(extensionsProvider).watchReading());

/// «Читать»: отдельное место, где есть только сайты, которые подключил человек. Пока их нет, показывать нечего.
class MangaScreen extends ConsumerStatefulWidget {
  const MangaScreen({super.key, this.query = ''});
  final String query;
  @override
  ConsumerState<MangaScreen> createState() => _MangaScreenState();
}

class _MangaScreenState extends ConsumerState<MangaScreen> {
  late final _text = TextEditingController(text: widget.query);
  StreamSubscription<(ExtSource, List<ExtManga>, Object?)>? _sub;

  /// Сайты, которые на поиск не ответили.
  final silent = <String>[];

  /// Поиск идёт по всем сайтам сразу; null — ещё не искали.
  List<(ExtSource, List<ExtManga>)>? found;
  bool loaded = false, searching = false;
  int answered = 0;

  @override
  void initState() {
    super.initState();
    ref.read(extensionsProvider).load().then((_) {
      if (!mounted) return;
      setState(() => loaded = true);
      if (widget.query.isNotEmpty) _search();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Выбранный сайт запоминается; пусто — все сразу.
  void _pick(String id) {
    _sub?.cancel();
    setState(() {
      found = null;
      searching = false;
      _text.clear();
    });
    ref.read(settingsProvider.notifier).set('manga_site', id.isEmpty ? null : id);
  }

  void _search() {
    _sub?.cancel();
    final q = _text.text.trim();
    setState(() {
      found = q.isEmpty ? null : [];
      silent.clear();
      answered = 0;
      searching = q.isNotEmpty;
    });
    if (q.isEmpty) return;
    _sub = ref
        .read(extensionsProvider)
        .searchAll(q, where: (s) => !s.adult && fitsLangs([s.lang], ref.read(settingsProvider).mangaLangs))
        .listen(
          (r) {
            if (!mounted) return;
            setState(() => r.$3 == null ? answered++ : silent.add(r.$1.name));
            if (r.$2.isNotEmpty) setState(() => found!.add((r.$1, r.$2)));
          },
          onError: (Object _) {},
          onDone: () => mounted ? setState(() => searching = false) : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), repo = ref.watch(extensionsProvider);
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final sources = repo.sources;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Читать')),
            actions: [
              if (sources.isNotEmpty)
                TextButton.icon(
                  onPressed: () => context.push('/sources'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tr('Подключить сайт')),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: !loaded
              ? const Loading()
              : sources.isEmpty
              ? EmptyState(
                  icon: Icons.auto_stories_outlined,
                  title: tr('Откуда будете читать?'),
                  text: tr(
                    'Здесь пока пусто. Подключите один или несколько сайтов с мангой. Есть русские: там переводчик не нужен.',
                  ),
                  action: tr('Подключить сайт'),
                  onAction: () => context.push('/sources'),
                )
              : _body(p, sources),
        );
      },
    );
  }

  Widget _body(double p, List<ExtSource> all) {
    final settings = ref.watch(settingsProvider), sources = inLangs(all, settings.mangaLangs);
    final counts = <String, int>{};
    for (final s in all) {
      counts[baseLang(s.lang)] = (counts[baseLang(s.lang)] ?? 0) + 1;
    }
    final picked = sources.where((s) => s.id == settings.raw['manga_site']).firstOrNull;
    final t = Theme.of(context), reading = ref.watch(_readingProvider).value ?? const [];
    final shown = [
      for (final s in sources)
        if (!s.adult) s,
    ];
    // Один сайт на нескольких языках различаем по языку.
    final twice = {
      for (final s in sources)
        if (sources.where((x) => x.name == s.name).length > 1) s.name,
    };
    String name(ExtSource s) => twice.contains(s.name) ? '${s.name} · ${languageName(s.lang)}' : s.name;
    final list = found, saved = ref.watch(savedMangaProvider).value ?? const [];
    Widget strip(List<(Work, String, String)> l) => SizedBox(
      height: rowHeight(context, 262, 60),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: p),
        itemCount: l.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, i) => SizedBox(
          width: 140,
          child: PosterTile(
            title: l[i].$1.name,
            cover: l[i].$1.coverUrl,
            sub: l[i].$3,
            onTap: () => context.push(mangaRoute(l[i].$1.id, l[i].$2)),
          ),
        ),
      ),
    );
    final top = <Widget>[
      // Всё подключённое на одном выбранном языке — выбирать нечего.
      if (counts.length > 1 || sources.isEmpty)
        Padding(padding: EdgeInsets.fromLTRB(p, 8, p, 4), child: LanguageBar(counts)),
      if (sources.isNotEmpty)
        SizedBox(
          height: rowHeight(context, 56, 20),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: p, vertical: 4),
            child: Row(
              children: [
                for (final (id, label) in [
                  ('', tr('Все сайты')),
                  for (final s in sources) (s.id, s.adult ? '${name(s)} · 18+' : name(s)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _InView(
                      key: ValueKey('$id ${id == (picked?.id ?? '')}'),
                      on: id == (picked?.id ?? ''),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: id == (picked?.id ?? ''),
                        onSelected: (_) => _pick(id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ];
    if (picked != null) return SourceScreen(picked.id, key: ValueKey(picked.id), top: top);
    if (sources.isEmpty) {
      return ListView(
        children: [
          ...top,
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: EmptyState(
              icon: Icons.language_rounded,
              title: tr('На этих языках сайты не подключены'),
              text: tr('Отметьте другой язык вверху или подключите ещё один сайт.'),
              action: tr('Подключить сайт'),
              onAction: () => context.push('/sources'),
            ),
          ),
        ],
      );
    }
    final head = <Widget>[
      ...top,
      Padding(
        padding: EdgeInsets.fromLTRB(p, 8, p, 12),
        child: TextField(
          controller: _text,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            hintText: tr('Найти на подключённых сайтах'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: list == null ? tr('Найти') : tr('Очистить'),
              icon: Icon(list == null ? Icons.arrow_forward_rounded : Icons.close_rounded),
              onPressed: () {
                if (list != null) _text.clear();
                _search();
              },
            ),
          ),
        ),
      ),
      if (list == null && reading.isNotEmpty) ...[
        SectionHeader(tr('Моё чтение')),
        strip([
          for (final (w, s) in reading)
            (w, s, ref.read(extensionsProvider).source(s)?.name ?? tr('сайт отключён')),
        ]),
      ],
      if (list == null && saved.isNotEmpty) ...[
        SectionHeader(tr('Скачано: читается без интернета')),
        strip([for (final (w, s, n) in saved) (w, s, plural(n, 'глава', 'главы', 'глав'))]),
      ],
      if (searching) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
      if (list != null)
        for (final (s, l) in list) ...[
          SectionHeader(
            name(s),
            onMore: () => context.push(
              Uri(path: '/source/${s.id}', queryParameters: {'q': _text.text.trim()}).toString(),
            ),
          ),
          SourceStrip(l),
        ],
      if (list != null && list.isEmpty && !searching)
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: answered > 0 || silent.isEmpty ? tr('Ничего не нашлось') : tr('Сайты не ответили'),
            text: silent.isEmpty
                ? tr('Попробуйте название на другом языке или подключите ещё один сайт.')
                : answered > 0
                ? '${tr('Попробуйте название на другом языке или подключите ещё один сайт.')} ${tr('Не ответили: {0}.', [silent.join(', ')])}'
                : tr('Проверьте интернет и повторите поиск. Не ответили: {0}.', [silent.join(', ')]),
            action: silent.isEmpty ? null : tr('Повторить'),
            onAction: silent.isEmpty ? null : _search,
          ),
        ),
      if (list != null && list.isNotEmpty && !searching && silent.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(p, 16, p, 0),
          child: Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr('Не ответили: {0}.', [silent.join(', ')])),
              TextButton(onPressed: _search, child: Text(tr('Повторить'))),
            ],
          ),
        ),
      if (list == null && shown.isEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(p, 24, p, 0),
          child: Text(tr('Выберите сайт вверху.'), style: t.textTheme.bodyMedium),
        ),
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: head.length + (list == null ? shown.length : 0),
      // Сайт спрашиваем, только когда до него долистали.
      itemBuilder: (_, i) => i < head.length
          ? head[i]
          : _SourceRow(
              shown[i - head.length],
              name(shown[i - head.length]),
              key: ValueKey(shown[i - head.length].id),
              onAll: () => _pick(shown[i - head.length].id),
            ),
    );
  }
}

/// Популярное одного сайта.
class _SourceRow extends ConsumerStatefulWidget {
  const _SourceRow(this.source, this.name, {super.key, required this.onAll});
  final VoidCallback onAll;
  final ExtSource source;
  final String name;
  @override
  ConsumerState<_SourceRow> createState() => _SourceRowState();
}

class _SourceRowState extends ConsumerState<_SourceRow> with AutomaticKeepAliveClientMixin {
  List<ExtManga>? items;
  Object? error;
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (error != null) setState(() => error = null);
    try {
      final l = (await ref.read(extensionsProvider).list(widget.source.id, ExtList.popular)).items;
      items = widget.source.adult ? await TagMemory.decent(ref.read(extensionEngineProvider), l) : l;
    } catch (e) {
      error = e;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = pagePadding(context), l = items;
    // Сайт не пускает приложение: место в общей ленте не занимает. Причина видна у самого сайта и в списке подключённых.
    if (refused(error) && ref.read(extensionsProvider).sources.length > 1) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(widget.name, onMore: widget.onAll),
        if (error case final e?)
          SourceTrouble(e, widget.source, onRetry: _load, compact: true)
        else if (l == null)
          SizedBox(
            height: rowHeight(context, 262, 60),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (l.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: Text(tr('Сайт ничего не показал. Откройте его и поищите по названию.')),
          )
        else
          SourceStrip(l),
      ],
    );
  }
}

/// Выбранный сайт прокручивается на вид, даже если он в конце ряда.
class _InView extends StatefulWidget {
  const _InView({super.key, required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  State<_InView> createState() => _InViewState();
}

class _InViewState extends State<_InView> {
  @override
  void initState() {
    super.initState();
    if (!widget.on) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Только ряд сайтов: страница под ним остаётся на месте.
      unawaited(Scrollable.of(context).position.ensureVisible(context.findRenderObject()!, alignment: .5));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
