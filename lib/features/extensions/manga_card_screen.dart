import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../catalog/remote_work.dart';
import '../chapters/chapters_list.dart';
import '../library/library_repository.dart';
import '../reader/translate.dart' show openChapter;
import '../spaces/together_screen.dart' show readTogether;
import '../works/work_screen.dart' show entryProvider, workDetailsProvider;
import 'engine.dart';

/// Карточка манги с одного сайта: описание, «Читать» и главы. Озвучек, аниме и других сайтов здесь нет.
class MangaCardScreen extends ConsumerStatefulWidget {
  const MangaCardScreen(this.id, {super.key, this.source});
  final int id;
  final String? source;
  @override
  ConsumerState<MangaCardScreen> createState() => _MangaCardScreenState();
}

class _MangaCardScreenState extends ConsumerState<MangaCardScreen> {
  List<ExtSource> linked = const [];
  ExtSource? source;
  bool loaded = false, whole = false;

  @override
  void initState() {
    super.initState();
    _link();
  }

  Future<void> _connect() async {
    await context.push('/sources');
    if (mounted) await _link();
  }

  Future<void> _link() => ref.read(extensionsProvider).linked(widget.id).then((l) {
    if (!mounted) return;
    setState(() {
      linked = l;
      source =
          l.where((s) => s.id == widget.source).firstOrNull ?? (widget.source == null ? l.firstOrNull : null);
      loaded = true;
    });
  });

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workDetailsProvider(widget.id)), d = data.value;
    if (d == null || !loaded) {
      return Scaffold(
        appBar: AppBar(),
        body: d == null && !data.isLoading
            ? EmptyState(icon: Icons.menu_book_outlined, title: tr('Произведение не найдено'))
            : const Loading(),
      );
    }
    final w = d.work, p = pagePadding(context), s = source, t = Theme.of(context);
    final entry = ref.watch(entryProvider(widget.id)).value;
    final lib = ref.read(libraryProvider);
    final cover = AspectRatio(
      aspectRatio: 0.7,
      child: Cover(w.coverUrl, title: w.name, radius: 14, width: 420),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(w.name, style: t.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          [
            kindLabels[w.kind] ?? w.kind,
            ?workStatusLabels[w.status],
            ?w.author,
            ?s?.name,
          ].where((x) => x.isNotEmpty).join(' · '),
          style: TextStyle(color: t.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (s != null) ?_read(w, s),
            OutlinedButton.icon(
              onPressed: () => _shelf(entry, lib),
              icon: Icon(entry == null ? Icons.add_rounded : Icons.check_rounded),
              label: Text(entry == null ? tr('На полку') : libraryStatuses[entry.status] ?? entry.status),
            ),
          ],
        ),
        if (w.about case final String about) ...[
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Text(
              about,
              maxLines: whole ? null : 4,
              overflow: whole ? null : TextOverflow.ellipsis,
              style: const TextStyle(height: 1.55),
            ),
          ),
          if (about.length > 160)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => whole = !whole),
              child: Text(whole ? tr('Свернуть') : tr('Читать полностью')),
            ),
        ],
      ],
    );
    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'together' => readTogether(context, ref),
              'more' => context.push('/work/${widget.id}'),
              _ => setState(() => source = linked.firstWhere((x) => x.id == v)),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'together', child: Text(tr('Читать вместе'))),
              PopupMenuItem(value: 'more', child: Text(tr('Озвучки и аниме'))),
              for (final x in linked)
                if (x.id != s?.id) PopupMenuItem(value: x.id, child: Text(tr('Читать с «{0}»', [x.name]))),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(p, 4, p, 0),
            child: isWide(context) || MediaQuery.orientationOf(context) == Orientation.landscape
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: isWide(context) ? 240 : 160, child: cover),
                      const SizedBox(width: 28),
                      Expanded(child: info),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: SizedBox(width: 176, child: cover)),
                      const SizedBox(height: 14),
                      info,
                    ],
                  ),
          ),
          if (s != null)
            ChaptersList(w, key: ValueKey(s.id), source: s)
          else
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: EmptyState(
                icon: Icons.extension_off_outlined,
                title: tr('Этот сайт отключён'),
                text: tr(
                  'Место чтения и скачанные главы на месте. Подключите сайт снова, чтобы читать дальше.',
                ),
                action: tr('Подключить сайт'),
                onAction: _connect,
              ),
            ),
        ],
      ),
    );
  }

  /// Начать или продолжить с этого сайта.
  Widget? _read(Work w, ExtSource s) {
    final all = [for (final c in ref.watch(siteChaptersProvider((w.id, s.id))).value ?? const <Chapter>[]) c];
    final read = ref.watch(chapterProgressProvider(w.id)).value ?? const <String, ChapterProgressData>{};
    final next = nextChapter(all, read), searching = ref.watch(chaptersSearching(w.id));
    final begun = all.any((c) => read[c.id] != null);
    // Почему глав нет и что нажать, написано ниже, в самом списке.
    if (next == null && ref.watch(chaptersFailed(w.id))) return null;
    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size(150, 52)),
      onPressed: next == null ? null : () => openChapter(context, ref, next, plain: true),
      icon: const Icon(Icons.auto_stories_rounded),
      label: Text(
        next == null
            ? searching
                  ? tr('Ищем главы…')
                  : tr('Глав пока нет')
            : begun
            ? tr('Продолжить: {0}', [chapterLabel(next)])
            : tr('Читать'),
      ),
    );
  }

  void _shelf(LibraryEntry? e, LibraryRepository lib) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final x in libraryStatuses.entries)
            ListTile(
              leading: Icon(e?.status == x.key ? Icons.check_rounded : null),
              title: Text(x.value),
              onTap: () {
                Navigator.pop(c);
                lib.save(widget.id, LibraryEntriesCompanion(status: Value(x.key)));
              },
            ),
          if (e != null)
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(tr('Убрать с полки')),
              onTap: () async {
                Navigator.pop(c);
                if (await confirm(
                  context,
                  tr('Убрать с полки?'),
                  tr('Оценка, заметки и отметки глав будут удалены.'),
                  action: tr('Убрать'),
                )) {
                  await lib.remove(widget.id);
                }
              },
            ),
        ],
      ),
    ),
  );
}
