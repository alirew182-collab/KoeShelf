import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/exit.dart';
import '../../core/i18n.dart';
import '../../core/links.dart' show appChannel;
import '../../core/media_check.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../reader/formats.dart' show decodeText;
import '../speech/speech.dart';
import '../speech/voice_engine.dart';
import '../voices/voices_screen.dart' show ensureVoice;
import 'line_sheet.dart';
import 'project.dart';
import 'publish_sheet.dart';
import 'subtitles.dart';
import 'timeline.dart';

/// Сохраняет готовый файл туда, куда укажет человек. Ничего никуда не отправляет.
Future<void> saveCopy(BuildContext context, File f, String name) async {
  // В Windows копируем файл целиком на диске: часовая дорожка не должна проходить через память.
  // На Android файл переписывает сама система, кусками.
  if (Platform.isAndroid) {
    final bool? ok;
    try {
      ok = await appChannel.invokeMethod<bool>('save', {'path': f.path, 'name': name});
    } on PlatformException {
      throw AppError(tr('В эту папку сохранить не получилось. Попробуйте ещё раз и выберите другую.'));
    }
    if (ok == true && context.mounted) toast(context, tr('Файл сохранён.'));
    return;
  }
  final uri = await FilePicker.saveFile(
    fileName: name,
    bytes: Uint8List(0),
    mimeType: 'application/octet-stream',
  );
  if (uri == null) return;
  await f.copy(uri.toFilePath());
  if (context.mounted) toast(context, tr('Сохранено: {0}', [uri.toFilePath()]));
}

String fileName(String s) {
  final n = s.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  return n.isEmpty ? 'KoeShelf' : (n.length > 80 ? n.substring(0, 80) : n);
}

class ProjectScreen extends ConsumerStatefulWidget {
  const ProjectScreen(this.id, {super.key});
  final int id;
  @override
  ConsumerState<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends ConsumerState<ProjectScreen> with KeepsPlace {
  DubEditor? e;
  Object? failed;
  int at = 0, page = 0;
  int? selected;
  bool playing = false, busy = false;
  String find = '';
  final _subs = <StreamSubscription<Object?>>[];

  /// Немое видео проекта идёт рядом с дорожкой.
  Player? film;
  VideoController? view;

  @override
  void initState() {
    super.initState();
    _open();
  }

  /// Программу закрывают или сворачивают: последняя правка ждать полсекунды не должна.
  @override
  Future<void> savePlace() async => e?.flush();

  Future<void> _open() async {
    try {
      final x = await DubEditor.open(ref.read(studioProvider), widget.id);
      if (!mounted) return await x.close();
      unawaited(ref.read(speechProvider).stop());
      _subs
        ..add(
          x.player.stream.position.listen((d) {
            if (x.whole) _at(d.inMilliseconds);
          }),
        )
        ..add(
          x.player.stream.playing.listen((v) {
            setState(() => playing = v);
            if (x.whole || !v) unawaited(v ? film?.play() : film?.pause());
          }),
        );
      x.addListener(() => mounted ? setState(() {}) : null);
      setState(() => e = x);
      await _film();
    } catch (err) {
      if (mounted) setState(() => failed = err);
    }
  }

  void _at(int ms) {
    final d = e!.dub;
    setState(() {
      at = ms;
      final now = d.lines.where((l) => l.kind != 'import' && ms >= l.start && ms < l.end).firstOrNull;
      if (playing && now != null) {
        selected = now.id;
        if (now.region != null) page = now.region!.page;
      }
    });
    final f = film;
    if (f != null && playing && (f.state.position.inMilliseconds - ms).abs() > 250) {
      unawaited(f.seek(Duration(milliseconds: ms)));
    }
  }

  Future<void> _film() async {
    final path = e!.dub.video;
    if (path == null || !File(path).existsSync()) {
      final old = film;
      setState(() => film = view = null);
      return old?.dispose();
    }
    await checkMedia(path);
    final f = film ??= Player(configuration: ownFiles);
    view ??= VideoController(f);
    await f.setVolume(0);
    await f.open(Media(path), play: false);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    unawaited(film?.dispose());
    unawaited(e?.close());
    super.dispose();
  }

  Future<void> _busy(Future<void> Function() f) async {
    setState(() => busy = true);
    await guard(context, f);
    if (mounted) setState(() => busy = false);
  }

  Future<void> _play() async {
    if (playing) return e!.player.pause();
    await _busy(() => e!.play(from: at >= e!.dub.end - 50 ? 0 : at));
  }

  void _seek(int ms) {
    setState(() => at = ms);
    if (e!.whole) unawaited(e!.player.seek(Duration(milliseconds: ms)));
    unawaited(film?.seek(Duration(milliseconds: ms)));
  }

  void _edit(Line l) {
    unawaited(e!.player.pause());
    setState(() {
      selected = l.id;
      at = l.start;
      if (l.region != null) page = l.region!.page;
    });
    unawaited(film?.seek(Duration(milliseconds: l.start)));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // Смахнуть окно посреди записи нельзя: сначала запись сохраняется.
      enableDrag: false,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * (film == null ? 0.9 : 0.62),
        ),
        child: LineSheet(
          e!,
          l.id,
          onRecord: (start, on) {
            if (on) unawaited(film?.seek(Duration(milliseconds: start)).then((_) => film?.play()));
            if (!on) unawaited(film?.pause());
          },
        ),
      ),
    );
  }

  void _add() {
    late Line l;
    e!.edit(() {
      final d = e!.dub;
      l = Line(id: d.nextId, role: d.roles.first.id, start: at > 0 ? at : d.end);
      d.lines.add(l);
      d.sort();
    });
    _edit(l);
  }

  Future<void> _text() async {
    final s = await askText(
      context,
      tr('Вставьте текст'),
      hint: tr('Лина: Ты пришёл?\nРассказчик: Он молчал.'),
      help: tr('Каждая строка станет фразой. Имя с двоеточием назначит персонажа.'),
      action: tr('Добавить'),
      lines: 10,
    );
    if (s != null && s.isNotEmpty) e!.edit(() => e!.dub.addText(s));
  }

  Future<void> _subtitles() async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['srt', 'vtt', 'txt']);
    if (f == null || !mounted) return;
    await guard(context, () async {
      final s = decodeText(await f.xFile.readAsBytes()), l = parseSubtitles(s);
      if (l.isEmpty && !s.contains('-->')) return e!.edit(() => e!.dub.addText(s));
      if (l.isEmpty) throw AppError(tr('В этом файле нет фраз со временем.'));
      e!.edit(() => e!.dub.addCues(l));
    });
  }

  Future<void> _music() async {
    final f = await FilePicker.pickFile(type: FileType.media);
    if (f?.path == null) return;
    await _busy(() async {
      final x = e!, out = p.join(x.dir, 'imp_${DateTime.now().millisecondsSinceEpoch}.wav');
      final w = await x.studio.toWav(f!.path!, out);
      x.edit(() {
        final d = x.dub;
        d.lines.add(
          Line(
            id: d.nextId,
            role: d.roleNamed(tr('Музыка и звуки')).id,
            start: at,
            length: w.ms,
            full: w.ms,
            file: p.basename(out),
            kind: 'import',
            volume: 0.25,
          ),
        );
        d.sort();
      });
    });
  }

  Future<void> _video() async {
    final f = await FilePicker.pickFile(type: FileType.video);
    if (f?.path == null) return;
    e!.edit(() => e!.dub.video = f!.path);
    await _busy(_film);
  }

  /// Все фразы без звука — голосом программы, у каждого персонажа своим.
  Future<void> _speakAll() => _busy(() async {
    if (!await ensureVoice(context, ref, e!.language)) return;
    final x = e!, todo = x.dub.lines.where((l) => l.file == null && l.text.trim().isNotEmpty).toList();
    if (todo.isEmpty) throw AppError(tr('Все фразы уже со звуком.'));
    for (final l in todo) {
      if (!mounted) return;
      final f = await x.studio.speak(l, x.dub.roleOf(l), x.language, x.dir);
      await x.attach(l, f.path, 'tts');
    }
    if (x.dub.overlaps.isNotEmpty && mounted) {
      toast(context, tr('Некоторые фразы накладываются. «Поставить друг за другом» их разведёт.'));
    }
  });

  Future<void> _shift() async {
    final s = await askText(
      context,
      tr('Сдвинуть все фразы'),
      hint: '-0,5',
      help: tr('Секунды: со знаком минус — раньше, без знака — позже.'),
      action: tr('Сдвинуть'),
    );
    final v = double.tryParse((s ?? '').replaceAll(',', '.').replaceAll('−', '-'));
    if (v != null) e!.edit(() => e!.dub.shift((v * 1000).round()));
  }

  /// Находит фразы на страницах и ставит их по порядку чтения.
  Future<void> _recognize() => _busy(() async {
    final x = e!, rtl = ref.read(settingsProvider).raw['reader_rtl'] == '1';
    var found = 0;
    for (var i = 0; i < x.dub.pages.length; i++) {
      if (!mounted) return;
      if (x.dub.lines.any((l) => l.region?.page == i)) continue;
      setState(() => page = i);
      final bytes = await File(p.join(x.dir, x.dub.pages[i])).readAsBytes();
      final l = await ref.read(pageTextProvider).read(bytes, x.language, rtl: rtl);
      final size = await decodeImageFromList(bytes);
      x.edit(() {
        for (final b in l) {
          found++;
          x.dub.lines.add(
            Line(
              id: x.dub.nextId,
              role: x.dub.roles.first.id,
              text: b.text,
              start: x.dub.end + 300,
              length: Dub.guess(b.text),
              region: Region(i, b.x / size.width, b.y / size.height, b.w / size.width, b.h / size.height),
            ),
          );
        }
      });
      size.dispose();
    }
    if (mounted) toast(context, tr('Найдено фраз: {0}. Проверьте текст: распознавание ошибается.', [found]));
  });

  Future<void> _publish() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 680),
    builder: (_) => PublishSheet(e!),
  );

  Future<void> _export(String what) => _busy(() async {
    final x = e!, name = fileName(x.title);
    if (what == 'zip') {
      final f = await x.flush().then((_) => x.studio.pack(x.id, p.join(x.dir, 'preview_pack.zip')));
      if (mounted) await saveCopy(context, f, '$name.koedub.zip');
      return;
    }
    if (what == 'wav') {
      final out = p.join(x.dir, 'preview_export.wav');
      await x.export(out);
      final gone = x.missing.length;
      if (gone > 0 && mounted) {
        toast(context, tr('Без звука остались фразы, чьи файлы пропали: {0}. Их видно в списке.', [gone]));
      }
      if (mounted) await saveCopy(context, File(out), '$name.wav');
      return;
    }
    final c = x.dub.cues;
    if (c.isEmpty) throw AppError(tr('В проекте нет текста.'));
    final s = switch (what) {
      'srt' => toSrt(c),
      'vtt' => toVtt(c),
      _ => [for (final l in c) l.who == null ? l.text : '${l.who}: ${l.text}'].join('\n'),
    };
    final f = File(p.join(x.dir, 'preview_text.$what'));
    await f.writeAsBytes(utf8.encode(s));
    if (mounted) await saveCopy(context, f, '$name.$what');
  });

  Future<void> _roles() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _Roles(e!),
  );

  @override
  Widget build(BuildContext context) {
    final x = e;
    if (x == null) {
      return Scaffold(
        appBar: AppBar(),
        body: failed == null
            ? const Loading()
            : EmptyState(
                icon: Icons.error_outline_rounded,
                title: tr('Проект не открылся'),
                text: errorText(failed!),
              ),
      );
    }
    final d = x.dub, wide = MediaQuery.sizeOf(context).width >= 900;
    final stage = d.comic
        ? _comic(x)
        : view != null
        ? ColoredBox(
            color: Colors.black,
            child: Video(controller: view!, controls: NoVideoControls),
          )
        : null;
    final list = _list(x);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): x.undo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): x.redo,
        const SingleActivator(LogicalKeyboardKey.space, control: true): _play,
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _add,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(x.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: tr('Отменить действие'),
                onPressed: x.canUndo ? x.undo : null,
                icon: const Icon(Icons.undo_rounded),
              ),
              IconButton(
                tooltip: tr('Повторить действие'),
                onPressed: x.canRedo ? x.redo : null,
                icon: const Icon(Icons.redo_rounded),
              ),
              IconButton(
                tooltip: tr('Персонажи'),
                onPressed: _roles,
                icon: const Icon(Icons.groups_outlined),
              ),
              PopupMenuButton<String>(
                tooltip: tr('Добавить и изменить'),
                icon: const Icon(Icons.add_circle_outline_rounded),
                enabled: !busy,
                onSelected: (v) => switch (v) {
                  'text' => _text(),
                  'subs' => _subtitles(),
                  'music' => _music(),
                  'video' => _video(),
                  'ocr' => _recognize(),
                  'tts' => _speakAll(),
                  'order' => x.edit(d.arrange),
                  'level' => _busy(x.level),
                  _ => _shift(),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'text', child: Text(tr('Вставить текст'))),
                  PopupMenuItem(value: 'subs', child: Text(tr('Импорт субтитров или текста'))),
                  PopupMenuItem(value: 'music', child: Text(tr('Музыка или звук из файла'))),
                  if (!d.comic) PopupMenuItem(value: 'video', child: Text(tr('Видео для озвучки'))),
                  if (d.comic) PopupMenuItem(value: 'ocr', child: Text(tr('Найти фразы на страницах'))),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'tts', child: Text(tr('Озвучить остальное голосом программы'))),
                  PopupMenuItem(value: 'order', child: Text(tr('Поставить друг за другом'))),
                  PopupMenuItem(value: 'level', child: Text(tr('Выровнять громкость голосов'))),
                  PopupMenuItem(value: 'shift', child: Text(tr('Сдвинуть все фразы'))),
                ],
              ),
              PopupMenuButton<String>(
                tooltip: tr('Сохранить на устройство'),
                icon: const Icon(Icons.save_alt_rounded),
                enabled: !busy,
                onSelected: (v) => v == 'kit' ? _publish() : _export(v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'wav', child: Text(tr('Звук (WAV)'))),
                  PopupMenuItem(value: 'srt', child: Text(tr('Субтитры для YouTube (SRT)'))),
                  PopupMenuItem(value: 'vtt', child: Text(tr('Субтитры, WebVTT'))),
                  PopupMenuItem(value: 'txt', child: Text(tr('Текст'))),
                  PopupMenuItem(value: 'kit', child: Text(tr('Набор для публикации'))),
                  PopupMenuItem(value: 'zip', child: Text(tr('Весь проект одним файлом'))),
                ],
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
          body: Column(
            children: [
              if (x.lost.isNotEmpty)
                MaterialBanner(
                  content: Text(
                    tr('Осталась запись, которая не успела попасть в проект: {0}.', [
                      plural(x.lost.length, 'файл', 'файла', 'файлов'),
                    ]),
                  ),
                  actions: [
                    TextButton(onPressed: () => setState(() => x.lost = []), child: Text(tr('Позже'))),
                    FilledButton(
                      onPressed: busy ? null : () => _busy(() async => x.restore()),
                      child: Text(tr('Вернуть в проект')),
                    ),
                  ],
                ),
              Expanded(
                child: stage == null
                    ? list
                    : wide
                    ? Row(
                        children: [
                          Expanded(child: list),
                          Expanded(child: stage),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(flex: 2, child: stage),
                          Expanded(flex: 3, child: list),
                        ],
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    IconButton.filled(
                      tooltip: playing ? tr('Пауза') : tr('Прослушать проект'),
                      onPressed: busy ? null : _play,
                      icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('${_clock(at)} / ${_clock(d.end)}')),
                    FilledButton.tonalIcon(
                      onPressed: _add,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(tr('Фраза')),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: (38 + 44.0 * d.roles.length).clamp(110, wide ? 220 : 140),
                child: Timeline(editor: x, at: at, onSeek: _seek, onOpen: _edit, selected: selected),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(DubEditor x) {
    final d = x.dub, bad = d.overlaps, q = find.trim().toLowerCase(), gone = x.missing;
    if (d.lines.isEmpty) {
      return EmptyState(
        icon: Icons.mic_none_rounded,
        title: tr('Пока ни одной фразы'),
        text: d.comic
            ? tr('Найдите фразы на страницах или добавьте свою.')
            : tr('Вставьте текст, загрузите субтитры или добавьте фразу и запишите её.'),
        action: d.comic ? tr('Найти фразы') : tr('Вставить текст'),
        onAction: busy ? null : (d.comic ? _recognize : _text),
      );
    }
    final l = [
      for (final l in d.lines)
        if (q.isEmpty || l.text.toLowerCase().contains(q)) l,
    ];
    return Column(
      children: [
        if (d.lines.length > 8)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => find = v),
              decoration: InputDecoration(
                hintText: tr('Найти фразу'),
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: l.length,
            itemBuilder: (context, i) {
              final v = l[i], r = d.roleOf(v);
              return ListTile(
                selected: selected == v.id,
                leading: Container(
                  width: 6,
                  height: 40,
                  decoration: BoxDecoration(color: Color(r.color), borderRadius: BorderRadius.circular(3)),
                ),
                title: Text(
                  v.text.isEmpty ? (v.kind == 'import' ? tr('Музыка и звуки') : tr('Без текста')) : v.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    '${(v.start / 1000).toStringAsFixed(1)}–${(v.end / 1000).toStringAsFixed(1)}',
                    r.name,
                    switch (v.kind) {
                      'voice' => tr('запись'),
                      'tts' => tr('голос программы'),
                      'import' => tr('файл'),
                      _ => tr('без звука'),
                    },
                    if (bad.contains(v.id)) tr('накладывается'),
                    if (gone.contains(v)) tr('файл пропал'),
                  ].join(' · '),
                ),
                trailing: v.file == null
                    ? null
                    : IconButton(
                        tooltip: tr('Прослушать'),
                        icon: const Icon(Icons.play_arrow_rounded),
                        onPressed: () => guard(context, () => x.hear(v)),
                      ),
                onTap: () => _edit(v),
              );
            },
          ),
        ),
      ],
    );
  }

  Offset? _from;
  Rect? _draw;

  /// Страница комикса: рамки фраз, новая рамка рисуется протягиванием.
  Widget _comic(DubEditor x) {
    final d = x.dub, c = Theme.of(context).colorScheme;
    page = page.clamp(0, d.pages.length - 1);
    return ColoredBox(
      color: c.surfaceContainerLowest,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: tr('Предыдущая страница'),
                onPressed: page > 0 ? () => setState(() => page--) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(tr('Страница {0} из {1}', [page + 1, d.pages.length])),
              IconButton(
                tooltip: tr('Следующая страница'),
                onPressed: page < d.pages.length - 1 ? () => setState(() => page++) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        CheckedImage(
                          key: ValueKey(d.pages[page]),
                          load: () => File(p.join(x.dir, d.pages[page])).readAsBytes(),
                          image: () => Image.file(
                            File(p.join(x.dir, d.pages[page])),
                            width: box.maxWidth,
                            fit: BoxFit.fitWidth,
                            gaplessPlayback: true,
                            cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
                            semanticLabel: tr('Страница {0} из {1}', [page + 1, d.pages.length]),
                          ),
                        ),
                        Positioned.fill(
                          child: LayoutBuilder(
                            builder: (context, b) {
                              final size = b.biggest;
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                // Долгое нажатие не спорит с прокруткой страницы.
                                onLongPressStart: (v) => _from = v.localPosition,
                                onLongPressMoveUpdate: (v) =>
                                    setState(() => _draw = Rect.fromPoints(_from!, v.localPosition)),
                                onLongPressEnd: (_) => _framed(size),
                                child: Stack(
                                  children: [
                                    for (final l in d.lines)
                                      if (l.region case final Region g when g.page == page)
                                        Positioned(
                                          left: g.x * size.width - 4,
                                          top: g.y * size.height - 4,
                                          width: g.w * size.width + 8,
                                          height: g.h * size.height + 8,
                                          child: GestureDetector(
                                            onTap: () => _edit(l),
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: selected == l.id
                                                    ? c.primary.withValues(alpha: 0.28)
                                                    : null,
                                                border: Border.all(
                                                  color: Color(d.roleOf(l).color),
                                                  width: selected == l.id ? 3 : 1.5,
                                                ),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                            ),
                                          ),
                                        ),
                                    if (_draw != null)
                                      Positioned.fromRect(
                                        rect: _draw!,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            border: Border.all(color: c.primary, width: 2),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              _draw = const Rect.fromLTWH(0.3, 0.3, 0.4, 0.1);
              _framed(const Size(1, 1), least: 0);
            },
            icon: const Icon(Icons.add_box_outlined),
            label: Text(tr('Добавить рамку')),
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(
              tr('Чтобы отметить фразу, нажмите, удерживайте и ведите рамку.'),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  void _framed(Size size, {double least = 12}) {
    final r = _draw?.intersect(Offset.zero & size);
    setState(() => _draw = null);
    if (r == null || r.width < least || r.height < least) return;
    late Line l;
    e!.edit(() {
      final d = e!.dub;
      l = Line(
        id: d.nextId,
        role: d.roles.first.id,
        start: d.end + 300,
        region: Region(
          page,
          r.left / size.width,
          r.top / size.height,
          r.width / size.width,
          r.height / size.height,
        ),
      );
      d.lines.add(l);
    });
    _edit(l);
  }
}

/// Раздаёт персонажам разные голоса. Пол угадывается по имени, угаданное не навязывается: выбор виден и меняется.
void castVoices(List<Role> roles, List<Voice> voices) {
  if (voices.isEmpty) return;
  // Скачанные голоса звучат лучше системных: сначала они.
  final all = [...voices.where((v) => v.own), ...voices.where((v) => !v.own)];
  final used = <String, int>{for (final v in all) v.id: 0};
  for (final r in roles) {
    final n = r.name.trim().toLowerCase().split(' ').first;
    const men = {
      'илья',
      'никита',
      'лука',
      'фома',
      'саша',
      'папа',
      'дядя',
      'мужчина',
      'судья',
      'юноша',
      'дедушка',
    };
    const women = {'мать', 'любовь', 'девочка', 'дочь'};
    final bool? female = women.contains(n)
        ? true
        : men.contains(n)
        ? false
        : RegExp(r'[ая]$').hasMatch(n)
        ? true
        : RegExp(r'[бвгдзйклмнпрстфхцчшщ]$').hasMatch(n)
        ? false
        : null;
    final fit = all.where((v) => female == null || v.female == female).toList();
    final from = fit.isEmpty ? all : fit;
    final v = from.reduce((a, b) => used[b.id]! < used[a.id]! ? b : a);
    used[v.id] = used[v.id]! + 1;
    r.voice = v.id;
  }
}

/// Персонажи: имя, цвет, голос программы.
class _Roles extends ConsumerStatefulWidget {
  const _Roles(this.editor);
  final DubEditor editor;
  @override
  ConsumerState<_Roles> createState() => _RolesState();
}

class _RolesState extends ConsumerState<_Roles> {
  @override
  Widget build(BuildContext context) {
    final e = widget.editor, d = e.dub, voices = ref.watch(voicesProvider).value ?? const [];
    void edit(VoidCallback f) => setState(() => e.edit(f));
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Text(tr('Персонажи'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final r in d.roles)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: tr('Сменить цвет'),
                  onPressed: () =>
                      edit(() => r.color = roleColors[(roleColors.indexOf(r.color) + 1) % roleColors.length]),
                  icon: CircleAvatar(radius: 11, backgroundColor: Color(r.color)),
                ),
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                    onPressed: () async {
                      final n = await askText(context, tr('Имя персонажа'), initial: r.name);
                      if (n != null && n.isNotEmpty) edit(() => r.name = n);
                    },
                    child: Text(r.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
                Flexible(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: voices.any((v) => v.id == r.voice) ? r.voice : '',
                    items: [
                      DropdownMenuItem(value: '', child: Text(tr('Голос по умолчанию'))),
                      for (final v in voices.where((v) => v.lang == e.language))
                        DropdownMenuItem(
                          value: v.id,
                          child: Text(v.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => edit(() => r.voice = v!.isEmpty ? null : v),
                  ),
                ),
                IconButton(
                  tooltip: tr('Удалить персонажа'),
                  onPressed: d.roles.length < 2
                      ? null
                      : () => edit(() {
                          d.roles.remove(r);
                          for (final l in d.lines.where((l) => l.role == r.id)) {
                            l.role = d.roles.first.id;
                          }
                        }),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        if (d.roles.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () async {
                if (!await ensureVoice(context, ref, e.language) || !mounted) return;
                final all = await ref.read(voicesProvider.future);
                if (!mounted) return;
                edit(
                  () => castVoices(d.roles, [
                    for (final v in all)
                      if (v.lang == e.language) v,
                  ]),
                );
                toast(context, tr('Голоса подобраны. Любой можно поменять в списке.'));
              },
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(tr('Подобрать голоса')),
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () async {
              final n = await askText(context, tr('Имя персонажа'), action: tr('Добавить'));
              if (n != null && n.isNotEmpty) edit(() => d.roleNamed(n));
            },
            icon: const Icon(Icons.person_add_alt_rounded),
            label: Text(tr('Добавить персонажа')),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('Это голоса программы. Копировать голос реального человека приложение не умеет.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

String _clock(int ms) => ms < 1000 ? '0:00' : formatDuration(ms ~/ 1000);
