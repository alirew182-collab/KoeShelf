import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/text/normalize.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/matching/matching_service.dart';
import 'package:koeshelf/features/matching/title_parser.dart';

import '../helpers.dart';

void main() {
  test('номера глав перед названием', () {
    final a = parseTitle('1-12 Он просто хотел свой дачный дом. Озвучка.  Манхва.');
    expect((a.from, a.to, a.title), (1, 12, 'Он просто хотел свой дачный дом'));
    final b = parseTitle('279- Наномашины 16+', channelTitle: 'Озвучка манхвы');
    expect((b.from, b.to, b.title), (279, 279, 'Наномашины'));
    expect(parseTitle('Сорок лет культивации  с 73-91  главы  Озвучка манги').title, 'Сорок лет культивации');
  });

  test('объявления канала — не озвучка', () {
    expect(parseTitle('НАБОР ОТКРЫТ!!! #манхва #озвучка').type, 'other');
    expect(parseTitle('Ищем мужские голоса!! #манхва').type, 'other');
    expect(parseTitle('Набор героев главы 1-10 озвучка манхвы').type, 'dub');
  });

  test('капс приводится к обычному виду', () {
    expect(tidyTitle('КЛИНОК ОТВЕРГНУТОГО'), 'Клинок отвергнутого');
    expect(tidyTitle('Система SSS-ранга'), 'Система SSS-ранга');
  });

  test('неизвестная серия получает карточку, её можно объединить с каталогом', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final dio = fakeDio(
      FakeAdapter(
        (o, _) => jsonBody({
          'data': o.uri.host.contains('mangadex') ? <Object>[] : {'mangas': <Object>[]},
        }),
      ),
    );
    const settings = AppSettings({});
    final works = WorksRepository(db, ShikimoriApi(dio), MangaDexApi(dio), () => settings);
    final m = MatchingService(db, works), lib = LibraryRepository(db);
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: 'UCt', title: 'Тест'));
    Future<void> video(String id, String title) =>
        db.into(db.videos).insert(VideosCompanion.insert(id: id, channelId: 'UCt', title: title));
    await video('a', 'ТЕСТОВЫЙ КЛИНОК 1-6 ГЛАВЫ. ОЗВУЧКА МАНХВЫ');
    await video('b', 'Тестовый клинок 7-12 главы озвучка манхвы');
    await video('c', 'Тестовое вступление озвучка манхвы');

    expect(await m.run(), 0, reason: 'без сети карточки не создаются');
    expect(await m.run(onlineLimit: 10), 2);
    final own = await db.select(db.works).getSingle();
    expect((own.title, own.source, own.kind), ('Тестовый клинок', 'video', 'manhwa'));

    // Новое видео той же серии привязывается без сети.
    await video('d', 'Тестовый клинок 13-18 главы озвучка манхвы');
    expect(await m.run(), 1);

    await lib.save(own.id, const LibraryEntriesCompanion(rating: Value(8)));
    final real = await works.upsert(fixtureWork('5', title: 'Тест: Настоящее название'));
    await m.merge(own.id, real);
    expect((await db.select(db.works).get()).map((w) => w.id), [real]);
    expect((await db.select(db.libraryEntries).getSingle()).workId, real);
    expect((await db.select(db.videos).get()).where((v) => v.workId == real).length, 3);

    // И следующие видео идут уже в настоящее произведение.
    await video('e', 'Тестовый клинок 19-20 главы озвучка манхвы');
    await m.run();
    expect((await (db.select(db.videos)..where((t) => t.id.equals('e'))).getSingle()).workId, real);
  });
}
