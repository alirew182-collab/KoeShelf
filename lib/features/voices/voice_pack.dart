import 'dart:async';
import 'dart:ffi' show DynamicLibrary;
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../../core/app_dir.dart';
import '../../core/device.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/format.dart';
import '../speech/voice_engine.dart';

/// Файл набора голосов: размер и контрольная сумма записаны в приложении, подменить файл в пути нельзя.
class PackFile {
  const PackFile(this.name, this.size, this.sha);
  final String name, sha;
  final int size;
}

/// Набор Supertonic 3: десять придуманных голосов, а не записи известных людей. Код MIT, модель OpenRAIL-M.
const packFiles = [
  PackFile(
    'duration_predictor.int8.onnx',
    3700147,
    'c3eb91414d5ff8a7a239b7fe9e34e7e2bf8a8140d8375ffb14718b1c639325db',
  ),
  PackFile(
    'text_encoder.int8.onnx',
    36416150,
    'c7befd5ea8c3119769e8a6c1486c4edc6a3bc8365c67621c881bbb774b9902ff',
  ),
  PackFile(
    'vector_estimator.int8.onnx',
    78400833,
    '20cd86fa5c6effedfda0e7cffe5b0569ca401c440a0c3a1d72bf39286c0db3fd',
  ),
  PackFile('vocoder.int8.onnx', 25991073, 'e923d60f53f95eb1ce235f1dc33ec56d9c057823c96fa6f8acf98f32b0da6152'),
  PackFile('unicode_indexer.bin', 262144, '8402ca48e5189a8950138580b0fff64db6f072f24ac07cd54ba8b2fbb9883b30'),
  PackFile('voice.bin', 517168, '67d5209b0ee8ce6c74105ffbe12fe6a7628aea3b4ba2fcb308a4a67938a93ce8'),
  PackFile('tts.json', 8253, '42078d3aef1cd43ab43021f3c54f47d2d75ceb4e75f627f118890128b06a0d09'),
];
const packUrl =
    'https://huggingface.co/csukuangfj2/sherpa-onnx-supertonic-3-tts-int8-2026-05-11/resolve/'
    'cca5a0e6c96e1d2c720986bf7e75fcc81dee3ae4';

/// Меняется вместе со списком файлов: по нему видно, что установленный набор устарел.
const packVersion = 'supertonic3-1';

const _ru = ['Анна', 'Вера', 'Дарья', 'Лиза', 'Мария', 'Борис', 'Глеб', 'Иван', 'Марк', 'Тимур'];
const _en = ['Anna', 'Vera', 'Daria', 'Lisa', 'Maria', 'Boris', 'Gleb', 'Ivan', 'Mark', 'Timur'];

/// Голоса набора. Номер в [Voice.id]: `nn:<язык>:<голос>`.
List<Voice> get packVoices => [
  for (final (lang, names) in [('ru', isEn ? _en : _ru), ('en', isEn ? _en : _ru)])
    for (final (i, n) in names.indexed)
      Voice('nn:$lang:$i', n, lang == 'ru' ? 'ru-RU' : 'en-US', female: i < 5, own: true),
];

enum PackState { none, loading, checking, ready, stopped }

/// Скачивание, проверка и удаление набора голосов.
class VoicePack extends ChangeNotifier {
  VoicePack(this._dio, {this.files = packFiles, this.url = packUrl, this.free, this.test});
  final Dio _dio;
  final List<PackFile> files;
  final String url;
  final Future<int?> Function(String path)? free;

  /// Пробная фраза после установки. Возвращает, во сколько раз голос быстрее речи.
  final Future<double> Function(String dir)? test;

  PackState state = PackState.none;
  int got = 0;
  String? error;
  CancelToken? _cancel;

  /// Во сколько раз устройство готовит звук быстрее, чем он звучит. null — не измеряли.
  double? pace;

  int get size => files.fold(0, (n, f) => n + f.size);
  bool get ready => state == PackState.ready;
  bool get busy => state == PackState.loading || state == PackState.checking;

  Future<Directory> dir() async =>
      Directory(p.join((await appDataDir()).path, 'voices', 'supertonic3')).create(recursive: true);
  Future<File> _mark() async => File(p.join((await dir()).path, 'ready'));

  /// Первая проверка, скачан ли набор.
  late final Future<void> loaded = load();

  Future<void> load() async {
    final d = await dir(), m = await _mark();
    if (m.existsSync() &&
        m.readAsStringSync().startsWith(packVersion) &&
        files.every(
          (f) =>
              File(p.join(d.path, f.name)).existsSync() &&
              File(p.join(d.path, f.name)).lengthSync() == f.size,
        )) {
      pace = double.tryParse(m.readAsStringSync().split(' ').last);
      state = PackState.ready;
    } else {
      got = _have(d);
      if (got > 0) state = PackState.stopped;
    }
    notifyListeners();
  }

  int _have(Directory d) => files.fold(0, (n, f) {
    final done = File(p.join(d.path, f.name)), part = File('${done.path}.part');
    return n +
        (done.existsSync()
            ? done.lengthSync()
            : part.existsSync()
            ? part.lengthSync()
            : 0);
  });

  Future<void> install() async {
    if (busy || ready) return;
    error = null;
    state = PackState.loading;
    notifyListeners();
    final cancel = _cancel = CancelToken();
    try {
      final d = await dir();
      got = _have(d);
      final need = size - got + 30 * 1024 * 1024, space = await (free ?? freeSpace)(d.path);
      if (space != null && space < need) {
        throw AppError(
          tr('Не хватает места: нужно ещё {0}. Освободите его и попробуйте снова.', [
            formatBytes(need - space),
          ]),
        );
      }
      for (final f in files) {
        await _fetch(d, f, cancel);
      }
      state = PackState.checking;
      notifyListeners();
      pace = await test?.call(d.path);
      // Набор могли удалить, пока шла проверка.
      if (cancel.isCancelled) return;
      (await _mark()).writeAsStringSync('$packVersion ${pace?.toStringAsFixed(2) ?? ''}');
      state = PackState.ready;
    } catch (e) {
      state = PackState.stopped;
      if (!cancel.isCancelled) error = e is AppError ? e.message : errorText(e);
    }
    notifyListeners();
  }

  Future<void> _fetch(Directory d, PackFile f, CancelToken cancel) async {
    final done = File(p.join(d.path, f.name)), part = File('${done.path}.part');
    if (done.existsSync() && done.lengthSync() == f.size) return;
    for (var again = 0; ; again++) {
      var at = part.existsSync() ? part.lengthSync() : 0;
      if (at > f.size) {
        await part.delete();
        at = 0;
      }
      if (at < f.size) {
        final r = await _dio.get<ResponseBody>(
          '$url/${f.name}',
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: const Duration(seconds: 30),
            headers: {if (at > 0) 'Range': 'bytes=$at-'},
          ),
        );
        // Сервер прислал файл целиком — значит, и писать его сначала.
        if (r.statusCode != 206) at = 0;
        final out = await part.open(mode: at > 0 ? FileMode.append : FileMode.write);
        final before = _have(d) - at;
        try {
          var shown = DateTime.now();
          await for (final chunk in r.data!.stream) {
            if ((at += chunk.length) > f.size) break;
            await out.writeFrom(chunk);
            got = before + at;
            if (DateTime.now().difference(shown).inMilliseconds > 200) {
              shown = DateTime.now();
              notifyListeners();
            }
          }
        } finally {
          await out.close();
        }
      }
      final path = part.path;
      final ok = at == f.size && await _sha(path) == f.sha;
      if (ok) {
        await part.rename(done.path);
        return;
      }
      if (at >= f.size) await part.delete();
      if (again > 0) throw AppError(tr('Файл голосов пришёл повреждённым. Попробуйте скачать ещё раз.'));
    }
  }

  void cancel() => _cancel?.cancel();

  Future<void> remove() async {
    cancel();
    final d = await dir();
    // В папке только файлы набора, их скачало само приложение.
    if (d.existsSync()) await d.delete(recursive: true);
    got = 0;
    error = pace = null;
    state = PackState.none;
    notifyListeners();
  }
}

/// Поток, в котором живёт модель: она занимает около 400 МБ памяти и выгружается, когда молчит две минуты.
class PackSpeaker {
  SendPort? _to;
  Isolate? _isolate;
  final _waits = <int, Completer<double>>{};
  int _n = 0;
  Timer? _idle;
  Future<void>? _starting;

  Future<void> _start(String dir) async {
    final from = ReceivePort(), ready = Completer<void>();
    _isolate = await Isolate.spawn(
      _run,
      (from.sendPort, dir, p.dirname(Platform.resolvedExecutable)),
      onError: from.sendPort,
      onExit: from.sendPort,
    );
    from.listen((m) {
      if (m is SendPort) {
        _to = m;
        if (!ready.isCompleted) ready.complete();
      } else if (m is (int, double, String?)) {
        final w = _waits.remove(m.$1);
        m.$3 == null ? w?.complete(m.$2) : w?.completeError(AppError(tr('Голос не ответил: {0}', [m.$3])));
      } else {
        // Поток закончился или упал: всё, что ждало, узнаёт об этом.
        final e = AppError(tr('Голос не запустился на этом устройстве. Выберите голос устройства.'));
        if (!ready.isCompleted) ready.completeError(e);
        for (final w in _waits.values) {
          w.completeError(e);
        }
        _waits.clear();
        _to = null;
        from.close();
      }
    });
    await ready.future;
  }

  /// Возвращает, во сколько раз звук приготовлен быстрее своей длины.
  Future<double> speak(String dir, String text, int voice, String lang, double rate, String path) async {
    if (_to == null) {
      try {
        await (_starting ??= _start(dir));
      } finally {
        _starting = null;
      }
    }
    _idle?.cancel();
    final n = _n++, w = _waits[n] = Completer<double>();
    _to!.send((n, text, voice, lang, rate, path));
    try {
      return await w.future;
    } finally {
      _idle?.cancel();
      _idle = Timer(const Duration(minutes: 2), stop);
    }
  }

  void stop() {
    _idle?.cancel();
    if (_waits.isNotEmpty) return;
    _isolate?.kill();
    _isolate = null;
    _to = null;
  }

  static void _run((SendPort, String, String) a) {
    final (to, dir, exe) = a;
    if (Platform.isWindows) {
      // В Windows есть своя, старая onnxruntime.dll: сначала загружаем ту, что лежит рядом с приложением.
      DynamicLibrary.open(p.join(exe, 'onnxruntime.dll'));
      sherpa.initBindings(exe);
    } else {
      sherpa.initBindings();
    }
    String f(String n) => p.join(dir, n);
    final tts = sherpa.OfflineTts(
      sherpa.OfflineTtsConfig(
        model: sherpa.OfflineTtsModelConfig(
          supertonic: sherpa.OfflineTtsSupertonicModelConfig(
            durationPredictor: f('duration_predictor.int8.onnx'),
            textEncoder: f('text_encoder.int8.onnx'),
            vectorEstimator: f('vector_estimator.int8.onnx'),
            vocoder: f('vocoder.int8.onnx'),
            ttsJson: f('tts.json'),
            unicodeIndexer: f('unicode_indexer.bin'),
            voiceStyle: f('voice.bin'),
          ),
          numThreads: (Platform.numberOfProcessors ~/ 2).clamp(1, 4),
          debug: false,
        ),
      ),
    );
    final from = ReceivePort();
    to.send(from.sendPort);
    from.listen((m) {
      final (int n, String text, int voice, String lang, double rate, String path) =
          m as (int, String, int, String, double, String);
      try {
        final w = Stopwatch()..start();
        final g = tts.generateWithConfig(
          text: text,
          config: sherpa.OfflineTtsGenerationConfig(sid: voice, speed: rate, extra: {'lang': lang}),
        );
        if (g.samples.isEmpty) throw StateError('пустой звук');
        writeSpeech(path, g.samples, g.sampleRate);
        to.send((n, g.samples.length * 1000 / g.sampleRate / w.elapsedMilliseconds.clamp(1, 1 << 40), null));
      } catch (e) {
        to.send((n, 0.0, '$e'));
      }
    });
  }
}

/// WAV, 16 бит, моно. Своя запись: полка не принимает пути с русскими буквами в Windows.
void writeSpeech(String path, Float32List samples, int rate) {
  final d = ByteData(44 + samples.length * 2);
  void tag(int i, String s) {
    for (var k = 0; k < 4; k++) {
      d.setUint8(i + k, s.codeUnitAt(k));
    }
  }

  tag(0, 'RIFF');
  d.setUint32(4, 36 + samples.length * 2, Endian.little);
  tag(8, 'WAVEfmt '.substring(0, 4));
  tag(12, 'fmt ');
  d
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  d.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    d.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync(d.buffer.asUint8List());
}

/// Голоса набора и голоса устройства вместе.
class AllVoices implements VoiceEngine {
  AllVoices(this.pack, this.system, [PackSpeaker? speaker]) : speaker = speaker ?? PackSpeaker();
  final VoicePack pack;
  final VoiceEngine system;
  final PackSpeaker speaker;

  @override
  Future<List<Voice>> voices() async => [
    if (pack.ready) ...packVoices,
    // Голосов устройства может не быть совсем: набору это не мешает.
    ...await system.voices().catchError((_) => <Voice>[]),
  ];

  @override
  Future<void> speak(String text, {required Voice voice, required double rate, required String path}) async {
    if (voice.id.split(':') case ['nn', final lang, final n]) {
      if (!pack.ready) throw AppError(tr('Этот голос удалён. Выберите другой в настройках голоса.'));
      await speaker.speak((await pack.dir()).path, text, int.parse(n), lang, rate, path);
      return;
    }
    return system.speak(text, voice: voice, rate: rate, path: path);
  }

  @override
  Future<List<OcrLine>> ocr(Uint8List image, String language) => system.ocr(image, language);
}

Future<String> _sha(String path) =>
    Isolate.run(() async => '${await sha256.bind(File(path).openRead()).first}');
