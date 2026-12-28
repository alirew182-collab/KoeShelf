import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import 'room_client.dart';

/// Разговор в комнате: звук идёт напрямую между устройствами, комната только знакомит их.
final callProvider = ChangeNotifierProvider<RoomCall>((ref) {
  // Настройку читаем при каждом соединении: иначе новый адрес подействовал бы только после перезапуска.
  return RoomCall(ref.read(roomProvider), turn: () => turnServer(ref.read(settingsProvider).raw));
});

/// Свой посредник (TURN) из настроек: нужен, когда сети не пускают участников друг к другу напрямую.
Map<String, dynamic>? turnServer(Map<String, String> raw) {
  final url = raw['turn_url']?.trim() ?? '';
  return RegExp(r'^turns?:[\w.\-\[\]:]+(\?transport=(udp|tcp))?$').hasMatch(url)
      ? {'urls': url, 'username': raw['turn_user'] ?? '', 'credential': raw['turn_pass'] ?? ''}
      : null;
}

/// Качество показа: сколько кадров в секунду и килобит уходит каждому зрителю.
enum ScreenQuality {
  light(8, 800),
  normal(15, 2000),
  sharp(30, 4500);

  const ScreenQuality(this.frames, this.kbps);
  final int frames, kbps;
}

enum PeerState { connecting, live, failed }

class CallPeer {
  CallPeer(this.id, this.link);
  final String id;
  final RTCPeerConnection link;
  MediaStreamTrack? track;
  RTCRtpSender? sender, screen;

  /// Экран участника: дорожка есть всегда, картинка — только когда он показывает.
  MediaStreamTrack? view;
  MediaStream? stream;
  PeerState state = PeerState.connecting;
  double level = 0, volume = 1;
  int? delay;

  /// Доля потерянных за последние секунды пакетов.
  double loss = 0;
  num _got = 0, _lost = 0;
  bool get speaking => level > 0.02;
  Timer? wait;
}

class RoomCall extends ChangeNotifier {
  RoomCall(this.room, {this.turn}) {
    room.addListener(_sync);
    _signals = room.signals.stream.listen((m) => _queue(() => _signal(m)));
  }
  final RoomClient room;
  final Map<String, dynamic>? Function()? turn;
  late final StreamSubscription<Map<String, dynamic>> _signals;
  final peers = <String, CallPeer>{};

  /// Громкость помним по участнику: после обрыва она та же.
  final _volumes = <String, double>{};
  MediaStream? _mic;
  Timer? _stats;
  bool inside = false, speaking = false, joining = false;
  String? input, output;

  /// Свой экран, который сейчас виден комнате.
  MediaStream? _screen;
  ScreenQuality quality = ScreenQuality.normal;
  bool get sharing => _screen != null;
  bool get talking => _mic != null && (_mic!.getAudioTracks().firstOrNull?.enabled ?? false);

  Map<String, dynamic> get _config => {
    'iceServers': [
      // Открытые узлы подсказывают устройству его внешний адрес. Звук через них не идёт.
      {
        'urls': ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302'],
      },
      ?turn?.call(),
    ],
    'sdpSemantics': 'unified-plan',
  };

  Future<void> _chain = Future.value();

  /// Предложения и ответы — строго по очереди: иначе два из них портят одно соединение.
  Future<void> _queue(Future<void> Function() f) =>
      _chain = _chain.then((_) => f()).catchError((Object e) => debugPrint('разговор: $e'));

  /// Войти в разговор. [speak] — сразу с микрофоном; без него только слушаем.
  Future<void> join({required bool speak}) async {
    if (inside || joining || !room.inside) return;
    joining = true;
    notifyListeners();
    try {
      if (speak) await _open();
      inside = true;
      room.send({'t': 'mic', 'v': speak});
      _stats = Timer.periodic(const Duration(milliseconds: 700), (_) => unawaited(_measure()));
    } finally {
      joining = false;
      notifyListeners();
    }
  }

  Future<void> _open() async {
    try {
      _mic = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
          'deviceId': ?input,
        },
        'video': false,
      });
    } catch (e) {
      throw AppError(
        tr(
          'Нет доступа к микрофону. Разрешите его для KoeShelf в настройках устройства и проверьте, что микрофон подключён.',
        ),
      );
    }
    final t = _mic!.getAudioTracks().firstOrNull;
    if (t == null) {
      await _close();
      throw AppError(tr('Микрофон не найден. Подключите его и попробуйте ещё раз.'));
    }
    for (final p in peers.values) {
      await p.sender?.replaceTrack(t);
    }
  }

  /// Закрывает микрофон совсем: значок записи в системе гаснет.
  Future<void> _close() async {
    final m = _mic;
    _mic = null;
    for (final p in peers.values) {
      await p.sender?.replaceTrack(null);
    }
    for (final t in m?.getTracks() ?? const <MediaStreamTrack>[]) {
      await t.stop();
    }
    await m?.dispose();
  }

  Future<void> speak(bool on) async {
    if (!inside) return;
    on ? await _open() : await _close();
    speaking = false;
    room.send({'t': 'mic', 'v': on});
    notifyListeners();
  }

  /// Показывает комнате выбранное окно или весь экран. Звук компьютера не передаётся.
  Future<void> share(String source, ScreenQuality q) async {
    if (!inside || !room.isHost) return;
    await stopShare(tell: false);
    quality = q;
    final MediaStream s;
    try {
      s = await navigator.mediaDevices.getDisplayMedia({
        'video': {
          'deviceId': {'exact': source},
          'mandatory': {'frameRate': q.frames.toDouble()},
        },
        'audio': false,
      });
    } catch (_) {
      throw AppError(tr('Это окно не удалось показать: его закрыли или свернули. Выберите другое.'));
    }
    _screen = s;
    final t = s.getVideoTracks().first;
    // Окно закрыли — показ заканчивается сам.
    t.onEnded = () => unawaited(stopShare());
    for (final p in peers.values) {
      await _show(p);
    }
    room.send({'t': 'screen', 'v': true});
    notifyListeners();
  }

  Future<void> _show(CallPeer p) async {
    final s = p.screen;
    if (s == null) return;
    await s.replaceTrack(_screen?.getVideoTracks().firstOrNull);
    if (_screen == null) return;
    // Каждому зрителю уходит своя копия, поэтому поток ограничен.
    final v = s.parameters;
    for (final e in v.encodings ?? const <RTCRtpEncoding>[]) {
      e
        ..maxBitrate = quality.kbps * 1000
        ..maxFramerate = quality.frames;
    }
    await s.setParameters(v);
  }

  Future<void> stopShare({bool tell = true}) async {
    final s = _screen;
    if (s == null) return;
    _screen = null;
    for (final p in peers.values) {
      await p.screen?.replaceTrack(null);
    }
    for (final t in s.getTracks()) {
      await t.stop();
    }
    await s.dispose();
    if (tell) room.send({'t': 'screen', 'v': false});
    notifyListeners();
  }

  void volume(String id, double v) {
    _volumes[id] = v;
    final p = peers[id];
    if (p != null) _loud(p, v);
    notifyListeners();
  }

  void _loud(CallPeer p, double v) {
    p.volume = v;
    p.track?.enabled = v > 0;
    if (p.track != null) unawaited(Helper.setVolume(v, p.track!).catchError((_) {}));
  }

  Future<List<MediaDeviceInfo>> devices(String kind) async => [
    for (final d in await navigator.mediaDevices.enumerateDevices())
      if (d.kind == kind) d,
  ];

  Future<void> useInput(String id) async {
    input = id;
    if (_mic == null) return;
    await _close();
    await _open();
    notifyListeners();
  }

  Future<void> useOutput(String id) async {
    output = id;
    await Helper.selectAudioOutput(id);
    notifyListeners();
  }

  // ---------- Соединения ----------

  /// Состав разговора приходит вместе с составом комнаты: лишних закрываем, новым предлагаем связь.
  void _sync() {
    if (!inside) return;
    if (!room.inside) return unawaited(leave(tell: false));
    final me = room.members.where((m) => m.id == room.me).firstOrNull;
    if (me != null && me.watch) {
      room.notes.add(tr('Вас сделали наблюдателем: разговор для вас закрыт.'));
      return unawaited(leave(tell: false));
    }
    if (sharing && !room.isHost) {
      room.notes.add(tr('Комнату ведёт другой: показ вашего экрана закончен.'));
      unawaited(stopShare());
    }
    // Связь с комнатой прерывалась: напоминаем, что мы в разговоре.
    if (me != null && room.online && me.mic == null && !_told) {
      _told = true;
      Timer(const Duration(seconds: 2), () => _told = false);
      room.send({'t': 'mic', 'v': talking});
      if (sharing && room.isHost) room.send({'t': 'screen', 'v': true});
    }
    // Без связи с комнатой состав неизвестен, а звук идёт напрямую: ничего не рвём.
    if (!room.online) return;
    final with_ = {
      for (final m in room.members)
        if (m.id != room.me && m.mic != null) m.id,
    };
    for (final id in [...peers.keys]) {
      final m = room.members.where((m) => m.id == id).firstOrNull;
      if (!with_.contains(id) && (m == null || m.online)) unawaited(_queue(() => _drop(id)));
    }
    for (final id in with_) {
      if (!peers.containsKey(id) && room.me!.compareTo(id) < 0) unawaited(_queue(() => _offer(id)));
    }
  }

  bool _told = false;

  Future<CallPeer> _peer(String id) async {
    final pc = await createPeerConnection(_config);
    final p = peers[id] = CallPeer(id, pc)..volume = _volumes[id] ?? 1;
    pc.onIceCandidate = (c) => _quiet[id]?.call(c.candidate == null || c.candidate!.isEmpty);
    pc.onTrack = (e) {
      if (e.track.kind == 'video') {
        p
          ..view = e.track
          ..stream = e.streams.firstOrNull;
        return notifyListeners();
      }
      p.track = e.track;
      _loud(p, p.volume);
    };
    pc.onConnectionState = (s) {
      if (peers[id] != p) return;
      switch (s) {
        case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
          p.wait?.cancel();
          p.state = PeerState.live;
        case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
          p.state = PeerState.connecting;
          _later(p, const Duration(seconds: 6));
        case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
          p.state = PeerState.failed;
          _later(p, const Duration(seconds: 4));
        default:
      }
      notifyListeners();
    };
    _later(p, const Duration(seconds: 25));
    return p;
  }

  final _tries = <String, int>{};

  /// Связь не поднялась или пропала: начинаем знакомство заново, но не бесконечно.
  void _later(CallPeer p, Duration d) {
    p.wait?.cancel();
    p.wait = Timer(d, () {
      if (!inside || peers[p.id] != p || p.state == PeerState.live) return;
      final n = _tries[p.id] = (_tries[p.id] ?? 0) + 1;
      p.state = PeerState.failed;
      notifyListeners();
      if (n <= 4 && room.me != null && room.me!.compareTo(p.id) < 0) {
        unawaited(
          _queue(() async {
            await _drop(p.id);
            if (inside && room.members.any((m) => m.id == p.id && m.mic != null)) await _offer(p.id);
          }),
        );
      }
    });
  }

  Future<void> _offer(String id) async {
    if (!inside || peers.containsKey(id)) return;
    final p = await _peer(id);
    final t = await p.link.addTransceiver(
      kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
      init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendRecv),
    );
    p.sender = t.sender;
    await p.sender!.replaceTrack(_mic?.getAudioTracks().firstOrNull);
    // Место для экрана готовим сразу: показ начинается без нового знакомства.
    p.screen = (await p.link.addTransceiver(
      kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
      init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendRecv),
    )).sender;
    await _show(p);
    await p.link.setLocalDescription(await p.link.createOffer());
    await _tell(p);
  }

  final _quiet = <String, void Function(bool last)>{};

  /// Ждём сетевые адреса и шлём всё одним сообщением: через ретранслятор каждое стоит дорого.
  Future<void> _tell(CallPeer p) async {
    final done = Completer<void>();
    p.link.onIceGatheringState = (s) {
      if (s == RTCIceGatheringState.RTCIceGatheringStateComplete && !done.isCompleted) done.complete();
    };
    if (p.link.iceGatheringState == RTCIceGatheringState.RTCIceGatheringStateComplete && !done.isCompleted) {
      done.complete();
    }
    // Конец поиска адресов приходит поздно: полсекунды тишины после последнего найденного достаточно.
    Timer? calm;
    _quiet[p.id] = (last) {
      calm?.cancel();
      calm = Timer(Duration(milliseconds: last ? 0 : 500), () => done.isCompleted ? null : done.complete());
    };
    await done.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    calm?.cancel();
    _quiet.remove(p.id);
    final d = await p.link.getLocalDescription();
    if (d?.sdp == null || peers[p.id] != p) return;
    room.send({
      't': 'rtc',
      'to': p.id,
      'v': {'type': d!.type, 'sdp': d.sdp},
    });
  }

  Future<void> _signal(Map<String, dynamic> m) async {
    if (!inside) return;
    final id = '${m['from']}', v = m['v'];
    if (v is! Map || !room.members.any((x) => x.id == id)) return;
    final d = RTCSessionDescription('${v['sdp']}', '${v['type']}');
    if (d.type == 'offer') {
      // Предлагает всегда тот, чей номер меньше: встречных предложений не бывает.
      if (room.me == null || room.me!.compareTo(id) < 0) return;
      await _drop(id);
      final p = await _peer(id);
      await p.link.setRemoteDescription(d);
      final all = await p.link.getTransceivers(), t = all.firstOrNull;
      if (t == null) return _drop(id);
      await t.setDirection(TransceiverDirection.SendRecv);
      p.sender = t.sender;
      await p.sender!.replaceTrack(_mic?.getAudioTracks().firstOrNull);
      if (all.elementAtOrNull(1) case final v?) {
        await v.setDirection(TransceiverDirection.SendRecv);
        p.screen = v.sender;
        await _show(p);
      }
      await p.link.setLocalDescription(await p.link.createAnswer());
      await _tell(p);
    } else if (d.type == 'answer') {
      final p = peers[id];
      if (p?.link.signalingState == RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
        await p!.link.setRemoteDescription(d);
      }
    }
  }

  Future<void> _drop(String id) async {
    final p = peers.remove(id);
    if (p == null) return;
    p.wait?.cancel();
    await p.link.close();
    await p.link.dispose();
    notifyListeners();
  }

  // ---------- Состояние ----------

  bool _measuring = false;
  Future<void> _measure() async {
    if (_measuring || !inside) return;
    _measuring = true;
    try {
      var mine = false;
      for (final p in [...peers.values]) {
        if (p.state != PeerState.live) {
          p.level = 0;
          continue;
        }
        for (final r in await p.link.getStats()) {
          final v = r.values;
          num n(String k) => v[k] is num ? v[k] as num : num.tryParse('${v[k]}') ?? 0;
          if (r.type == 'inbound-rtp' && '${v['kind']}' != 'video') {
            p.level = n('audioLevel').toDouble();
            final got = n('packetsReceived'), lost = n('packetsLost'), all = got - p._got + lost - p._lost;
            if (all > 0) p.loss = ((lost - p._lost) / all).clamp(0, 1).toDouble();
            p
              .._got = got
              .._lost = lost;
          } else if (r.type == 'media-source') {
            mine = mine || talking && n('audioLevel') > 0.02;
          } else if (r.type == 'candidate-pair' &&
              '${v['state']}' == 'succeeded' &&
              v['currentRoundTripTime'] != null) {
            p.delay = (n('currentRoundTripTime') * 1000).round();
          }
        }
      }
      speaking = mine;
      if (inside) notifyListeners();
    } catch (_) {
      // Соединение закрылось во время опроса.
    } finally {
      _measuring = false;
    }
  }

  Future<void> leave({bool tell = true}) async {
    if (!inside) return;
    inside = false;
    _stats?.cancel();
    await stopShare(tell: false);
    if (tell) room.send({'t': 'mic', 'v': null});
    await _queue(() async {
      for (final id in [...peers.keys]) {
        await _drop(id);
      }
      await _close();
    });
    _tries.clear();
    speaking = false;
    notifyListeners();
  }

  @override
  void dispose() {
    room.removeListener(_sync);
    unawaited(_signals.cancel());
    unawaited(leave());
    super.dispose();
  }
}
