import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// Звук студии: WAV, 16 бит. Сведение считается на устройстве, без сторонних программ.
const mixRate = 44100;

class WavInfo {
  const WavInfo(this.path, this.rate, this.channels, this.offset, this.frames);
  final String path;
  final int rate, channels, offset, frames;
  int get ms => frames * 1000 ~/ rate;

  static WavInfo read(String path) {
    final f = File(path).openSync();
    try {
      final head = f.readSync(min(f.lengthSync(), 4096)), d = ByteData.sublistView(head);
      String tag(int i) => String.fromCharCodes(head, i, i + 4);
      if (head.length < 44 || tag(0) != 'RIFF' || tag(8) != 'WAVE') throw const FormatException('WAV');
      var at = 12, rate = 0, channels = 0;
      while (at + 8 <= head.length) {
        final id = tag(at), size = d.getUint32(at + 4, Endian.little);
        if (id == 'fmt ') {
          final format = d.getUint16(at + 8, Endian.little);
          channels = d.getUint16(at + 10, Endian.little);
          rate = d.getUint32(at + 12, Endian.little);
          if (format != 1 && format != 0xFFFE || d.getUint16(at + 22, Endian.little) != 16) {
            throw const FormatException('WAV: 16 bit');
          }
        } else if (id == 'data') {
          // Прерванная запись оставляет в заголовке ноль: длину берём по файлу.
          final rest = f.lengthSync() - at - 8, bytes = size == 0 || size > rest ? rest : size;
          if (rate == 0 || channels == 0) break;
          return WavInfo(path, rate, channels, at + 8, bytes ~/ (2 * channels));
        }
        at += 8 + size + (size & 1);
      }
      throw const FormatException('WAV');
    } finally {
      f.closeSync();
    }
  }
}

/// Кусок на дорожке. Времена в миллисекундах; [from] и [length] — вырезка внутри файла.
class MixClip {
  const MixClip(this.path, {required this.start, this.from = 0, required this.length, this.volume = 1});
  final String path;
  final int start, from, length;
  final double volume;
}

Uint8List wavHeader(int frames, int rate, int channels) {
  final d = ByteData(44), bytes = frames * channels * 2;
  void tag(int i, String s) {
    for (var k = 0; k < 4; k++) {
      d.setUint8(i + k, s.codeUnitAt(k));
    }
  }

  tag(0, 'RIFF');
  d.setUint32(4, 36 + bytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little);
  d.setUint16(22, channels, Endian.little);
  d.setUint32(24, rate, Endian.little);
  d.setUint32(28, rate * channels * 2, Endian.little);
  d.setUint16(32, channels * 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  d.setUint32(40, bytes, Endian.little);
  return d.buffer.asUint8List();
}

class _Source {
  _Source(this.clip) : info = WavInfo.read(clip.path), file = File(clip.path).openSync();
  final MixClip clip;
  final WavInfo info;
  final RandomAccessFile file;

  int get first => clip.start * mixRate ~/ 1000;
  int get last => first + clip.length * mixRate ~/ 1000;

  void add(Float64List l, Float64List r, int at, int n) {
    final a = max(at, first), b = min(at + n, last);
    if (a >= b) return;
    final step = info.rate / mixRate, base = clip.from * info.rate / 1000;
    final s0 = (base + (a - first) * step).floor(), s1 = (base + (b - 1 - first) * step).floor() + 2;
    if (s0 >= info.frames) return;
    final count = min(s1, info.frames) - s0, c = info.channels;
    file.setPositionSync(info.offset + s0 * 2 * c);
    final d = ByteData.sublistView(file.readSync(count * 2 * c)), got = d.lengthInBytes ~/ (2 * c);
    // Короткое нарастание и спад убирают щелчок на границе куска.
    final fade = min(mixRate ~/ 200, max(1, (last - first) ~/ 2));
    for (var i = a; i < b; i++) {
      final p = base + (i - first) * step - s0, k = p.floor(), t = p - k;
      if (k >= got) break;
      final e = k + 1 < got ? k + 1 : k;
      double v(int frame, int ch) =>
          d.getInt16((frame * c + (ch < c ? ch : c - 1)) * 2, Endian.little) / 32768;
      final g = clip.volume * min(1, min(i - first + 1, last - i) / fade);
      l[i - at] += (v(k, 0) * (1 - t) + v(e, 0) * t) * g;
      r[i - at] += (v(k, 1) * (1 - t) + v(e, 1) * t) * g;
    }
  }
}

/// Сводит куски в один стереофайл. Если сумма перегружает звук, всё тише ровно настолько, чтобы не было искажений.
/// Возвращает длину в миллисекундах.
int mixWav(List<MixClip> clips, String out, {double gain = 1}) {
  final src = <_Source>[];
  try {
    for (final c in clips) {
      if (c.length > 0) src.add(_Source(c));
    }
    final frames = src.fold<int>(0, (n, s) => max(n, s.last));
    final f = File(out).openSync(mode: FileMode.write);
    var peak = 0.0;
    try {
      f.writeFromSync(wavHeader(frames, mixRate, 2));
      for (var at = 0; at < frames; at += mixRate) {
        final n = min(mixRate, frames - at), l = Float64List(n), r = Float64List(n), o = ByteData(n * 4);
        for (final s in src) {
          s.add(l, r, at, n);
        }
        for (var i = 0; i < n; i++) {
          final a = l[i] * gain, b = r[i] * gain;
          peak = max(peak, max(a.abs(), b.abs()));
          o
            ..setInt16(i * 4, (a.clamp(-1, 1) * 32767).round(), Endian.little)
            ..setInt16(i * 4 + 2, (b.clamp(-1, 1) * 32767).round(), Endian.little);
        }
        f.writeFromSync(o.buffer.asUint8List());
      }
    } finally {
      f.closeSync();
    }
    if (peak > 1) return mixWav(clips, out, gain: gain * 0.98 / peak);
    return frames * 1000 ~/ mixRate;
  } finally {
    for (final s in src) {
      s.file.closeSync();
    }
  }
}

/// Громкость куска: пик, средний уровень речи и форма волны из [bars] столбиков.
/// Дорожка для рисования: высота считается от самого громкого места, иначе тихая запись выглядит пустой.
/// Настоящая тишина остаётся ровной линией.
List<double> visibleWave(List<double> wave) {
  final top = wave.fold(0.0, max);
  return top < 0.01 ? wave : [for (final v in wave) v / top];
}

({double peak, double rms, List<double> wave}) measureWav(String path, {int bars = 160}) {
  final w = WavInfo.read(path), f = File(path).openSync();
  try {
    f.setPositionSync(w.offset);
    final wave = List.filled(bars, 0.0);
    final levels = <double>[];
    var peak = 0.0, done = 0;
    final block = max(1, w.rate ~/ 20);
    while (done < w.frames) {
      final n = min(block, w.frames - done), d = ByteData.sublistView(f.readSync(n * 2 * w.channels));
      var sum = 0.0, top = 0.0;
      final count = d.lengthInBytes ~/ 2;
      if (count == 0) break;
      for (var i = 0; i < count; i++) {
        final v = d.getInt16(i * 2, Endian.little) / 32768;
        sum += v * v;
        if (v.abs() > top) top = v.abs();
      }
      levels.add(sqrt(sum / count));
      peak = max(peak, top);
      final a = done * bars ~/ w.frames, b = min(bars - 1, (done + n - 1) * bars ~/ w.frames);
      for (var i = a; i <= b; i++) {
        wave[i] = max(wave[i], top);
      }
      done += n;
    }
    // Паузы не должны занижать уровень: считаем по громкой половине.
    levels.sort();
    final loud = levels.sublist(levels.length ~/ 2);
    final rms = loud.isEmpty ? 0.0 : sqrt(loud.fold(0.0, (s, v) => s + v * v) / loud.length);
    return (peak: peak, rms: rms, wave: wave);
  } finally {
    f.closeSync();
  }
}

/// Где начинается и кончается речь: тишина по краям записи.
({int from, int length}) speechBounds(String path) {
  final w = WavInfo.read(path),
      m = measureWav(path, bars: max(1, w.ms ~/ 20)),
      level = max(0.012, m.rms * 0.12);
  final a = m.wave.indexWhere((v) => v > level), b = m.wave.lastIndexWhere((v) => v > level);
  if (a < 0) return (from: 0, length: w.ms);
  final from = max(0, a * 20 - 80), to = min(w.ms, (b + 1) * 20 + 140);
  return (from: from, length: to - from);
}
