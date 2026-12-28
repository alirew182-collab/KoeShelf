import 'package:dio/dio.dart';

import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../app/settings.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../matching/matching_service.dart';
import '../matching/title_parser.dart';
import '../notifications/notification_service.dart';
import '../youtube/youtube_api.dart';
import '../../core/i18n.dart';

class ChannelStats {
  const ChannelStats(this.channel, this.videos, this.works);
  final Channel channel;
  final int videos, works;
}

class RefreshState {
  const RefreshState({this.running = false, this.label = '', this.progress, this.error});
  final bool running;

  /// Доля сделанного от 0 до 1. Бесконечная анимация здесь не нужна: она заставляла бы окно
  /// перерисовываться всё время обновления.
  final double? progress;
  final String label;
  final String? error;
}

/// Оценка канала по нескольким видео.
({double score, String type}) assessChannel(String title, Iterable<String> videoTitles) {
  if (videoTitles.isEmpty) return (score: 0, type: 'other');
  final counts = <String, int>{};
  var chapters = 0;
  for (final t in videoTitles) {
    final p = parseTitle(t, channelTitle: title);
    counts[p.type] = (counts[p.type] ?? 0) + 1;
    if (p.from != null || p.full) chapters++;
  }
  final n = videoTitles.length;
  double share(String t) => (counts[t] ?? 0) / n;
  final voiced = share('dub') + share('audiobook') + share('recap') * 0.8;
  final best = (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  return (score: (voiced * 0.6 + chapters / n * 0.4).clamp(0, 1).toDouble(), type: best);
}

class ChannelsRepository {
  ChannelsRepository(this._db, this._yt, this._matching, this._notifier, this._settings);
  final AppDatabase _db;
  final YoutubeApi _yt;
  final MatchingService _matching;
  final NotificationService _notifier;
  final AppSettings Function() _settings;
  final state = ValueNotifier(const RefreshState());

  static const queries = {
    'ru': [
      'озвучка манхвы все главы',
      'озвучка манги',
      'озвучка маньхуа',
      'манхва по главам озвучка',
      'ранобэ аудиокнига озвучка',
      'озвучка манхвы мурим',
      'озвучка манхвы система',
      'пересказ манхвы',
      'озвучка вебтуна на русском',
      'озвучка комиксов на русском',
    ],
    'en': ['manga dub', 'manhwa dub', 'manhua dub', 'manhwa narrated', 'manga voice over', 'manhwa recap'],
  };

  Stream<List<ChannelStats>> watch(String state) => _db
      .customSelect(
        'SELECT c.*, (SELECT COUNT(*) FROM videos v WHERE v.channel_id = c.id AND v.removed = 0 '
        "AND v.type IN ('dub','audiobook','recap')) AS n, "
        '(SELECT COUNT(DISTINCT work_id) FROM videos v WHERE v.channel_id = c.id) AS w '
        'FROM channels c WHERE c.state = ? ORDER BY c.favorite DESC, c.last_video_at DESC NULLS LAST, c.dub_score DESC',
        variables: [Variable.withString(state)],
        readsFrom: {_db.channels, _db.videos},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows) ChannelStats(_db.channels.map(r.data), r.read<int>('n'), r.read<int>('w')),
        ],
      );

  /// Проверенный список русскоязычных каналов. Каналы только предлагаются.
  ///
  /// Когда список пополняется в новой версии, [track] сразу подключает новые каналы без уведомлений.
  Future<int> seedSuggestions({bool track = false}) async {
    final list = jsonDecode(await rootBundle.loadString('assets/channels_$lang.json')) as List;
    final known = {for (final c in await _db.select(_db.channels).get()) c.id};
    final on = track && known.isNotEmpty;
    await _db.batch((b) {
      for (final c in list.cast<Map<String, dynamic>>()) {
        b.insert(
          _db.channels,
          ChannelsCompanion.insert(
            id: c['id'] as String,
            title: c['title'] as String,
            contentType: Value(c['type'] as String),
            language: Value(lang),
            state: Value(on ? 'tracked' : 'candidate'),
            notify: Value(!on),
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
    return on ? list.where((c) => !known.contains((c as Map)['id'])).length : 0;
  }

  /// Подключает весь список, если у пользователя нет ни одного канала. Уведомления остаются выключены.
  Future<bool> trackSuggestions() async {
    final any =
        await (_db.select(_db.channels)
              ..where((t) => t.state.equals('tracked'))
              ..limit(1))
            .get();
    if (any.isNotEmpty) return false;
    final n = await (_db.update(_db.channels)..where((t) => t.state.equals('candidate'))).write(
      const ChannelsCompanion(state: Value('tracked'), notify: Value(false)),
    );
    return n > 0;
  }

  Future<void> setState(String id, String state) =>
      (_db.update(_db.channels)..where((t) => t.id.equals(id))).write(ChannelsCompanion(state: Value(state)));

  Future<void> update(String id, ChannelsCompanion c) =>
      (_db.update(_db.channels)..where((t) => t.id.equals(id))).write(c);

  /// Добавляет канал по ссылке, ID или @имени. С известным [title] канал добавится, даже если лента YouTube
  /// сейчас не отвечает: видео появятся при следующем обновлении.
  Future<Channel> add(String input, {String? title}) async {
    final ref = YtRef.parse(input);
    final id = switch (ref) {
      YtChannelId(:final id) => id,
      YtHandle(:final handle) => await _resolveHandle(handle),
      YtVideoId(:final id) =>
        _yt.hasKey
            ? (await _yt.videos([id])).firstOrNull?.channelId ?? (throw AppError(tr('Видео не найдено.')))
            : throw AppError(
                tr('Откройте канал этого видео в «Смотреть» → «Сайты» и нажмите «Добавить канал».'),
              ),
      null => throw AppError(
        tr('Не похоже на канал YouTube. Подойдёт ссылка, @имя или ID, который начинается с UC.'),
      ),
    };
    if (_yt.hasKey) {
      final c = (await _yt.channels(ids: [id])).firstOrNull;
      if (c == null) throw AppError(tr('Канал не найден.'));
      await _save(c, state: 'tracked');
    } else {
      String? name;
      try {
        name = (await _yt.feed(id)).title;
      } on DioException {
        if (title == null) rethrow;
      }
      await _db
          .into(_db.channels)
          .insert(
            ChannelsCompanion.insert(id: id, title: name ?? title!, language: Value(_dubLang)),
            onConflict: DoUpdate(
              (_) => ChannelsCompanion(
                title: name == null ? const Value.absent() : Value(name),
                state: const Value('tracked'),
              ),
            ),
          );
    }
    try {
      await refreshChannel(id, quiet: true);
    } on DioException {
      if (title == null) rethrow;
    }
    await _matching.run(onlineLimit: 15);
    return (_db.select(_db.channels)..where((t) => t.id.equals(id))).getSingle();
  }

  String get _dubLang => _settings().dubLanguage == 'all' ? lang : _settings().dubLanguage;

  Future<String> _resolveHandle(String h) async {
    if (!_yt.hasKey) {
      throw AppError(
        tr(
          'Откройте этот канал в «Смотреть» → «Сайты» и нажмите «Добавить канал»: так ключ YouTube не нужен.',
        ),
      );
    }
    final c = (await _yt.channels(handle: h)).firstOrNull;
    if (c == null) throw AppError(tr('Канал {0} не найден.', [h]));
    return c.id;
  }

  Future<void> _save(YtChannel c, {String? state, double? score, String? type}) => _db
      .into(_db.channels)
      .insert(
        ChannelsCompanion.insert(
          id: c.id,
          title: c.title,
          handle: Value(c.handle),
          avatarUrl: Value(c.avatarUrl),
          description: Value(c.description),
          uploadsPlaylist: Value(c.uploads),
          subscriberCount: Value(c.subscribers),
          state: Value(state ?? 'tracked'),
          dubScore: Value(score),
          contentType: Value(type),
        ),
        onConflict: DoUpdate(
          (_) => ChannelsCompanion(
            title: Value(c.title),
            handle: Value(c.handle),
            avatarUrl: Value(c.avatarUrl),
            description: Value(c.description),
            uploadsPlaylist: Value(c.uploads),
            subscriberCount: Value(c.subscribers),
            state: state == null ? const Value.absent() : Value(state),
            dubScore: score == null ? const Value.absent() : Value(score),
            contentType: type == null ? const Value.absent() : Value(type),
          ),
        ),
      );

  /// Видео, найденные этим обновлением впервые.
  final _fresh = <String>{};

  Future<int> _saveVideos(List<YtVideo> list) async {
    final known = {
      for (final v in await (_db.select(_db.videos)..where((t) => t.id.isIn(list.map((e) => e.id)))).get())
        v.id,
    };
    await _db.batch((b) {
      for (final v in list) {
        final p = known.contains(v.id) ? null : parseTitle(v.title, channelTitle: v.channelTitle);
        Value<T> keep<T>(T? x) => x == null ? const Value.absent() : Value(x);
        b.insert(
          _db.videos,
          VideosCompanion.insert(
            id: v.id,
            channelId: v.channelId,
            title: v.title,
            description: Value(v.description),
            thumbnailUrl: Value(v.thumbnail),
            publishedAt: Value(v.publishedAt),
            durationSec: Value(v.durationSec),
            viewCount: Value(v.views),
            embeddable: Value(v.embeddable),
            type: keep(p?.type),
            language: keep(p?.language),
          ),
          onConflict: DoUpdate(
            (_) => VideosCompanion(
              title: Value(v.title),
              description: keep(v.description),
              thumbnailUrl: keep(v.thumbnail),
              publishedAt: keep(v.publishedAt),
              durationSec: keep(v.durationSec),
              viewCount: keep(v.views),
              embeddable: Value(v.embeddable),
              removed: const Value(false),
              fetchedAt: Value(DateTime.now()),
            ),
          ),
        );
      }
    });
    _fresh.addAll(list.map((v) => v.id).where((id) => !known.contains(id)));
    return list.length - known.length;
  }

  /// Обновляет один канал. Без ключа — RSS (15 последних видео), с ключом — плейлист загрузок.
  Future<int> refreshChannel(String id, {bool quiet = false, bool older = false}) async {
    var c = await (_db.select(_db.channels)..where((t) => t.id.equals(id))).getSingle();
    if (!id.startsWith('UC')) return 0;
    final first = c.checkedAt == null;
    try {
      var fresh = 0;
      Future<void> viaApi() async {
        if (c.uploadsPlaylist == null || c.avatarUrl == null) {
          final info = (await _yt.channels(ids: [id])).firstOrNull;
          if (info == null) throw AppError(tr('Канал удалён или закрыт.'));
          await _save(info);
          c = await (_db.select(_db.channels)..where((t) => t.id.equals(id))).getSingle();
        }
        String? page = older ? c.backfillToken : null;
        if (older && page == '') return;
        // Первый проход берёт до 200 видео, обычный останавливается на уже известных.
        for (var i = 0; i < (first || older ? 4 : 2); i++) {
          final u = await _yt.uploads(c.uploadsPlaylist!, page: page);
          final known = {
            for (final v in await (_db.select(
              _db.videos,
            )..where((t) => t.id.isIn(u.ids) & t.durationSec.isNotNull())).get())
              v.id,
          };
          final need = u.ids.where((e) => !known.contains(e)).toList();
          if (need.isNotEmpty) fresh += await _saveVideos(await _yt.videos(need));
          page = u.next;
          if (first || older) await update(id, ChannelsCompanion(backfillToken: Value(page ?? '')));
          if (page == null || (known.isNotEmpty && !first && !older)) break;
        }
      }

      Future<void> viaFeed() async {
        final f = await _yt.feed(id);
        if (f.title.isNotEmpty) await update(id, ChannelsCompanion(title: Value(f.title)));
        fresh = await _saveVideos(f.videos);
      }

      final spend = _yt.hasKey && (older || !_settings().sharedKey || await _yt.canSpend());
      if (spend && (older || first || !_settings().sharedKey)) {
        await viaApi();
      } else {
        // Встроенный ключ один на всех: архив берём через него, а новинки — из открытой ленты.
        try {
          await viaFeed();
        } on DioException {
          if (!spend) rethrow;
          await viaApi();
        }
        if (spend && fresh > 0) {
          final bare =
              await (_db.select(_db.videos)
                    ..where((t) => t.channelId.equals(id) & t.durationSec.isNull())
                    ..orderBy([(t) => OrderingTerm.desc(t.publishedAt)])
                    ..limit(50))
                  .get();
          if (bare.isNotEmpty) await _saveVideos(await _yt.videos([for (final v in bare) v.id]));
        }
      }
      final last = await _db
          .customSelect(
            'SELECT MAX(published_at) AS m FROM videos WHERE channel_id = ?',
            variables: [Variable.withString(id)],
          )
          .getSingle();
      await update(
        id,
        ChannelsCompanion(
          checkedAt: Value(DateTime.now()),
          lastVideoAt: Value(last.readNullable<DateTime>('m')),
          lastError: const Value(null),
        ),
      );
      // Первая загрузка канала — не повод для уведомлений.
      return quiet || first || older ? 0 : fresh;
    } catch (e) {
      final busy = e is DioException && (e.response?.statusCode ?? 0) >= 429;
      await update(
        id,
        ChannelsCompanion(
          lastError: Value(
            busy
                ? tr('YouTube пока не отдал список видео. Проверим снова после {0}.', [_soon()])
                : errorText(e),
          ),
        ),
      );
      rethrow;
    }
  }

  /// Время с датой: завтра «после 17:15» уже ни о чём не говорит.
  static String _soon() {
    final t = DateTime.now().add(const Duration(minutes: 15)).toString();
    return '${t.substring(11, 16)} (${t.substring(8, 10)}.${t.substring(5, 7)})';
  }

  Future<bool> _networkAllowed() async {
    final c = await Connectivity().checkConnectivity();
    if (c.contains(ConnectivityResult.none)) return false;
    return !_settings().wifiOnly ||
        c.any((e) => e == ConnectivityResult.wifi || e == ConnectivityResult.ethernet);
  }

  /// Обновляет каналы, которые давно не проверялись. [force] — ручное обновление.
  /// Что ещё обновить вместе с каналами: серии аниме и статусы произведений.
  Future<void> Function()? onRefresh;

  Future<void>? _refresh;

  /// Второй вызов во время обновления ждёт первого, а не запускает ещё одно.
  Future<void> refreshAll({bool force = false, int? lookups}) =>
      _refresh ??= _refreshAll(force, lookups).whenComplete(() => _refresh = null);

  Future<void> _refreshAll(bool force, int? lookups) async {
    if (!await _networkAllowed()) {
      if (force) {
        state.value = RefreshState(
          error: _settings().wifiOnly
              ? tr('Обновление разрешено только по Wi-Fi.')
              : tr('Нет соединения с интернетом.'),
        );
      }
      return;
    }
    final border = DateTime.now().subtract(Duration(hours: _settings().refreshHours));
    final list =
        await (_db.select(_db.channels)
              ..where(
                (t) =>
                    t.state.equals('tracked') &
                    (_settings().dubLanguage == 'all'
                        ? const Constant(true)
                        : t.language.equals(_settings().dubLanguage)),
              )
              ..orderBy([(t) => OrderingTerm(expression: t.checkedAt)]))
            .get();
    final due = list.where((c) => force || c.checkedAt == null || c.checkedAt!.isBefore(border)).toList();
    String? extra;
    if (onRefresh != null) {
      state.value = RefreshState(running: true, label: tr('Серии и статусы'));
      try {
        await onRefresh!();
      } catch (e) {
        extra = errorText(e);
      }
      state.value = RefreshState(error: extra);
    }
    if (due.isEmpty) return;
    final started = DateTime.now();
    _fresh.clear();
    var failed = 0;
    String? fatal = extra;
    final notify = <String>{};
    try {
      var next = 0, done = 0, refused = 0, stop = false;
      void show() => state.value = RefreshState(
        running: true,
        label: tr('Каналы: {0} из {1}', [done, due.length]),
        progress: done / due.length,
      );
      show();
      Future<void> worker() async {
        while (!stop && next < due.length) {
          final c = due[next++];
          try {
            if (await refreshChannel(c.id) > 0) notify.add(c.id);
            refused = 0;
          } on QuotaExhausted catch (e) {
            fatal = e.message;
            stop = true;
          } on DioException catch (e) {
            failed++;
            // YouTube просит подождать: не настаиваем, остальные каналы первыми пойдут в следующий раз.
            if ((e.response?.statusCode ?? 0) >= 429 && ++refused >= 5) {
              stop = true;
              fatal = tr(
                'YouTube временно ограничил запросы: обновлено каналов {0} из {1}. Остальные приложение проверит само после {2}. Сохранённые видео можно смотреть.',
                [
                  done - failed + 1,
                  due.length,
                  // Следующая проверка — по часам приложения, раз в четверть часа.
                  DateTime.now().add(const Duration(minutes: 15)).toString().substring(11, 16),
                ],
              );
            }
          } catch (e) {
            failed++;
          }
          done++;
          if (!stop) show();
        }
      }

      // Три канала сразу: на медленной связи ожидание складывалось бы, а на большее YouTube отвечает отказом.
      await Future.wait([for (var i = 0; i < 3; i++) worker()]);
      await _matching.run(
        onlineLimit: lookups ?? (_settings().dataSaver ? 15 : 60),
        onProgress: (d, t) => state.value = RefreshState(
          running: true,
          label: tr('Готовлю озвучки: {0} из {1}', [d, t]),
          progress: t == 0 ? 0 : d / t,
        ),
      );
      await _checkRemoved();
      await _notifier.publishNewVideos(notify, since: started, only: {..._fresh});
    } catch (e) {
      fatal ??= errorText(e);
    }
    if (failed > 0) fatal ??= tr('Не удалось обновить каналов: {0} из {1}.', [failed, due.length]);
    if (fatal case final String text) await _notifier.publishError(text);
    state.value = RefreshState(error: fatal);
    await _db.setSyncValue('last_refresh', DateTime.now().toIso8601String());
  }

  /// Раз в сутки проверяет до 50 давно не обновлявшихся видео: удалённые, закрытые, статистика.
  Future<void> _checkRemoved() async {
    if (!_yt.hasKey) return;
    final old = DateTime.now().subtract(const Duration(days: 25));
    final list =
        await (_db.select(_db.videos)
              ..where((t) => t.fetchedAt.isSmallerThanValue(old) & t.removed.equals(false))
              ..orderBy([(t) => OrderingTerm(expression: t.fetchedAt)])
              ..limit(50))
            .get();
    if (list.isEmpty) return;
    final alive = await _yt.videos([for (final v in list) v.id]);
    await _saveVideos(alive);
    final gone = {for (final v in list) v.id}..removeAll(alive.map((e) => e.id));
    await (_db.update(_db.videos)..where((t) => t.id.isIn(gone))).write(
      VideosCompanion(removed: const Value(true), fetchedAt: Value(DateTime.now())),
    );
  }

  /// Ищет новые каналы с озвучками. [count] — сколько поисковых запросов потратить.
  Future<int> discover({required String language, int count = 3, String? custom}) async {
    final known = {for (final c in await _db.select(_db.channels).get()) c.id};
    final all = queries[language] ?? queries['ru']!;
    final pos = int.tryParse(await _db.syncValue('discover_$language') ?? '') ?? 0;
    final qs = custom != null ? [custom] : [for (var i = 0; i < count; i++) all[(pos + i) % all.length]];
    final found = <String, List<String>>{}, names = <String, String>{};
    for (final q in qs) {
      for (final v in await _yt.search(q, language: language)) {
        found.putIfAbsent(v.channelId, () => []).add(v.title);
        names[v.channelId] = v.channelTitle;
      }
    }
    if (custom == null) await _db.setSyncValue('discover_$language', '${pos + count}');
    found.removeWhere((id, _) => known.contains(id));
    var added = 0;
    for (final c in await _yt.channels(ids: found.keys.toList())) {
      var titles = found[c.id]!;
      // Одного-двух видео мало для вывода: смотрим ленту канала, она бесплатна.
      if (titles.length < 5) {
        try {
          titles = [...titles, ...(await _yt.feed(c.id)).videos.map((v) => v.title)];
        } catch (_) {
          // Лента недоступна — судим по найденному.
        }
      }
      final a = assessChannel(c.title, titles);
      if (a.score < 0.35) continue;
      final lang = titles.where((t) => parseTitle(t).language == 'ru').length * 2 >= titles.length
          ? 'ru'
          : 'en';
      if (lang != language) continue;
      await _save(c, state: 'candidate', score: a.score, type: a.type);
      await update(c.id, ChannelsCompanion(language: Value(lang)));
      added++;
    }
    return added;
  }

  /// Добавляет одно видео по ссылке. Работает без ключа через oEmbed.
  Future<String> addVideo(String input, {int? workId}) async {
    final id = await _known(input);
    // Человек сам выбрал это видео как озвучку, даже если название об этом молчит.
    await _db.setSyncValue('picked:$id', '1');
    final lang = _settings().dubLanguage;
    if (lang != 'all') {
      await (_db.update(
        _db.videos,
      )..where((t) => t.id.equals(id))).write(VideosCompanion(language: Value(lang)));
    }
    if (workId != null) {
      // Сначала разбор названия: из него берутся главы, а ручная привязка его уже не повторит.
      await _matching.run();
      final v = await (_db.select(_db.videos)..where((t) => t.id.equals(id))).getSingle();
      await _matching.assign(v, workId);
    } else {
      await _matching.run(onlineLimit: 3);
    }
    return id;
  }

  /// Видео, которое открыл ведущий комнаты: смотреть можно, в озвучки само не попадает.
  Future<void> ensureVideo(String id) async {
    if (await (_db.select(_db.videos)..where((t) => t.id.equals(id))).getSingleOrNull() == null) {
      await _known('https://youtu.be/$id');
    }
  }

  Future<String> _known(String input) async {
    final ref = YtRef.parse(input);
    if (ref is! YtVideoId) throw AppError(tr('Нужна ссылка на видео YouTube.'));
    if (_yt.hasKey) {
      final v = (await _yt.videos([ref.id])).firstOrNull;
      if (v == null) throw AppError(tr('Видео не найдено или закрыто.'));
      await _external(v.channelId, v.channelTitle);
      await _saveVideos([v]);
    } else {
      final o = await _yt.oembed(ref.id);
      final handle = Uri.decodeComponent(Uri.parse(o.authorUrl).pathSegments.last);
      // Знакомый канал не заводим второй раз.
      final known =
          await (_db.select(_db.channels)
                ..where((t) => t.id.like('UC%') & (t.handle.equals(handle) | t.title.equals(o.author)))
                ..limit(1))
              .getSingleOrNull();
      if (known == null) await _external(handle, o.author);
      await _saveVideos([
        YtVideo(
          id: ref.id,
          channelId: known?.id ?? handle,
          channelTitle: o.author,
          title: o.title,
          thumbnail: 'https://i.ytimg.com/vi/${ref.id}/mqdefault.jpg',
        ),
      ]);
    }
    return ref.id;
  }

  Future<void> _external(String id, String title) => _db
      .into(_db.channels)
      .insert(
        ChannelsCompanion.insert(id: id, title: title, state: const Value('external')),
        mode: InsertMode.insertOrIgnore,
      );
}
