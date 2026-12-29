import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/media_check.dart' show ownFiles;
import '../../core/network/safe_image.dart' show oneAtATime;
import '../../core/app_dir.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../player/local_player.dart';
import '../voices/voice_pack.dart';
import 'page_pixels.dart';
import 'voice_engine.dart';

final _packSpeaker = PackSpeaker();
final voicePackProvider = ChangeNotifierProvider<VoicePack>(
  (ref) => VoicePack(
    ref.read(dioProvider),
    test: (dir) =>
        _packSpeaker.speak(dir, 'Привет! Я буду читать вам вслух.', 0, 'ru', 1, p.join(dir, 'test.wav')),
  )..loaded.ignore(),
);
final voiceEngineProvider = Provider<VoiceEngine>(
  (ref) => AllVoices(ref.read(voicePackProvider), VoiceEngine.system(), _packSpeaker),
);
final voicesProvider = FutureProvider<List<Voice>>((ref) async {
  // Сначала узнаём, скачан ли набор. Иначе список начнёт собираться заново на полпути,
  // а тот, кто его уже ждёт, не дождётся: первое «Слушать» после запуска ничего не делало.
  await ref.read(voicePackProvider).loaded.catchError((_) {});
  // Набор установили или удалили — список собирается заново.
  ref.watch(voicePackProvider.select((x) => x.ready));
  return ref.watch(voiceEngineProvider).voices();
});
final speechProvider = ChangeNotifierProvider<Speech>(Speech.new);

/// Предложение: номер абзаца и место в нём.
class Sentence {
  const Sentence(this.paragraph, this.start, this.end, this.text);
  final int paragraph, start, end;
  final String text;
}

/// Делит абзацы на предложения. Длинное предложение режется по запятым: система долго готовит большие куски.
List<Sentence> splitSentences(List<String> paragraphs) {
  final out = <Sentence>[];
  final end = RegExp(r'[.!?…]+["»”’)\]]*(?=\s|$)');
  const short = {
    'т',
    'г',
    'гг',
    'им',
    'ул',
    'д',
    'стр',
    'см',
    'др',
    'пр',
    'mr',
    'mrs',
    'ms',
    'dr',
    'st',
    'vs',
  };
  for (final (i, s) in paragraphs.indexed) {
    var from = 0;
    void add(int to) {
      var a = from, b = to;
      while (a < b && s[a].trim().isEmpty) {
        a++;
      }
      while (b > a && s[b - 1].trim().isEmpty) {
        b--;
      }
      from = to;
      if (!RegExp(r'[\p{L}\d]', unicode: true).hasMatch(s.substring(a, b))) return;
      while (b - a > 320) {
        final part = s.substring(a, a + 320);
        final cut = part.lastIndexOf(RegExp(r'[,;:—]\s')) + 1;
        final at = a + (cut > 80 ? cut : (part.lastIndexOf(' ') > 0 ? part.lastIndexOf(' ') : 320));
        out.add(Sentence(i, a, at, s.substring(a, at).trim()));
        a = at;
      }
      out.add(Sentence(i, a, b, s.substring(a, b).trim()));
    }

    for (final m in end.allMatches(s)) {
      final word = RegExp(
        r'(\p{L}+)$',
        unicode: true,
      ).firstMatch(s.substring(from, m.start))?[1]?.toLowerCase();
      // «т. д.», «г. Москва», инициалы — не конец предложения.
      if (m[0] == '.' && word != null && (short.contains(word) || word.length == 1) && m.end < s.length) {
        continue;
      }
      add(m.end);
    }
    add(s.length);
  }
  return out;
}

/// Язык предложения: по алфавиту, иначе — язык текста.
String speechLanguage(String s, String fallback) {
  final ru = RegExp('[а-яё]', caseSensitive: false).allMatches(s).length;
  final en = RegExp('[a-z]', caseSensitive: false).allMatches(s).length;
  return ru + en == 0 ? fallback : (ru >= en ? 'ru' : 'en');
}

/// Замены из словаря произношения: «сянь» → «сьянь». Сравнение без учёта регистра, целыми словами.
String applyWords(String s, Map<String, String> words) {
  for (final e in words.entries) {
    if (e.key.trim().isEmpty) continue;
    s = s.replaceAllMapped(
      RegExp(
        '(?<![\\p{L}\\d])${RegExp.escape(e.key.trim())}(?![\\p{L}\\d])',
        caseSensitive: false,
        unicode: true,
      ),
      (_) => e.value,
    );
  }
  return s;
}

/// Чтение вслух: один текст на всё приложение. Предложения готовятся заранее и играют подряд.
class Speech extends ChangeNotifier implements BackgroundAudio {
  Speech(this._ref);
  final Ref _ref;
  Player? _player;
  StreamSubscription<bool>? _done;

  /// Что читается: заголовок, ключ для сохранения места и сами абзацы.
  String title = '', key = '', language = 'ru';
  List<String> paragraphs = const [];
  List<Sentence> sentences = const [];
  int index = 0;
  @override
  bool playing = false;
  bool loading = false;
  String? error;
  DateTime? sleepAt;
  Timer? _sleep;
  int _turn = 0;
  final _ready = <String, Future<File>>{};

  /// Вызывается в конце текста: читалка может перейти к следующей главе.
  Future<bool> Function()? onEnd;

  bool get active => sentences.isNotEmpty;
  Sentence? get current => index < sentences.length ? sentences[index] : null;
  @override
  String get label => title;

  double get rate => double.tryParse(_ref.read(settingsProvider).raw['tts_rate'] ?? '') ?? 1;
  double get volume => double.tryParse(_ref.read(settingsProvider).raw['tts_volume'] ?? '') ?? 100;
  Map<String, String> get words {
    try {
      return (jsonDecode(_ref.read(settingsProvider).raw['tts_words'] ?? '{}') as Map).cast<String, String>();
    } catch (_) {
      return const {};
    }
  }

  Future<void> set(String k, Object? v) async {
    await _ref.read(settingsProvider.notifier).set(k, v);
    await _player?.setVolume(volume);
    notifyListeners();
  }

  Future<Voice> voiceFor(String lang) async {
    final own = _ref.read(settingsProvider).raw['tts_voice_$lang'];
    for (final again in [false, true]) {
      // Голос могли поставить, пока приложение открыто.
      if (again) _ref.invalidate(voicesProvider);
      final all = await _ref.read(voicesProvider.future);
      final v = all.where((v) => v.id == own).firstOrNull ?? all.where((v) => v.lang == lang).firstOrNull;
      if (v != null) return v;
    }
    throw AppError(
      lang == 'ru'
          ? tr('Русского голоса пока нет. Скачайте его: Настройки → Голос.')
          : tr('Английского голоса пока нет. Скачайте его: Настройки → Голос.'),
    );
  }

  /// Начинает чтение. [from] — абзац; null — сохранённое место.
  Future<void> open({
    required String title,
    required String key,
    required List<String> paragraphs,
    required String language,
    int? from,
    int offset = 0,
    Future<bool> Function()? onEnd,
  }) async {
    await stop();
    this.title = title;
    this.key = key;
    this.language = language;
    this.paragraphs = paragraphs;
    this.onEnd = onEnd;
    sentences = splitSentences(paragraphs);
    index = 0;
    if (sentences.isEmpty) {
      error = tr('Здесь нет текста для чтения.');
      notifyListeners();
      return;
    }
    if (from != null) {
      final i = sentences.indexWhere((s) => s.paragraph > from || s.paragraph == from && s.end > offset);
      index = i < 0 ? 0 : i;
    } else {
      final saved = int.tryParse(await _ref.read(dbProvider).syncValue('speech:$key') ?? '') ?? 0;
      index = saved < sentences.length - 1 ? saved : 0;
    }
    await play();
  }

  Future<File> _file(Sentence s) async {
    final voice = await voiceFor(speechLanguage(s.text, language));
    final text = applyWords(s.text, words);
    final name = sha1.convert(utf8.encode('${voice.id}|$rate|$text')).toString();
    return _ready[name] ??=
        () async {
          final dir = await Directory(p.join((await appDataDir()).path, 'speech')).create(recursive: true);
          final f = File(p.join(dir.path, '$name.wav'));
          if (f.existsSync() && f.lengthSync() > 44) return f;
          final part = '${f.path}.part';
          await _ref.read(voiceEngineProvider).speak(text, voice: voice, rate: rate, path: part);
          return File(part).rename(f.path);
        }().then(
          (f) => f,
          onError: (Object e, StackTrace t) {
            _ready.remove(name);
            Error.throwWithStackTrace(e, t);
          },
        );
  }

  Future<void> _start() async {
    final s = current, turn = ++_turn;
    if (s == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final f = await _file(s);
      if (turn != _turn || !playing) return;
      final player = _player ??= _create();
      await player.setVolume(volume);
      await player.open(Media(Uri.file(f.path).toString()));
      loading = false;
      unawaited(_ref.read(dbProvider).setSyncValue('speech:$key', '$index'));
      notifyListeners();
      for (final n in [index + 1, index + 2]) {
        if (n < sentences.length) _file(sentences[n]).ignore();
      }
    } catch (e) {
      if (turn != _turn) return;
      playing = false;
      loading = false;
      error = errorText(e);
      notifyListeners();
    }
  }

  Player _create() {
    final x = Player(configuration: ownFiles);
    _done = x.stream.completed.listen((done) {
      if (done && playing) unawaited(_next());
    });
    return x;
  }

  Future<void> _next() async {
    if (index + 1 < sentences.length) {
      index++;
      return _start();
    }
    unawaited(_ref.read(dbProvider).setSyncValue('speech:$key', '0'));
    if (onEnd != null && await onEnd!()) return;
    playing = false;
    index = 0;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    if (!active) return;
    // Одновременно звучит что-то одно.
    final other = _ref.read(localPlayerProvider);
    if (other.active) await other.pause();
    other.background = this;
    playing = true;
    await _start();
  }

  @override
  Future<void> pause() async {
    playing = false;
    _turn++;
    loading = false;
    await _player?.pause();
    notifyListeners();
  }

  Future<void> toggle() => playing ? pause() : play();

  Future<void> go(int i) async {
    if (!active) return;
    index = i.clamp(0, sentences.length - 1);
    if (playing) {
      await _player?.stop();
      await _start();
    } else {
      notifyListeners();
    }
  }

  @override
  Future<void> next() => go(index + 1);
  @override
  Future<void> previous() => go(index - 1);

  Future<void> paragraph(int d) {
    final at = current?.paragraph ?? 0;
    final i = d > 0
        ? sentences.indexWhere((s) => s.paragraph > at)
        : sentences.lastIndexWhere((s) => s.paragraph < at);
    if (i < 0) return go(d > 0 ? sentences.length - 1 : 0);
    return go(sentences.indexWhere((s) => s.paragraph == sentences[i].paragraph));
  }

  void sleep(Duration? d) {
    _sleep?.cancel();
    sleepAt = d == null ? null : DateTime.now().add(d);
    if (d != null) {
      _sleep = Timer(d, () {
        sleepAt = null;
        unawaited(pause());
      });
    }
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _turn++;
    playing = false;
    loading = false;
    error = null;
    sentences = const [];
    onEnd = null;
    sleep(null);
    _ready.clear();
    await _player?.stop();
    notifyListeners();
  }

  /// Удаляет озвученные предложения старше недели: при повторе они создаются заново.
  static Future<void> clean() async {
    final d = Directory(p.join((await appDataDir()).path, 'speech'));
    if (!d.existsSync()) return;
    final old = DateTime.now().subtract(const Duration(days: 7));
    await for (final f in d.list()) {
      if (f is File && (await f.lastModified()).isBefore(old)) await f.delete().catchError((_) => f);
    }
  }

  @override
  void dispose() {
    _sleep?.cancel();
    unawaited(_done?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }
}

/// Распознаёт страницу один раз: правки человека хранятся вместе с результатом.
class PageText {
  PageText(this._ref);
  final Ref _ref;

  Future<File> _cache(Uint8List image, String language) async {
    final d = await Directory(p.join((await appDataDir()).path, 'ocr')).create(recursive: true);
    final name = '${sha1.convert(image)}_$language';
    // До 1.1.4 облачка распадались на куски, терялись и двоились: такие страницы распознаём заново, правки человека бережём.
    for (final old in [
      '${name}_6.json',
      '${name}_5.json',
      '${name}_3.json',
      '${name}_2.json',
      '$name.json',
    ]) {
      final f = File(p.join(d.path, old));
      if (f.existsSync() && (await f.readAsString().catchError((_) => '')).contains('"e":true')) return f;
    }
    return File(p.join(d.path, '${name}_7.json'));
  }

  Future<List<Bubble>> read(Uint8List image, String language, {bool rtl = false, bool again = false}) async {
    final f = await _cache(image, language);
    if (!again && f.existsSync()) {
      try {
        return bubblesFrom(await f.readAsString());
      } catch (_) {
        // Испорченный кэш просто пересчитывается.
      }
    }
    final lines = await _ref.read(voiceEngineProvider).ocr(image, language);
    PagePixels? page;
    try {
      if (lines.length > 1) page = await oneAtATime(() => PagePixels.read(image, side: 800));
    } catch (_) {
      // Без картинки фразы собираются по одним расстояниям.
    }
    final l = groupLines(lines, rtl: rtl, together: page?.together);
    // Без истории прочитанное на диске не остаётся.
    if (_ref.read(settingsProvider).saveHistory) {
      try {
        await f.writeAsString(bubblesJson(l));
      } on FileSystemException {
        // Диск полон: страница всё равно читается, просто распознаётся заново.
      }
    }
    return l;
  }

  /// Язык страницы, о котором файл ничего не говорит. Читаем на обоих и берём тот, где вышли слова.
  Future<String> languageOf(Uint8List image, String likely, {bool rtl = false}) async {
    final other = likely == 'en' ? 'ru' : 'en';
    final own = looksLike(await read(image, likely, rtl: rtl), likely);
    try {
      return looksLike(await read(image, other, rtl: rtl), other) > own ? other : likely;
    } catch (_) {
      // В Windows второй язык распознавания бывает не установлен.
      return likely;
    }
  }

  Future<void> save(Uint8List image, String language, List<Bubble> l) async =>
      (await _cache(image, language)).writeAsString(bubblesJson(l));
}

final pageTextProvider = Provider(PageText.new);
