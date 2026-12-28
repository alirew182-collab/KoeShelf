import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../shared/hero.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import 'anime_screen.dart' show animeFacts;
import '../../core/i18n.dart';

typedef AnimeQuery = ({String order, String? kind, String? status});

const animeRows = <String, AnimeQuery>{
  'Сейчас выходит': (order: 'popularity', kind: null, status: 'ongoing'),
  'Популярное': (order: 'popularity', kind: 'tv', status: null),
  'Лучшее по оценкам': (order: 'ranked', kind: 'tv', status: 'released'),
  'Фильмы': (order: 'popularity', kind: 'movie', status: null),
  'Скоро выйдет': (order: 'popularity', kind: null, status: 'anons'),
};

/// Подборки живут в памяти 30 минут и на диск не пишутся.
final animeRowProvider = FutureProvider.autoDispose.family<List<RemoteAnime>, AnimeQuery>((ref, q) async {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 30), link.close);
  ref.onDispose(timer.cancel);
  final mild = ref.watch(settingsProvider.select((s) => s.animeMild));
  try {
    return await ref
        .watch(shikimoriProvider)
        .animes(order: q.order, kind: q.kind, status: q.status, mild: mild);
  } catch (_) {
    link.close();
    timer.cancel();
    rethrow;
  }
});

class AnimeTile extends StatelessWidget {
  const AnimeTile(this.a, {super.key});
  final RemoteAnime a;
  @override
  Widget build(BuildContext context) => PosterTile(
    title: a.label,
    cover: a.coverUrl,
    sub: [?animeKindLabels[a.kind], if (a.year != null) '${a.year}'].join(' · '),
    badge: a.status == 'ongoing' && a.aired != null
        ? Badge2(icon: Icons.fiber_manual_record_rounded, text: tr('серия {0}', [a.aired]))
        : null,
    corner: a.score == null
        ? null
        : Badge2(text: a.score!.toStringAsFixed(1).replaceAll('.', isEn ? '.' : ',')),
    onTap: () => context.push('/anime/${a.id}'),
  );
}

/// Горизонтальный ряд аниме. Пустой ряд и ошибка места не занимают.
class AnimeRow extends ConsumerWidget {
  const AnimeRow(this.title, this.query, {super.key, this.onMore});
  final String title;
  final AnimeQuery query;
  final VoidCallback? onMore;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(animeRowProvider(query));
    if (l.hasError || (l.value?.isEmpty ?? false)) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title, onMore: onMore),
        SizedBox(
          height: isWide(context) ? 330 : 268,
          child: l.value == null
              ? const Loading()
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
                  itemCount: l.value!.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (_, i) =>
                      SizedBox(width: isWide(context) ? 176 : 138, child: AnimeTile(l.value![i])),
                ),
        ),
      ],
    );
  }
}

/// Раздел «Аниме»: витрина, подборки, поиск и полный список. Данные приходят из Shikimori.
class AnimeCatalogScreen extends ConsumerStatefulWidget {
  const AnimeCatalogScreen({super.key});
  @override
  ConsumerState<AnimeCatalogScreen> createState() => _AnimeCatalogScreenState();
}

class _AnimeCatalogScreenState extends ConsumerState<AnimeCatalogScreen> {
  final text = TextEditingController(), scroll = ScrollController();
  Timer? wait;
  String search = '';
  AnimeQuery? all;
  final list = <RemoteAnime>[];
  int page = 0, run = 0;
  bool loading = false, end = false;
  String? error;

  bool get _grid => all != null || search.isNotEmpty;

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (_grid && scroll.position.extentAfter < 900) unawaited(_more());
    });
  }

  @override
  void dispose() {
    wait?.cancel();
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _open({AnimeQuery? query, String find = ''}) {
    setState(() {
      all = query;
      search = find;
      list.clear();
      page = 0;
      end = loading = false;
      error = null;
      run++;
    });
    if (_grid) unawaited(_more());
  }

  Future<void> _more() async {
    if (loading || end) return;
    final mine = run;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final q = all;
      final next = await ref
          .read(shikimoriProvider)
          .animes(
            page: page + 1,
            order: q?.order ?? 'popularity',
            kind: q?.kind,
            status: q?.status,
            search: search.isEmpty ? null : search,
            mild: ref.read(settingsProvider).animeMild,
          );
      if (!mounted || mine != run) return;
      page++;
      final known = {for (final a in list) a.id};
      final fresh = next.where((a) => !known.contains(a.id)).toList();
      list.addAll(fresh);
      end = fresh.isEmpty;
    } catch (e) {
      if (!mounted || mine != run) return;
      error = errorText(e);
    }
    setState(() => loading = false);
    if (error == null && !end) _fill();
  }

  /// Большое окно вмещает страницу целиком: прокрутки нет, поэтому догружаем сами.
  void _fill() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _grid && scroll.hasClients && scroll.position.extentAfter < 900) unawaited(_more());
  });

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context);
    final first = ref.watch(animeRowProvider(animeRows.values.first));
    final title = all == null ? null : tr(animeRows.entries.firstWhere((e) => e.value == all).key);
    // «Назад» из поиска и полного списка ведёт к подборкам, а не из раздела.
    return PopScope(
      canPop: !_grid,
      onPopInvokedWithResult: (done, _) {
        if (done) return;
        text.clear();
        _open();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _grid
              ? IconButton(
                  tooltip: tr('К подборкам'),
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () {
                    text.clear();
                    _open();
                  },
                )
              : null,
          title: Text(title ?? tr('Аниме')),
        ),
        body: CustomScrollView(
          controller: scroll,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(p, 4, p, 12),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  controller: text,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: tr('Найти аниме'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: text.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Очистить'),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              text.clear();
                              _open();
                            },
                          ),
                  ),
                  onChanged: (v) {
                    wait?.cancel();
                    wait = Timer(const Duration(milliseconds: 450), () {
                      if (mounted && v.trim() != search) _open(find: v.trim());
                    });
                  },
                ),
              ),
            ),
            if (_grid) ...[
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: p),
                sliver: SliverGrid.builder(
                  gridDelegate: workGrid(context),
                  itemCount: list.length,
                  itemBuilder: (_, i) => AnimeTile(list[i]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: error != null
                      ? EmptyState(
                          compact: true,
                          icon: Icons.cloud_off_rounded,
                          title: tr('Не удалось загрузить'),
                          text: error,
                          action: tr('Повторить'),
                          onAction: _more,
                        )
                      : loading
                      ? const Loading()
                      : list.isEmpty
                      ? EmptyState(icon: Icons.search_off_rounded, title: tr('Ничего не нашлось'))
                      : null,
                ),
              ),
            ] else ...[
              if (first.hasError)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: tr('Каталог аниме не загрузился'),
                    text: errorText(first.error!),
                    action: tr('Повторить'),
                    onAction: () {
                      for (final q in animeRows.values) {
                        ref.invalidate(animeRowProvider(q));
                      }
                    },
                  ),
                ),
              if (first.value case final List<RemoteAnime> l when l.isNotEmpty)
                SliverToBoxAdapter(
                  child: HeroCarousel([
                    for (final a in l.take(6))
                      HeroItem(
                        title: a.label,
                        facts: animeFacts(a),
                        cover: a.posterUrl ?? a.coverUrl,
                        action: tr('Смотреть'),
                        onTap: () => context.push('/anime/${a.id}'),
                      ),
                  ]),
                ),
              for (final r in animeRows.entries)
                SliverToBoxAdapter(
                  child: AnimeRow(tr(r.key), r.value, onMore: () => _open(query: r.value)),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Готовый ряд аниме, например из поиска.
class AnimeStrip extends StatelessWidget {
  const AnimeStrip(this.list, {super.key});
  final List<RemoteAnime> list;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: rowHeight(context, 268, 60),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (_, i) => SizedBox(width: 140, child: AnimeTile(list[i])),
    ),
  );
}
