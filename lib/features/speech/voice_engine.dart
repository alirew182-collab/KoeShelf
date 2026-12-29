import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:ui' show Rect;

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/text/normalize.dart' show similarity;
import 'page_pixels.dart' show rejoin;

/// Голос устройства или скачанного набора ([own]). [female] — null, если система об этом не сообщает.
class Voice {
  const Voice(this.id, this.name, this.language, {this.female, this.own = false});
  final bool? female;
  final bool own;
  final String id, name, language;
  String get lang => language.split('-').first.toLowerCase();
}

/// Строка текста, найденная на картинке. [sure] от 0 до 100; null — система её не сообщает.
class OcrLine {
  const OcrLine(this.x, this.y, this.w, this.h, this.text, [this.sure, this.pass = 0]);
  final double x, y, w, h;
  final String text;
  final int? sure;

  /// Каким проходом найдена: страницу читают в двух масштабах.
  final int pass;
  double get mid => y + h / 2;
}

/// Системный голос и распознавание текста. Всё считается на устройстве, в сеть ничего не уходит.
abstract interface class VoiceEngine {
  Future<List<Voice>> voices();
  Future<void> speak(String text, {required Voice voice, required double rate, required String path});
  Future<List<OcrLine>> ocr(Uint8List image, String language);

  static VoiceEngine system() => Platform.isWindows ? _Windows() : _Android();
}

List<Voice> parseVoices(String s) => [
  for (final l in s.split('\n'))
    if (l.split('\t') case [final id, final name, final lang]) Voice(id, name, lang.trim()),
];

List<OcrLine> parseOcr(String s) => [
  for (final l in s.split('\n'))
    if (l.split('\t') case [final x, final y, final w, final h, final sure, final text])
      OcrLine(
        double.parse(x),
        double.parse(y),
        double.parse(w),
        double.parse(h),
        text.trim(),
        // Android считает проходы тысячами: 1087 — второй проход, уверенность 87.
        int.parse(sure) < 0 ? null : int.parse(sure) % 1000,
        int.parse(sure) < 0 ? -1 - int.parse(sure) : int.parse(sure) ~/ 1000,
      ),
];

class _Android implements VoiceEngine {
  static const _c = MethodChannel('koeshelf/voice');
  Future<String> _call(String m, [Map<String, Object?>? a]) async {
    try {
      return await _c.invokeMethod<String>(m, a) ?? '';
    } on PlatformException catch (e) {
      throw AppError(
        m == 'ocr'
            ? tr('Не удалось распознать картинку: {0}', [e.message])
            : tr('Системный голос не ответил. Проверьте «Синтез речи» в настройках Android.'),
      );
    }
  }

  @override
  Future<List<Voice>> voices() async => parseVoices(await _call('voices'));
  @override
  Future<void> speak(String text, {required Voice voice, required double rate, required String path}) =>
      _call('speak', {'text': text, 'voice': voice.id, 'rate': rate, 'path': path});
  @override
  Future<List<OcrLine>> ocr(Uint8List image, String language) async =>
      parseOcr(await _call('ocr', {'data': image, 'language': language}));
}

typedef _Str = Pointer<Utf16>;

class _Windows implements VoiceEngine {
  static String _take(DynamicLibrary d, _Str p) {
    final s = p.toDartString();
    d.lookupFunction<Void Function(_Str), void Function(_Str)>('koe_free')(p);
    if (s.startsWith('!')) throw AppError(s.substring(1));
    return s;
  }

  static DynamicLibrary _lib() => DynamicLibrary.open('koe_voice.dll');

  static String _plain(String name) {
    final d = _lib();
    return _take(d, d.lookupFunction<_Str Function(), _Str Function()>(name)());
  }

  @override
  Future<List<Voice>> voices() => Isolate.run(() => parseVoices(_plain('koe_voices')));

  @override
  Future<void> speak(String text, {required Voice voice, required double rate, required String path}) {
    final id = voice.id;
    return Isolate.run(() {
      final d = _lib();
      final f = d
          .lookupFunction<_Str Function(_Str, _Str, Double, _Str), _Str Function(_Str, _Str, double, _Str)>(
            'koe_speak',
          );
      using((a) {
        _take(
          d,
          f(
            text.toNativeUtf16(allocator: a),
            id.toNativeUtf16(allocator: a),
            rate,
            path.toNativeUtf16(allocator: a),
          ),
        );
      });
    });
  }

  @override
  Future<List<OcrLine>> ocr(Uint8List image, String language) async {
    try {
      return await Isolate.run(() {
        final d = _lib();
        final f = d
            .lookupFunction<
              _Str Function(Pointer<Uint8>, Int32, _Str),
              _Str Function(Pointer<Uint8>, int, _Str)
            >('koe_ocr');
        return using((a) {
          final p = a<Uint8>(image.length)..asTypedList(image.length).setAll(0, image);
          return parseOcr(_take(d, f(p, image.length, language.toNativeUtf16(allocator: a))));
        });
      });
    } on AppError catch (e) {
      throw AppError(
        e.message == 'no-language'
            ? tr(
                'В Windows не установлено распознавание для этого языка. Параметры → Время и язык → Язык → добавьте язык с «Оптическим распознаванием символов».',
              )
            : tr('Не удалось распознать картинку: {0}', [e.message]),
      );
    }
  }
}

const _common = {
  'en':
      'the and you not is are was were what who why how this that have has will can for with from but your his her him she they them there here all out get going know don do did it my me we be to of in on '
      'no yes yeah oh ok hey huh hmm ah an as at by go he if or so up us am any big boy bye cry cut dad day die eat end far few god got guy had hot its job kid law let lie lot low mad man men mom new nor now off old one our own pay put red run sad saw say sea see set sir sit six sky son sun ten too top try two use war way wet win won yet',
  'ru':
      'и в не на я что он с а как это ты по но мы вы она они его её меня тебя мне тебе за то так же бы от у к из для все всё если уже только где кто есть был была было будет нет да ну чем нас вас '
      'ах ох эй ой ого ага угу во до об со ли ни им их ей ему оно мой моя моё мои твой твоя наш ваш сам кот дом день год раз два три сто ещё там тут вот под над при про без или чей чья бог брат мир бой меч дай дал ешь иди жду жив зря лет мало мать мой сон суд так ум ход час',
};
final _short = {for (final l in _common.values) ...l.split(' ')};

/// Слово, а не набор штрихов: короткое — из обычных, длинное — с гласными и без каши согласных.
bool _word(String w) {
  final x = w.toLowerCase();
  if (x.length < 4) return _short.contains(x);
  return RegExp('[aeiouyаеёиоуыэюя]').hasMatch(x) &&
      RegExp('[^aeiouyаеёиоуыэюя]').hasMatch(x) &&
      !RegExp(r'[^aeiouyаеёиоуыэюя]{5}|(.)\1\1').hasMatch(x);
}

List<String> _tokens(String s) => [
  for (final m in RegExp(r"\p{L}+(?:['’]\p{L}+)*", unicode: true).allMatches(s))
    m[0]!.split(RegExp("['’]")).first,
];

/// Насколько распознанное похоже на язык [lang]: частые слова важнее всего, их случайно не угадать.
double looksLike(List<Bubble> l, String lang) {
  final common = _common[lang]!.split(' ').toSet();
  var n = 0.0;
  for (final b in l) {
    final sure = (b.sure ?? 60) / 100;
    for (final w in RegExp(r'\p{L}+', unicode: true).allMatches(b.text.toLowerCase()).map((m) => m[0]!)) {
      if (common.contains(w)) {
        n += w.length > 1 ? 3 * sure : 0.5 * sure;
      } else if (w.length > 3) {
        n += 0.3 * sure;
      }
    }
  }
  return n;
}

/// Строка без высоких букв («зовать») измеряется ниже, и просвет над ней кажется большим:
/// возвращает верх и высоту, какими они были бы с заглавной.
(double, double) _fullHeight(OcrLine l) =>
    RegExp(r'[\p{Lu}\dбёйфbdfhklt]|[^\p{Script=Cyrl}\p{Script=Latn}\P{L}]', unicode: true).hasMatch(l.text)
    ? (l.y, l.h)
    : (l.y - l.h * 0.35, l.h * 1.35);

/// Объединяет два прохода распознавания: каждый находит облачка, которые пропустил другой.
///
/// Одно облачко целиком берётся из того прохода, который прочитал в нём больше букв: рамки строк
/// в проходах сдвинуты, и смесь дала бы «WHEN I GET WHEN I GET».
List<OcrLine> mergeOcr(List<OcrLine> all) {
  final lines = [
    for (final l in all)
      // Палочки рисунка распознаются как «II» или «|l».
      if (_letters(l.text).isNotEmpty && !RegExp(r'^[Il|\s]{2,}$').hasMatch(l.text)) l,
  ];
  // Облачка обоих проходов, которые лежат на одном месте.
  final spots = <(Rect, List<OcrLine>)>[];
  for (final g in [
    for (final pass in {for (final l in lines) l.pass})
      ..._groups([
        for (final l in lines)
          if (l.pass == pass) l,
      ]),
  ]) {
    var box = _box(g.first);
    final own = [...g];
    for (final l in g) {
      box = box.expandToInclude(_box(l));
    }
    final same = [
      for (final s in spots)
        if (s.$2.any((k) => k.pass != g.first.pass) && _shared(s.$1, box) > 0.2) s,
    ];
    for (final s in same) {
      spots.remove(s);
      box = box.expandToInclude(s.$1);
      own.addAll(s.$2);
    }
    spots.add((box, own));
  }
  final out = <OcrLine>[];
  for (final (_, l) in spots) {
    final size = <int, int>{};
    for (final x in l) {
      size[x.pass] = (size[x.pass] ?? 0) + _letters(x.text).length;
    }
    // При равенстве важнее первый проход: он реже разрывает строки.
    final best = (size.keys.toList()..sort()).reduce((a, b) => size[b]! > size[a]! * 1.15 ? b : a);
    final keep = [
      for (final x in l)
        if (x.pass == best) x,
    ];
    // Строку, которой в лучшем проходе нет совсем, добавляем из другого.
    for (final x in l) {
      if (x.pass != best && !keep.any((k) => _twin(k, x))) keep.add(x);
    }
    out.addAll(keep);
  }
  return out;
}

Rect _box(OcrLine l) => Rect.fromLTWH(l.x, l.y, l.w, l.h);

/// Общая часть, долей от меньшей рамки.
double _shared(Rect a, Rect b) {
  final i = a.intersect(b);
  return i.width <= 0 || i.height <= 0
      ? 0
      : i.width * i.height / max(1, min(a.width * a.height, b.width * b.height));
}

String _letters(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\d]', unicode: true), '');

/// Та же строка из другого прохода: на той же высоте или рядом и с похожим текстом.
bool _twin(OcrLine a, OcrLine b) {
  final beside = min(a.x + a.w, b.x + b.w) - max(a.x, b.x), high = max(a.h, b.h), gap = (a.mid - b.mid).abs();
  // Рамка крупного звука не поглощает мелкую реплику внутри себя.
  if (beside <= 0 || high > min(a.h, b.h) * 2.5) return false;
  if (gap < high * 0.8) return true;
  final x = _letters(a.text), y = _letters(b.text);
  return gap < high * 2 && similarity(x, y) > 0.5;
}

/// Фраза: строки, стоящие рядом, как в одном облачке.
class Bubble {
  Bubble(this.x, this.y, this.w, this.h, this.text, {this.sure, this.edited = false});
  final double x, y, w, h;
  String text;
  int? sure;
  bool edited;

  /// Подозрительный текст показывается человеку на проверку.
  bool get doubtful {
    if (edited) return false;
    if (sure != null) return sure! < 70;
    // Windows уверенность не сообщает: судим по доле букв и по одиночным знакам.
    final letters = RegExp(r'[\p{L}\d]', unicode: true).allMatches(text).length;
    final words = text.split(' ');
    return letters < text.replaceAll(' ', '').length * 0.75 ||
        words.length > 3 && words.where((x) => x.length == 1).length > words.length / 2;
  }

  Map<String, Object?> toJson() => {'x': x, 'y': y, 'w': w, 'h': h, 't': text, 's': sure, 'e': edited};
  static Bubble fromJson(Map<String, dynamic> j) => Bubble(
    (j['x'] as num).toDouble(),
    (j['y'] as num).toDouble(),
    (j['w'] as num).toDouble(),
    (j['h'] as num).toDouble(),
    j['t'] as String,
    sure: j['s'] as int?,
    edited: j['e'] as bool? ?? false,
  );
}

final _plain = RegExp(
  r'\b(no|yes|yeah|oh|ok|okay|hey|huh|hmm|what|who|why|how|wait|stop|run|help|me|you|he|she|we|they|the|and|but|sir|please|there|here|come|go|good|bad|not|now|this|that|my|your|sorry|thanks|love)\b',
  caseSensitive: false,
);

/// Доля заглавных среди латинских букв. Латиницы нет — ноль.
double _caps(String s) {
  final up = RegExp('[A-Z]').allMatches(s).length, all = RegExp('[A-Za-z]').allMatches(s).length;
  return all == 0 ? 0 : up / all;
}

/// Строки, стоящие рядом, как в одном облачке.
List<List<OcrLine>> _groups(List<OcrLine> lines) {
  final rest = [...lines]..sort((a, b) => a.y.compareTo(b.y));
  final groups = <List<OcrLine>>[];
  for (final l in rest) {
    List<OcrLine>? near;
    final (top, high) = _fullHeight(l);
    for (final g in groups) {
      final last = g.last;
      final (lastTop, lastHigh) = _fullHeight(last);
      final gap = top - (lastTop + lastHigh), size = max(lastHigh, high);
      final over = min(l.x + l.w, last.x + last.w) - max(l.x, last.x);
      // Соседняя строка того же облачка: близко, под предыдущей и похожего размера.
      if (gap < size * 0.9 &&
          gap > -size * 0.6 &&
          over > min(l.w, last.w) * 0.4 &&
          high < lastHigh * 1.9 &&
          lastHigh < high * 1.9) {
        near = g;
      }
    }
    near == null ? groups.add([l]) : near.add(l);
  }
  return groups;
}

/// Сколько в тексте слов хотя бы из трёх букв.
int _words(String s) =>
    RegExp(r'(?<![\p{L}\d])(\p{L}\p{Ll}{2,}|\p{Lu}{3,})(?![\p{L}\d])', unicode: true).allMatches(s).length;

/// Штрихи рисунка, принятые за буквы: одиночные знаки и обрывки без единого слова.
/// Судим только там, где распознавание сообщает уверенность (Android).
bool _scribble(List<OcrLine> g) {
  final sure = g.map((l) => l.sure).nonNulls;
  if (sure.isEmpty) return false;
  final t = [for (final l in g) l.text].join(' '), best = sure.reduce(max);
  final cry = RegExp(r'\p{L}{2,}.*([!?…]|\.\.)\s*$', unicode: true).hasMatch(t);
  if (RegExp(r'[\p{L}\d]', unicode: true).allMatches(t).length < 2)
    return !RegExp(r'\p{L}\s*([!?…]|\.\.)', unicode: true).hasMatch(t);
  // Android ошибается увереннее, чем кажется: на настоящей манге штрихи дают «Ss. ip Go» с уверенностью 80.
  var letters = 0, mean = 0.0;
  for (final l in g) {
    final n = _letters(l.text).length;
    letters += n;
    mean += n * (l.sure ?? 0);
  }
  mean /= max(1, letters);
  final words = _tokens(t).where(_word).length;
  if (words == 0 && !(cry && mean >= 60) || mean < 40 && words < 3 && !(cry && words > 0 && mean >= 30))
    return true;
  if (best >= 70) return false;
  return !(_words(t) > 1 ||
      best >= 30 && (_words(t) > 0 && (best >= 55 || t.length > 4) || cry || _plain.hasMatch(t)));
}

/// Собирает строки в фразы и ставит их в порядке чтения. [rtl] — японский порядок, справа налево.
List<Bubble> groupLines(List<OcrLine> lines, {bool rtl = false, bool Function(Rect a, Rect b)? together}) {
  var groups = _groups(
    mergeOcr([
      for (final l in lines)
        if ((l.sure ?? 100) >= 30 || _words(l.text) > 0) l,
    ]),
  );
  if (together != null) groups = rejoin(groups, together);
  // Штрихи, прилипшие к настоящей реплике отдельной строкой.
  for (final g in groups) {
    final real = [
      for (final l in g)
        if (l.sure == null || l.sure! >= 60 || _tokens(l.text).any(_word)) l,
    ];
    if (real.isNotEmpty && real.length < g.length) {
      g
        ..clear()
        ..addAll(real);
    }
  }
  groups.removeWhere(_scribble);
  // Второй проход Android видит только то, что вне облачков: короткий обрывок там — часть рисунка или звука.
  groups.removeWhere(
    (g) =>
        g.every((l) => l.pass == 1 && l.sure != null) &&
        _letters([for (final l in g) l.text].join()).length <= 4,
  );
  // Нарисованные японские звуки читаются как «nui uuu» или «Nihil», а реплики в манге набраны заглавными.
  if (_caps([for (final l in lines) l.text].join()) > 0.6) {
    groups.removeWhere((g) {
      final t = [for (final l in g) l.text].join(' ');
      // Настоящая реплика строчными: с «!», «?», «...» или из простых слов.
      if (RegExp(r'([!?…]|\.\.)\s*$').hasMatch(t) || _plain.hasMatch(t)) return false;
      return RegExp(
            r'^[^\p{L}]*\p{Script=Latin}{1,5}[^\p{L}]*(\s+[^\p{L}]*\p{Script=Latin}{1,5}[^\p{L}]*){0,2}$',
            unicode: true,
          ).hasMatch(t) &&
          _caps(t) < 0.4;
    });
  }
  final out = [
    for (final g in groups)
      () {
        double lo(double Function(OcrLine) f) => g.map(f).reduce((a, b) => a < b ? a : b);
        double hi(double Function(OcrLine) f) => g.map(f).reduce((a, b) => a > b ? a : b);
        final x = lo((l) => l.x), y = lo((l) => l.y);
        final sure = g.map((l) => l.sure).nonNulls;
        return Bubble(
          x,
          y,
          hi((l) => l.x + l.w) - x,
          hi((l) => l.y + l.h) - y,
          joinLines([for (final l in g) l.text]),
          sure: sure.isEmpty ? null : sure.reduce((a, b) => a < b ? a : b),
        );
      }(),
  ];
  // Облачка одного ряда перекрываются по высоте хотя бы наполовину меньшего из них.
  out.sort((a, b) => a.y.compareTo(b.y));
  final rows = <List<Bubble>>[];
  for (final b in out) {
    final r = rows.lastOrNull;
    if (r != null &&
        r.any((a) => b.y < a.y + a.h * 0.6 || min(a.y + a.h, b.y + b.h) - b.y >= min(a.h, b.h) * 0.5)) {
      r.add(b);
    } else {
      rows.add([b]);
    }
  }
  return [
    for (final r in rows)
      for (final c in _columns(r, rtl)) ...(c..sort((a, b) => a.y.compareTo(b.y))),
  ];
}

/// Столбики одного ряда: облачка друг под другом читаются подряд, и только потом соседний столбик.
List<List<Bubble>> _columns(List<Bubble> row, bool rtl) {
  final out = <List<Bubble>>[];
  for (final b in row) {
    final near = out.where((c) {
      final a = c.first;
      return min(a.x + a.w, b.x + b.w) - max(a.x, b.x) > min(a.w, b.w) * 0.4;
    }).firstOrNull;
    near == null ? out.add([b]) : near.add(b);
  }
  return out..sort((a, b) => rtl ? b.first.x.compareTo(a.first.x) : a.first.x.compareTo(b.first.x));
}

/// Склеивает перенос: «чело-» + «век» → «человек». Сплошные прописные читаются как обычный текст.
String joinLines(List<String> l) {
  var s = '';
  for (final x in l.map(unmix)) {
    s = s.endsWith('-') && !s.endsWith(' -') ? s.substring(0, s.length - 1) + x : (s.isEmpty ? x : '$s $x');
  }
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > 3 && s == s.toUpperCase() && s != s.toLowerCase()) {
    s = s.toLowerCase().replaceAllMapped(
      RegExp(r'(^|[.!?…]\s+)(\p{L})', unicode: true),
      (m) => '${m[1]}${m[2]!.toUpperCase()}',
    );
    s = s.replaceAll(RegExp(r"\bi\b"), 'I');
  }
  return s;
}

/// Частые подмены в наклонном английском шрифте: «WILL r» — это «WILL I», «50RRY» — «SORRY».
/// Без этого переводчик принимал живую фразу за мусор.
String unmix(String line) {
  final bare = line.replaceAll(RegExp(r'(?<=^|[^\d\s]\s)[rl|](?=\s|$)'), '');
  if (!RegExp('[A-Z]{2}').hasMatch(bare) || bare != bare.toUpperCase()) return line;
  return line
      .replaceAll(RegExp(r'(?<=^|[^\d\s]\s)[rl|](?=\s|$)'), 'I')
      .replaceAll(RegExp(r'(?<!\w)5(?=[0O]RRY|HE\b|HOULD|TOP\b|OME|URE\b)'), 'S')
      .replaceAll(RegExp(r'(?<=[A-Z])0(?=[A-Z])'), 'O')
      // Наклонные «!!» читаются как «.//».
      .replaceAll(RegExp(r'(?<!\.\w+)[.:!]?//+$'), '!');
}

/// Читается ли фраза. Длинное слово со знаками внутри («PoggE%10N», «FNt!tLY'S») не угадать:
/// переводчик вместо него сочиняет, поэтому такая фраза остаётся в оригинале.
bool legible(String s) {
  // «Стой!Куда» — просто пропущенный пробел.
  final words = s.replaceAll(RegExp(r'(?<=[!?])(?=\p{Lu}\p{L})', unicode: true), ' ').split(RegExp(r'\s+'));
  return !words.any((w) {
    final core = w.replaceAll(RegExp(r'^[^\p{L}\d]+|[^\p{L}\d]+$', unicode: true), '');
    if (core.length < 5 || RegExp(r'^\p{L}+/\p{L}+$', unicode: true).hasMatch(core)) return false;
    // Время, адрес сайта и слово под звёздочками («F**K») — не ошибки.
    if (RegExp(
      r'^(\d+[:/]\d+([:/]\d+)?\p{L}{0,2}|(https?://|www\.)\S+|\p{L}+\*+\p{L}+)$',
      caseSensitive: false,
      unicode: true,
    ).hasMatch(core)) {
      return false;
    }
    // Одна цифра вместо буквы понятна («пого5ное»), две подряд — уже нет.
    return RegExp(r"[^\p{L}\d'’‘`\-–—.,…]|\p{L}\d{2,}\p{L}", unicode: true).hasMatch(core);
  });
}

String bubblesJson(List<Bubble> l) => jsonEncode([for (final b in l) b.toJson()]);
List<Bubble> bubblesFrom(String s) => [
  for (final b in jsonDecode(s) as List) Bubble.fromJson(b as Map<String, dynamic>),
];
