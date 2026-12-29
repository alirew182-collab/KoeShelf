import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../extensions/source_trouble.dart';
import '../extensions/engine.dart' show ExtSource;
import '../extensions/extensions_repository.dart' show extensionsPossible;
import '../extensions/sources_screen.dart' show pickSource;
import '../reader/translate.dart';
import '../sources/sources.dart';

String chapterLabel(Chapter c) => [
  // Номер главы первым: на узком экране обрежется том, а не он.
  c.number == null ? tr('короткая история') : tr('глава {0}', [c.number]),
  if (c.volume != null) tr('том {0}', [c.volume]),
].join(', ');

final chapterListProvider = StreamProvider.autoDispose.family<List<Chapter>, (int, String)>(
  (ref, k) => ref.watch(chaptersProvider).watch(k.$1, k.$2),
);

/// Главы одного сайта на любом языке: многоязычный хранит их под тем, на котором их загрузили.
final siteChaptersProvider = StreamProvider.autoDispose.family<List<Chapter>, (int, String)>(
  (ref, k) => ref.watch(chaptersProvider).watchSite(k.$1, k.$2),
);
final chapterProgressProvider = StreamProvider.autoDispose.family<Map<String, ChapterProgressData>, int>(
  (ref, id) => ref.watch(chaptersProvider).watchProgress(id),
);
final chapterLoadsProvider = StreamProvider.autoDispose((ref) => ref.watch(chaptersProvider).changes);

/// Идёт ли ещё поиск глав: кнопка на карточке говорит об этом словами.
final chaptersSearching = StateProvider.autoDispose.family<bool, int>((_, _) => true);

/// Главы не загрузились: это не то же, что «глав нет».
final chaptersFailed = StateProvider.autoDispose.family<bool, int>((_, _) => false);

/// Продолжить: начатая глава, иначе первая непрочитанная после прочитанных.
Chapter? nextChapter(List<Chapter> all, Map<String, ChapterProgressData> read) {
  final open = [
    for (final c in all)
      if (c.externalUrl == null) c,
  ]..sort((a, b) => a.sort.compareTo(b.sort));
  final begun = open.where((c) => read[c.id] != null && !read[c.id]!.finished).toList()
    ..sort((a, b) => read[b.id]!.updatedAt.compareTo(read[a.id]!.updatedAt));
  final done = open
      .where((c) => read[c.id]?.finished ?? false)
      .map((c) => c.sort)
      .fold(-1.0, (a, b) => a > b ? a : b);
  // Новичку — первая глава, а не ваншот-предыстория без номера.
  final first = done < 0 ? open.where((c) => c.number != null).firstOrNull : null;
  return begun.firstOrNull ?? first ?? open.where((c) => c.sort > done).firstOrNull ?? open.firstOrNull;
}

/// Одна строка на номер главы: переводы разных команд и языков лежат внутри неё.
/// Первой идёт начатая, потом скачанная, потом та, что открывается в приложении.
List<List<Chapter>> oneEach(
  List<Chapter> l,
  Map<String, ChapterProgressData> read, {
  required String language,
  String? team,
}) {
  final out = <List<Chapter>>[], at = <Object, List<List<Chapter>>>{};
  for (final c in l) {
    final same = at[c.number == null ? c.id : c.sort] ??= [];
    // Бывает, что счёт глав начинается заново в каждом томе: это разные главы.
    var g = same.where((g) {
      final v = [for (final x in g) ?x.volume].firstOrNull;
      return v == null || c.volume == null || v == c.volume;
    }).firstOrNull;
    if (g == null) {
      same.add(g = []);
      out.add(g);
    }
    g.add(c);
  }
  int rank(Chapter c) =>
      (read[c.id]?.finished == false ? 0 : 32) +
      (c.localDir != null ? 0 : 16) +
      (c.externalUrl == null ? 0 : 8) +
      (c.language == language ? 0 : 4) +
      (read[c.id] != null ? 0 : 2) +
      (team != null && c.team == team ? 0 : 1);
  return [
    for (final g in out) [...g]..sort((a, b) => rank(a).compareTo(rank(b))),
  ];
}

/// Главы по номеру или слову из названия: «12», «глава 12», «12,5», «турнир». Точный номер — первым.
List<List<Chapter>> findChapters(List<List<Chapter>> rows, String query) {
  final q = query
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'^(глава|гл\.?|chapter|ch\.?|№|#)\s*(?=\d)'), '')
      .replaceAllMapped(RegExp(r'(\d),(\d)'), (m) => '${m[1]}.${m[2]}');
  if (q.isEmpty) return rows;
  final n = double.tryParse(q);
  final exact = <List<Chapter>>[], other = <List<Chapter>>[];
  for (final g in rows) {
    if (n != null && g.any((c) => double.tryParse(c.number ?? '') == n)) {
      exact.add(g);
    } else if (n != null && g.any((c) => (c.number ?? '').startsWith(q)) ||
        g.any((c) => (c.title ?? '').toLowerCase().contains(q))) {
      other.add(g);
    }
  }
  return [...exact, ...other];
}

/// Названия языков глав: на них источник отдаёт переводы.
Map<String, String> get chapterLanguages => {
  'ru': tr('Русский'),
  'en': tr('Английский'),
  'ja': tr('Японский'),
  'ko': tr('Корейский'),
  'uk': tr('Украинский'),
  'es': tr('Испанский'),
  'fr': tr('Французский'),
  'de': tr('Немецкий'),
};

/// «Читать здесь»: главы, которые источник разрешает открывать внутри приложения.
class ChaptersList extends ConsumerStatefulWidget {
  const ChaptersList(this.work, {super.key, this.source});
  final Work work;

  /// Только главы этого подключённого сайта, без других языков и перевода: для «Читать».
  final ExtSource? source;
  @override
  ConsumerState<ChaptersList> createState() => _ChaptersListState();
}

class _ChaptersListState extends ConsumerState<ChaptersList> {
  late String language = widget.source == null
      ? ref.read(settingsProvider).contentLanguage
      : ref.read(extensionsProvider).languageOf(widget.source!);
  bool loading = true, all = false, newFirst = false;

  /// Показывать только то, что читается без интернета.
  bool saved = false;

  /// Человек сам нажал «Обновить главы»: ход и ошибку показываем и над готовым списком.
  bool asked = false;
  final _long = ScrollController(), _find = TextEditingController();

  @override
  void dispose() {
    _long.dispose();
    _find.dispose();
    super.dispose();
  }

  String? error, team;
  Object? trouble;
  bool unknown = false, english = false;

  /// Недостающие главы берутся с другого языка: их читают с переводом.
  bool get mixed {
    final s = ref.read(settingsProvider);
    return widget.source == null &&
        language == s.contentLanguage &&
        s.canTranslate &&
        otherLanguage(language).isNotEmpty;
  }

  int get id => widget.work.id;
  bool get text => widget.work.kind == 'light_novel' || widget.work.kind == 'novel';

  @override
  void initState() {
    super.initState();
    _sync();
  }

  Future<void> _sync({bool force = false}) async {
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (widget.source case final s?) {
        await ref.read(chaptersProvider).syncSource(id, s.id);
      } else {
        final n = await ref.read(chaptersProvider).sync(id, language, force: force);
        unknown = n == null;
      }
    } catch (e) {
      error = errorText(e);
      trouble = e;
    }
    // Своих глав нет или их мало: узнаём, что есть на другом языке.
    if (mounted && widget.source == null && error == null && (mixed || language != 'en')) {
      final repo = ref.read(chaptersProvider), l = await repo.watch(id, language).first;
      final more = mixed && otherLanguage(language).isNotEmpty ? otherLanguage(language) : 'en';
      if (!mounted) return;
      if (l.isEmpty || mixed && more == otherLanguage(language)) {
        if (l.isNotEmpty) setState(() => loading = false);
        try {
          final n = await repo.sync(id, more, force: force);
          english = more != otherLanguage(language) && (n ?? 0) > 0;
        } catch (e) {
          // Второй язык — запасной: без него показываем то, что есть.
          debugPrint('главы, $more: $e');
        }
      }
    }
    if (!mounted) return;
    ref.read(chaptersSearching(id).notifier).state = false;
    ref.read(chaptersFailed(id).notifier).state = error != null;
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    // Главы ранобэ MangaDex не хранит.
    if (text) return const SizedBox.shrink();
    final site = widget.source;
    var list =
        (site == null
                ? ref.watch(chapterListProvider((id, language)))
                : ref.watch(siteChaptersProvider((id, site.id))))
            .value ??
        const <Chapter>[];
    final own = list.length;
    var read = ref.watch(chapterProgressProvider(id)).value ?? const <String, ChapterProgressData>{};
    if (mixed) {
      final other = ref.watch(chapterListProvider((id, otherLanguage(language)))).value ?? const <Chapter>[];
      read = sharedProgress(list, other, read);
      list = withTranslated(list, other, read: read);
    }
    final extra = list.length - own;
    ref.watch(chapterLoadsProvider);
    final repo = ref.read(chaptersProvider), p = pagePadding(context), t = Theme.of(context);
    final teams = {for (final c in list) ?c.team}.toList()..sort();
    var view = team == null
        ? list
        : [
            for (final c in list)
              if (c.team == team) c,
          ];
    final here = list.where((c) => c.localDir != null).length;
    if (saved && here > 0) view = view.where((c) => c.localDir != null).toList();
    if (newFirst) view = view.reversed.toList();
    // Команда, которую читают: её перевод и предлагаем дальше.
    final last = [
      for (final c in list)
        if (read[c.id] != null) c,
    ]..sort((a, b) => read[b.id]!.updatedAt.compareTo(read[a.id]!.updatedAt));
    final rows = oneEach(view, read, language: language, team: last.firstOrNull?.team);
    final seek = _find.text.trim().isNotEmpty;
    final cut = seek
        ? findChapters(rows, _find.text)
        : all
        ? rows
        : rows.take(12).toList();
    final open = [
      for (final g in rows)
        if (g.first.externalUrl == null) g.first,
    ]..sort((a, b) => a.sort.compareTo(b.sort));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          tr('Главы'),
          trailing: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.source == null)
                PopupMenuButton<String>(
                  tooltip: tr('Язык глав'),
                  onSelected: (v) {
                    setState(() {
                      language = v;
                      team = null;
                      all = false;
                      _find.clear();
                    });
                    _sync();
                  },
                  itemBuilder: (_) => [
                    for (final l in chapterLanguages.entries)
                      CheckedPopupMenuItem(value: l.key, checked: l.key == language, child: Text(l.value)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      chapterLanguages[language] ?? language,
                      style: t.textTheme.labelLarge!.copyWith(color: t.colorScheme.primary),
                    ),
                  ),
                ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  switch (v) {
                    case 'refresh':
                      asked = true;
                      _sync(force: true);
                    case 'source':
                      _source();
                    case 'order':
                      setState(() => newFirst = !newFirst);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'refresh', child: Text(tr('Обновить главы'))),
                  if (extensionsPossible && widget.source == null)
                    PopupMenuItem(value: 'source', child: Text(tr('Выбрать сайт с главами'))),
                  PopupMenuItem(
                    value: 'order',
                    child: Text(newFirst ? tr('Сначала первые') : tr('Сначала новые')),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (asked && list.isNotEmpty && (loading || error != null))
          Padding(
            padding: EdgeInsets.fromLTRB(p, 0, p, 10),
            child: loading
                ? const LinearProgressIndicator()
                : Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (loading && list.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p, vertical: 12),
            child: const LinearProgressIndicator(),
          )
        else if (list.isEmpty && english)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(tr('На выбранном языке глав нет. Есть на английском.')),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      language = 'en';
                      english = false;
                    });
                    _sync();
                  },
                  child: Text(tr('Показать английские')),
                ),
              ],
            ),
          )
        else if (list.isEmpty && error != null && widget.source != null && trouble != null)
          SourceTrouble(trouble!, widget.source!, onRetry: _sync, compact: true, manga: widget.work.title)
        else if (list.isEmpty && error != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(error!),
                OutlinedButton(onPressed: _sync, child: Text(tr('Повторить'))),
              ],
            ),
          )
        else if (list.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: p),
            child: _none(
              (widget.source != null
                  ? tr('На этом сайте глав пока нет.')
                  : unknown
                  ? tr('На подключённых сайтах этого произведения нет. Ниже — сайты, где его читают.')
                  : tr('Глав на этом языке пока нет: {0}. Можно выбрать другой язык справа.', [
                      chapterLanguages[language] ?? language,
                    ])),
            ),
          )
        else ...[
          Padding(
            padding: EdgeInsets.fromLTRB(p, 0, p, 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (teams.length > 1)
                  PopupMenuButton<String>(
                    tooltip: tr('Команда перевода'),
                    onSelected: (v) => setState(() => team = v.isEmpty ? null : v),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: '', child: Text(tr('Любой перевод'))),
                      for (final x in teams) PopupMenuItem(value: x, child: Text(x)),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.translate_rounded, size: 18),
                      label: Text(team ?? tr('Любой перевод')),
                    ),
                  ),
                ..._saving(open, read),
                if (here > 0)
                  FilterChip(
                    label: Text(tr('Только скачанные: {0}', [here])),
                    selected: saved,
                    onSelected: (v) => setState(() => saved = v),
                  ),
              ],
            ),
          ),
          if (extra > 0 && ref.watch(settingsProvider).raw['reader_translate'] != '0')
            Padding(
              padding: EdgeInsets.fromLTRB(p, 0, p, 8),
              child: Text(
                own == 0
                    ? tr('На вашем языке глав пока нет. Откроем их с переводом прямо на страницах.')
                    : tr('Каких глав нет на вашем языке, те откроем с переводом прямо на страницах.'),
              ),
            ),
          if (rows.length > 12)
            Padding(
              padding: EdgeInsets.fromLTRB(p, 0, p, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: TextField(
                  controller: _find,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) {
                    if (_long.hasClients) _long.jumpTo(0);
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    hintText: tr('Найти главу: номер или название'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: seek
                        ? IconButton(
                            tooltip: tr('Очистить'),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_find.clear),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          if (seek && cut.isEmpty)
            Padding(padding: EdgeInsets.fromLTRB(p, 4, p, 12), child: Text(tr('Такой главы в списке нет.'))),
          // Тысячи глав сразу не строим: длинный список прокручивается в своём окне.
          if (cut.length > 100)
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: Scrollbar(
                controller: _long,
                // На краю окна палец двигает уже всю страницу, а не упирается.
                child: NotificationListener<OverscrollNotification>(
                  onNotification: (n) {
                    final page = Scrollable.maybeOf(context)?.position;
                    if (page == null || n.metrics.axis != Axis.vertical) return false;
                    page.jumpTo(
                      (page.pixels + n.overscroll).clamp(page.minScrollExtent, page.maxScrollExtent),
                    );
                    return true;
                  },
                  child: ListView.builder(
                    controller: _long,
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    itemCount: cut.length,
                    itemBuilder: (_, i) => _tile(cut[i].first, _best(cut[i], read), cut[i], list, read),
                  ),
                ),
              ),
            )
          else
            for (final g in cut) _tile(g.first, _best(g, read), g, list, read),
          if (!seek && rows.length > cut.length)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: p),
              child: TextButton(
                onPressed: () => setState(() => all = true),
                child: Text(tr('Показать все: {0}', [plural(rows.length, 'глава', 'главы', 'глав')])),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(p, 6, p, 0),
            child: Text(
              [
                for (final s in repo.sources)
                  if (list.any((c) => c.source == s.id || c.source.startsWith('${s.id}:'))) s.terms,
              ].join(' '),
              style: t.textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }

  /// Глав нет — рядом сразу действие, а не только объяснение.
  Widget _none(String text) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(text),
      // Без подключённых источников искать негде: кнопка увела бы с карточки в никуда.
      if (widget.source == null && extensionsPossible && ref.read(extensionsProvider).sources.isNotEmpty)
        OutlinedButton(onPressed: _source, child: Text(tr('Найти на подключённых сайтах'))),
    ],
  );

  Future<void> _source() async {
    if (await pickSource(context, ref, work: id, title: widget.work.name)) await _sync(force: true);
  }

  void _open(Chapter c) => c.externalUrl != null
      ? openSource(context, source: 'web', query: '', url: c.externalUrl!, work: id)
      : openChapter(context, ref, c, plain: widget.source != null);

  /// Прочитана в любом переводе — значит прочитана.
  static ChapterProgressData? _best(List<Chapter> g, Map<String, ChapterProgressData> read) =>
      read[g.first.id] ?? [for (final c in g) ?read[c.id]].where((r) => r.finished).firstOrNull;

  /// Скачать на устройство: что именно, выбирают в меню; пока качается — ход и «Остановить».
  List<Widget> _saving(List<Chapter> open, Map<String, ChapterProgressData> read) {
    final repo = ref.read(chaptersProvider);
    final going = [
      for (final c in open)
        if ((repo.loading[c.id] ?? -1) >= 0) c.id,
    ];
    if (going.isNotEmpty) {
      return [
        InputChip(
          avatar: const Icon(Icons.downloading_rounded, size: 18),
          label: Text(repo.waiting ?? tr('Осталось скачать: {0}', [going.length])),
          deleteButtonTooltipMessage: tr('Остановить загрузку'),
          onDeleted: () => going.toList().forEach(repo.cancel),
        ),
      ];
    }
    final need = [
      for (final c in open)
        if (c.localDir == null) c,
    ];
    final unread = [
      for (final c in need)
        if (!(read[c.id]?.finished ?? false)) c,
    ];
    if (need.isEmpty) return const [];
    return [
      PopupMenuButton<List<Chapter>>(
        tooltip: tr('Скачать главы, чтобы читать без интернета'),
        onSelected: _download,
        itemBuilder: (_) => [
          if (unread.length > 10)
            PopupMenuItem(value: unread.take(10).toList(), child: Text(tr('Следующие 10'))),
          if (unread.isNotEmpty)
            PopupMenuItem(value: unread, child: Text(tr('Все непрочитанные: {0}', [unread.length]))),
          if (need.length > unread.length)
            PopupMenuItem(value: need, child: Text(tr('Все главы: {0}', [need.length]))),
        ],
        child: Chip(avatar: const Icon(Icons.download_rounded, size: 18), label: Text(tr('Скачать'))),
      ),
    ];
  }

  /// Сотни глав одним касанием — только после вопроса.
  Future<void> _download(Iterable<Chapter> l) async {
    final need = [
      for (final c in l)
        if (c.localDir == null) c,
    ];
    if (need.length > 10 &&
        !await confirm(
          context,
          tr('Скачать {0}?', [plural(need.length, 'главу', 'главы', 'глав')]),
          tr('Они займут место на устройстве. Загрузку можно остановить в любой момент.'),
          action: tr('Скачать'),
        )) {
      return;
    }
    ref.read(chaptersProvider).download(need);
  }

  /// Пришли из другого приложения: всё до этой главы уже прочитано.
  Future<void> _upTo(Chapter c, List<Chapter> all, Map<String, ChapterProgressData> read) async {
    final repo = ref.read(chaptersProvider);
    final l = [
      for (final g in oneEach(all, read, language: language))
        if (g.first.number != null && g.first.sort <= c.sort && !(_best(g, read)?.finished ?? false)) g.first,
    ];
    if (l.isEmpty) return;
    Future<void> Function()? undo;
    await guard(context, () async => undo = await repo.markRead(l));
    if (mounted && undo != null) {
      toast(context, tr('Отмечено: {0}.', [plural(l.length, 'глава', 'главы', 'глав')]), undo: undo);
    }
  }

  void _variants(List<Chapter> g) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (s) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(s).height * 0.8),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          for (final c in g)
            ListTile(
              title: Text(c.team ?? tr('без команды')),
              subtitle: Text(
                [
                  chapterLanguages[c.language] ?? c.language,
                  if (c.externalUrl != null) tr('на сайте издателя'),
                  if (c.publishedAt != null) shortDate(c.publishedAt!),
                ].join(' · '),
              ),
              onTap: () {
                Navigator.pop(s);
                _open(c);
              },
            ),
        ],
      ),
    ),
  );

  Widget _tile(
    Chapter c,
    ChapterProgressData? r,
    List<Chapter> group,
    List<Chapter> list,
    Map<String, ChapterProgressData> read,
  ) {
    final repo = ref.read(chaptersProvider), t = Theme.of(context), load = repo.loading[c.id];
    final done = r?.finished ?? false;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
      title: Text(
        [chapterLabel(c), ?c.title].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: done ? t.colorScheme.onSurfaceVariant : null),
      ),
      subtitle: Text(
        [
          if (repo.errors[c.id] case final String e) e,
          if (load != null && load >= 0) repo.waiting ?? tr('Скачивается: {0}%', [(load * 100).round()]),
          if (c.externalUrl != null) tr('на сайте издателя'),
          if (r != null && !done) tr('страница {0} из {1}', [r.page + 1, r.pageCount]),
          if (done) tr('прочитано'),
          if (mixed && c.language != language)
            // Перевод выключен человеком — не обещаем его.
            ref.watch(settingsProvider).raw['reader_translate'] == '0'
                ? c.language == 'en'
                      ? tr('на английском')
                      : tr('на русском')
                : tr('с переводом'),
          c.team ?? tr('без команды'),
          if (group.length > 1) tr('ещё переводы: {0}', [group.length - 1]),
          if (c.publishedAt != null) shortDate(c.publishedAt!),
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.textTheme.bodySmall,
      ),
      onTap: () => _open(c),
      trailing: c.externalUrl != null
          ? group.length > 1
                ? IconButton(
                    tooltip: tr('Другие переводы'),
                    icon: const Icon(Icons.translate_rounded),
                    onPressed: () => _variants(group),
                  )
                : const Icon(Icons.public_rounded, size: 20)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (c.localDir != null)
                  Icon(
                    Icons.offline_pin_rounded,
                    size: 20,
                    color: t.colorScheme.primary,
                    semanticLabel: tr('Скачано'),
                  )
                else if (load != null && load >= 0)
                  IconButton(
                    tooltip: tr('Отменить загрузку'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => repo.cancel(c.id),
                  )
                else
                  IconButton(
                    tooltip: tr('Скачать главу'),
                    icon: const Icon(Icons.download_outlined),
                    onPressed: () => repo.download([c]),
                  ),
                PopupMenuButton<String>(
                  onSelected: (v) => switch (v) {
                    'read' => done ? repo.markAll(group, false) : repo.mark(c, true),
                    'upto' => _upTo(c, list, read),
                    'other' => _variants(group),
                    _ => repo.removeLocal(c),
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'read',
                      child: Text(done ? tr('Отметить непрочитанной') : tr('Отметить прочитанной')),
                    ),
                    if (c.number != null)
                      PopupMenuItem(value: 'upto', child: Text(tr('Прочитано до этой главы'))),
                    if (group.length > 1) PopupMenuItem(value: 'other', child: Text(tr('Другие переводы'))),
                    if (c.localDir != null)
                      PopupMenuItem(value: 'remove', child: Text(tr('Удалить с устройства'))),
                  ],
                ),
              ],
            ),
    );
  }
}
