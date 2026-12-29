import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../reader/book.dart';
import 'project.dart';

final _projects = StreamProvider.autoDispose<List<DubProject>>((ref) => ref.watch(studioProvider).watch());

class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});
  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  bool busy = false;

  Future<void> _run(Future<int?> Function() f) async {
    setState(() => busy = true);
    final id = await guard(context, f);
    if (!mounted) return;
    setState(() => busy = false);
    if (id != null) unawaited(context.push('/studio/$id'));
  }

  /// Название придумывать не нужно: переименовать можно в меню проекта.
  Future<void> _new() => _run(() => ref.read(studioProvider).create(tr('Моя озвучка')));

  /// Страницы берутся из файлов человека: комикс из «Загрузок» или картинки с диска.
  Future<void> _comic() async {
    final db = ref.read(dbProvider);
    final l = await (db.select(db.localMedia)..where((t) => t.kind.isIn(['cbz', 'folder', 'image']))).get();
    if (!mounted) return;
    final pick = await showModalBottomSheet<Object>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (c) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 14),
        children: [
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text(tr('Выбрать картинки с устройства')),
            onTap: () => Navigator.pop(c, 'files'),
          ),
          for (final m in l)
            ListTile(
              leading: const Icon(Icons.auto_stories_outlined),
              title: Text(m.title),
              onTap: () => Navigator.pop(c, m),
            ),
        ],
      ),
    );
    if (pick == null) return;
    final studio = ref.read(studioProvider);
    if (pick is LocalMediaData) {
      return _run(() async {
        final b = await ImageBook.open(pick.path, pick.kind);
        return studio.createComic(pick.title, b.length, b.page, workId: pick.workId);
      });
    }
    final f = await FilePicker.pickFiles(type: FileType.image);
    if (f.isEmpty) return;
    final sorted = [...f]..sort((a, b) => naturalCompare(a.name, b.name));
    return _run(() => studio.createComic(tr('Комикс'), sorted.length, (i) => sorted[i].xFile.readAsBytes()));
  }

  Future<void> _import() async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['zip']);
    if (f?.path == null) return;
    await _run(() => ref.read(studioProvider).unpack(f!.path!));
  }

  Future<void> _menu(DubProject x, String v) async {
    final s = ref.read(studioProvider);
    if (v == 'name') {
      final n = await askText(context, tr('Название проекта'), initial: x.title);
      if (n != null && n.isNotEmpty) await s.rename(x.id, n);
      return;
    }
    final ok = await confirm(
      context,
      tr('Удалить проект «{0}»?', [x.title]),
      tr('Записи и страницы проекта удалятся с устройства. Вернуть их будет нельзя.'),
      action: tr('Удалить'),
    );
    if (ok && mounted) await guard(context, () => s.delete(x.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(_projects), pad = pagePadding(context), t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Студия')),
        actions: [
          IconButton(
            tooltip: tr('Помощь'),
            onPressed: () => context.push('/guides'),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
        bottom: busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(pad, 8, pad, 32),
        children: [
          Text(
            tr('Озвучивайте текст, видео и комиксы. Записи остаются на устройстве.'),
            style: t.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : _new,
                icon: const Icon(Icons.mic_rounded),
                label: Text(tr('Озвучить текст или видео')),
              ),
              FilledButton.tonalIcon(
                onPressed: busy ? null : _comic,
                icon: const Icon(Icons.auto_stories_rounded),
                label: Text(tr('Озвучить комикс')),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/listen'),
                icon: const Icon(Icons.record_voice_over_outlined),
                label: Text(tr('Прочитать вслух')),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : _import,
                icon: const Icon(Icons.unarchive_outlined),
                label: Text(tr('Открыть сохранённый проект')),
              ),
            ],
          ),
          const SizedBox(height: 24),
          switch (l) {
            AsyncData(value: final l) when l.isEmpty => EmptyState(
              icon: Icons.graphic_eq_rounded,
              title: tr('Проектов пока нет'),
              text: tr('Начните с короткого отрывка на минуту: так проще освоиться.'),
            ),
            AsyncData(value: final l) => Column(children: [for (final x in l) _tile(x)]),
            AsyncError(:final error) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: tr('Не удалось открыть список'),
              text: errorText(error),
            ),
            _ => const Loading(),
          },
        ],
      ),
    );
  }

  Widget _tile(DubProject x) {
    final d = Dub.parse(x.data), done = d.lines.where((l) => l.file != null).length;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(d.comic ? Icons.auto_stories_outlined : Icons.graphic_eq_rounded),
      title: Text(x.title),
      subtitle: Text(
        [
          if (d.lines.isEmpty)
            tr('пока без фраз')
          else ...[
            tr('со звуком {0} из {1}', [done, d.lines.length]),
            formatDuration(d.end ~/ 1000),
          ],
          x.language.toUpperCase(),
        ].join(' · '),
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (v) => _menu(x, v),
        itemBuilder: (_) => [
          PopupMenuItem(value: 'name', child: Text(tr('Переименовать'))),
          PopupMenuItem(value: 'delete', child: Text(tr('Удалить'))),
        ],
      ),
      onTap: () => context.push('/studio/${x.id}'),
    );
  }
}
