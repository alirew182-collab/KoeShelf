import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/remote_work.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late WorksRepository repo;
  var settings = const AppSettings({});
  setUp(() {
    db = memoryDb();
    settings = const AppSettings({});
    final dio = fakeDio(
      FakeAdapter(
        (_, _) => jsonBody({
          'data': {'mangas': []},
        }),
      ),
    );
    repo = WorksRepository(db, ShikimoriApi(dio, interval: Duration.zero), MangaDexApi(dio), () => settings);
  });
  tearDown(() => db.close());

  Future<List<String>> find(String q) async => [for (final c in await repo.searchLocal(q)) c.work.title];

  group('поиск', () {
    setUp(() async {
      await repo.upsert(
        fixtureWork(
          '1',
          title: 'Бесконечное поднятие уровня в Муриме',
          en: 'Infinite Leveling: Murim',
          synonyms: ['Infinite Level Up in Murim'],
        ),
      );
      await repo.upsert(fixtureWork('2', title: 'Поднятие уровня в одиночку', en: 'Solo Leveling'));
      await repo.upsert(fixtureWork('3', title: 'Берсерк', en: 'Berserk', kind: 'manga', genres: ['Ужасы']));
    });
    test('русское и альтернативное название ведут к одному произведению', () async {
      expect((await find('Бесконечное поднятие уровня в Муриме')).first, contains('Муриме'));
      expect((await find('infinite level up in murim')).first, contains('Муриме'));
    });
    test('часть названия, регистр', () async => expect(await find('БЕРС'), ['Берсерк']));
    test('опечатка', () async => expect(await find('бирсерк'), ['Берсерк']));
    test(
      'транслитерация',
      () async => expect((await find('podnyatie urovnya v odinochku')).first, 'Поднятие уровня в одиночку'),
    );
    test('тег', () async => expect(await find('ужасы'), ['Берсерк']));
    test('спецсимволы не ломают FTS', () async {
      for (final q in ['"', 'a"b*', "' OR 1=1 --", '((', '*']) {
        await repo.searchLocal(q);
      }
    });
    test('ничего похожего', () async => expect(await find('квантовая механика'), isEmpty));
  });

  test('повторная загрузка не создаёт дублей и сохраняет названия пользователя', () async {
    final a = await repo.upsert(fixtureWork('1'));
    await repo.addTitle(a, 'Моё название', byUser: true);
    expect(await repo.upsert(fixtureWork('1', title: 'Тест: Башня 2')), a);
    expect(await db.select(db.works).get(), hasLength(1));
    expect(
      (await db.select(db.workTitles).get()).map((t) => t.value),
      containsAll(['Моё название', 'Тест: Башня 2']),
    );
  });

  test('фильтры и сортировка', () async {
    await repo.upsert(fixtureWork('1', title: 'Б', year: 2020, rank: 2, genres: ['Экшен', 'Драма']));
    await repo.upsert(fixtureWork('2', title: 'А', year: 2010, rank: 1, kind: 'manga'));
    await repo.upsert(fixtureWork('3', title: 'В', year: 2022, genres: ['Ужасы']));
    Future<String> q(CatalogFilter f) async => (await repo.query(f)).map((e) => e.work.title).join();
    expect(await q(const CatalogFilter()), 'АБВ');
    expect(await q(const CatalogFilter(sort: 'title')), 'АБВ');
    expect(await q(const CatalogFilter(kinds: {'manga'})), 'А');
    expect(await q(const CatalogFilter(genres: {'Экшен', 'Драма'})), 'Б');
    expect(await q(const CatalogFilter(excluded: {'Экшен'})), 'В');
    expect(await q(const CatalogFilter(yearFrom: 2015, yearTo: 2021)), 'Б');
    expect(await q(const CatalogFilter(hasDub: true)), '');
    settings = const AppSettings({'excluded_genres': '["Ужасы"]'});
    expect(await q(const CatalogFilter()), 'АБ');
    for (final s in ['updated', 'added', 'dubs', 'chapters', 'progress', 'score']) {
      expect(
        await repo.query(
          CatalogFilter(
            sort: s,
            hasNew: true,
            minMinutes: 5,
            language: 'ru',
            channelId: 'x',
            sourceName: 'y',
          ),
        ),
        isEmpty,
      );
    }
  });

  test('теги из русского описания', () {
    expect(WorksRepository.deriveTags('Мастер из Мурима переродился в академии'), {
      'Мурим',
      'Реинкарнация',
      'Академия',
    });
    expect(WorksRepository.deriveTags('История о любви'), isEmpty);
  });

  test('ссылки: русские каталоги, официальные сайты, лишнее отсеяно', () {
    expect(readingLink('remanga', 'https://remanga.org/manga/x')!.language, 'ru');
    expect(readingLink('official_site', 'https://www.webtoons.com/en/x')!.type, 'official');
    expect(readingLink('wikipedia', 'https://ru.wikipedia.org/wiki/X'), isNull);
    expect(readingLink('remanga', 'javascript:alert(1)'), isNull);
  });

  test('разбор ответа Shikimori', () {
    final w = ShikimoriApi.parse({
      'id': '1',
      'malId': '2',
      'name': 'Test',
      'russian': 'Тест',
      'english': null,
      'japanese': '테스트',
      'licenseNameRu': 'Проверка | Test',
      'synonyms': ['T'],
      'kind': 'manhwa',
      'score': 7.5,
      'status': 'ongoing',
      'chapters': 0,
      'airedOn': {'year': 2020},
      'url': 'https://shikimori.io/mangas/1',
      'poster': null,
      'genres': [
        {'id': '56', 'name': 'Action', 'russian': 'Экшен', 'kind': 'genre'},
      ],
      'personRoles': [
        {
          'rolesRu': ['Сюжет'],
          'person': {'name': 'A', 'russian': 'А'},
        },
      ],
      'externalLinks': [
        {'kind': 'mangalib', 'url': 'https://mangalib.me/x'},
      ],
      'description': '[character=1]Герой[/character] идёт в [[Мурим]].',
    });
    expect((w.title, w.chapters, w.author, w.description), ('Тест', null, 'А', 'Герой идёт в Мурим.'));
    expect(w.synonyms, contains('Проверка'));
    expect(w.links.single.name, 'MangaLib');
  });
}
