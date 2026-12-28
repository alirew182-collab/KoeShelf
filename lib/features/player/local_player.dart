import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show BuildContext, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/widgets.dart';
import '../../core/i18n.dart';
import '../../core/media_check.dart';

final localPlayerProvider = Provider<LocalPlayer>((ref) => throw UnimplementedError());

/// Другой звук приложения, которым можно управлять с экрана блокировки: чтение вслух.
abstract interface class BackgroundAudio implements Listenable {
  String get label;
  bool get playing;
  Future<void> play();
  Future<void> pause();
  Future<void> next();
  Future<void> previous();
  Future<void> stop();
}

/// Проигрыватель файлов на устройстве: очередь, позиция, скорость, таймер сна.
class LocalPlayer extends ChangeNotifier {
  LocalPlayer._(this._c);

  /// Без запуска нативного плеера: для тестов экранов.
  @visibleForTesting
  LocalPlayer.idle(this._c);
  final ProviderContainer _c;
  late final Player player = Player(configuration: ownFiles);
  late final VideoController video = VideoController(player);

  var queue = <LocalMediaData>[];
  int index = 0;

  /// Чтение вслух, если сейчас звучит оно. Управление с экрана блокировки уходит ему.
  BackgroundAudio? get background => _background;
  BackgroundAudio? _background;
  set background(BackgroundAudio? b) {
    if (_background == b) return;
    _background?.removeListener(notifyListeners);
    _background = b;
    b?.addListener(notifyListeners);
    notifyListeners();
  }

  DateTime? sleepAt;
  bool sleepAtEnd = false;
  String? error;
  Timer? _sleep, _save;
  int _watched = 0;
  bool _duck = false;

  LocalMediaData? get current => index < queue.length ? queue[index] : null;
  bool get active => queue.isNotEmpty;

  static Future<LocalPlayer> create(ProviderContainer c) async {
    final p = LocalPlayer._(c);
    p._listen();
    if (Platform.isAndroid) {
      try {
        await AudioService.init(
          builder: () => _Handler(p),
          config: AudioServiceConfig(
            androidNotificationChannelId: 'app.koeshelf.playback',
            androidNotificationChannelName: tr('Воспроизведение'),
            androidNotificationIcon: 'drawable/ic_notification',
            androidStopForegroundOnPause: true,
          ),
        );
        await p._session();
      } catch (e) {
        debugPrint(tr('Фоновое управление недоступно: {0}', [e]));
      }
    }
    return p;
  }

  bool _duckAloud = false;

  /// Звонки, другие плееры и отключение наушников.
  Future<void> _session() async {
    final s = await AudioSession.instance;
    await s.configure(const AudioSessionConfiguration.speech());
    s.becomingNoisyEventStream.listen((_) => pause());
    s.interruptionEventStream.listen((e) {
      if (e.begin) {
        _duck = player.state.playing;
        _duckAloud = background?.playing ?? false;
        pause();
      } else if (_duck && e.type != AudioInterruptionType.unknown) {
        _duck = false;
        play();
      } else if (_duckAloud && e.type != AudioInterruptionType.unknown) {
        _duckAloud = false;
        unawaited(background?.play());
      }
    });
  }

  void _listen() {
    player.stream.playing.listen((on) {
      if (!on) unawaited(_store());
      notifyListeners();
    });
    player.stream.completed.listen((done) {
      if (done) unawaited(_completed());
    });
    player.stream.error.listen((e) {
      error = tr('Не удалось воспроизвести файл.');
      notifyListeners();
    });
    _save = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!player.state.playing) return;
      if (++_watched % 5 == 0) unawaited(_store());
    });
  }

  String get _key => 'file:${current!.id}';

  Future<void> _store() async {
    if (current == null) return;
    final pos = player.state.position.inSeconds, dur = player.state.duration.inSeconds;
    if (dur == 0 || pos == 0) return;
    final w = _watched;
    _watched = 0;
    await _c
        .read(libraryProvider)
        .saveProgress(_key, pos, dur, watched: w, history: _c.read(settingsProvider).saveHistory);
  }

  Future<void> _completed() async {
    await _store();
    if (sleepAtEnd) return cancelSleep();
    if (_c.read(settingsProvider).autoNext && index + 1 < queue.length) await jump(index + 1);
  }

  /// Сдвиг субтитров в миллисекундах: больше нуля — показывать позже.
  int subtitleDelay = 0;
  Future<void> delaySubtitles(int step) async {
    subtitleDelay += step;
    notifyListeners();
    await (player.platform as NativePlayer?)?.setProperty('sub-delay', '${subtitleDelay / 1000}');
  }

  Future<void> open(List<LocalMediaData> list, int i) async {
    if (subtitleDelay != 0) await delaySubtitles(-subtitleDelay);
    if (current?.id == list[i].id) {
      queue = [...list];
      index = i;
      return play();
    }
    // Место старого файла сохраняется до замены очереди: иначе оно досталось бы новому.
    await _store();
    queue = [...list];
    await _load(i);
  }

  Future<void> jump(int i) async {
    if (i < 0 || i >= queue.length) return;
    await _store();
    await _load(i);
  }

  Future<void> _load(int i) async {
    index = i;
    error = null;
    final m = queue[i];
    if (!File(m.path).existsSync()) {
      error = tr('Файл не найден. Возможно, его переместили или удалили.');
      await player.stop();
      notifyListeners();
      return;
    }
    try {
      await checkMedia(m.path);
    } catch (e) {
      error = errorText(e);
      await player.stop();
      notifyListeners();
      return;
    }
    final p = await _c.read(libraryProvider).progress('file:${m.id}');
    final s = _c.read(settingsProvider);
    if (m.kind == 'video') await _surface();
    await player.open(
      Media(
        Uri.file(m.path).toString(),
        start: p == null || p.finished ? null : Duration(seconds: p.positionSec),
      ),
      play: false,
    );
    await player.setRate(s.speed);
    await play();
    notifyListeners();
  }

  /// Экран для видео должен появиться раньше самого видео, иначе будет звук без картинки.
  Future<void> _surface() async {
    final ready = video.platform.future;
    WidgetsBinding.instance.scheduleFrame();
    await ready
        .then<void>((_) {})
        .timeout(const Duration(seconds: 8), onTimeout: () {})
        .catchError((Object _) {});
  }

  Future<void> play() async {
    await background?.pause();
    background = null;
    if (Platform.isAndroid) await (await AudioSession.instance).setActive(true);
    await player.play();
  }

  Future<void> pause() async {
    // Чтение вслух тоже звучит: звонок и вынутые наушники останавливают и его.
    await background?.pause();
    if (active) await player.pause();
  }

  Future<void> toggle() => player.state.playing ? pause() : play();

  Future<void> seekBy(int sec) {
    final to = player.state.position + Duration(seconds: sec), max = player.state.duration;
    return player.seek(
      to < Duration.zero
          ? Duration.zero
          : to > max
          ? max
          : to,
    );
  }

  Future<void> setSpeed(double v) async {
    await player.setRate(v);
    await _c.read(settingsProvider.notifier).set('speed', v);
    notifyListeners();
  }

  void setSleep(Duration? d, {bool atEnd = false}) {
    _sleep?.cancel();
    sleepAtEnd = atEnd;
    sleepAt = d == null ? null : DateTime.now().add(d);
    if (d != null) {
      _sleep = Timer(d, () {
        unawaited(pause());
        cancelSleep();
      });
    }
    notifyListeners();
  }

  void cancelSleep() => setSleep(null);

  Future<void> close() async {
    background = null;
    await _store();
    await player.stop();
    queue = [];
    index = 0;
    cancelSleep();
  }

  /// Перед выходом из программы: место в файле сохранено, плеер и его картинка освобождены.
  Future<void> shutdown() async {
    await close();
    _save?.cancel();
    _save = null;
    await player.dispose();
  }

  @override
  void dispose() {
    _sleep?.cancel();
    _save?.cancel();
    if (_save != null) unawaited(player.dispose());
    super.dispose();
  }
}

/// Уведомление и экран блокировки Android.
class _Handler extends BaseAudioHandler with SeekHandler {
  _Handler(this.p) {
    p.addListener(_push);
    p.player.stream.duration.listen((_) => _push());
    p.player.stream.buffering.listen((_) => _push());
    p.player.stream.position
        .where((x) => (x - playbackState.value.position).abs() > const Duration(seconds: 2))
        .listen((_) => _push());
  }
  final LocalPlayer p;

  void _push() {
    if (p.background case final BackgroundAudio b) {
      mediaItem.add(MediaItem(id: 'speech', title: b.label, album: tr('Чтение вслух, читает программа')));
      playbackState.add(
        PlaybackState(
          controls: [
            MediaControl.skipToPrevious,
            b.playing ? MediaControl.pause : MediaControl.play,
            MediaControl.skipToNext,
          ],
          androidCompactActionIndices: const [0, 1, 2],
          processingState: AudioProcessingState.ready,
          playing: b.playing,
        ),
      );
      return;
    }
    final m = p.current, s = p.player.state;
    if (m == null) {
      playbackState.add(PlaybackState());
      return;
    }
    mediaItem.add(MediaItem(id: '${m.id}', title: m.title, duration: s.duration, album: 'KoeShelf'));
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.rewind,
          s.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.fastForward,
          if (p.index + 1 < p.queue.length) MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: s.buffering ? AudioProcessingState.buffering : AudioProcessingState.ready,
        playing: s.playing,
        updatePosition: s.position,
        speed: s.rate,
      ),
    );
  }

  @override
  Future<void> play() => p.background?.play() ?? p.play();
  @override
  Future<void> pause() => p.background?.pause() ?? p.pause();
  @override
  Future<void> seek(Duration position) => p.player.seek(position);
  @override
  Future<void> rewind() => p.seekBy(-10);
  @override
  Future<void> fastForward() => p.seekBy(30);
  @override
  Future<void> skipToNext() => p.background?.next() ?? p.jump(p.index + 1);
  @override
  Future<void> skipToPrevious() => p.background?.previous() ?? p.jump(p.index - 1);
  @override
  Future<void> stop() async {
    await p.background?.stop();
    await p.close();
    await super.stop();
  }
}

/// Открывает файл: видео и аудио — в плеере, остальное — в читалке.
Future<void> openMedia(
  BuildContext context,
  WidgetRef ref,
  LocalMediaData m, {
  List<LocalMediaData>? playlist,
}) => guard(context, () async {
  final exists = m.kind == 'folder' ? Directory(m.path).existsSync() : File(m.path).existsSync();
  if (!exists) throw AppError(tr('Файл не найден. Возможно, его переместили или удалили.'));
  if (m.kind != 'video' && m.kind != 'audio') {
    await context.push('/read/${m.id}');
    return;
  }
  final list = (playlist ?? [m]).where((x) => x.kind == m.kind).toList();
  unawaited(ref.read(localPlayerProvider).open(list, list.indexWhere((x) => x.id == m.id)));
  if (context.mounted) await context.push('/play');
});
