import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../voices/voices_screen.dart';
import 'project.dart';
import 'timeline.dart';

/// Одна фраза: текст, запись или синтез, обрезка, громкость, время.
class LineSheet extends ConsumerStatefulWidget {
  const LineSheet(this.editor, this.id, {super.key, this.onRecord});
  final DubEditor editor;
  final int id;

  /// Видео проекта идёт вместе с записью, без звука.
  final void Function(int start, bool on)? onRecord;
  @override
  ConsumerState<LineSheet> createState() => _LineSheetState();
}

class _LineSheetState extends ConsumerState<LineSheet> {
  late int id = widget.id;
  DubEditor get e => widget.editor;
  Line? get line => e.dub.lines.where((l) => l.id == id).firstOrNull;
  late final text = TextEditingController(text: line?.text);
  final recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _level;
  int count = 0, seconds = 0;
  double level = 0, _loudest = -160;
  bool recording = false, busy = false, starting = false;
  Timer? _clock;
  String? _path;
  AppLifecycleListener? _life;

  @override
  void initState() {
    super.initState();
    e.addListener(_sync);
    // Свёрнутому приложению Android отдаёт тишину: сохраняем сказанное и говорим об этом, а не пишем пустоту.
    if (Platform.isAndroid) _life = AppLifecycleListener(onHide: _hidden);
  }

  Future<void> _hidden() async {
    if (count > 0) setState(() => count = 0);
    if (!recording) return;
    await _stop();
    if (mounted) toast(context, tr('Приложение свернули, поэтому запись остановлена. Сказанное сохранено.'));
  }

  /// Отмена и другие правки меняют фразу снаружи.
  void _sync() {
    if (!mounted) return;
    final l = line;
    if (l != null && l.text != text.text) text.text = l.text;
    setState(() {});
  }

  @override
  void dispose() {
    e.removeListener(_sync);
    _life?.dispose();
    _clock?.cancel();
    unawaited(_level?.cancel());
    // Окно закрыли посреди записи: микрофон замолкает, а сказанное остаётся в проекте.
    unawaited(_rescue(recording));
    if (recording) widget.onRecord?.call(0, false);
    text.dispose();
    super.dispose();
  }

  Future<void> _rescue(bool on) async {
    final l = line, path = on ? await recorder.stop().catchError((_) => null) : null;
    if (path != null && l != null && !e.closed) {
      await e.attach(l, path, 'voice', trim: true).catchError((_) {});
    }
    await recorder.dispose();
  }

  /// Назад и нажатие мимо окна сначала заканчивают запись, потом закрывают.
  Future<void> _leave() async {
    if (count > 0) return setState(() => count = 0);
    if (recording) await _stop();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _record() async {
    if (recording) return _stop();
    if (count > 0) return setState(() => count = 0);
    if (starting) return;
    starting = true;
    try {
      await _begin();
    } finally {
      starting = false;
    }
  }

  Future<void> _begin() async {
    await guard(context, () async {
      if (!await recorder.hasPermission()) {
        throw AppError(
          Platform.isWindows
              ? tr(
                  'Нет доступа к микрофону. Откройте в Windows: Параметры → Конфиденциальность → Микрофон — и включите доступ для приложений.',
                )
              : tr(
                  'Нет доступа к микрофону. Откройте настройки телефона → Приложения → KoeShelf → Разрешения → Микрофон.',
                ),
          code: 'mic',
        );
      }
      await e.player.pause();
      final s = ref.read(settingsProvider).raw;
      for (count = int.tryParse(s['studio_count'] ?? '') ?? 3; count > 0; count--) {
        setState(() {});
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (!mounted || count == 0) return;
      }
      if (!mounted) return;
      _path = p.join(e.dir, 'rec_${id}_${DateTime.now().millisecondsSinceEpoch}.wav');
      final clean = s['studio_clean'] != '0';
      await recorder.start(
        RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
          noiseSuppress: clean,
          autoGain: clean,
          echoCancel: clean,
        ),
        path: _path!,
      );
      if (!mounted) {
        await recorder.stop();
        return;
      }
      widget.onRecord?.call(line?.start ?? 0, true);
      _level = recorder.onAmplitudeChanged(const Duration(milliseconds: 80)).listen((a) {
        _loudest = max(_loudest, a.current);
        if (mounted) setState(() => level = ((a.current + 50) / 50).clamp(0, 1).toDouble());
      });
      seconds = 0;
      _loudest = -160;
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => seconds++));
      setState(() => recording = true);
    });
    if (mounted && !recording) setState(() => count = 0);
  }

  Future<void> _stop() async {
    _clock?.cancel();
    await _level?.cancel();
    String? path;
    try {
      path = await recorder.stop();
    } catch (_) {
      // Микрофон отключили на ходу: лист всё равно должен закрываться.
      if (mounted) toast(context, tr('Запись прервалась. Проверьте микрофон и запишите ещё раз.'));
    }
    widget.onRecord?.call(0, false);
    if (!mounted) return;
    setState(() {
      recording = false;
      level = 0;
    });
    final l = line;
    if (path == null || l == null) return;
    final done = path;
    await guard(context, () => e.attach(l, done, 'voice', trim: true));
    // Ровная тишина бывает, когда микрофон выключен кнопкой или в настройках: иначе человек узнал бы об этом в конце.
    if (mounted && seconds > 0 && _loudest < -60) {
      toast(
        context,
        tr('Микрофон молчал: в записи тишина. Проверьте, не выключен ли он, и запишите ещё раз.'),
      );
    }
  }

  Future<void> _speak() => _busy(() async {
    final l = line!;
    if (l.text.trim().isEmpty) throw AppError(tr('Сначала напишите текст фразы.'));
    if (!await ensureVoice(context, ref, e.language)) return;
    final f = await e.studio.speak(l, e.dub.roleOf(l), e.language, e.dir);
    await e.attach(l, f.path, 'tts');
  });

  Future<void> _import() async {
    final f = await FilePicker.pickFile(type: FileType.media);
    final src = f?.path;
    if (src == null) return;
    await _busy(() async {
      final out = p.join(e.dir, 'imp_${DateTime.now().millisecondsSinceEpoch}.wav');
      await e.studio.toWav(src, out);
      await e.attach(line!, out, 'voice');
    });
  }

  Future<void> _busy(Future<void> Function() f) async {
    setState(() => busy = true);
    await guard(context, f);
    if (mounted) setState(() => busy = false);
  }

  void _step(int d) {
    final l = e.dub.lines, i = l.indexWhere((x) => x.id == id) + d;
    if (i < 0 || i >= l.length) return;
    setState(() {
      id = l[i].id;
      text.text = l[i].text;
    });
  }

  Widget _setup() {
    final s = ref.watch(settingsProvider).raw, n = ref.read(settingsProvider.notifier);
    final clean = s['studio_clean'] != '0', wait = s['studio_count'] ?? '3';
    return PopupMenuButton<String>(
      tooltip: tr('Настройки записи'),
      icon: const Icon(Icons.tune_rounded),
      onSelected: (v) => v == 'clean' ? n.set('studio_clean', clean ? '0' : '1') : n.set('studio_count', v),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(value: 'clean', checked: clean, child: Text(tr('Чистка звука от шума'))),
        const PopupMenuDivider(),
        for (final (v, name) in [
          ('0', tr('Без отсчёта')),
          ('3', tr('Отсчёт с трёх')),
          ('5', tr('Отсчёт с пяти')),
        ])
          CheckedPopupMenuItem(value: v, checked: wait == v, child: Text(name)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = line, t = Theme.of(context);
    if (l == null) return Padding(padding: const EdgeInsets.all(32), child: Text(tr('Фраза удалена.')));
    final has = l.file != null, locked = recording || count > 0 || busy;
    return PopScope(
      canPop: !recording && count == 0,
      onPopInvokedWithResult: (done, _) => done ? null : _leave(),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: tr('Предыдущая фраза'),
                  onPressed: locked ? null : () => _step(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    tr('Фраза {0} из {1}', [e.dub.lines.indexOf(l) + 1, e.dub.lines.length]),
                    style: t.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  tooltip: tr('Следующая фраза'),
                  onPressed: locked ? null : () => _step(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: text,
              readOnly: recording,
              minLines: 2,
              maxLines: 7,
              style: t.textTheme.titleLarge!.copyWith(height: 1.4),
              decoration: InputDecoration(hintText: tr('Текст фразы')),
              onChanged: (v) => e.edit(() => l.text = v, field: 'text$id'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in e.dub.roles)
                  ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: Color(r.color), radius: 7),
                    label: Text(r.name),
                    selected: r.id == l.role,
                    onSelected: locked ? null : (_) => e.edit(() => l.role = r.id),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                FilledButton.icon(
                  style: recording ? FilledButton.styleFrom(backgroundColor: t.colorScheme.error) : null,
                  onPressed: busy ? null : _record,
                  icon: Icon(recording ? Icons.stop_rounded : Icons.mic_rounded),
                  label: Text(
                    recording
                        ? tr('Стоп · {0} с', [seconds])
                        : count > 0
                        ? '$count…'
                        : l.kind == 'voice'
                        ? tr('Записать заново')
                        : tr('Записать'),
                  ),
                ),
                const SizedBox(width: 14),
                if (recording)
                  Expanded(
                    child: Semantics(
                      label: tr('Громкость микрофона'),
                      child: LinearProgressIndicator(
                        value: level,
                        minHeight: 8,
                        color: level > 0.95 ? t.colorScheme.error : t.colorScheme.primary,
                      ),
                    ),
                  )
                else if (busy)
                  const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  _setup(),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: locked ? null : _speak,
                  icon: const Icon(Icons.record_voice_over_outlined),
                  label: Text(l.kind == 'tts' ? tr('Озвучить заново') : tr('Озвучить голосом программы')),
                ),
                OutlinedButton.icon(
                  onPressed: locked ? null : _import,
                  icon: const Icon(Icons.audio_file_outlined),
                  label: Text(tr('Взять из файла')),
                ),
                if (has)
                  OutlinedButton.icon(
                    onPressed: locked ? null : () => guard(context, () => e.hear(l)),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(tr('Прослушать')),
                  ),
              ],
            ),
            if (l.kind == 'tts')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  tr('Синтезированный голос. При публикации напишите об этом в описании.'),
                  style: t.textTheme.bodySmall,
                ),
              ),
            if (has && l.full > 0) ...[
              const SizedBox(height: 18),
              Text(tr('Обрезка'), style: t.textTheme.titleSmall),
              SizedBox(
                height: 46,
                width: double.infinity,
                child: Waveform(p.join(e.dir, l.file), 0, l.full, l.full, t.colorScheme.primary),
              ),
              RangeSlider(
                max: l.full.toDouble(),
                values: RangeValues(
                  l.from.clamp(0, l.full).toDouble(),
                  (l.from + l.length).clamp(l.from, l.full).toDouble(),
                ),
                labels: RangeLabels(_sec(l.from), _sec(l.from + l.length)),
                divisions: max(1, l.full ~/ 20),
                onChanged: locked
                    ? null
                    : (v) => e.edit(
                        () => l
                          ..from = v.start.round()
                          ..length = max(50, (v.end - v.start).round()),
                        field: 'trim$id',
                      ),
              ),
              Row(
                children: [
                  Text(tr('Громкость: {0} %', [(l.volume * 100).round()])),
                  Expanded(
                    child: Slider(
                      max: 4,
                      divisions: 80,
                      value: l.volume.clamp(0, 4),
                      onChanged: locked
                          ? null
                          : (v) => e.edit(
                              () => l.volume = double.parse(v.toStringAsFixed(2)),
                              field: 'volume$id',
                            ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                _Number(
                  tr('Начало, с'),
                  l.start,
                  (v) => e.edit(() {
                    l.start = v;
                    e.dub.sort();
                  }, field: 'start$id'),
                  key: ValueKey('s$id'),
                ),
                _Number(
                  tr('Длина, с'),
                  l.length,
                  (v) => e.edit(
                    () => l.length = has ? min(max(50, v), max(50, l.full - l.from)) : max(50, v),
                    field: 'length$id',
                  ),
                  key: ValueKey('l$id'),
                ),
                _Number(
                  tr('Пауза после, с'),
                  l.pause,
                  (v) => e.edit(() => l.pause = v, field: 'pause$id'),
                  key: ValueKey('p$id'),
                ),
              ],
            ),
            if (l.region case final Region g) ...[
              const SizedBox(height: 14),
              Text(tr('Рамка на странице'), style: t.textTheme.titleSmall),
              Wrap(
                children: [
                  for (final (icon, name, dx, dy, dw, dh) in [
                    (Icons.arrow_back_rounded, tr('Рамку левее'), -0.02, 0.0, 0.0, 0.0),
                    (Icons.arrow_forward_rounded, tr('Рамку правее'), 0.02, 0.0, 0.0, 0.0),
                    (Icons.arrow_upward_rounded, tr('Рамку выше'), 0.0, -0.01, 0.0, 0.0),
                    (Icons.arrow_downward_rounded, tr('Рамку ниже'), 0.0, 0.01, 0.0, 0.0),
                    (Icons.unfold_more_rounded, tr('Рамку больше'), 0.0, 0.0, 0.04, 0.02),
                    (Icons.unfold_less_rounded, tr('Рамку меньше'), 0.0, 0.0, -0.04, -0.02),
                  ])
                    IconButton(
                      tooltip: name,
                      icon: Icon(icon),
                      onPressed: () => e.edit(() {
                        final w = (g.w + dw).clamp(0.04, 1.0), h = (g.h + dh).clamp(0.01, 1.0);
                        l.region = Region(
                          g.page,
                          (g.x + dx).clamp(0.0, 1.0 - w),
                          (g.y + dy).clamp(0.0, 1.0 - h),
                          w,
                          h,
                        );
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: locked ? null : () => e.edit(() => e.dub.move(l, -1)),
                  icon: const Icon(Icons.arrow_upward_rounded),
                  label: Text(tr('Поставить раньше')),
                ),
                TextButton.icon(
                  onPressed: locked ? null : () => e.edit(() => e.dub.move(l, 1)),
                  icon: const Icon(Icons.arrow_downward_rounded),
                  label: Text(tr('Поставить позже')),
                ),
                TextButton.icon(
                  onPressed: locked
                      ? null
                      : () {
                          final at = text.selection.baseOffset;
                          if (at <= 0 || at >= l.text.length) {
                            return toast(context, tr('Поставьте курсор в место, где разделить текст.'));
                          }
                          e.edit(() => e.dub.split(l, at));
                        },
                  icon: const Icon(Icons.call_split_rounded),
                  label: Text(tr('Разделить')),
                ),
                if (has)
                  TextButton.icon(
                    onPressed: locked
                        ? null
                        : () => e.edit(
                            () => l
                              ..file = null
                              ..kind = 'none',
                          ),
                    icon: const Icon(Icons.mic_off_outlined),
                    label: Text(tr('Убрать звук')),
                  ),
                TextButton.icon(
                  onPressed: locked
                      ? null
                      : () {
                          e.edit(() => e.dub.lines.remove(l));
                          Navigator.pop(context);
                        },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(tr('Удалить')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _sec(int ms) => (ms / 1000).toStringAsFixed(2);

/// Время в секундах с сотыми. Принимает и запятую, и точку.
class _Number extends StatefulWidget {
  const _Number(this.label, this.ms, this.onChanged, {super.key});
  final String label;
  final int ms;
  final ValueChanged<int> onChanged;
  @override
  State<_Number> createState() => _NumberState();
}

class _NumberState extends State<_Number> {
  late final c = TextEditingController(text: _sec(widget.ms));
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    focus.addListener(() => focus.hasFocus ? null : _done());
  }

  @override
  void didUpdateWidget(_Number old) {
    super.didUpdateWidget(old);
    if (!focus.hasFocus) c.text = _sec(widget.ms);
  }

  void _done() {
    final v = double.tryParse(c.text.trim().replaceAll(',', '.'));
    if (v == null || v < 0 || v > 36000) {
      c.text = _sec(widget.ms);
    } else if ((v * 1000).round() != widget.ms) {
      widget.onChanged((v * 1000).round());
    }
  }

  @override
  void dispose() {
    c.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 130,
    child: TextField(
      controller: c,
      focusNode: focus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (_) => _done(),
    ),
  );
}
