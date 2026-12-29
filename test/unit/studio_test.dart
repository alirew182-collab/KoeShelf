import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/features/speech/read_aloud_screen.dart' show plainText;
import 'package:koeshelf/features/speech/speech.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/publish_sheet.dart';
import 'package:koeshelf/features/studio/subtitles.dart';
import 'package:koeshelf/features/studio/wav.dart';

import '../helpers.dart';

/// Тон с тишиной по краям: [ms] звука между [before] и [after].
void tone(String path, {int rate = 16000, int before = 0, int ms = 1000, int after = 0, double level = 0.5}) {
  final a = before * rate ~/ 1000, n = ms * rate ~/ 1000, all = a + n + after * rate ~/ 1000;
  final d = ByteData(all * 2);
  for (var i = 0; i < n; i++) {
    d.setInt16((a + i) * 2, (sin(i * 2 * pi * 440 / rate) * level * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync([...wavHeader(all, rate, 1), ...d.buffer.asUint8List()]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('koeshelf_studio'));
  tearDown(() => dir.deleteSync(recursive: true));
  String at(String n) => '${dir.path}/$n';

  group('звук', () {
    test('куски встают на своё время, частота пересчитывается', () {
      tone(at('a.wav'));
      tone(at('b.wav'), rate: 44100, ms: 500);
      final ms = mixWav([
        MixClip(at('a.wav'), start: 0, length: 1000),
        MixClip(at('b.wav'), start: 2000, length: 500, volume: 0.5),
      ], at('m.wav'));
      expect(ms, 2500);
      final m = WavInfo.read(at('m.wav'));
      expect((m.rate, m.channels, m.ms), (44100, 2, 2500));
      // 100 столбиков по 25 мс: звук, тишина с 1,0 до 2,0 с, вдвое тише.
      final w = measureWav(at('m.wav'), bars: 100).wave;
      expect(w[20], closeTo(0.5, 0.02));
      expect(w.sublist(43, 78).reduce(max), lessThan(0.001));
      expect(w[90], closeTo(0.25, 0.02));
    });

    test('обрезка берёт нужную часть, перегруз не искажает', () {
      tone(at('a.wav'), before: 1000, ms: 1000, level: 0.9);
      expect(mixWav([MixClip(at('a.wav'), start: 0, from: 1000, length: 1000)], at('c.wav')), 1000);
      expect(measureWav(at('c.wav'), bars: 10).wave.every((v) => v > 0.8), isTrue);
      mixWav([
        for (var i = 0; i < 3; i++) MixClip(at('a.wav'), start: 0, from: 1000, length: 1000),
      ], at('d.wav'));
      expect(measureWav(at('d.wav')).peak, inInclusiveRange(0.95, 0.99));
    });

    test('тишина по краям записи находится сама', () {
      tone(at('a.wav'), before: 700, ms: 900, after: 1100);
      final b = speechBounds(at('a.wav'));
      expect(b.from, inInclusiveRange(560, 700));
      expect(b.from + b.length, inInclusiveRange(1600, 1800));
    });

    test('прерванная запись читается, чужой формат отвергается', () {
      tone(at('a.wav'));
      final b = File(at('a.wav')).readAsBytesSync();
      ByteData.sublistView(b).setUint32(40, 0, Endian.little);
      File(at('cut.wav')).writeAsBytesSync(b);
      expect(WavInfo.read(at('cut.wav')).ms, 1000);
      File(at('no.wav')).writeAsStringSync('это не звук, а просто текст подлиннее сорока четырёх байт');
      expect(() => WavInfo.read(at('no.wav')), throwsFormatException);
    });

    test('час дорожки: 600 фраз сводятся, замер времени', () {
      tone(at('a.wav'), ms: 3000);
      final sw = Stopwatch()..start();
      final ms = mixWav([
        for (var i = 0; i < 100; i++) MixClip(at('a.wav'), start: i * 6000, length: 3000),
      ], at('long.wav'));
      // ignore: avoid_print
      print('сведение ${ms ~/ 1000} с звука: ${sw.elapsedMilliseconds} мс');
      expect(ms, 597000);
    });
  });

  group('субтитры', () {
    test('SRT и VTT читаются, теги убираются, порча пропускается', () {
      final l = parseSubtitles(
        '\uFEFF1\r\n00:00:01,500 --> 00:00:03,000\r\n<i>Привет</i>\r\nмир\r\n\r\nбез времени\r\n\r\n'
        '3\r\n01:00:00,000 --> 01:00:02,000\r\nПоздно',
      );
      expect(
        [for (final c in l) (c.start, c.end, c.text)],
        [(1500, 3000, 'Привет\nмир'), (3600000, 3602000, 'Поздно')],
      );
      final v = parseSubtitles('WEBVTT\n\n00:01.000 --> 00:02.500 align:start\n<v Лина>Ты &amp; я');
      expect((v.single.start, v.single.end, v.single.text, v.single.who), (1000, 2500, 'Ты & я', 'Лина'));
    });

    test('туда и обратно без потерь', () {
      const l = [Cue(0, 1234, 'Раз <два> & три', 'Лина'), Cue(3661001, 3662000, 'Две\nстроки')];
      final v = parseSubtitles(toVtt(l)), s = parseSubtitles(toSrt([l[1]]));
      expect(
        [for (final c in v) (c.start, c.end, c.text, c.who)],
        [for (final c in l) (c.start, c.end, c.text, c.who)],
      );
      expect((s.single.start, s.single.text), (3661001, 'Две\nстроки'));
    });
  });

  group('проект', () {
    test('текст превращается в фразы и персонажей', () {
      final d = Dub()..addText('Тест: Глава\nЛина: Ты пришёл?\n\nОн молчал.\nлина: Ответь!');
      expect(d.lines.length, 4);
      expect(d.roleOf(d.lines[1]).name, 'Лина');
      expect(d.roleOf(d.lines[3]).name, 'Лина', reason: 'имя с маленькой буквы — не новый персонаж');
    });

    test('подряд, сдвиг, наложения, деление', () {
      final d = Dub();
      d.lines.addAll([
        Line(id: 1, text: 'Раз два', start: 0, length: 1000, full: 1000, file: 'a.wav', kind: 'voice'),
        Line(id: 2, text: 'Три', start: 500, length: 1000),
        Line(id: 3, start: 100, length: 9000, kind: 'import'),
      ]);
      expect(d.overlaps, {1, 2});
      d.arrange();
      expect([for (final l in d.lines) l.start], [0, 1300, 100]);
      expect(d.overlaps, isEmpty);
      d.shift(-1000);
      expect([for (final l in d.lines) l.start], [0, 300, 0], reason: 'раньше нуля не бывает');
      d.split(d.lines.first, 3);
      expect([for (final l in d.lines.take(2)) l.text], ['Раз', 'два']);
      expect(d.lines[1].from, d.lines[0].length);
      expect(d.lines[0].length + d.lines[1].length, 1000);
      expect(Dub.parse(d.toJson()).toJson(), d.toJson());
    });

    test('описание для публикации отмечает синтез и не выдумывает авторов', () {
      final d = Dub()..addText('Рассказчик: Тест');
      d.lines.first.kind = 'tts';
      final s = publicationText(d, 'Тест: ролик');
      expect(s, contains('голосом программы'));
      expect(s, contains('[имена]'));
    });

    test('архив проекта переносит записи, чужой архив не принимается', () async {
      customDataDir = at('data');
      addTearDown(() => customDataDir = null);
      final db = memoryDb();
      final c = ProviderContainer(overrides: [dbProvider.overrideWithValue(db)]);
      addTearDown(() async {
        c.dispose();
        await db.close();
      });
      final s = c.read(studioProvider), d = Dub();
      d.lines.add(Line(id: 1, text: 'Тест', file: 'rec_1.wav', kind: 'voice', length: 1000, full: 1000));
      final id = await s.create('Тест: проект', dub: d);
      tone('${(await s.dir(id)).path}/rec_1.wav');
      final z = await s.pack(id, at('p.zip'));
      final other = await s.unpack(z.path);
      expect(other, isNot(id));
      expect((await s.get(other)).title, 'Тест: проект');
      expect(WavInfo.read('${(await s.dir(other)).path}/rec_1.wav').ms, 1000);
      File(at('bad.zip')).writeAsStringSync('не архив');
      await expectLater(s.unpack(at('bad.zip')), throwsA(anything));
      await s.delete(id);
      expect(File('${(await s.dir(other)).path}/rec_1.wav').existsSync(), isTrue);
    });
  });

  group('речь', () {
    test('предложения: сокращения, диалоги, многоточия', () {
      final l = splitSentences(['Он пришёл. «Кто там?» Тишина… Вот и всё', '', 'Second one! Yes.']);
      expect(l.map((s) => s.paragraph).toSet(), {0, 2});
      for (final s in l) {
        expect(s.text.trim(), isNotEmpty);
      }
      expect(l.where((s) => s.paragraph == 2).map((s) => s.text.trim()), ['Second one!', 'Yes.']);
    });
    test('словарь произношения и язык текста', () {
      expect(applyWords('Сон Джину встал', {'Джину': 'Джин У'}), 'Сон Джин У встал');
      expect(speechLanguage('Привет, как дела', 'en'), 'ru');
      expect(speechLanguage('Hello there, friend', 'ru'), 'en');
      expect(speechLanguage('123', 'ru'), 'ru');
    });
    test('субтитры читаются без номеров и времени', () {
      final s = plainText(
        '1\n00:00:01,000 --> 00:00:02,000\nПривет\n\n2\n00:00:03,000 --> 00:00:04,000\nмир',
      );
      expect(s.toString(), allOf(contains('Привет'), contains('мир'), isNot(contains('-->'))));
    });
  });

  test('гайды: одинаковый набор на двух языках, все части заполнены', () async {
    final all = [
      for (final l in ['ru', 'en'])
        (jsonDecode(await rootBundle.loadString('assets/guides_$l.json')) as List)
            .cast<Map<String, dynamic>>(),
    ];
    expect([for (final g in all[0]) g['id']], [for (final g in all[1]) g['id']]);
    expect(all[0].length, greaterThanOrEqualTo(17));
    for (final l in all) {
      for (final g in l) {
        expect((g['steps'] as List).length, greaterThan(1), reason: '${g['id']}');
        // Короткие ответы состоят только из шагов.
        if (g['tools'] == '') continue;
        for (final k in ['title', 'intro', 'tools', 'example']) {
          expect(g[k], isNotEmpty, reason: '${g['id']} $k');
        }
        for (final k in ['steps', 'mistakes', 'checklist']) {
          expect((g[k] as List).length, greaterThan(1), reason: '${g['id']} $k');
        }
      }
    }
    expect(jsonEncode(all[1]), isNot(matches(RegExp('[а-яё]', caseSensitive: false))));
  });

  test('помощь называет кнопки так же, как программа', () async {
    final names = (jsonDecode(File('assets/i18n/en.json').readAsStringSync()) as Map).cast<String, String>();
    for (final (l, known, re) in [
      ('ru', names.keys.toSet(), RegExp('«([^»]+)»')),
      ('en', names.values.toSet(), RegExp('“([^”]+)”')),
    ]) {
      final all = (jsonDecode(File('assets/guides_$l.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>()
          .where((g) => g['tools'] == '');
      expect(all.length, greaterThanOrEqualTo(7));
      for (final g in all) {
        for (final m in re.allMatches(jsonEncode(g))) {
          expect(known, contains(m[1]), reason: '${g['id']}');
        }
      }
    }
  });

  test('дорожка: тихая запись видна, тишина остаётся ровной', () {
    expect(visibleWave([0.02, 0.08, 0.04]), [0.25, 1.0, 0.5]);
    expect(visibleWave([0, 0.001, 0]), [0, 0.001, 0]);
    expect(visibleWave([]), isEmpty);
  });
}
