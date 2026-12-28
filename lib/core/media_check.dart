import 'dart:convert';
import 'dart:io';

import 'package:media_kit/media_kit.dart' show PlayerConfiguration;

import 'errors.dart';
import 'i18n.dart';

/// Плеер своих файлов: сеть ему не нужна, поэтому и недоступна.
const ownFiles = PlayerConfiguration(protocolWhitelist: ['file', 'fd', 'subfile']);

/// «Видео», внутри которого список адресов, увело бы плеер в сеть или в чужую сетевую папку.
/// Открываем только то, что начинается как настоящая запись, а не угадываем, чем притворяется остальное.
Future<void> checkMedia(String path) async {
  final f = await File(path).open();
  final List<int> b;
  try {
    b = await f.read(1 << 16);
  } finally {
    await f.close();
  }
  if (!isRecording(b)) {
    throw AppError(tr('Это не видео и не звук, или файл повреждён. Он не открывается.'));
  }
}

bool isRecording(List<int> b) {
  if (b.length < 8) return false;
  // Настоящая запись списков адресов в начале не содержит; нули между буквами — та же строка в UTF-16.
  final text = latin1.decode([
    for (final x in b)
      if (x != 0) x,
  ]).toLowerCase();
  if (RegExp(r'#extm3u|\[internetshortcut\]|\[playlist\]|<mpd[\s>]|<smil|<asx|ffconcat version|edl://')
      .hasMatch(text)) {
    return false;
  }
  bool at(int i, String s) => b.length >= i + s.length && latin1.decode(b.sublist(i, i + s.length)) == s;
  // MP4, MOV, M4A.
  if (const ['ftyp', 'moov', 'mdat', 'free', 'skip', 'wide', 'pnot'].any((s) => at(4, s))) return true;
  if (at(0, 'RIFF')) return at(8, 'WAVE') || at(8, 'AVI ');
  if (at(0, 'FORM')) return at(8, 'AIFF') || at(8, 'AIFC');
  if (const [
    '\x1A\x45\xDF\xA3', 'OggS', 'fLaC', 'ID3', 'FLV\x01', '\x30\x26\xB2\x75', '#!AMR', //
    'caff', 'wvpk', 'MAC ', '.RMF', '\x00\x00\x01\xBA', '\x00\x00\x01\xB3', '\x0B\x77',
  ].any((s) => at(0, s))) {
    return true;
  }
  // MPEG-TS: метка через каждые 188 байт, у камер — через 192.
  bool ts(int from, int step) =>
      b.length > from + step * 2 && [0, 1, 2].every((i) => b[from + step * i] == 0x47);
  if (ts(0, 188) || ts(4, 192)) return true;
  // MP3 и AAC без заголовка; перед первым кадром бывают нули.
  final i = b.indexWhere((x) => x != 0);
  if (i < 0 || i + 3 > b.length || b[i] != 0xFF) return false;
  final x = b[i + 1], y = b[i + 2];
  final aac = x & 0xF6 == 0xF0;
  final mp3 =
      x & 0xE0 == 0xE0 &&
      x & 0x18 != 0x08 &&
      const {2, 4}.contains(x & 6) &&
      y & 0xF0 != 0xF0 &&
      y & 0x0C != 0x0C;
  return aac || mp3;
}
