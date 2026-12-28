import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show ResponseBody;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/safe_image.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/sources/sources.dart';
import 'package:koeshelf/features/sources/web_reader.dart';
import 'package:koeshelf/features/sources/web_reads.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

Chapter ch(String id, String language, String? number, {String? url}) => Chapter(
  id: id,
  workId: 1,
  source: 'mdx',
  language: language,
  number: number,
  sort: double.tryParse(number ?? '') ?? 0,
  pages: 3,
  externalUrl: url,
);

Future<void> until(bool Function() ok) async {
  for (var i = 0; i < 200 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(ok(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('главы двух языков', () {
    test('русские первыми, недостающие — с английского, без повторов', () {
      final l = withTranslated(
        [ch('r2', 'ru', '2'), ch('r5', 'ru', '5')],
        [ch('e1', 'en', '1'), ch('e2', 'en', '2'), ch('e3', 'en', '3'), ch('e0', 'en', null)],
      );
      expect([for (final c in l) c.id], ['e1', 'r2', 'e3', 'r5']);
    });
    test('глава только на сайте издателя не мешает прочитать её с переводом', () {
      final l = withTranslated([ch('r1', 'ru', '1', url: 'https://a.ru')], [ch('e1', 'en', '1')]);
      expect({for (final c in l) c.id}, {'r1', 'e1'});
    });
    test('своих глав нет — берётся всё, и ваншот тоже', () {
      expect(withTranslated(const [], [ch('e0', 'en', null)]), hasLength(1));
      expect(otherLanguage('en'), 'ru');
    });
  });

  group('перевод на экране', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('koe_tr'));
    tearDown(() async {
      // Последняя запись на диск могла ещё не закончиться.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      dir.deleteSync(recursive: true);
    });
    final asked = <Map<int, String>>[];
    setUp(asked.clear);

    ScreenTranslator make({
      int count = 12,
      Future<Map<int, String>> Function(Map<int, String>, String)? ask,
      Future<TranslatePart> Function(int)? load,
    }) => ScreenTranslator(
      key: 'тест',
      to: 'ru',
      count: count,
      dir: () async => dir,
      load: load ?? (i) async => TranslatePart(['page $i'], bubbles: [Bubble(1, 2, 30, 10, 'page $i')]),
      ask:
          ask ??
          (l, _) async {
            asked.add(l);
            return {for (final e in l.entries) e.key: 'П ${e.value}'};
          },
    );

    test('первая страница быстро, дальше по несколько, до конца главы не бежит', () async {
      final t = make()..want(0);
      await until(() => t.ready(3) && t.ready(5));
      expect(asked.first, hasLength(2));
      expect(asked[1], hasLength(4));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(t.ready(11), isFalse, reason: 'запросы тратятся только на то, что рядом');
      expect(t.notes(0).single.text, 'П page 0');
      t.dispose();
      final n = asked.length, again = make()..want(0);
      await until(() => again.ready(3));
      expect(asked, hasLength(n), reason: 'готовый перевод берётся с устройства');
      again.dispose();
    });

    test('отказ виден, повтор работает', () async {
      var fail = true;
      final t = make(
        ask: (l, _) async => fail ? throw StateError('нет') : {for (final e in l.entries) e.key: 'ок'},
      )..want(0);
      await until(() => t.error != null);
      expect(t.waiting(0), isFalse);
      fail = false;
      t.retry();
      await until(() => t.ready(0));
      expect(t.error, isNull);
      t.dispose();
    });

    test('битая соседняя страница не останавливает остальные', () async {
      final t = make(load: (i) async => i == 1 ? throw StateError('бита') : TranslatePart(['page $i']))
        ..want(0);
      await until(() => t.ready(0) && t.ready(2));
      expect(t.error, isNull);
      t.dispose();
    });

    test('шум не закрывает рисунок, закрытый экран не падает', () async {
      final t = make(ask: (l, _) async => {for (final k in l.keys) k: ''})..want(0);
      await until(() => t.ready(0));
      expect(t.notes(0), isEmpty);
      final wait = t.page(11);
      t.dispose();
      expect(await wait, isEmpty);
    });
  });

  test('рамка перевода не выходит за страницу, длинный текст помещается', () {
    const page = Size(300, 400);
    for (final b in const [Rect.fromLTWH(0, 0, 20, 10), Rect.fromLTWH(280, 390, 20, 10)]) {
      final r = noteBox(b, 1, page);
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(300));
    }
    final (font, high) = fitText('Очень длинная реплика героя, ' * 6, const TextStyle(), const Size(80, 30));
    expect(font, 9);
    expect(high, greaterThan(30));
    expect(fitText('Да', const TextStyle(), const Size(100, 60)).$1, greaterThan(20));
  });

  test('нейросеть: номера не сдвигаются, неполный ответ не выдаётся за готовый', () async {
    var items = <Object>[
      {'n': 2, 't': 'Два'},
      {'n': '1', 't': 'Раз'},
      {'n': 9, 't': 'чужое'},
    ];
    final ai = AiClient(
      fakeDio(
        FakeAdapter(
          (_, _) => jsonBody({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({'items': items}),
                },
              },
            ],
          }),
        ),
      ),
      () => const AppSettings({'ai_url': 'http://localhost/v1', 'ai_text_ok': '1'}),
      interval: Duration.zero,
    );
    expect(await ai.translateLines({1: 'One', 2: 'Two', 3: 'Three'}, 'ru'), {2: 'Два', 1: 'Раз'});
    items = [];
    expect(() => ai.translateLines({1: 'One'}, 'ru'), throwsA(anything));
  });

  test('сдвиг: перевод чужой строки отбрасывается, исправленная опечатка — нет', () {
    const l = {
      1: 'как исполь-',
      2: 'зовать',
      3: 'магию.',
      4: 'Поэтому я продолжал верить и идти своим путём.',
      5: 'Постигая',
      6: 'сштънее, я',
      7: 'И в',
    };
    expect(shifted(3, 'Поэтому я продолжал', l), isTrue);
    expect(shifted(4, 'Постигая', l), isTrue);
    expect(shifted(4, 'Поэтому я продолжал', l), isFalse);
    // Нейросеть склеила слово или исправила распознавание: строка всё равно своя.
    expect(shifted(1, 'как использовать магию', l), isFalse);
    expect(shifted(6, 'сильнее, я', l), isFalse);
    expect(shifted(7, 'И в', l), isFalse);
    // Своя модель может не вернуть начало строки.
    expect(shifted(3, null, l), isFalse);
  });

  test('сдвиг: отброшенные строки спрашиваются ещё раз и встают на место', () async {
    var asks = 0;
    const words = ['Первая реплика героя', 'Совсем другой вопрос', 'Магия существует', 'Уходим отсюда'];
    final ai = AiClient(
      fakeDio(
        FakeAdapter((_, body) {
          asks++;
          final m = (jsonDecode(body) as Map)['messages'] as List;
          final q = jsonDecode((m.last as Map)['content'] as String) as Map;
          final v = q.values.toList();
          return jsonBody({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'items': [
                      for (final (i, k) in q.keys.indexed)
                        // В первом ответе строки со второй съехали на одну вверх.
                        () {
                          final t = '${v[asks == 1 && i > 0 && i + 1 < v.length ? i + 1 : i]}';
                          return {'n': int.parse('$k'), 's': t, 't': 'T $t'};
                        }(),
                    ],
                  }),
                },
              },
            ],
          });
        }),
      ),
      () => const AppSettings({'ai_url': 'http://localhost/v1', 'ai_text_ok': '1'}),
      interval: Duration.zero,
    );
    final t = ScreenTranslator(
      key: 'Тест',
      to: 'ru',
      count: 1,
      load: (_) async => const TranslatePart(words),
      ask: ai.translateLines,
    );
    await t.page(0);
    expect(t.of(0), [for (final w in words) 'T $w']);
    expect(asks, 2);
    t.dispose();
  });

  test('неполный ответ: недостающее спрашивается дважды, большая потеря — ошибка, готовое цело', () async {
    var asks = 0, give = 2;
    ScreenTranslator make() => ScreenTranslator(
      key: 'Тест',
      to: 'ru',
      count: 1,
      load: (_) async => TranslatePart([for (var i = 0; i < 6; i++) 'line $i']),
      ask: (l, _) async {
        asks++;
        return {for (final e in l.entries.take(give)) e.key: 'Т ${e.value}'};
      },
    );
    var t = make();
    await t.page(0);
    expect(t.of(0), [for (var i = 0; i < 6; i++) 'Т line $i']);
    expect(asks, 3);
    t.dispose();
    asks = 0;
    give = 0;
    t = make();
    await expectLater(t.page(0), throwsA(isA<AppError>()));
    expect(asks, 3);
    t.dispose();
  });

  test('длинная реплика заглавными читается обычным текстом, выкрик остаётся', () {
    expect(sentenceCase('А Я ВСЕГДА УЧИЛСЯ. У НЕГО!'), 'А я всегда учился. У него!');
    expect(sentenceCase('НЕТ, СТОЙ!'), 'НЕТ, СТОЙ!');
    expect(sentenceCase('Клэр пришла из США вчера'), 'Клэр пришла из США вчера');
  });

  test('у книги просим только перевод, у картинок — и исходную строку', () async {
    final sent = <String>[];
    final ai = AiClient(
      fakeDio(
        FakeAdapter((_, body) {
          sent.add('${(((jsonDecode(body) as Map)['messages'] as List).first as Map)['content']}');
          return jsonBody({
            'choices': [
              {
                'message': {'content': '{"items":[{"n":1,"t":"Раз"}]}'},
              },
            ],
          });
        }),
      ),
      () => const AppSettings({'ai_url': 'http://localhost/v1', 'ai_text_ok': '1'}),
      interval: Duration.zero,
    );
    await ai.translateLines({1: 'One'}, 'ru');
    await ai.translateLines({1: 'One'}, 'ru', pictures: false);
    expect(sent.first, contains('"s":"исходная строка"'));
    expect(sent.last, isNot(contains('"s"')));
    // Просьба «первые слова» заставляла нейросеть обрывать сам перевод.
    expect(sent.join(), isNot(contains('первые')));
  });

  test('облачко со строками без высоких букв остаётся целым, соседние не слипаются', () {
    // Размеры настоящей страницы.
    final one = groupLines(const [
      OcrLine(288, 264, 114, 10, 'как исполь-'),
      OcrLine(310, 290, 64, 12, 'зовать'),
      OcrLine(312, 316, 66, 11, 'магию.'),
    ]);
    expect([for (final b in one) b.text], ['как использовать магию.']);
    final mixed = groupLines(const [
      OcrLine(870, 564, 70, 24, 'Альфе'),
      OcrLine(874, 598, 62, 12, 'и мне'),
      OcrLine(858, 628, 102, 12, 'исполнилось'),
      OcrLine(898, 652, 22, 14, '13'),
    ]);
    expect([for (final b in mixed) b.text], ['Альфе и мне исполнилось 13']);
    final two = groupLines(const [
      OcrLine(100, 100, 100, 14, 'Первое облачко'),
      OcrLine(100, 140, 100, 14, 'Второе облачко'),
      OcrLine(170, 160, 100, 14, 'Сбоку'),
    ]);
    expect(two.any((b) => b.text.contains('Первое') && b.text.contains('Второе')), isFalse);
  });

  test('сайты для чтения и для видео не смешиваются', () {
    const s = AppSettings({});
    final read = sourcesFor(s, read: true), watch = sourcesFor(s, read: false);
    expect(read.any((x) => x.id == 'youtube'), isFalse);
    expect(watch.any((x) => x.id == 'litnet'), isFalse);
    expect(read.length, greaterThan(6));
    expect({for (final x in readingSites) x.id}, hasLength(readingSites.length));
    for (final x in readingSites) {
      expect(x.template, allOf(startsWith('https://'), contains('{q}')));
    }
    expect(currentSource(s).id, 'youtube');
    expect(sourceOf('https://yandex.ru/search/?text=a', allSources(s))?.id, isNot('yabooks'));
    expect(isGoogleTranslated('https://site-com.translate.goog/a'), isTrue);
    expect(isGoogleTranslated('https://translate.goog.evil.com/a'), isFalse);
  });

  test('место чтения на сайте: новая глава заменяет прежнюю, мусор не ломает список', () async {
    final db = memoryDb();
    WebRead r(String u, String t) => WebRead(u, t, 0.5, DateTime(2026));
    await saveWebRead(db, r('https://a.ru/1', 'Тест глава 1'));
    await saveWebRead(db, r('https://a.ru/2', 'Тест глава 2'));
    await saveWebRead(db, r('https://b.ru/x', 'Другая'));
    await saveWebRead(db, r('https://b.ru/y', 'Совсем другое имя'), from: 'https://b.ru/x');
    final l = jsonDecode((await db.syncValue('web_reads'))!) as List;
    expect([for (final x in l) (x as Map)['url']], ['https://b.ru/y', 'https://a.ru/2']);
    await db.setSyncValue('web_reads', '{мусор');
    await saveWebRead(db, r('https://a.ru/3', 'Тест'));
    expect(jsonDecode((await db.syncValue('web_reads'))!), hasLength(1));
    expect(WebRead.parse({'url': 'javascript:alert(1)'}), isNull);
    await db.close();
  });

  test('предложение удобного чтения — для глав, а не для витрин', () {
    WebArticle a(int letters, int pictures) => WebArticle(
      'https://a.ru/1',
      'Тест',
      [
        WebBlock('p', 'я' * letters),
        for (var i = 0; i < pictures; i++) WebBlock('img', 'https://a.ru/$i.jpg'),
      ],
      null,
      null,
    );
    expect(a(3000, 0).chapterLike, isTrue);
    expect(a(100, 8).chapterLike, isTrue);
    expect(a(600, 2).chapterLike, isFalse);
  });

  test('один запрос не бывает огромным, сколько бы текста ни подсунула страница', () async {
    final raw = {
      'title': 'Тест',
      'blocks': [
        {'t': 'p', 'v': 'слово ' * 400000},
        for (var i = 0; i < 9000; i++) {'t': 'p', 'v': 'ещё'},
      ],
    };
    final a = WebArticle.parse('https://a.ru/1', raw)!;
    expect(a.blocks.length, lessThanOrEqualTo(4000));
    expect(a.letters, lessThanOrEqualTo(2005000));
    expect(a.blocks.every((b) => b.value.length <= 4000), isTrue);
    final sizes = <int>[];
    final t = ScreenTranslator(
      key: 'тест',
      to: 'ru',
      count: a.blocks.length,
      load: (i) async => TranslatePart([a.blocks[i].value]),
      ask: (l, _) async {
        sizes.add(l.values.fold(0, (n, v) => n + v.length));
        return {for (final e in l.entries) e.key: '${e.key}'};
      },
    )..want(0);
    await until(() => t.ready(3));
    t.dispose();
    expect(sizes.every((n) => n <= 4500), isTrue, reason: '$sizes');
  });

  test('чужая страница не водит приложение по домашней сети', () async {
    for (final h in [
      'localhost', '127.0.0.1', '192.168.1.1', '10.0.0.5', '172.20.0.1', '169.254.1.1', '[::1]',
      '[fd00::1]',
      '[::ffff:192.168.0.1]',
      'router',
      'tv.local',
      '2130706433',
      '[64:ff9b::c0a8:101]',
      '[2002:c0a8:101::1]',
      '0x7f.1',
      '0.0.0.0', //
    ]) {
      expect(privateHost(h), isTrue, reason: h);
    }
    for (final h in ['mangadex.org', '8.8.8.8', '172.32.0.1', 'xn--80a.xn--p1ai', '[2606:4700::1111]']) {
      expect(privateHost(h), isFalse, reason: h);
    }
    final net = FakeAdapter(
      (o, _) => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['http://192.168.1.1/reboot'],
        },
      ),
    );
    for (final u in ['http://127.0.0.1/a.png', 'file:///c:/a.png', 'https://pic.example.invalid/a.png']) {
      await expectLater(loadPageImage(fakeDio(net), u, 'https://a.ru/1'), throwsA(isA<AppError>()));
    }
    expect(net.requests.every((o) => o.uri.host == 'pic.example.invalid'), isTrue);
  });

  test('маленький файл с гигантской картинкой не раскрывается', () async {
    int crc(List<int> b) {
      var c = 0xffffffff;
      for (final x in b) {
        c ^= x;
        for (var k = 0; k < 8; k++) {
          c = c & 1 == 1 ? 0xedb88320 ^ (c >> 1) : c >> 1;
        }
      }
      return c ^ 0xffffffff;
    }

    List<int> n(int v) => [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255];
    List<int> chunk(String t, List<int> d) => [
      ...n(d.length), ...t.codeUnits, ...d, ...n(crc([...t.codeUnits, ...d])), //
    ];
    final png = Uint8List.fromList([
      137, 80, 78, 71, 13, 10, 26, 10,
      ...chunk('IHDR', [...n(11000), ...n(11000), 8, 0, 0, 0, 0]),
      ...chunk('IDAT', zlib.encode(List.filled(1000, 0))),
      ...chunk('IEND', []), //
    ]);
    await expectLater(imageSize(png), throwsA(isA<AppError>()));
  });

  test('ключи входа не остаются в списках, обычные параметры целы', () {
    expect(withoutSecrets('https://a.ru/1?token=x&page=2'), 'https://a.ru/1?page=2');
    expect(withoutSecrets('https://a.ru/1?access_token=x'), 'https://a.ru/1');
    expect(withoutSecrets('https://u:p@a.ru/1'), 'https://a.ru/1');
    expect(withoutSecrets('https://a.ru/r?sid=77'), 'https://a.ru/r?sid=77');
    expect(withoutSecrets('https://a.ru/1#access_token=x'), 'https://a.ru/1');
    expect(withoutSecrets('https://a.ru/1#глава'), 'https://a.ru/1#глава');
    expect(webPlaceKey('https://a.ru/r?sid=77'), isNot(webPlaceKey('https://a.ru/r?sid=78')));
    expect(withoutSecrets('https://a.ru/s?keyword=кот&q=1'), 'https://a.ru/s?keyword=кот&q=1');
    expect(webPlaceKey('https://a.ru/1?token=x'), isNot(contains('a.ru')));
  });

  test('согласие на советы не означает согласия отправлять страницы', () {
    const old = {'ai_url': 'http://localhost/v1', 'ai_on': '1', 'reader_translate': '1'};
    expect(const AppSettings(old).translateOn, isFalse);
    expect(const AppSettings({...old, 'ai_text_ok': '1'}).translateOn, isTrue);
    expect(const AppSettings({'ai_url': 'http://localhost/v1', 'ai_text_ok': '1'}).aiReady, isFalse);
  });

  test('реплика строчными получает заглавные в начале предложений', () {
    expect(sentenceCase('и поэтому я тут. правда? да...'), 'И поэтому я тут. Правда? Да...');
    expect(sentenceCase('«ну и ну'), '«Ну и ну');
    expect(sentenceCase('Клэр, ты где? тут'), 'Клэр, ты где? тут');
  });

  test('из анимации берётся один кадр', () async {
    // GIF 1×1 из двух кадров.
    final frame = [0x21, 0xF9, 4, 0, 10, 0, 0, 0, 0x2C, 0, 0, 0, 0, 1, 0, 1, 0, 0, 2, 2, 0x44, 1, 0];
    final gif = Uint8List.fromList([
      ...'GIF89a'.codeUnits, 1, 0, 1, 0, 0x80, 0, 0, 0, 0, 0, 255, 255, 255, ...frame, ...frame, 0x3B, //
    ]);
    final f = await firstFrame(gif, 100);
    expect((f.width, f.height), (1, 1));
    f.dispose();
  });

  test('крупный текст не обрезает реплику: рамка вмещает её целиком', () {
    const style = TextStyle(height: 1.15);
    for (final text in [
      'Кстати, ты говорил, у тебя есть вопросы?',
      'Достопримечательность впечатлила',
      'Да',
    ]) {
      for (final box in const [Size(60, 40), Size(90, 60), Size(200, 90)]) {
        final (font, high) = fitText(text, style, box, low: 13);
        final t = TextPainter(
          text: TextSpan(
            text: text,
            style: style.copyWith(fontSize: font),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.width);
        expect(high, greaterThanOrEqualTo(t.height), reason: '$text $box');
        expect(font, inInclusiveRange(9, 30));
        t.dispose();
      }
    }
  });
}
