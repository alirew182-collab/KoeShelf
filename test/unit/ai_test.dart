import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/ai/advise_screen.dart';
import 'package:koeshelf/features/ai/ai_client.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/matching/matching_service.dart';

import '../helpers.dart';

Object reply(Object content) => {
  'choices': [
    {
      'message': {'content': content is String ? content : jsonEncode(content)},
    },
  ],
};

void main() {
  test('ответ с пояснениями и рамкой разбирается, мусор — нет', () {
    expect(AiClient.parseJson('Вот:\n```json\n{"items":[]}\n```'), {'items': <Object>[]});
    // Настоящая ошибка нейросети: у одной записи потеряна кавычка.
    expect(
      AiClient.parseJson(
        '{"items":[{"n":19,"t":"Раз"},{n":20,"t":""}, {"n":21,"t":"Он сказал: \\"да\\", {и} [ушёл]"}]}',
      ),
      {
        'items': [
          {'n': 19, 't': 'Раз'},
          {'n': 21, 't': 'Он сказал: "да", {и} [ушёл]'},
        ],
      },
    );
    expect(AiClient.parseJson('{"items":[{n":1,"t":"x"}]}'), isNull);
    expect(AiClient.parseJson('не знаю'), isNull);
    expect(AiClient.parseJson('{сломано}'), isNull);
  });

  test('запасная модель — текстовая', () {
    expect(
      AiClient.pickModel([
        'models/embedding-1',
        'models/x-3-flash',
        'models/x-9-flash-image',
        'models/x-4-flash',
      ]),
      'models/x-4-flash',
    );
    expect(AiClient.pickModel(['llama3']), 'llama3');
    expect(AiClient.pickModel([]), isNull);
  });

  test('без ключа нейросеть выключена, свой адрес не получает чужого ключа', () {
    expect(const AppSettings({}).aiReady, isFalse);
    expect(const AppSettings({'ai_key': 'тест', 'ai_on': '0'}).aiReady, isFalse);
    const local = AppSettings({'ai_url': 'http://localhost:11434/v1'});
    expect(local.aiReady, isFalse, reason: 'без согласия ничего не отправляем');
    expect((local.aiPossible, local.aiKey, local.aiUrl), (true, '', 'http://localhost:11434/v1'));
  });

  test('лишние номера и неверные поля отбрасываются', () async {
    final ai = AiClient(
      fakeDio(
        FakeAdapter(
          (_, _) => jsonBody(
            reply({
              'items': [
                {
                  'n': 1,
                  'titles': ['Тест', 5],
                  'kind': 'manhwa',
                  'sure': 3,
                },
                {
                  'n': 9,
                  'titles': ['Тест'],
                },
                {'n': 2, 'titles': 'строка'},
                'мусор',
              ],
            }),
          ),
        ),
      ),
      () => const AppSettings({'ai_key': 'тест', 'ai_on': '1'}),
      interval: Duration.zero,
    );
    final r = await ai.identify(['а', 'б']);
    expect(r.keys, [0]);
    expect((r[0]!.titles.join(), r[0]!.kind, r[0]!.sure), ('Тест', 'manhwa', 1.0));
  });

  test('неверный ключ объясняется по-русски', () async {
    final ai = AiClient(
      fakeDio(FakeAdapter((_, _) => jsonBody(<String, Object>{}, status: 401))),
      () => const AppSettings({'ai_key': 'тест', 'ai_on': '1'}),
      interval: Duration.zero,
    );
    await expectLater(
      ai.check(),
      throwsA(isA<AppError>().having((e) => e.message, 'текст', contains('ключ'))),
    );
  });

  test('перегруженную модель заменяет запасная', () async {
    final models = <String>[];
    final ai = AiClient(
      fakeDio(
        FakeAdapter((_, body) {
          models.add('${(jsonDecode(body) as Map)['model']}');
          return models.length == 1
              ? jsonBody(<String, Object>{}, status: 503)
              : jsonBody(reply({'ok': true}));
        }),
      ),
      () => const AppSettings({'ai_key': 'тест', 'ai_on': '1'}),
      interval: Duration.zero,
    );
    await ai.check();
    expect(models, [AppSettings.defaultAiModel, AppSettings.spareAiModel]);
  });

  test('аниме сверяется по названию', () {
    expect(sameAnime(['Тест: Башня', 'Test Tower'], ['Тест башня']), isTrue);
    expect(sameAnime(['Test Tower 2'], ['Test Tower']), isFalse);
    expect(sameAnime(['Тест'], ['Другое']), isFalse);
  });

  group('узнавание видео', () {
    late AppDatabase db;
    late WorksRepository works;
    late MatchingService m;
    var asked = 0;
    Object answer = {'items': <Object>[]};
    var broken = false;
    setUp(() async {
      db = memoryDb();
      asked = 0;
      broken = false;
      const settings = AppSettings({'ai_key': 'тест', 'ai_on': '1'});
      final dio = fakeDio(
        FakeAdapter((o, body) {
          if (o.uri.path.endsWith('/chat/completions')) {
            asked++;
            expect(body, isNot(contains('тест-ключ')));
            return broken ? jsonBody(<String, Object>{}, status: 400) : jsonBody(reply(answer));
          }
          return jsonBody({
            'data': o.uri.host.contains('mangadex') ? <Object>[] : {'mangas': <Object>[]},
          });
        }),
      );
      works = WorksRepository(
        db,
        ShikimoriApi(dio, interval: Duration.zero),
        MangaDexApi(dio),
        () => settings,
      );
      m = MatchingService(db, works, AiClient(dio, () => settings, interval: Duration.zero));
      await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'UCt', title: 'Тест'));
    });
    tearDown(() => db.close());
    Future<void> video(String id, String title) =>
        db.into(db.videos).insert(VideosCompanion.insert(id: id, channelId: 'UCt', title: title));
    Future<Video> get(String id) => (db.select(db.videos)..where((t) => t.id.equals(id))).getSingle();
    Object guess(double sure, [String title = 'Test Tower']) => {
      'items': [
        {
          'n': 1,
          'titles': [title],
          'kind': 'manhwa',
          'sure': sure,
        },
      ],
    };

    test('уверенный ответ, найденный в каталоге, привязывает видео и следующие серии', () async {
      final id = await works.upsert(fixtureWork('1', en: 'Test Tower'));
      await video('a', 'Курьер нашёл дверь с именем | главы 1-20 | озвучка манхвы');
      answer = guess(.95);
      await m.run(onlineLimit: 5);
      expect((await get('a')).workId, id);
      await video('b', 'Курьер нашёл дверь с именем | главы 21-30 | озвучка манхвы');
      await m.run();
      expect((await get('b')).workId, id);
      expect(asked, 1);
    });

    test('почти уверенный ответ не привязывается сам', () async {
      await works.upsert(fixtureWork('1', en: 'Test Tower'));
      await video('a', 'Курьер нашёл дверь с именем озвучка манхвы');
      answer = guess(.85);
      await m.run(onlineLimit: 5);
      expect((await get('a')).workId, isNull);
    });

    test('неуверенный ответ остаётся предложением', () async {
      final id = await works.upsert(fixtureWork('1', en: 'Test Tower'));
      await video('a', 'Курьер нашёл дверь с именем озвучка манхвы');
      answer = guess(.6);
      await m.run(onlineLimit: 5);
      final v = await get('a');
      expect((v.workId, v.suggestedWorkId), (null, id));
    });

    test('выдуманное название не создаёт произведения, повторно не спрашиваем', () async {
      await video('a', 'Курьер нашёл дверь с именем озвучка манхвы');
      answer = guess(.99, 'Такого произведения нет');
      await m.run(onlineLimit: 5);
      await m.run(onlineLimit: 5);
      expect((await get('a')).workId, isNull);
      expect(await db.select(db.works).get(), isEmpty);
      expect(asked, 1);
    });

    test('карточка из названия видео заменяется настоящим произведением', () async {
      await video('a', 'Курьер нашёл дверь с именем 1-20 главы озвучка манхвы');
      broken = true;
      await m.run(onlineLimit: 5);
      expect((await db.select(db.works).getSingle()).source, 'video', reason: 'сбой нейросети не мешает');
      final id = await works.upsert(fixtureWork('1', en: 'Test Tower'));
      broken = false;
      answer = guess(.95);
      await video('b', 'Совсем другое видео озвучка манхвы');
      answer = {
        'items': [
          {
            'n': 2,
            'titles': ['Test Tower'],
            'sure': .95,
          },
        ],
      };
      await m.run(onlineLimit: 5);
      expect((await get('a')).workId, id);
      expect((await db.select(db.works).get()).map((w) => w.id), [id]);
    });
  });
}
