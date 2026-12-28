import 'package:drift/drift.dart' show BooleanExpressionOperators, ComparableExpr, OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/text/normalize.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import '../catalog/works_repository.dart';
import '../recommendations/recommender.dart';
import 'ai_client.dart';
import '../../core/i18n.dart';
import '../../core/database/database.dart';

/// Совет, который нашёлся в каталоге.
class Advice {
  const Advice({this.work, this.anime, required this.why});
  final WorkCard? work;
  final RemoteAnime? anime;
  final String why;
}

/// Совпадает ли аниме из каталога с одним из названий.
bool sameAnime(List<String> titles, List<String> found) {
  final a = [for (final t in titles) normalize(t)], b = [for (final t in found) normalize(t)];
  return a.any((x) => b.any((y) => sameNumbers(x, y) && similarity(x, y) >= 0.8));
}

List<String> get _wishes => [
  tr('Манхва про регрессора с сильным героем'),
  tr('Романтика про злодейку'),
  tr('Аниме на вечер, до 13 серий'),
  tr('Ранобэ про культивацию'),
  tr('Что-то смешное про школу'),
];

/// «Что посмотреть»: советы нейросети, проверенные по каталогу, а без неё — подбор по жанрам.
class AdviseScreen extends ConsumerStatefulWidget {
  const AdviseScreen({super.key, this.work});
  final int? work;
  @override
  ConsumerState<AdviseScreen> createState() => _AdviseScreenState();
}

class _AdviseScreenState extends ConsumerState<AdviseScreen> {
  final text = TextEditingController();
  final found = <Advice>[];
  bool busy = false, asked = false, smart = false;
  String? error;
  String label = '';
  int run = 0;

  @override
  void initState() {
    super.initState();
    if (widget.work case final int id) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final w = (await ref.read(worksProvider).byIds([id])).firstOrNull;
        if (w == null || !mounted) return;
        text.text = tr('Похожее на «{0}»: и почитать, и посмотреть', [w.work.name]);
        await _go();
      });
    }
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  /// Названия, которые понравились: только они и текст запроса уходят нейросети.
  Future<List<String>> _liked() async {
    final db = ref.read(dbProvider);
    final l =
        await (db.select(db.libraryEntries)
              ..where((t) => t.favorite.equals(true) | t.rating.isBiggerOrEqualValue(8))
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
              ..limit(12))
            .get();
    return [
      for (final c in await ref.read(worksProvider).byIds([for (final e in l) e.workId])) c.work.name,
    ];
  }

  Future<void> _go() async {
    final wish = text.text.trim();
    if (wish.isEmpty) return;
    FocusScope.of(context).unfocus();
    // Без согласия подбираем по жанрам на самом устройстве.
    await askAi(context, ref);
    if (!mounted) return;
    final mine = ++run, ai = ref.read(aiProvider);
    bool old() => !mounted || mine != run;
    setState(() {
      busy = asked = true;
      smart = ai.ready;
      error = null;
      found.clear();
      label = ai.ready ? tr('Нейросеть подбирает…') : tr('Подбираю по жанрам…');
    });
    try {
      if (ai.ready) {
        final l = await ai.advise(wish, liked: await _liked());
        for (final (i, a) in l.indexed) {
          if (old()) return;
          setState(() => label = tr('Проверяю по каталогу: {0} из {1}', [i + 1, l.length]));
          final x = await _check(a);
          if (old()) return;
          if (x != null &&
              !found.any((f) => f.work?.work.id == x.work?.work.id && f.anime?.id == x.anime?.id)) {
            setState(() => found.add(x));
          }
        }
      } else {
        final l = await _local(wish);
        if (old()) return;
        found.addAll(l);
      }
    } catch (e) {
      if (old()) return;
      error = errorText(e);
      // Нейросеть не ответила — без совета не оставляем.
      final l = await _local(wish).catchError((_) => <Advice>[]);
      if (old()) return;
      if (found.isEmpty) {
        smart = false;
        found.addAll(l);
      }
    }
    if (!old()) setState(() => busy = false);
  }

  Future<Advice?> _check(AiAdvice a) async {
    try {
      if (a.anime) {
        for (final t in a.titles.take(2)) {
          for (final x in await ref.read(shikimoriProvider).animes(search: t)) {
            if (sameAnime(a.titles, [x.title, ?x.name])) return Advice(anime: x, why: a.why);
          }
        }
        return null;
      }
      final works = ref.read(worksProvider), id = await works.resolve(a.titles);
      if (id == null || id == widget.work) return null;
      final c = (await works.byIds([id])).firstOrNull;
      return c == null ? null : Advice(work: c, why: a.why);
    } catch (_) {
      return null;
    }
  }

  Future<List<Advice>> _local(String wish) async {
    final works = ref.read(worksProvider);
    if (widget.work case final int id) {
      return [for (final c in await works.similar(id)) Advice(work: c, why: tr('Похожие жанры'))];
    }
    final hits = await works.searchLocal(wish, limit: 12);
    final r = await loadRecommendations(ref.read(dbProvider), ref.read(settingsProvider), limit: 18);
    final why = {for (final x in r) x.workId: x.text};
    final seen = {for (final c in hits) c.work.id};
    return [
      for (final c in hits) Advice(work: c, why: tr('Подходит по названию или жанру')),
      for (final c in await works.byIds([
        for (final x in r)
          if (seen.add(x.workId)) x.workId,
      ]))
        Advice(work: c, why: why[c.work.id]!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), p = pagePadding(context), s = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Что посмотреть'))),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(p, 8, p, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: text,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: 300,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _go(),
                    decoration: InputDecoration(
                      hintText: tr('Опишите, чего хочется'),
                      counterText: '',
                      prefixIcon: const Icon(Icons.auto_awesome_rounded),
                      suffixIcon: IconButton(
                        tooltip: tr('Подобрать'),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: busy ? null : _go,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in _wishes)
                        ActionChip(
                          label: Text(w),
                          onPressed: busy
                              ? null
                              : () {
                                  text.text = w;
                                  _go();
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (s.aiReady)
                    Text(
                      tr(
                        'Нейросети отправляются только этот запрос и названия из избранного. Показываю лишь то, что нашлось в каталоге.',
                      ),
                      style: t.textTheme.bodySmall,
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('Нейросеть не подключена, поэтому подбираю по жанрам и вашей полке.'),
                            style: t.textTheme.bodySmall,
                          ),
                        ),
                        TextButton(onPressed: () => context.go('/settings'), child: Text(tr('Подключить'))),
                      ],
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '$error${found.isEmpty ? '' : tr(' Пока показываю подбор по жанрам.')}',
                        style: TextStyle(color: t.colorScheme.error),
                      ),
                    ),
                  if (busy)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(label, style: t.textTheme.titleSmall),
                    ),
                ],
              ),
            ),
          ),
          if (busy && found.isEmpty)
            const SliverToBoxAdapter(child: Loading())
          else if (asked && !busy && found.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: tr('Ничего не подобралось'),
                text: tr('Опишите иначе: жанр, настроение или любимое произведение.'),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(p, 0, p, 28),
            sliver: SliverList.separated(
              itemCount: found.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _AdviceRow(found[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdviceRow extends StatelessWidget {
  const _AdviceRow(this.a);
  final Advice a;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), w = a.work, x = a.anime;
    final facts = [
      if (w != null) kindLabels[w.work.kind] ?? w.work.kind else tr('Аниме'),
      if ((w?.work.year ?? x?.year) case final int y) '$y',
      if (w != null) w.dubs > 0 ? tr('есть озвучка') : tr('читать'),
    ].join(' · ');
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(w != null ? '/work/${w.work.id}' : '/anime/${x!.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 72,
                height: 104,
                child: Cover(w?.work.coverUrl ?? x?.coverUrl, radius: 8, width: 160),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w?.work.name ?? x!.title, style: t.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(facts, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.primary)),
                    if (a.why.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(a.why, style: t.textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
