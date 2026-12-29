import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/speech/page_pixels.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';

void main() {
  test('короткие обрывки рисунка вне облачков не переводятся', () {
    const l = [
      OcrLine(10, 10, 200, 20, 'WHO IS THERE?', 95),
      OcrLine(500, 900, 60, 30, 'TOO', 80, 1),
      OcrLine(100, 1200, 60, 30, 'MY', 90, 1),
      OcrLine(10, 1500, 300, 30, 'THREE YEARS LATER', 88, 1),
    ];
    expect([for (final b in groupLines(l)) b.text.toLowerCase()], ['who is there?', 'three years later']);
  });

  test('Android сообщает номер прохода вместе с уверенностью', () {
    final l = parseOcr('1\t2\t3\t4\t87\tТест\n1\t2\t3\t4\t1087\tТест\n1\t2\t3\t4\t-1\tТест');
    expect([for (final x in l) (x.sure, x.pass)], [(87, 0), (87, 1), (null, 0)]);
  });

  test('язык страницы виден по обычным словам', () {
    final en = [Bubble(0, 0, 9, 9, 'Where are you going? The gate is closed.')];
    final wrong = [Bubble(0, 0, 9, 9, 'МНЕВЕ АВЕ УОО СОМС? ТНЕ САТЕ')];
    expect(looksLike(en, 'en'), greaterThan(looksLike(wrong, 'ru')));
    final ru = [Bubble(0, 0, 9, 9, 'Куда ты идёшь? Это уже не та башня.')];
    final bad = [Bubble(0, 0, 9, 9, 'Kyga Tb naewb 3TO yxe He Ta')];
    expect(looksLike(ru, 'ru'), greaterThan(looksLike(bad, 'en')));
  });

  test('крик с пропущенной строкой собирается, если между кусками нет рамки', () {
    const l = [OcrLine(655, 185, 107, 27, 'WHERE'), OcrLine(677, 244, 64, 27, 'YOU')];
    expect(groupLines(l, together: (_, _) => true).single.text, 'Where you');
    expect(groupLines(l, together: (_, _) => false), hasLength(2));
    expect(groupLines(l), hasLength(2));
  });

  test('рамка облачка между строками видна на картинке', () async {
    Future<bool> of({required bool border}) async {
      final r = PictureRecorder(), c = Canvas(r), black = Paint()..color = const Color(0xFF000000);
      c.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      // Пропущенное слово в середине строке не мешает.
      c.drawRect(const Rect.fromLTWH(80, 95, 40, 12), black);
      if (border) c.drawRect(const Rect.fromLTWH(0, 112, 200, 3), black);
      final i = await r.endRecording().toImage(200, 200);
      final png = (await i.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List();
      final page = await PagePixels.read(png);
      return page.together(const Rect.fromLTWH(60, 60, 80, 20), const Rect.fromLTWH(60, 130, 80, 20));
    }

    expect(await of(border: false), isTrue);
    expect(await of(border: true), isFalse);
  });

  test('нечитаемое не уходит переводчику, обычные фразы уходят', () {
    for (final x in ['and the truth behind "PoggE%10N"', "To FNt!tLY'S ONLYH E", 'nvAÆR5/N THE HALL!!']) {
      expect(legible(x), isFalse, reason: x);
    }
    for (final x in [
      "I'm hardly noticed.",
      'Что-то не так...',
      'Room 101!',
      'Wait—what?!',
      'Стой!Куда ты?',
      'пого5ное нравится',
      'и/или',
      'McDonald is here',
      '«Да», — сказал он.',
    ]) {
      expect(legible(x), isTrue, reason: x);
    }
  });

  test('плашки соседних реплик не заходят друг на друга', () {
    const a = Rect.fromLTWH(10, 10, 80, 40),
        b = Rect.fromLTWH(100, 20, 80, 40),
        wide = Rect.fromLTWH(0, 5, 130, 50);
    expect(apart(wide, a, const [b], 1), const Rect.fromLTRB(0, 5, 95, 55));
    expect(apart(wide, a, const [Rect.fromLTWH(100, 200, 80, 40)], 1), wide);
  });

  test('плашки сверху и снизу делят место, куски одного облачка склеиваются', () {
    // Рамки с настоящей страницы: нижняя заходит на верхнюю на 12 точек.
    const a = Rect.fromLTWH(853, 1228, 140, 76), b = Rect.fromLTWH(875, 1292, 109, 44);
    final up = slot(a, a, const [b], 1, 1600), down = slot(b, b, const [a], 1, 1600);
    expect(up.$2, down.$1);
    expect(up, (0, 1298));
    expect(slot(a, a, const [a], 1, 1600), (0, 1600));
    const l = [
      [OcrLine(853, 1228, 140, 20, 'MAGIC IS ABOUT'), OcrLine(860, 1274, 120, 30, 'HOW YOU')],
      [OcrLine(875, 1292, 109, 20, 'USE IT')],
    ];
    expect(rejoin(l, (_, _) => true), hasLength(1));
    expect(rejoin(l, (_, _) => false), hasLength(2));
  });

  test('ответ на чужом языке не принимается', () {
    expect(speaks('আমরা উপযুক্ত সময়ের জন্য অপেক্ষা করব', 'en'), isFalse);
    expect(speaks('Мы подождём', 'en'), isFalse);
    expect(speaks('Shadow Garden', 'ru'), isTrue);
    expect(speaks('Мы подождём', 'ru'), isTrue);
    expect(speaks('…?!', 'en'), isTrue);
  });

  test('нарисованные звуки не становятся репликами, сноска остаётся', () {
    const l = [
      OcrLine(10, 10, 100, 20, 'STUPID GIRL'),
      OcrLine(300, 400, 60, 20, 'nui'),
      OcrLine(500, 900, 60, 20, 'Nihil'),
      OcrLine(500, 1300, 60, 20, 'uuøu'),
      OcrLine(10, 1200, 200, 12, '*Randomly thrown knife'),
      OcrLine(10, 700, 200, 20, 'WHERE IS MY SISTER?'),
      OcrLine(10, 1000, 200, 20, 'WE ARE SHADOW GARDEN'),
    ];
    expect(
      [for (final b in groupLines(l)) b.text],
      ['Stupid girl', 'Where is my sister?', 'We are shadow garden', '*Randomly thrown knife'],
    );
    expect(groupLines(const [OcrLine(10, 10, 30, 12, 'Oh no')]).single.text, 'Oh no');
  });

  test('чужая длинная фраза в коротком облачке спрашивается отдельно', () async {
    final asked = <List<String>>[];
    const short = 'ого...', full = 'Убегая, я видела, как они уводили людей.';
    final t = ScreenTranslator(
      count: 1,
      key: 'Тест',
      to: 'en',
      load: (_) async => TranslatePart(
        const [short, full],
        bubbles: [Bubble(0, 0, 10, 10, short), Bubble(0, 50, 10, 10, full)],
      ),
      ask: (l, _) async {
        asked.add([...l.values]);
        return l.length == 2
            ? {1: 'I saw them leading people into the main hall.', 2: 'I saw how they led people away.'}
            : {for (final n in l.keys) n: 'Whoa...'};
      },
    );
    t.want(0);
    while (!t.ready(0)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(t.of(0), ['Whoa...', 'I saw how they led people away.']);
    expect(asked, [
      [short, full],
      [short],
    ]);
    t.dispose();
  });

  test('слитые реплики: пустая строка рядом с раздутым переводом', () {
    const lines = {1: 'Ого...', 2: 'Убегая, я видела, как они уводили людей в главный зал.', 3: 'Да.'};
    expect(
      merged(lines, const {
        1: 'Whoa... I saw how they were leading people into the main hall',
        2: '',
        3: 'Yes.',
      }),
      {2},
    );
    expect(merged(lines, const {1: 'Whoa...', 2: '', 3: 'Yes.'}), isEmpty);
    expect(merged(lines, const {1: 'Whoa...', 2: 'As I fled, I saw them.', 3: 'Yes.'}), isEmpty);
  });

  test('подмены «I» и «S» в наклонном шрифте исправляются, числа и русский текст целы', () {
    expect(joinLines(['WILL r ALBO', 'CO BALP']), 'Will I albo co balp');
    expect(unmix('50RRY!!'), 'SORRY!!');
    expect(unmix('50RRY.//'), 'SORRY!');
    expect(groupLines(const [OcrLine(334, 1192, 6, 22, 'II')]), isEmpty);
    for (final x in [
      '50 KM',
      '5TH FLOOR',
      'ROOM 101',
      '50MPH',
      '5MIN LATER',
      '5YEARS',
      'er ist da',
      'ЭТО 50 РУБ',
      'I r you',
    ]) {
      expect(unmix(x), x);
    }
  });

  test('два прохода распознавания: повтор убран, пропущенное облачко добавлено', () {
    final l = mergeOcr(const [
      OcrLine(160, 190, 97, 16, 'ОТЛИЧНО,'),
      OcrLine(880, 768, 41, 18, 'ВСЁ'),
      OcrLine(159, 189, 99, 16, 'ОТЛИЧЮ,', null, 1),
      OcrLine(289, 796, 84, 15, 'ПОНЯЛА.', null, 1),
    ]);
    expect([for (final x in l) x.text], unorderedEquals(['ОТЛИЧНО,', 'ВСЁ', 'ПОНЯЛА.']));
  });

  // Критик, CR-76: рамки одной строки в двух проходах сдвинуты, и фраза повторялась дважды.
  test('два прохода: сдвинутые строки не двоятся, берётся тот, что прочитал больше', () {
    final l = parseOcr(
      '169\t233\t123\t14\t-1\tWILL r ALBO\n171\t271\t121\t14\t-1\tWHEN r GET\n'
      '885\t1108\t95\t15\t-1\tNOT MUCH IS\n867\t1132\t129\t17\t-1\tEXPECTED OF ME,\n'
      '151\t242\t124\t18\t-2\tWILL r ALBO\n168\t262\t91\t16\t-2\tCO BALP\n154\t280\t121\t18\t-2\tWHEN r GET\n'
      '894\t1095\t95\t18\t-2\tNOT MUCH IS\n878\t1118\t130\t18\t-2\tEXPECTED OF ME,\n'
      '500\t700\t90\t18\t-2\tТОЛЬКО ТУТ\n',
    );
    expect(l.map((x) => x.sure), everyElement(isNull));
    expect([for (final b in groupLines(l)) b.text.toLowerCase()]..sort(), [
      'not much is expected of me,',
      'will i albo co balp when i get',
      'только тут',
    ]);
  });

  test('просвет между облачками: заглавные не склеиваются, строчные собираются', () {
    List<String> of(double gap) => [
      for (final b in groupLines([
        const OcrLine(100, 100, 100, 14, 'ПЕРВОЕ'),
        OcrLine(100, 114 + gap, 100, 14, 'ВТОРОЕ'),
      ]))
        b.text,
    ];
    expect(of(8), hasLength(1));
    // Найдено тестировщиком: просвет в 1,0–1,57 высоты — уже другое облачко.
    for (final g in [15.0, 18.0, 22.0]) {
      expect(of(g), hasLength(2), reason: '$g');
    }
  });

  test('заглавные: «I» и имена целы, продолжение фразы не начинается с заглавной', () {
    expect(
      sentenceCase('AFTER MY MOTHER DIED, I HAD NO RELATIVES'),
      'After my mother died, I had no relatives',
    );
    expect(sentenceCase("I THINK I'LL GO. I'M SURE"), "I think I'll go. I'm sure");
    final names = namesIn(['Вчера я видел Клэр в школе.', 'НЕТ, СТОЙ']);
    expect(names, {'Клэр'});
    expect(sentenceCase('Я ВИДЕЛ КЛЭР У НИХ', names: names), 'Я видел Клэр у них');
    expect(sentenceCase('is "an eminence in shadow."', go: true), 'is "an eminence in shadow."');
    expect(sentenceCase('...stripping naked'), '...stripping naked');
    expect(sentenceCase('и поэтому я тут.'), 'И поэтому я тут.');
    expect(
      sentenceCase("Lord Shadow, I WOULDN'T EXPECT LESS from you—"),
      "Lord Shadow, I wouldn't expect less from you—",
    );
    expect(sentenceCase('Летим в США'), 'Летим в США');
    expect(
      sentenceCase('YOU should too... SAVE everyone in THIS ACADEMY. OK?'),
      'You should too... Save everyone in this academy. OK?',
    );
    expect(sentenceCase('STOP IT!'), 'STOP IT!');
  });

  test('нейросети уходит обычный регистр', () {
    expect(
      calm('AND TP ALWAyg LEARN SOMETHING. I SWEAR'),
      'And tp always learn something. I swear'.replaceFirst('always', 'alwayg'),
    );
    expect(calm('Claire Kagenoh came'), 'Claire Kagenoh came');
    expect(calm('OH!'), 'OH!');
  });

  test('сомнительный перевод: сдвиг, нет исходной строки, повтор чужого', () {
    const lines = {1: 'Где ты был вчера вечером?', 2: 'Я искал старую книгу.', 3: 'Хватит!'};
    const own = {1: 'Где ты был вчера вечером?', 2: 'Я искал старую книгу.', 3: 'Хватит!'};
    const good = {1: 'Where were you last night?', 2: 'I was looking for an old book.', 3: 'Enough!'};
    for (final n in lines.keys) {
      expect(doubtful(n, own, lines, good), isFalse, reason: '$n');
      expect(doubtful(n, const {}, lines, good), isFalse, reason: 'модель вовсе не вернула строки: $n');
    }
    expect(doubtful(2, {1: own[1]!, 3: own[3]!}, lines, good), isTrue);
    expect(doubtful(1, {...own, 1: own[2]!}, lines, good), isTrue);
    expect(doubtful(1, own, lines, {...good, 1: good[2]!}), isTrue);
    expect(
      doubtful(
        2,
        own,
        const {1: 'Я искал старую книгу!', 2: 'Я искал старую книгу.'},
        {1: good[2]!, 2: good[2]!},
      ),
      isFalse,
      reason: 'одинаковые реплики переводятся одинаково',
    );
  });
}
