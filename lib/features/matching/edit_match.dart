import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../catalog/works_repository.dart';
import '../youtube/video_tile.dart';
import '../../core/i18n.dart';

Future<void> showEditMatch(BuildContext context, Video v) =>
    showDialog<void>(context: context, builder: (_) => _EditMatch(v));

/// Выбор произведения: локальный поиск, затем каталог в сети.
Future<int?> pickWork(BuildContext context, {String initial = ''}) =>
    showDialog<int>(context: context, builder: (_) => _PickWork(initial));

class _PickWork extends ConsumerStatefulWidget {
  const _PickWork(this.initial);
  final String initial;
  @override
  ConsumerState<_PickWork> createState() => _PickWorkState();
}

class _PickWorkState extends ConsumerState<_PickWork> {
  late final text = TextEditingController(text: widget.initial);
  var list = <WorkCard>[];
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.initial.isNotEmpty) _find();
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final q = text.text.trim();
    if (q.isEmpty) return;
    final repo = ref.read(worksProvider);
    setState(() {
      busy = true;
      error = null;
    });
    list = await repo.searchLocal(q, limit: 15);
    if (!mounted) return;
    setState(() {});
    try {
      final ids = await repo.searchOnline(q);
      final seen = {for (final w in list) w.work.id};
      list = [...list, ...await repo.byIds(ids.where((i) => !seen.contains(i)).toList())];
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Выберите произведение')),
    content: SizedBox(
      width: 460,
      height: 460,
      child: Column(
        children: [
          TextField(
            controller: text,
            autofocus: true,
            onSubmitted: (_) => _find(),
            decoration: InputDecoration(
              hintText: tr('Название'),
              suffixIcon: IconButton(
                tooltip: tr('Найти'),
                icon: const Icon(Icons.search_rounded),
                onPressed: _find,
              ),
            ),
          ),
          SizedBox(
            height: 10,
            child: busy ? const Center(child: LinearProgressIndicator(minHeight: 2)) : null,
          ),
          if (error != null) Text(error!, style: Theme.of(context).textTheme.bodySmall),
          Expanded(
            child: ListView(
              children: [
                for (final w in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: SizedBox(
                      width: 40,
                      height: 56,
                      child: Cover(w.work.coverUrl, radius: 6, width: 40),
                    ),
                    title: Text(w.work.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      [w.work.titleEn, w.work.year?.toString()].nonNulls.join(' · '),
                      maxLines: 1,
                    ),
                    onTap: () => Navigator.pop(context, w.work.id),
                  ),
                if (list.isEmpty && !busy)
                  Padding(padding: EdgeInsets.all(24), child: Text(tr('Введите название и нажмите поиск.'))),
              ],
            ),
          ),
        ],
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена')))],
  );
}

class _EditMatch extends ConsumerStatefulWidget {
  const _EditMatch(this.v);
  final Video v;
  @override
  ConsumerState<_EditMatch> createState() => _EditMatchState();
}

class _EditMatchState extends ConsumerState<_EditMatch> {
  late final from = TextEditingController(text: _f(widget.v.chapterFrom));
  late final to = TextEditingController(text: _f(widget.v.chapterTo));
  late String type = widget.v.type, language = widget.v.language;
  late int? workId = widget.v.workId ?? widget.v.suggestedWorkId;
  String? workTitle, problem;

  static String _f(double? d) => d == null ? '' : formatChapter(d);
  static double? _p(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  @override
  void initState() {
    super.initState();
    _title();
  }

  @override
  void dispose() {
    from.dispose();
    to.dispose();
    super.dispose();
  }

  Future<void> _title() async {
    if (workId == null) return;
    final w = await ref.read(worksProvider).byIds([workId!]);
    if (mounted && w.isNotEmpty) setState(() => workTitle = w.first.work.name);
  }

  Future<void> _save() async {
    final a = _p(from.text), b = _p(to.text);
    if (from.text.trim().isNotEmpty && a == null || to.text.trim().isNotEmpty && b == null) {
      return setState(() => problem = tr('Главы — это числа, например 10 или 10,5'));
    }
    if (a != null && b != null && b < a) {
      return setState(() => problem = tr('Последняя глава меньше первой'));
    }
    final ok = await guard(context, () async {
      final m = ref.read(matchingProvider);
      if (workId != widget.v.workId) await m.assign(widget.v, workId);
      await m.edit(widget.v, from: a, to: b, language: language, type: type);
      return true;
    }, done: tr('Сохранено. Обновление каналов это не изменит.'));
    if (mounted && ok == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Исправить данные')),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.v.title, style: Theme.of(context).textTheme.bodySmall),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(workTitle ?? tr('Произведение не выбрано')),
              subtitle: Text(tr('Применится ко всем видео с таким же названием')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (workId != null)
                    IconButton(
                      tooltip: tr('Отвязать'),
                      icon: const Icon(Icons.link_off_rounded),
                      onPressed: () => setState(() => workId = workTitle = null),
                    ),
                  TextButton(
                    onPressed: () async {
                      final id = await pickWork(context, initial: widget.v.parsedTitle ?? '');
                      if (id == null) return;
                      workId = id;
                      await _title();
                    },
                    child: Text(tr('Выбрать')),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: from,
                    decoration: InputDecoration(labelText: tr('С главы')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: to,
                    decoration: InputDecoration(labelText: tr('По главу')),
                  ),
                ),
              ],
            ),
            if (problem != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(problem!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField(
              initialValue: type,
              decoration: InputDecoration(labelText: tr('Тип видео')),
              items: [
                for (final e in videoTypeLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => type = v!,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField(
              initialValue: language,
              decoration: InputDecoration(labelText: tr('Язык')),
              items: [
                DropdownMenuItem(value: 'ru', child: Text(tr('Русский'))),
                DropdownMenuItem(value: 'en', child: Text(tr('Английский'))),
              ],
              onChanged: (v) => language = v!,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: _save, child: Text(tr('Сохранить'))),
    ],
  );
}
