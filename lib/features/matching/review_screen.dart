import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/widgets.dart';
import '../youtube/video_tile.dart';
import '../youtube/videos_query.dart';
import 'edit_match.dart';
import '../../core/i18n.dart';

final reviewProvider = StreamProvider.autoDispose<List<VideoItem>>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.dubLanguage));
  return watchVideos(
    ref.watch(dbProvider),
    where: (v) {
      final e =
          v.workId.isNull() &
          v.manual.equals(false) &
          v.removed.equals(false) &
          v.type.isIn(['dub', 'audiobook', 'recap']) &
          v.parsedTitle.isNotNull() &
          (v.confidence.isNull() | v.confidence.equals(0).not());
      return lang == 'all' ? e : e & v.language.equals(lang);
    },
    order: (v) => [OrderingTerm.desc(v.confidence), OrderingTerm.desc(v.publishedAt)],
    limit: 300,
  );
});

/// Ручная проверка: предложенные совпадения и нераспознанные названия.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final titles = <int, Work?>{};
  bool busy = false;

  Future<void> _load(Iterable<int> ids) async {
    final need = ids.where((i) => !titles.containsKey(i)).toSet().toList();
    if (need.isEmpty) return;
    for (final i in need) {
      titles[i] = null;
    }
    for (final w in await ref.read(worksProvider).byIds(need)) {
      titles[w.work.id] = w.work;
    }
    if (mounted) setState(() {});
  }

  /// Ответ меняет все видео с этим названием, поэтому его можно отменить.
  Future<void> _assign(Video v, int? id) => guard(context, () async {
    final undo = await ref.read(matchingProvider).assignWithUndo(v, id);
    if (mounted) toast(context, tr('Готово: «{0}»', [v.parsedTitle]), undo: undo);
  });

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(reviewProvider), t = Theme.of(context);
    // Одна карточка на название: ответ применяется ко всем видео с ним.
    final seen = <String>{};
    final list = [
      for (final v in data.value ?? const <VideoItem>[])
        if (seen.add(v.video.parsedTitle!)) v,
    ];
    _load(list.map((v) => v.video.suggestedWorkId).nonNulls);
    final m = ref.read(matchingProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Проверить названия')),
        actions: [
          IconButton(
            tooltip: tr('Искать названия в каталоге'),
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    final n = await guard(context, () => m.run(onlineLimit: 40));
                    if (!mounted) return;
                    setState(() => busy = false);
                    if (n != null && context.mounted) toast(context, tr('Сопоставлено видео: {0}', [n]));
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: data.isLoading
                ? const Loading()
                : list.isEmpty
                ? EmptyState(
                    icon: Icons.done_all_rounded,
                    title: tr('Всё разобрано'),
                    text: tr('Когда название из видео не удастся уверенно узнать, оно появится здесь.'),
                  )
                : ListView.separated(
                    padding: EdgeInsets.all(pagePadding(context)),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final v = list[i].video, w = titles[v.suggestedWorkId];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(v.title, style: t.textTheme.titleSmall),
                              Text(list[i].channel.title, style: t.textTheme.bodySmall),
                              const SizedBox(height: 12),
                              if (w != null)
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 44,
                                      height: 62,
                                      child: Cover(w.coverUrl, radius: 6, width: 44),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        tr('Похоже на «{0}»\nСходство {1}%', [
                                          w.name,
                                          ((v.confidence ?? 0) * 100).round(),
                                        ]),
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Text(tr('Подходящего произведения не нашлось.')),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (w != null)
                                    FilledButton(
                                      onPressed: () => _assign(v, w.id),
                                      child: Text(tr('Да, это оно')),
                                    ),
                                  OutlinedButton(
                                    onPressed: () async {
                                      final id = await pickWork(context, initial: v.parsedTitle!);
                                      if (id != null) await _assign(v, id);
                                    },
                                    child: Text(tr('Выбрать другое')),
                                  ),
                                  TextButton(
                                    onPressed: () => _assign(v, null),
                                    child: Text(tr('Пропустить')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
