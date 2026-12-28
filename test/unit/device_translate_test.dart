// Переводчик на устройстве: скачивание, порча файла, остановка, выбор способа и запасной. Данные: Тест.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/providers.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/verified.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/reader/terms.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/reader/device_translator.dart';

import '../helpers.dart';

class _Engine implements TranslateEngine {
  final asked = <String>[];
  bool broken = false, short = false;
  @override
  Future<List<String>> run(String pair, List<String> lines) async {
    if (broken) throw AppError('Тест: сломан');
    asked.addAll(lines);
    return [for (final x in short ? lines.skip(1) : lines) x.isEmpty ? '' : 'Перевод: ${x.length}'];
  }

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('koe_tr'));
  tearDown(() => dir.deleteSync(recursive: true));

  final body = Uint8List.fromList(utf8.encode('Тест модели'));
  final files = {
    for (final pair in ['en-ru', 'ru-en'])
      pair: {'model.bin': VerifiedFile('https://t.test/$pair', body.length, '${sha256.convert(body)}')},
  };
  DeviceTranslator make(_Engine e, Uint8List Function() data, {int? space}) => DeviceTranslator(
    fakeDio(FakeAdapter((_, _) => ResponseBody.fromBytes(data(), 200))),
    files: files,
    dir: () async => dir,
    engine: e,
    free: (_) async => space,
  );

  test('скачался, переводит строка в строку, удаляется', () async {
    final e = _Engine(), d = make(e, () => body);
    expect(await d.installed('en-ru'), isFalse);
    await expectLater(d.translate({1: 'Hi'}, 'en-ru'), throwsA(isA<AppError>()));
    expect(await d.install('en-ru'), isTrue);
    expect(await d.installed('en-ru'), isTrue);
    expect(await d.installed('ru-en'), isFalse);
    expect(await d.translate({7: 'One', 3: '', 9: 'Three'}, 'en-ru'), {7: 'Перевод: 3', 9: 'Перевод: 5'});
    e.short = true;
    await expectLater(d.translate({1: 'a', 2: 'b'}, 'en-ru'), throwsA(isA<AppError>()));
    await d.remove('en-ru');
    expect(await d.installed('en-ru'), isFalse);
  });

  test('подменённый файл не принят, нехватка места объяснена', () async {
    final bad = make(_Engine(), () => Uint8List.fromList([...body]..[0] ^= 1));
    await expectLater(bad.install('en-ru'), throwsA(isA<AppError>()));
    expect(await bad.installed('en-ru'), isFalse);
    expect(bad.loading, isNull);
    await expectLater(
      make(_Engine(), () => body, space: 1000).install('en-ru'),
      throwsA(isA<AppError>().having((x) => x.message, 'текст', contains('Не хватает места'))),
    );
  });

  Future<(ProviderContainer, _Engine, List<int>)> app(Map<String, String> s) async {
    final e = _Engine(), d = make(e, () => body), db = memoryDb(), ai = [0];
    await d.install('en-ru');
    final c = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier(s)),
        deviceTranslatorProvider.overrideWith((_) => d),
        dioProvider.overrideWithValue(
          fakeDio(
            FakeAdapter((_, _) {
              ai[0]++;
              return jsonBody({
                'choices': [
                  {
                    'message': {
                      'content': jsonEncode({
                        'items': [
                          {'n': 1, 's': 'You go', 't': 'Нейро'},
                        ],
                      }),
                    },
                  },
                ],
              });
            }),
          ),
        ),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return (c, e, ai);
  }

  const net = {'ai_url': 'http://localhost/v1', 'ai_text_ok': '1'}, dev = {'device_en-ru': deviceModel};

  test('само: сначала устройство, текст в сеть не уходит; заглавные и переносы убраны', () async {
    final (c, e, ai) = await app({...net, ...dev});
    expect(await translateBy(c.read, {1: 'YOU SHOULD\nGO BALD!'}, 'ru'), {1: 'Перевод: 19'});
    expect(e.asked, ['You should go bald!']);
    expect(ai, [0]);
  });

  test('устройство не смогло — разрешённая нейросеть; не разрешённая не спрашивается', () async {
    var (c, e, ai) = await app({...net, ...dev});
    e.broken = true;
    expect(await translateBy(c.read, {1: 'You go'}, 'ru'), {1: 'Нейро'});
    expect(ai, [1]);
    (c, e, ai) = await app({'ai_url': 'http://localhost/v1', ...dev});
    e.broken = true;
    await expectLater(translateBy(c.read, {1: 'You go'}, 'ru'), throwsA(isA<AppError>()));
    expect(ai, [0]);
    (c, e, ai) = await app({...net, ...dev, 'translator': 'device'});
    e.broken = true;
    await expectLater(translateBy(c.read, {1: 'You go'}, 'ru'), throwsA(isA<AppError>()));
    expect(ai, [0]);
    (c, e, ai) = await app({...net, ...dev, 'translator': 'ai'});
    expect(await translateBy(c.read, {1: 'You go'}, 'ru'), {1: 'Нейро'});
    expect(e.asked, isEmpty);
  });

  test('словарь имён: целые слова, оба направления, длинные раньше', () async {
    const t = {'Genos': 'Генос', 'Saitama': 'Сайтама', 'Demon King': 'Король демонов', 'King': 'Кинг'};
    expect(
      applyTerms('GENOS! The Demon King saw king, not Kingdom.', t, 'ru'),
      'Генос! The Король демонов saw Кинг, not Kingdom.',
    );
    expect(applyTerms('Это Сайтама.', t, 'en'), 'Это Saitama.');
    expect(applyTerms('A.B (x)', {'A.B': 'Аб'}, 'ru'), 'Аб (x)');
    expect(usedTerms(['Genos is here'], t, 'ru'), {'Genos': 'Генос'});
    expect(usedTerms(['Это Генос'], t, 'en'), {'Генос': 'Genos'});
    expect(usedTerms(['THE DEMON\nKING'], t, 'ru'), containsPair('Demon King', 'Король демонов'));
    expect(const AppSettings({'terms': 'мусор'}).terms, isEmpty);
    expect(const AppSettings({'terms': '{"a":1,"b":"в"}'}).terms, {'b': 'в'});
    final (c, e, _) = await app({...dev, 'terms': '{"Genos":"Генос"}'});
    await translateBy(c.read, {1: 'GENOS IS HERE'}, 'ru');
    expect(e.asked, ['Генос is here']);
  });

  test('перевод включён без ключа, если есть набор нужного направления', () {
    const on = {'reader_translate': '1'};
    expect(const AppSettings({...on, ...dev}).translateOn, isTrue);
    expect(const AppSettings({...on, ...dev, 'content_language': 'en'}).translateOn, isFalse);
    expect(const AppSettings(on).translateOn, isFalse);
    expect(const AppSettings({...on, 'device_en-ru': 'старый'}).translateOn, isFalse);
    expect(const AppSettings({'reader_translate': '0'}).askTranslation, isFalse);
  });

  test('в копию не попадают посредник звука и отметки о скачанных наборах', () async {
    final db = memoryDb();
    addTearDown(db.close);
    for (final k in ['turn_url', 'turn_pass', 'device_en-ru', 'theme']) {
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(SettingsTableCompanion.insert(key: k, value: 'секрет-$k'));
    }
    final text = await BackupService(db).export();
    expect(text, contains('секрет-theme'));
    for (final k in ['turn_url', 'turn_pass', 'device_en-ru']) {
      expect(text, isNot(contains('секрет-$k')));
    }
  });
}
