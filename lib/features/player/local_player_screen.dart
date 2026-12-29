import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

import '../../app/providers.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../extensions/languages.dart' show trackName;
import '../reader/formats.dart' show decodeText;
import '../rooms/room_client.dart';
import 'local_player.dart';
import 'sleep.dart';
import '../../core/i18n.dart';

const _speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5];

String speedLabel(double v) =>
    '${v.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', isEn ? '.' : ',')}×';

class LocalPlayerScreen extends ConsumerStatefulWidget {
  const LocalPlayerScreen({super.key});
  @override
  ConsumerState<LocalPlayerScreen> createState() => _LocalPlayerScreenState();
}

class _LocalPlayerScreenState extends ConsumerState<LocalPlayerScreen> implements RoomTarget {
  late final RoomClient room;

  @override
  void initState() {
    super.initState();
    room = ref.read(roomProvider)..attach(this);
  }

  @override
  Map<String, Object?> get content => {
    'type': 'file',
    'id': '${p.current?.sizeBytes ?? 0}',
    'title': p.current?.title ?? '',
  };
  @override
  Map<String, Object?>? get position => p.current == null
      ? null
      : {
          'time': p.player.state.position.inMilliseconds / 1000,
          'playing': p.player.state.playing,
          'rate': p.player.state.rate,
        };
  @override
  String get spot => formatDuration(p.player.state.position.inSeconds);

  @override
  Future<void> goTo(Map<String, dynamic> x, double ago) async {
    final on = x['playing'] == true, rate = (x['rate'] as num).toDouble();
    final to = (x['time'] as num) + (on ? ago * rate : 0), s = p.player.state;
    if ((s.rate - rate).abs() > 0.01) await p.player.setRate(rate);
    if ((s.position.inMilliseconds / 1000 - to).abs() > 0.8) {
      await p.player.seek(Duration(milliseconds: (to * 1000).round()));
    }
    if (on != s.playing) await (on ? p.play() : p.pause());
  }

  late final p = ref.read(localPlayerProvider);
  final video = GlobalKey<VideoState>();
  double? drag;

  /// Полный экран внутри этого же экрана: кнопки и клавиши остаются рабочими.
  bool full = false, bars = true;
  Timer? _hide;

  Future<void> _fullscreen(bool on) async {
    setState(() => full = on);
    _wake();
    if (Platform.isWindows) return windowManager.setFullScreen(on);
    await SystemChrome.setEnabledSystemUIMode(on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(
      on ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const [],
    );
  }

  /// Панель появляется от движения и через 3 секунды просмотра прячется.
  void _wake() {
    _hide?.cancel();
    if (!bars) setState(() => bars = true);
    if (!full) return;
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && full && p.player.state.playing) setState(() => bars = false);
    });
  }

  @override
  void dispose() {
    room.detach(this);
    _hide?.cancel();
    if (full) {
      if (Platform.isWindows) {
        unawaited(windowManager.setFullScreen(false));
      } else {
        unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
        unawaited(SystemChrome.setPreferredOrientations(const []));
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(settingsProvider).seekStep;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final m = p.current;
        if (m == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(icon: Icons.music_off_outlined, title: tr('Ничего не играет')),
          );
        }
        final isVideo = m.kind == 'video';
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.space): p.toggle,
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => p.seekBy(-step),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => p.seekBy(step),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _volume(5),
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _volume(-5),
            const SingleActivator(LogicalKeyboardKey.keyM): () =>
                p.player.setVolume(p.player.state.volume > 0 ? 0 : 100),
            const SingleActivator(LogicalKeyboardKey.keyN, shift: true): () => p.jump(p.index + 1),
            const SingleActivator(LogicalKeyboardKey.keyP, shift: true): () => p.jump(p.index - 1),
            if (isVideo) const SingleActivator(LogicalKeyboardKey.keyF): () => _fullscreen(!full),
            if (full) const SingleActivator(LogicalKeyboardKey.escape): () => _fullscreen(false),
          },
          child: Focus(
            autofocus: true,
            child: full && isVideo
                ? _fullView(context, step)
                : Scaffold(
                    appBar: AppBar(
                      title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      actions: [
                        if (p.queue.length > 1)
                          IconButton(
                            tooltip: tr('Очередь'),
                            icon: const Icon(Icons.queue_music_rounded),
                            onPressed: () => _queue(context),
                          ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    body: Column(
                      children: [
                        Expanded(
                          child: p.error != null
                              ? EmptyState(
                                  icon: Icons.error_outline_rounded,
                                  title: tr('Не играет'),
                                  text: p.error,
                                )
                              : isVideo
                              ? ColoredBox(
                                  color: Colors.black,
                                  child: GestureDetector(
                                    onDoubleTap: () => _fullscreen(true),
                                    child: Video(
                                      key: video,
                                      controller: p.video,
                                      controls: NoVideoControls,
                                      subtitleViewConfiguration: _subtitleLook(context),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 180,
                                          height: 180,
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).colorScheme.surfaceContainerHigh,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Icon(
                                            Icons.headphones_rounded,
                                            size: 72,
                                            color: Theme.of(context).colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 28),
                                        Text(
                                          m.title,
                                          textAlign: TextAlign.center,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.titleLarge,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                        SafeArea(top: false, child: _controls(context, isVideo, step)),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _fullView(BuildContext context, int step) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (done, _) => done ? null : _fullscreen(false),
    child: Scaffold(
      backgroundColor: Colors.black,
      body: MouseRegion(
        cursor: bars ? MouseCursor.defer : SystemMouseCursors.none,
        onHover: (_) => _wake(),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => bars && p.player.state.playing ? setState(() => bars = false) : _wake(),
                onDoubleTap: () => _fullscreen(false),
                child: Video(
                  key: video,
                  controller: p.video,
                  controls: NoVideoControls,
                  subtitleViewConfiguration: _subtitleLook(context),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: !bars,
                child: AnimatedOpacity(
                  opacity: bars ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Material(
                    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.88),
                    child: SafeArea(top: false, child: _controls(context, true, step)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _volume(double d) => p.player.setVolume((p.player.state.volume + d).clamp(0, 100));

  Widget _controls(BuildContext context, bool isVideo, int step) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: Column(
          children: [
            StreamBuilder(
              stream: p.player.stream.position,
              builder: (_, _) {
                final pos = p.player.state.position.inSeconds, dur = p.player.state.duration.inSeconds;
                final v = (drag ?? pos.toDouble()).clamp(0, dur.toDouble()).toDouble();
                return Row(
                  children: [
                    Text(formatDuration(v.round()).isEmpty ? '0:00' : formatDuration(v.round())),
                    Expanded(
                      child: Slider(
                        value: v,
                        max: dur <= 0 ? 1 : dur.toDouble(),
                        semanticFormatterCallback: (x) => formatDuration(x.round()),
                        onChanged: dur <= 0 ? null : (x) => setState(() => drag = x),
                        onChangeEnd: (x) async {
                          await p.player.seek(Duration(seconds: x.round()));
                          if (mounted) setState(() => drag = null);
                        },
                      ),
                    ),
                    Text(formatDuration(dur)),
                  ],
                );
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: tr('Предыдущий'),
                  iconSize: 30,
                  icon: const Icon(Icons.skip_previous_rounded),
                  onPressed: p.index > 0 ? () => p.jump(p.index - 1) : null,
                ),
                IconButton(
                  tooltip: tr('Назад на {0} с', [step]),
                  iconSize: 30,
                  icon: const Icon(Icons.fast_rewind_rounded),
                  onPressed: () => p.seekBy(-step),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: p.player.state.playing ? tr('Пауза') : tr('Играть'),
                  iconSize: 36,
                  icon: Icon(p.player.state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  onPressed: p.toggle,
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: tr('Вперёд на {0} с', [step]),
                  iconSize: 30,
                  icon: const Icon(Icons.fast_forward_rounded),
                  onPressed: () => p.seekBy(step),
                ),
                IconButton(
                  tooltip: tr('Следующий'),
                  iconSize: 30,
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: p.index + 1 < p.queue.length ? () => p.jump(p.index + 1) : null,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                PopupMenuButton<double>(
                  tooltip: tr('Скорость'),
                  onSelected: p.setSpeed,
                  itemBuilder: (_) => [
                    for (final s in _speeds) PopupMenuItem(value: s, child: Text(speedLabel(s))),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      speedLabel(p.player.state.rate),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                SleepMenu(
                  file: true,
                  on: p.sleepAt != null || p.sleepAtEnd,
                  set: (d, atEnd) => p.setSleep(d, atEnd: atEnd),
                ),
                if (isVideo) ...[
                  IconButton(
                    tooltip: tr('Звук и субтитры'),
                    icon: const Icon(Icons.subtitles_outlined),
                    onPressed: () => _subtitles(context),
                  ),
                  IconButton(
                    tooltip: full ? tr('Выйти из полного экрана') : tr('На весь экран'),
                    icon: Icon(full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
                    onPressed: () => _fullscreen(!full),
                  ),
                ],
                if (Platform.isWindows)
                  StreamBuilder(
                    stream: p.player.stream.volume,
                    builder: (_, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          p.player.state.volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                          size: 20,
                        ),
                        SizedBox(
                          width: 130,
                          child: Slider(
                            max: 100,
                            value: p.player.state.volume.clamp(0, 100),
                            onChanged: p.player.setVolume,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _queue(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (_) => ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: p.queue.length,
      itemBuilder: (c, i) => ListTile(
        selected: i == p.index,
        leading: Text('${i + 1}'),
        title: Text(p.queue[i].title),
        onTap: () {
          Navigator.pop(c);
          p.jump(i);
        },
      ),
    ),
  );

  SubtitleViewConfiguration _subtitleLook(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return SubtitleViewConfiguration(
      style: TextStyle(
        fontSize: s.subtitleSize.toDouble(),
        height: 1.35,
        color: Colors.white,
        fontWeight: FontWeight.w500,
        backgroundColor: s.subtitleBack ? const Color(0xB3000000) : null,
        shadows: s.subtitleBack ? null : const [Shadow(blurRadius: 4), Shadow(blurRadius: 2)],
      ),
      textScaler: TextScaler.noScaling,
      // На полном экране кнопки лежат поверх картинки: строка поднимается над ними.
      padding: EdgeInsets.fromLTRB(24, 0, 24, full && bars ? 190 : 28),
    );
  }

  List<AudioTrack> get _sounds => [
    for (final s in p.player.state.tracks.audio)
      if (s.id != 'auto' && s.id != 'no') s,
  ];

  /// Пока человек не выбирал, плеер говорит «auto», а играет первую подходящую дорожку.
  String get _sound {
    final id = p.player.state.track.audio.id;
    return id == 'auto' ? _sounds.first.id : id;
  }

  String get _subtitle {
    final id = p.player.state.track.subtitle.id;
    if (id != 'auto') return id;
    return p.player.state.tracks.subtitle
        .map((s) => s.id)
        .firstWhere((x) => x != 'auto' && x != 'no', orElse: () => 'no');
  }

  static Widget _head(BuildContext c, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Text(text, style: Theme.of(c).textTheme.titleSmall),
  );

  Future<void> _subtitles(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        // Одна дорожка — выбирать нечего.
        if (_sounds.length > 1) ...[
          _head(c, tr('Звук')),
          for (final s in _sounds)
            ListTile(
              title: Text(trackName(s.title, s.language, s.id)),
              selected: _sound == s.id,
              trailing: _sound == s.id ? const Icon(Icons.check_rounded) : null,
              onTap: () {
                p.player.setAudioTrack(s);
                Navigator.pop(c);
              },
            ),
          _head(c, tr('Субтитры')),
        ],
        for (final s in p.player.state.tracks.subtitle.where((s) => s.id != 'auto'))
          ListTile(
            title: Text(s.id == 'no' ? tr('Без субтитров') : trackName(s.title, s.language, s.id)),
            selected: _subtitle == s.id,
            trailing: _subtitle == s.id ? const Icon(Icons.check_rounded) : null,
            onTap: () {
              p.player.setSubtitleTrack(s);
              Navigator.pop(c);
            },
          ),
        const _SubtitleStyle(),
        ListTile(
          leading: const Icon(Icons.folder_open_rounded),
          title: Text(tr('Открыть файл субтитров')),
          onTap: () async {
            Navigator.pop(c);
            await guard(context, () async {
              final f = await FilePicker.pickFile(
                type: FileType.custom,
                allowedExtensions: ['srt', 'vtt', 'ass', 'ssa'],
              );
              if (f == null) return;
              await p.player.setSubtitleTrack(
                SubtitleTrack.data(decodeText(await f.xFile.readAsBytes()), title: f.name),
              );
            });
          },
        ),
      ],
    ),
  );
}

/// Размер, фон и сдвиг субтитров. Сдвиг действует до следующего файла.
class _SubtitleStyle extends ConsumerWidget {
  const _SubtitleStyle();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier);
    final p = ref.watch(localPlayerProvider);
    Widget row(String title, String value, VoidCallback less, VoidCallback more) => ListTile(
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(tooltip: tr('Меньше'), icon: const Icon(Icons.remove_rounded), onPressed: less),
          SizedBox(width: 64, child: Text(value, textAlign: TextAlign.center)),
          IconButton(tooltip: tr('Больше'), icon: const Icon(Icons.add_rounded), onPressed: more),
        ],
      ),
    );
    void size(int d) => n.set('subtitle_size', (s.subtitleSize + d).clamp(16, 72));
    return Column(
      children: [
        row(tr('Размер субтитров'), '${s.subtitleSize}', () => size(-4), () => size(4)),
        SwitchListTile(
          title: Text(tr('Тёмный фон под субтитрами')),
          value: s.subtitleBack,
          onChanged: (v) => n.set('subtitle_back', v),
        ),
        row(
          tr('Показывать позже или раньше'),
          tr('{0} с', [(p.subtitleDelay / 1000).toStringAsFixed(1)]),
          () => p.delaySubtitles(-500),
          () => p.delaySubtitles(500),
        ),
      ],
    );
  }
}
