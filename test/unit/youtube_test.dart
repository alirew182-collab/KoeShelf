import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/core/network/http.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/channels/channels_repository.dart';
import 'package:koeshelf/features/matching/matching_service.dart';
import 'package:koeshelf/features/notifications/notification_service.dart';
import 'package:koeshelf/features/youtube/videos_query.dart';
import 'package:koeshelf/features/youtube/youtube_api.dart';

import '../helpers.dart';

const channel = 'UCaaaaaaaaaaaaaaaaaaaaaa';
String feed(List<(String, String)> v) =>
    '<feed xmlns:yt="y" xmlns:media="m" xmlns="http://www.w3.org/2005/Atom"><title>Тестовый канал</title>'
    '${v.map((e) => '<entry><yt:videoId>${e.$1}</yt:videoId><title>${e.$2}</title><published>${DateTime.now().toUtc().toIso8601String()}</published></entry>').join()}</feed>';

void main() {
  late AppDatabase db;
  late FakeAdapter net;
  late YoutubeApi yt;
  late ChannelsRepository channels;
  late MatchingService matching;
  late WorksRepository works;
  var settings = const AppSettings({});
  var videos = <(String, String)>[];
  ResponseBody Function(RequestOptions)? api;
  var refuse = false;
  var oembed = <String, Object>{};

  setUp(() {
    db = memoryDb();
    settings = const AppSettings({});
    videos = [('v1', 'Тест: Башня | 1-25 главы | Озвучка манги')];
    api = null;
    refuse = false;
    net = FakeAdapter((o, _) {
      if (o.uri.path.startsWith('/feeds')) {
        if (refuse) return ResponseBody.fromString('', 503);
        return ResponseBody.fromString(feed(videos), 200);
      }
      if (o.uri.path == '/oembed') return jsonBody(oembed);
      if (o.uri.host == 'www.googleapis.com') return api!(o);
      if (o.uri.host.contains('mangadex')) return jsonBody({'data': <Object>[]});
      return jsonBody({
        'data': {'mangas': []},
      });
    });
    final dio = fakeDio(net);
    yt = YoutubeApi(dio, db, () => settings);
    works = WorksRepository(db, ShikimoriApi(dio, interval: Duration.zero), MangaDexApi(dio), () => settings);
    matching = MatchingService(db, works);
    channels = ChannelsRepository(db, yt, matching, NotificationService(db, () => settings), () => settings);
  });
  tearDown(() => db.close());

  test('ссылки на канал и видео', () {
    expect((YtRef.parse('https://www.youtube.com/channel/$channel/videos') as YtChannelId).id, channel);
    expect((YtRef.parse('@ManVoice') as YtHandle).handle, '@ManVoice');
    expect((YtRef.parse('youtube.com/@ManVoice/videos') as YtHandle).handle, '@ManVoice');
    expect((YtRef.parse('https://youtu.be/dQw4w9WgXcQ?t=5') as YtVideoId).id, 'dQw4w9WgXcQ');
    expect((YtRef.parse('https://m.youtube.com/watch?v=dQw4w9WgXcQ') as YtVideoId).id, 'dQw4w9WgXcQ');
    for (final bad in [
      '',
      'привет',
      'https://evil.com/watch?v=dQw4w9WgXcQ',
      'https://youtube.com/watch?v=x',
    ]) {
      expect(YtRef.parse(bad), isNull, reason: bad);
    }
  });

  test('длительность ISO 8601', () {
    expect(YoutubeApi.parseDuration('PT1H2M3S'), 3723);
    expect(YoutubeApi.parseDuration('P1DT1S'), 86401);
    expect(YoutubeApi.parseDuration('мусор'), isNull);
  });

  test('сутки квоты по тихоокеанскому времени', () {
    expect(YoutubeApi.pacificDay(DateTime.utc(2026, 1, 10, 7, 59)), '2026-01-09');
    expect(YoutubeApi.pacificDay(DateTime.utc(2026, 1, 10, 8, 1)), '2026-01-10');
    expect(YoutubeApi.pacificDay(DateTime.utc(2026, 7, 10, 7, 1)), '2026-07-10');
  });

  test('без ключа канал добавляется через RSS и сопоставляется', () async {
    final id = await works.upsert(fixtureWork('1'));
    await channels.add('https://www.youtube.com/channel/$channel');
    final v = await db.select(db.videos).getSingle();
    expect((v.workId, v.chapterFrom, v.chapterTo, v.language), (id, 1, 25, 'ru'));
    expect((await yt.usage()).units, 0);
    expect(channels.add('@name'), throwsA(isA<AppError>()));
  });

  test('видео из браузера сохраняется без ключа и попадает в «Озвучки»', () async {
    await channels.add(channel);
    oembed = {
      'title': 'Тест: просто название',
      'author_name': 'Тест: другой голос',
      'author_url': 'https://www.youtube.com/@test',
    };
    await channels.addVideo('https://m.youtube.com/watch?v=aaaaaaaaaaa');
    final v = await (db.select(db.videos)..where((t) => t.id.equals('aaaaaaaaaaa'))).getSingle();
    expect((v.channelId, v.type, v.language), ('@test', 'dub', 'ru'));
    // Видео знакомого канала не заводит его второй раз.
    final known = await (db.select(db.channels)..where((t) => t.id.equals(channel))).getSingle();
    oembed = {...oembed, 'author_name': known.title};
    await channels.addVideo('https://youtu.be/bbbbbbbbbbb');
    final w = await (db.select(db.videos)..where((t) => t.id.equals('bbbbbbbbbbb'))).getSingle();
    expect(w.channelId, channel);
    final all = await watchVideos(db, trackedOnly: true).first;
    expect(all.map((x) => x.video.id), containsAll(['aaaaaaaaaaa', 'bbbbbbbbbbb']));
  });

  test('канал из браузера добавляется, даже когда лента YouTube не отвечает', () async {
    refuse = true;
    await expectLater(channels.add(channel), throwsA(anything));
    final c = await channels.add(channel, title: 'Тест: канал');
    expect((c.title, c.state, c.checkedAt), ('Тест: канал', 'tracked', null));
    refuse = false;
    await channels.refreshChannel(channel);
    expect(await db.select(db.videos).get(), hasLength(1));
  });

  test('при отказах YouTube обновление останавливается, а не засыпает его запросами', () async {
    for (var i = 0; i < 40; i++) {
      await db
          .into(db.channels)
          .insert(ChannelsCompanion.insert(id: 'UC${'$i'.padLeft(22, '0')}', title: 'Тест $i'));
    }
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['wifi'],
    );
    refuse = true;
    await channels.refreshAll(force: true, lookups: 0);
    final feeds = net.requests.where((r) => r.uri.path.startsWith('/feeds')).length;
    expect(feeds, inInclusiveRange(5, 8));
    expect(channels.state.value.error, contains('временно ограничил'));
  });

  test('повторное обновление не создаёт дублей, новое видео уведомляет один раз', () async {
    await works.upsert(fixtureWork('1'));
    await channels.add(channel);
    expect(await db.select(db.notifications).get(), isEmpty);
    videos.add(('v2', 'Тест: Башня | 26-30 главы | Озвучка манги'));
    final since = DateTime.now();
    expect(await channels.refreshChannel(channel), 1);
    await matching.run();
    final n = NotificationService(db, () => settings);
    await n.publishNewVideos({channel}, since: since);
    await n.publishNewVideos({channel}, since: since);
    final list = await db.select(db.notifications).get();
    expect(list.where((e) => e.dedupeKey == 'video:v2'), hasLength(1));
    expect(list.firstWhere((e) => e.dedupeKey == 'video:v2').body, contains('Главы 26–30'));
    expect(await db.select(db.videos).get(), hasLength(2));
  });

  test('повторно прочитанная лента не делает старые видео новыми', () async {
    videos = [for (var i = 0; i < 5; i++) ('old$i', 'Тест: Башня $i | ${i + 1} глава | Озвучка манги')];
    await channels.add(channel);
    await db.update(db.channels).write(const ChannelsCompanion(notify: Value(true)));
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['wifi'],
    );
    videos.add(('new1', 'Тест: Башня 9 | 9 глава | Озвучка манги'));
    await channels.refreshAll(force: true, lookups: 0);
    expect([for (final n in await db.select(db.notifications).get()) n.dedupeKey], ['video:new1']);
  });

  test('ручной выбор во время узнавания остаётся за человеком', () async {
    final right = await works.upsert(fixtureWork('9', title: 'Совсем другое'));
    await db.into(db.channels).insert(ChannelsCompanion.insert(id: channel, title: 'Тест'));
    await db
        .into(db.videos)
        .insert(
          VideosCompanion.insert(
            id: 'v7',
            channelId: channel,
            title: 'Тест: Неведомое | 1 глава | Озвучка манги',
          ),
        );
    // Каталог отвечает, и ровно в это время человек выбирает сам.
    await matching.run(
      onlineLimit: 5,
      onProgress: (_, _) => unawaited(
        db.update(db.videos).write(VideosCompanion(workId: Value(right), manual: const Value(true))),
      ),
    );
    final v = await db.select(db.videos).getSingle();
    expect((v.workId, v.manual), (right, true));
  });

  test('правка пользователя переживает обновление и действует на похожие видео', () async {
    final right = await works.upsert(fixtureWork('9', title: 'Совсем другое'));
    await works.upsert(fixtureWork('1'));
    videos.add(('v2', 'Тест: Башня | 26-30 главы | Озвучка манги'));
    await channels.add(channel);
    final v = await (db.select(db.videos)..where((t) => t.id.equals('v1'))).getSingle();
    await matching.assign(v, right);
    videos.add(('v3', 'Тест: Башня | 31-40 главы | Озвучка манги'));
    await channels.refreshChannel(channel);
    await matching.run();
    expect({for (final x in await db.select(db.videos).get()) x.workId}, {right});
  });

  group('с ключом', () {
    setUp(
      () => settings = const AppSettings({
        'youtube_key': 'test',
        'yt_daily_units': '2',
        'yt_daily_searches': '1',
      }),
    );
    test('бюджет останавливает запросы, поиск считается отдельно', () async {
      api = (_) => jsonBody({'items': []});
      await yt.videos(['a']);
      await yt.videos(['b']);
      await expectLater(yt.videos(['c']), throwsA(isA<QuotaExhausted>()));
      await yt.search('x');
      await expectLater(yt.search('y'), throwsA(isA<QuotaExhausted>()));
      expect(net.requests, hasLength(3));
      expect(net.requests.first.uri.toString(), isNot(contains('test')), reason: 'ключ не в адресе');
    });
    test('ответ quotaExceeded ставит паузу до конца суток', () async {
      settings = const AppSettings({'youtube_key': 'test'});
      api = (_) => jsonBody({
        'error': {
          'errors': [
            {'reason': 'quotaExceeded'},
          ],
        },
      }, status: 403);
      await expectLater(yt.videos(['a']), throwsA(isA<QuotaExhausted>()));
      final before = net.requests.length;
      await expectLater(yt.videos(['a']), throwsA(isA<QuotaExhausted>()));
      expect(net.requests.length, before);
    });
    test('50 ID уходят одним запросом', () async {
      api = (_) => jsonBody({'items': []});
      await yt.videos([for (var i = 0; i < 50; i++) 'v$i']);
      expect(net.requests, hasLength(1));
    });
  });

  test('оценка каналов', () {
    final dub = assessChannel('X', ['Герой 1-20 главы озвучка манги', 'Маг | Главы 5-9 | Озвучка манхвы']);
    expect((dub.type, dub.score > 0.9), ('dub', true));
    expect(assessChannel('Кулинария', ['Как сварить борщ', 'Пирог за час']).score, 0);
    expect(assessChannel('X', ['ПЕРЕСКАЗ МАНХВЫ про героя']).type, 'recap');
  });

  test('повтор после 429 с учётом Retry-After', () async {
    var n = 0;
    final a = FakeAdapter(
      (_, _) => ++n == 1
          ? jsonBody(
              {},
              status: 429,
              headers: {
                'retry-after': ['0'],
              },
            )
          : jsonBody({'ok': 1}),
    );
    final dio = fakeDio(a);
    dio.interceptors.add(RetryInterceptor(base: Duration.zero)..client = dio);
    expect((await dio.get<Map<String, dynamic>>('https://x.test/')).data, {'ok': 1});
    expect(n, 2);
  });

  test('тихие часы через полночь', () {
    expect(NotificationService.inQuietHours(23, 23, 8), isTrue);
    expect(NotificationService.inQuietHours(3, 23, 8), isTrue);
    expect(NotificationService.inQuietHours(8, 23, 8), isFalse);
    expect(NotificationService.inQuietHours(12, 5, 5), isFalse);
  });
}
