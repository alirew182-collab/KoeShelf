import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../chapters/chapters_list.dart' show chapterLabel;

import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../home/home_screen.dart' show mediaIcons;
import '../matching/edit_match.dart' show pickWork;
import '../player/local_player.dart';
import 'download_manager.dart';
import '../../core/i18n.dart';
import '../../core/device.dart';

final _jobsProvider = StreamProvider.autoDispose((ref) => ref.watch(downloadsProvider).watch());
final _filesProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.localMedia)..orderBy([(t) => OrderingTerm.desc(t.addedAt)])).watch();
});

/// Выбор файлов с устройства; [workId] сразу привязывает их к произведению.
Future<void> importFiles(BuildContext context, WidgetRef ref, {int? workId}) => guard(context, () async {
  final dm = ref.read(downloadsProvider);
  final list = await FilePicker.pickFiles(
    // Android не знает FB2, CBZ и MOBI и сделал бы их недоступными, поэтому отбираем сами.
    type: Platform.isAndroid ? FileType.any : FileType.custom,
    allowedExtensions: Platform.isAndroid ? null : [...videoExt, ...audioExt, ...comicExt, ...bookExt, 'pdf'],
  );
  var n = 0;
  for (final f in list) {
    if (mediaKind(f.name) == null) continue;
    if (await _import(dm, f, workId) != null) n++;
  }
  if (n == 0 && list.isNotEmpty) throw AppError(tr('Этот формат не поддерживается.'));
  if (n > 0 && context.mounted) toast(context, tr('Добавлено: {0}.', [plural(n, 'файл', 'файла', 'файлов')]));
});

/// На Android выбранный файл доступен только сейчас, поэтому сохраняем копию.
Future<int?> _import(DownloadManager dm, PlatformFile f, int? workId) async {
  if (!Platform.isAndroid && f.path != null) return dm.importPath(f.path!, workId: workId);
  final dir = Directory(p.join((await dm.targetDir()).path, 'import'));
  await dir.create(recursive: true);
  var path = p.join(dir.path, DownloadManager.safeName(p.basename(f.name)));
  for (var i = 2; File(path).existsSync(); i++) {
    path = p.join(dir.path, '${p.basenameWithoutExtension(f.name)} ($i)${p.extension(f.name)}');
  }
  final part = File('$path.part');
  await f.xFile.openRead().cast<List<int>>().pipe(part.openWrite());
  await part.rename(path);
  return dm.importPath(path, workId: workId, copied: true);
}

/// Скачанные главы и очередь.
final _chaptersProvider = StreamProvider.autoDispose<List<(Chapter, Work)>>((ref) async* {
  final repo = ref.watch(chaptersProvider), db = ref.watch(dbProvider);
  Future<List<(Chapter, Work)>> load() async {
    final q = db.select(db.chapters).join([innerJoin(db.works, db.works.id.equalsExp(db.chapters.workId))])
      ..where(db.chapters.localDir.isNotNull() | db.chapters.id.isIn(repo.loading.keys))
      ..orderBy([OrderingTerm(expression: db.works.id), OrderingTerm(expression: db.chapters.sort)]);
    return [for (final r in await q.get()) (r.readTable(db.chapters), r.readTable(db.works))];
  }

  final ticks = StreamController<void>();
  final subs = [
    repo.changes.listen(ticks.add),
    db.tableUpdates(TableUpdateQuery.onTable(db.chapters)).listen(ticks.add),
  ];
  ref.onDispose(() {
    for (final s in subs) {
      s.cancel();
    }
    ticks.close();
  });
  yield await load();
  yield* ticks.stream.asyncMap((_) => load());
});

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});
  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  String? kind;
  DownloadManager get dm => ref.read(downloadsProvider);

  Future<void> _url() async {
    final u = await askText(
      context,
      tr('Скачать по ссылке на файл'),
      hint: tr('https://…/книга.epub'),
      help: tr(
        'Только файлы, которые автор разрешил скачивать: видео, аудио, CBZ, PDF или EPUB. Видео с YouTube скачать нельзя.',
      ),
      action: tr('Скачать'),
    );
    if (u != null && u.isNotEmpty && mounted) {
      await guard(context, () => dm.enqueue(u), done: tr('Добавлено в очередь.'));
    }
  }

  Future<void> _folder() => guard(context, () async {
    if (Platform.isAndroid) {
      final list = await FilePicker.pickFiles(type: FileType.image);
      if (list.isEmpty || !mounted) return;
      final name = await askText(context, tr('Название главы'), initial: tr('Новая глава'));
      if (name == null || name.isEmpty) return;
      final dir = Directory(p.join((await dm.targetDir()).path, 'import', DownloadManager.safeName(name)));
      if (dir.existsSync()) throw AppError(tr('Глава с таким названием уже есть.'));
      await dir.create(recursive: true);
      for (final f in list) {
        await f.xFile.openRead().cast<List<int>>().pipe(
          File(p.join(dir.path, p.basename(f.name))).openWrite(),
        );
      }
      await dm.importPath(dir.path, title: name, copied: true);
      return;
    }
    final d = (await FilePicker.pickDirectory(dialogTitle: tr('Папка с картинками')))?.toFilePath();
    if (d == null) return;
    // Папка с файлами книг или видео — добавляем каждый; с картинками — одна глава.
    final inside = Directory(d).listSync().whereType<File>().where((f) => mediaKind(f.path) != null).toList();
    if (inside.isEmpty) {
      final hasImages = Directory(d)
          .listSync()
          .any((f) => imageExt.contains(p.extension(f.path).replaceFirst('.', '').toLowerCase()));
      if (!hasImages) throw AppError(tr('В папке нет картинок, книг, аудио или видео.'));
      await dm.importPath(d);
    }
    for (final f in inside) {
      await dm.importPath(f.path);
    }
    if (mounted) toast(context, tr('Папка добавлена.'));
  });

  @override
  Widget build(BuildContext context) {
    final jobs = (ref.watch(_jobsProvider).value ?? const <DownloadJob>[])
        .where((j) => j.state != 'done')
        .toList();
    final files = ref.watch(_filesProvider).value ?? const <LocalMediaData>[];
    final list = kind == null
        ? files
        : files
              .where(
                (f) => switch (kind) {
                  'read' => !{'video', 'audio'}.contains(f.kind),
                  _ => f.kind == kind,
                },
              )
              .toList();
    final pad = pagePadding(context), chapters = ref.watch(_chaptersProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Загрузки и файлы')),
        actions: [
          MenuAnchor(
            builder: (_, c, _) => IconButton(
              tooltip: tr('Добавить'),
              icon: const Icon(Icons.add_rounded),
              onPressed: () => c.isOpen ? c.close() : c.open(),
            ),
            menuChildren: [
              MenuItemButton(
                leadingIcon: const Icon(Icons.file_open_outlined),
                onPressed: () => importFiles(context, ref),
                child: Text(tr('Файлы с устройства')),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.photo_library_outlined),
                onPressed: _folder,
                child: Text(Platform.isAndroid ? tr('Глава из картинок') : tr('Папка')),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.link_rounded),
                onPressed: _url,
                child: Text(tr('Прямая ссылка')),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: files.isEmpty && jobs.isEmpty && chapters.isEmpty
          ? EmptyState(
              icon: Icons.offline_pin_outlined,
              title: tr('Файлов пока нет'),
              text: tr(
                'Добавьте свои видео, аудиокниги, комиксы и книги: CBZ, PDF, EPUB, FB2, MOBI, DOCX, TXT. Они открываются без интернета.',
              ),
              action: tr('Добавить файлы'),
              onAction: () => importFiles(context, ref),
            )
          : ListView(
              padding: EdgeInsets.symmetric(horizontal: pad - 8, vertical: 8),
              children: [
                if (chapters.isNotEmpty)
                  ExpansionTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(tr('Главы: {0}', [chapters.length])),
                    subtitle: ref.read(chaptersProvider).waiting == null
                        ? null
                        : Text(ref.read(chaptersProvider).waiting!),
                    initiallyExpanded: chapters.any((c) => c.$1.localDir == null),
                    children: [for (final c in chapters) _chapter(c.$1, c.$2)],
                  ),
                if (jobs.isNotEmpty)
                  ValueListenableBuilder(
                    valueListenable: dm.speeds,
                    builder: (_, speeds, _) =>
                        Column(children: [for (final j in jobs) _job(j, speeds[j.id])]),
                  ),
                if (files.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final e in {
                          'video': tr('Видео'),
                          'audio': tr('Аудио'),
                          'read': tr('Чтение'),
                        }.entries)
                          FilterChip(
                            label: Text(e.value),
                            showCheckmark: false,
                            selected: kind == e.key,
                            onSelected: (v) => setState(() => kind = v ? e.key : null),
                          ),
                      ],
                    ),
                  ),
                for (final m in list) _file(m, list),
              ],
            ),
    );
  }

  Widget _chapter(Chapter c, Work w) {
    final repo = ref.read(chaptersProvider), v = repo.loading[c.id], bad = v != null && v < 0;
    return ListTile(
      title: Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          chapterLabel(c),
          if (bad)
            repo.errors[c.id] ?? tr('Ошибка')
          else if (v != null)
            tr('Скачивается: {0}%', [(v * 100).round()])
          else
            tr('Скачано'),
        ].join(' · '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (bad)
            IconButton(
              tooltip: tr('Повторить'),
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => repo.download([c]),
            ),
          IconButton(
            tooltip: c.localDir == null ? tr('Отменить загрузку') : tr('Удалить с устройства'),
            icon: Icon(c.localDir == null ? Icons.close_rounded : Icons.delete_outline_rounded),
            onPressed: () async {
              if (c.localDir == null) return repo.cancel(c.id);
              final ok = await confirm(
                context,
                tr('Удалить главу с устройства?'),
                tr('Место чтения останется. Главу можно скачать снова.'),
                action: tr('Удалить'),
              );
              if (ok) await repo.removeLocal(c);
            },
          ),
        ],
      ),
      onTap: () => context.push('/chapter/${Uri.encodeComponent(c.id)}'),
    );
  }

  Widget _job(DownloadJob j, double? speed) {
    final t = Theme.of(context),
        v = j.total == null || j.total == 0 ? null : (j.received / j.total!).clamp(0.0, 1.0);
    final left = speed == null || speed <= 0 || j.total == null
        ? null
        : ((j.total! - j.received) / speed).round();
    final info = switch (j.state) {
      'running' => [
        j.total == null
            ? formatBytes(j.received)
            : tr('{0} из {1}', [formatBytes(j.received), formatBytes(j.total!)]),
        if (speed != null) tr('{0}/с', [formatBytes(speed)]),
        if (left != null && left > 0) tr('осталось {0}', [formatDuration(left)]),
      ].join(' · '),
      'paused' => tr('Пауза · {0}', [formatBytes(j.received)]),
      'failed' => j.error ?? tr('Не удалось скачать'),
      'canceled' => tr('Отменено'),
      _ => switch (dm.waiting.value) {
        'wifi' => tr('Ждёт Wi-Fi'),
        'offline' => tr('Ждёт сеть'),
        _ => tr('В очереди'),
      },
    };
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(j.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (v != null) Text('${(v * 100).floor()}%'),
                if (j.state == 'queued' && dm.waiting.value == 'wifi')
                  TextButton(onPressed: dm.goNow, child: Text(tr('Скачать сейчас'))),
                if (j.state == 'running' || j.state == 'queued')
                  IconButton(
                    tooltip: tr('Пауза'),
                    icon: const Icon(Icons.pause_rounded),
                    onPressed: () => dm.pause(j.id),
                  ),
                if (j.state == 'paused' || j.state == 'failed')
                  IconButton(
                    tooltip: j.state == 'failed' ? tr('Повторить') : tr('Продолжить'),
                    icon: Icon(j.state == 'failed' ? Icons.refresh_rounded : Icons.play_arrow_rounded),
                    onPressed: () => dm.resume(j.id),
                  ),
                IconButton(
                  tooltip: j.state == 'canceled' ? tr('Убрать') : tr('Отменить'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => j.state == 'canceled' ? dm.forget(j.id) : dm.cancel(j),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (j.state == 'running' || v != null) LinearProgressIndicator(value: v, minHeight: 4),
                  const SizedBox(height: 6),
                  Text(
                    info,
                    style: t.textTheme.bodySmall!.copyWith(
                      color: j.state == 'failed' ? t.colorScheme.error : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _file(LocalMediaData m, List<LocalMediaData> list) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
    leading: Icon(mediaIcons[m.kind], color: Theme.of(context).colorScheme.primary),
    title: Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      [
        if (m.kind != 'folder')
          m.kind == 'video'
              ? tr('видео')
              : m.kind == 'audio'
              ? tr('аудио')
              : m.kind.toUpperCase()
        else
          tr('картинки'),
        if (m.sizeBytes != null) formatBytes(m.sizeBytes!),
        if (m.chapter != null) tr('глава {0}', [formatChapter(m.chapter!)]),
      ].join(' · '),
    ),
    onTap: () => openMedia(context, ref, m, playlist: list),
    trailing: PopupMenuButton<String>(
      tooltip: tr('Действия'),
      onSelected: (v) => _action(v, m),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'work', child: Text(tr('Привязать к произведению'))),
        PopupMenuItem(value: 'chapter', child: Text(tr('Указать главу'))),
        PopupMenuItem(value: 'rename', child: Text(tr('Переименовать'))),
        if (Platform.isWindows) PopupMenuItem(value: 'folder', child: Text(tr('Показать в папке'))),
        PopupMenuItem(value: 'delete', child: Text(tr('Убрать'))),
      ],
    ),
  );

  Future<void> _action(String a, LocalMediaData m) => guard(context, () async {
    final db = ref.read(dbProvider);
    Future<void> write(LocalMediaCompanion c) =>
        (db.update(db.localMedia)..where((t) => t.id.equals(m.id))).write(c);
    switch (a) {
      case 'work':
        final id = await pickWork(context, initial: m.title);
        if (id != null) await write(LocalMediaCompanion(workId: Value(id)));
      case 'chapter':
        final s = await askText(
          context,
          tr('Номер главы'),
          initial: m.chapter == null ? '' : formatChapter(m.chapter!),
        );
        if (s != null) {
          await write(LocalMediaCompanion(chapter: Value(double.tryParse(s.replaceAll(',', '.')))));
        }
      case 'rename':
        final s = await askText(
          context,
          tr('Название'),
          initial: m.title,
          help: tr('Имя файла на диске не изменится.'),
        );
        if (s != null && s.isNotEmpty) await write(LocalMediaCompanion(title: Value(s)));
      case 'folder':
        await Process.start(systemExe('explorer'), ['/select,', m.path]);
      case 'delete':
        final own = await dm.owns(m);
        if (!context.mounted) return;
        final ok = await confirm(
          context,
          own ? tr('Удалить «{0}»?', [m.title]) : tr('Убрать «{0}»?', [m.title]),
          own
              ? tr('Файл будет удалён с устройства насовсем: {0}', [m.path])
              : tr('Запись исчезнет из KoeShelf. Сам файл останется на месте.'),
          action: own ? tr('Удалить') : tr('Убрать'),
        );
        if (!ok) return;
        final player = ref.read(localPlayerProvider);
        if (player.current?.id == m.id) await player.close();
        await dm.removeMedia(m, deleteFile: true);
    }
  });
}
