import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';

import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import '../catalog/remote_work.dart';
import '../catalog/works_repository.dart';
import 'android_engine.dart';
import 'engine.dart';
import 'tag_rules.dart';
import 'proven.dart';
import 'source_filters.dart';
import 'store_index.dart';

/// Список сайтов, подключённый сразу: сообщество Keiyoushi. Так решил владелец приложения.
/// Ключ записан здесь, чтобы подменённый список не прошёл.
const defaultRepo = 'https://github.com/keiyoushi/extensions/raw/repo/index.pb';
const defaultRepoKey = '9add655a78e96c4ec7a53ef89dccb557cb5d767489fac5e785d671a5a75d4da2';

/// Устройства, где расширения вообще возможны.
bool get extensionsPossible => Platform.isAndroid || Platform.isWindows;

/// Глава источника: `ext:<номер источника>:<адрес главы>`. Одинакова на Android и Windows.
/// Адрес карточки или главы, который прислал другой человек. Источник приклеит его к адресу сайта, поэтому «@», «//»
/// или «.чужой/x» увели бы на чужой сервер. Безопасен путь или слово без точек.
/// Слово из одних латинских букв — нет: «сайт.com» с «pany» стал бы чужим «сайт.company».
bool safeExtUrl(String s) =>
    s.length < 1000 &&
    !RegExp(r'[\\\s\x00-\x1f]|^//').hasMatch(s) &&
    RegExp(r'^([/?#{]|(?![a-zA-Z]+([/?#]|$))[\p{L}\p{N}_,=+!~-]+([/?#]|$))', unicode: true).hasMatch(s);

/// Обложка из чужой копии: прямой адрес картинки отбрасываем, источник найдёт её сам.
String? safeExtCover(String? cover) {
  final u = Uri.tryParse(cover ?? '');
  if (u == null || !u.isScheme('ext')) return cover;
  final card = u.queryParameters['u'] ?? '';
  return safeExtUrl(card) ? extCover(u.host, card, null) : null;
}

({String source, String url})? parseExtChapter(String id) {
  final m = RegExp(r'^ext:(\d{1,20}):(.+)$', dotAll: true).firstMatch(id);
  return m == null ? null : (source: m[1]!, url: m[2]!);
}

/// Связывает расширения с библиотекой: карточки, главы, обложки, обновления и состояние источников.
class ExtensionsRepository extends ChangeNotifier {
  ExtensionsRepository(this.db, this._works, this.engine, {this.own, this.fetch});

  /// Скачивает файл списка: из него узнаём языки сайтов.
  final Future<List<int>> Function(String url)? fetch;

  /// Язык, на котором человек читает.
  final String Function()? own;
  final AppDatabase db;
  final WorksRepository _works;
  final ExtensionEngine engine;

  /// Подключённые источники. Помним их в базе: движок ради списка не запускается.
  List<ExtSource> sources = const [];

  /// Почему источник не ответил в последний раз.
  final problems = <String, Object>{};

  /// То же словами: на нынешнем языке и с учётом «Доступа».
  String? problem(String source) => switch (problems[source]) {
    null => null,
    final AppError e when e.code.isNotEmpty => extError(e.code, e.detail).message,
    final e => errorText(e),
  };

  /// Источники, которые в этом запуске уже показали свой список.
  final working = <String>{};

  /// Подключён и сразу проверен: человек видит, читается ли сайт, до того как начнёт выбирать.
  Future<void> probe(String source) async {
    try {
      final r = await list(source, ExtList.popular).timeout(const Duration(seconds: 45));
      if (r.items.isNotEmpty) {
        working.add(source);
      } else {
        problems[source] = extError('blank', '');
      }
    } on TimeoutException {
      problems[source] = extError('slow', '');
    } catch (_) {
      // Причина уже в [problems].
    }
    notifyListeners();
  }

  bool _loaded = false;

  Future<List<ExtSource>> load() async {
    if (!_loaded) {
      final raw = await db.syncValue('ext_sources');
      sources = raw == null
          ? const []
          : [for (final j in jsonDecode(raw) as List) ExtSource.of((j as Map).cast())];
      _loaded = true;
      notifyListeners();
    }
    return sources;
  }

  ExtSource? source(String id) => sources.where((s) => s.id == id).firstOrNull;

  /// Отключённые в этом запуске: возврат пропавших сайтов мог идти в тот же миг.
  final _dropped = <String>{};

  /// Подключённые сайты, которых сейчас нет в движке, остаются на экране: молча убирать чужой выбор нельзя.
  Future<void> _remember() async {
    final now = await engine.sources(), pkgs = {for (final s in now) s.pkg};
    await _keep([
      for (final s in now)
        if (!_dropped.contains(s.pkg)) s,
      for (final s in sources)
        if (s.pkg.isNotEmpty && !_dropped.contains(s.pkg) && !pkgs.contains(s.pkg)) s,
    ]);
  }

  /// Из какого списка поставлен сайт. Другой список с тем же именем не должен подменить его при обновлении.
  Future<Map<String, String>> _origins() async =>
      ((jsonDecode(await db.syncValue('ext_origins') ?? '{}')) as Map).cast();

  Future<void> _install(Ext x, {bool chosen = false}) async {
    final from = await _origins(), was = from[x.pkg];
    if (!chosen && was != null && was != x.repo) throw extError('signature', x.repo);
    if (neverOffered(x.pkg, x.name, sites[x.pkg]?.home ?? '')) throw extError('gone', x.pkg);
    await engine.install(x.pkg);
    if (was == x.repo || x.repo.isEmpty) return;
    await db.setSyncValue('ext_origins', jsonEncode({...await _origins(), x.pkg: x.repo}));
  }

  Future<void> _keep(List<ExtSource> l) async {
    sources = l;
    _loaded = true;
    await db.setSyncValue('ext_sources', jsonEncode([for (final s in sources) s.toJson()]));
    notifyListeners();
  }

  // ---------- Репозитории и расширения ----------

  /// Адрес из ссылки, QR-кода или буфера: https, `tachiyomi://add-repo?url=…` и `mihon://extension-store?url=…`.
  static String? repoAddress(String text) {
    var u = Uri.tryParse(text.trim());
    if (u != null && {'tachiyomi', 'mihon'}.contains(u.scheme)) {
      u = Uri.tryParse(u.queryParameters['url'] ?? '');
    }
    if (u == null || u.host.isEmpty || u.userInfo.isNotEmpty) return null;
    final own = {'127.0.0.1', 'localhost'}.contains(u.host);
    if (!u.isScheme('https') && !(own && u.isScheme('http'))) return null;
    return '$u';
  }

  /// Добавляет репозиторий и сразу получает список его расширений.
  Future<ExtRepo> addRepo(String text) async {
    final url = repoAddress(text);
    if (url == null) {
      throw AppError(tr('Это не адрес репозитория. Нужна ссылка, которая начинается с https://'));
    }
    final ExtRepo r;
    try {
      r = await engine.addRepo(url);
    } on AppError {
      rethrow;
    } catch (_) {
      throw AppError(tr('По этой ссылке нет репозитория расширений.'));
    }
    await engine.extensions(refresh: true);
    return r;
  }

  /// Подключает готовый список один раз. Убрали его — сам он не вернётся.
  /// Ставит программу для чтения. Она бывает новой при старых данных: после переноса копии или удаления её папки.
  /// Тогда возвращаем и список, и сайты, которые человек уже подключал.
  Future<void> prepare(void Function(double part) progress) async {
    await engine.prepare(progress);
    final had = {
      for (final s in await load())
        if (s.pkg.isNotEmpty) s.pkg,
    };
    if ((await engine.repos()).isNotEmpty) return;
    await ensureDefault(again: true);
    final all = {for (final x in await engine.extensions()) x.pkg: x};
    for (final pkg in had) {
      try {
        if (all[pkg] case final x?) await _install(x);
      } catch (_) {
        // Сайта в списке больше нет: остальные важнее.
      }
    }
    if (had.isNotEmpty) await _remember();
  }

  /// Убранный человеком список сам не возвращается; [again] — он попросил об этом.
  Future<void> ensureDefault({bool again = false}) async {
    if (!again && await db.syncValue('ext_default') != null) return;
    final ExtRepo r;
    try {
      r = await addRepo(defaultRepo);
    } on AppError catch (e) {
      if (e.code != 'net' && !e.code.startsWith('http')) rethrow;
      throw AppError(
        tr(
          'Список сайтов не загрузился: он лежит на GitHub, а тот не отвечает. Проверьте интернет или VPN и нажмите «Обновить» вверху.',
        ),
        code: 'install',
        detail: e.detail,
      );
    }
    if (r.key.toLowerCase() != defaultRepoKey) {
      await engine.removeRepo(r.url);
      throw extError('signature', '');
    }
    await db.setSyncValue('ext_default', '1');
    await _listed();
  }

  /// Языки и адреса сайтов из готового списка.
  Map<String, SiteInfo> sites = const {};

  Future<void> _sites({required bool fresh}) async {
    if (sites.isEmpty) {
      final raw = await db.syncValue('ext_sites');
      if (raw != null) {
        sites = {
          for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
            e.key: (
              langs: ((e.value as List)[0] as List).cast<String>(),
              home: (e.value as List)[1] as String,
            ),
        };
      }
    }
    if (fetch == null || !fresh && sites.isNotEmpty) return;
    try {
      final got = readStoreIndex(await fetch!(defaultRepo));
      if (got.isEmpty) return;
      sites = got;
      await db.setSyncValue(
        'ext_sites',
        jsonEncode({
          for (final e in got.entries) e.key: [e.value.langs, e.value.home],
        }),
      );
    } catch (e) {
      // Без точных языков остаётся пометка самого расширения.
      debugPrint('языки сайтов: $e');
    }
  }

  /// На каких языках читается сайт.
  List<String> langsOf(Ext x) => sites[x.pkg]?.langs ?? [baseLang(x.lang)];

  Future<void> _listed() => db.setSyncValue('ext_listed', '${DateTime.now().millisecondsSinceEpoch}');

  /// Все предложенные и установленные расширения. Старше суток — список спрашиваем заново.
  Future<List<Ext>> offers() async => [
    for (final x in await _offers())
      if (x.installed || !neverOffered(x.pkg, x.name, sites[x.pkg]?.home ?? '')) x,
  ];

  Future<List<Ext>> _offers() async {
    final at = int.tryParse(await db.syncValue('ext_listed') ?? '') ?? 0;
    final old = DateTime.now().millisecondsSinceEpoch - at > const Duration(hours: 24).inMilliseconds;
    await _sites(fresh: old);
    if (old) {
      try {
        final l = await engine.extensions(refresh: true);
        await _listed();
        return l;
      } catch (_) {
        // Без сети остаётся прежний список.
      }
    }
    return engine.extensions();
  }

  Future<void> removeRepo(String url) async {
    await engine.removeRepo(url);
    await _remember();
  }

  Future<void> install(String pkg) async {
    _dropped.remove(pkg);
    final again = sources.any((s) => s.pkg == pkg);
    final x = (await engine.extensions()).where((x) => x.pkg == pkg).firstOrNull ?? Ext(pkg, pkg);
    try {
      await _install(x, chosen: !again);
    } on AppError catch (e) {
      if (e.code != 'net' && !e.code.startsWith('http')) rethrow;
      // GitHub часто обрывает первую попытку.
      await Future<void>.delayed(retryAfter);
      try {
        await _install(x, chosen: !again);
      } on AppError catch (e) {
        throw e.code == 'net' || e.code.startsWith('http') ? extError('install', e.detail) : e;
      }
    }
    // До того, как сайт появится на экране: иначе первая лента придёт со старыми названиями.
    if (!again) await _russianTitles(pkg);
    await _remember();
  }

  /// Русский сайт бывает настроен показывать названия по-английски. Приложение на русском — и названия на русском.
  /// Делается один раз, при подключении: дальше выбор за человеком.
  Future<void> _russianTitles(String pkg) async {
    if (isEn) return;
    final added = await engine.sources().catchError((_) => const <ExtSource>[]);
    for (final s in added.where((s) => s.pkg == pkg && s.lang == 'ru')) {
      try {
        for (final (i, p) in (await engine.prefs(s.id)).indexed) {
          final at = p.names.indexWhere((n) => RegExp('^рус', caseSensitive: false).hasMatch(n.trim()));
          if (p.type != 'list' || at < 0 || at >= p.values.length || p.value == p.values[at]) continue;
          if (!RegExp('язык|назван', caseSensitive: false).hasMatch(p.title)) continue;
          await engine.setPref(s.id, i, p.type, p.values[at]);
        }
      } catch (e) {
        // Сайт подключён и без этого: язык названий можно выбрать в его настройках.
        debugPrint('язык названий: $e');
      }
    }
  }

  @visibleForTesting
  static Duration retryAfter = const Duration(seconds: 2);

  Future<void> remove(String pkg) async {
    _dropped.add(pkg);
    await engine.remove(pkg);
    sources = [
      for (final s in sources)
        if (s.pkg != pkg) s,
    ];
    await _remember();
  }

  /// Раз в сутки обновляет списки и сами расширения. Ничего не подключено — движок не трогаем.
  Future<int> refresh({bool force = false}) async {
    if ((await load()).isEmpty || !await engine.ready()) return 0;
    final at = int.tryParse(await db.syncValue('ext_checked') ?? '') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - at < const Duration(hours: 24).inMilliseconds) return 0;
    var n = 0;
    for (final x in await engine.extensions(refresh: true)) {
      if (!x.installed || !x.update) continue;
      try {
        await _install(x);
        n++;
      } catch (_) {
        // Старая версия осталась на месте: попробуем в следующий раз.
      }
    }
    if (n > 0) await _remember();
    await db.setSyncValue('ext_checked', '$now');
    return n;
  }

  // ---------- Каталог источника ----------

  final _revived = <String>{};
  Future<void>? _revive;

  /// Возвращает сайты, которые человек подключал, а в движке их нет: сначала нужный, остальные — следом.
  Future<void> _reviveAll(String first) async {
    final here = {for (final s in await engine.sources()) s.pkg};
    final all = {
      for (final x in await engine.extensions(refresh: (await engine.repos()).isNotEmpty)) x.pkg: x,
    };
    Future<void> back(String pkg) async {
      // Пока ставили другие, человек мог этот отключить.
      if (!sources.any((s) => s.pkg == pkg)) return;
      final x = all[pkg];
      if (x == null) throw extError('gone', pkg);
      await _install(x);
      if (_dropped.contains(pkg)) await engine.remove(pkg);
    }

    if (!here.contains(first)) await back(first);
    await _remember();
    unawaited(
      () async {
        for (final pkg in {for (final s in sources) s.pkg}) {
          if (pkg.isEmpty || pkg == first || here.contains(pkg)) continue;
          await back(pkg).catchError((Object _) {});
        }
        await _remember();
      }().catchError((Object _) {}),
    );
  }

  /// Файла сайта нет на месте. Android говорит об этом сам, в Windows сверяемся со списком движка.
  Future<bool> _gone(AppError e, String source) async =>
      e.code == 'missing' || e.code == 'source' && !(await engine.sources()).any((s) => s.id == source);

  Future<T> _watch<T>(String source, Future<T> Function() f, {bool whole = false}) async {
    try {
      final T r;
      try {
        r = await f();
      } on AppError catch (e) {
        // Сайт подключён, а его файла нет: так бывает после переустановки. Возвращаем сами, один раз.
        final pkg = this.source(source)?.pkg ?? '';
        if (pkg.isEmpty ||
            _revived.contains(source) ||
            !await _gone(e, source).catchError((Object _) => false)) {
          rethrow;
        }
        _revived.add(source);
        try {
          await (_revive ??= _reviveAll(pkg).whenComplete(() => _revive = null));
        } on AppError catch (e) {
          // Не ответил GitHub, а не сайт. Попробуем и в следующий раз.
          if (e.code != 'net' && !e.code.startsWith('http')) rethrow;
          _revived.remove(source);
          throw extError('install', e.detail);
        }
        return await _watch(source, f, whole: whole);
      }
      if (problems.remove(source) != null) notifyListeners();
      return r;
    } catch (e) {
      // Закрытая или пустая манга — ещё не беда всего сайта.
      const single = {'login', 'paid', 'nopages', 'licensed', 'empty', 'http404', 'source'};
      if (!whole && e is AppError && single.contains(e.code)) rethrow;
      working.remove(source);
      final was = problem(source);
      problems[source] = e;
      if (was != problem(source)) notifyListeners();
      rethrow;
    }
  }

  /// [titles] нужны, когда мангу здесь ещё не открывали: на компьютере её сначала находят по названию.
  Future<ExtManga> details(String source, String url, {List<String> titles = const ['']}) =>
      _watch(source, () async {
        for (final (i, t) in titles.indexed) {
          try {
            return await engine.details(source, url, t);
          } on AppError catch (e) {
            if (e.code != 'http404' || i == titles.length - 1) rethrow;
          }
        }
        throw extError('http404', url);
      });

  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) async {
    final f = filters == null ? null : await _fresh(source, filters);
    final r = await _watch(
      source,
      () => engine.list(source, mode, page: page, query: query, filters: f),
      whole: true,
    );
    // Что запретно уже по названию или жанрам из списка, не попадает ни на один экран.
    return (
      items: [
        for (final m in r.items)
          if (!_never(m)) m,
      ],
      more: r.more,
    );
  }

  static bool _never(ExtManga m) => TagRules().hides(m.title, m.genres) == true;

  /// Выбор уходит на сайт по номерам пунктов, поэтому сначала сверяем его с тем, что есть на сайте сейчас.
  Future<List<ExtFilter>> _fresh(String source, List<ExtFilter> chosen) async {
    for (var i = 0; ; i++) {
      final r = carryFilters(chosen, await engine.filters(source));
      if (r.lost == 0) return r.list;
      if (i == 3) throw extError('filters', '');
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  /// Ищет во всех подключённых источниках. Результаты приходят по мере ответа, медленный сайт не держит остальные.
  /// Вместе с пустым списком приходит причина, если сайт не ответил.
  Stream<(ExtSource, List<ExtManga>, Object?)> searchAll(
    String query, {
    bool Function(ExtSource s)? where,
  }) async* {
    final queue = [
      for (final s in await load())
        if (where?.call(s) ?? true) s,
    ];
    final out = StreamController<(ExtSource, List<ExtManga>, Object?)>();
    Future<void> worker() async {
      while (queue.isNotEmpty && !out.isClosed) {
        final s = queue.removeAt(0);
        try {
          final r = await list(s.id, ExtList.search, query: query).timeout(const Duration(seconds: 40));
          final l = s.adult ? await TagMemory.decent(engine, r.items) : r.items;
          if (!out.isClosed) out.add((s, l, null));
        } catch (e) {
          if (!out.isClosed) out.add((s, const [], e));
        }
      }
    }

    unawaited(Future.wait([worker(), worker(), worker()]).then((_) => out.close()));
    try {
      yield* out.stream;
    } finally {
      queue.clear();
      unawaited(out.close());
    }
  }

  static const _states = {1: 'ongoing', 2: 'released', 4: 'released', 5: 'discontinued', 6: 'paused'};

  static String _kind(List<String> genres) {
    final g = genres.join(' ').toLowerCase();
    if (g.contains('manhwa') || g.contains('манхва') || g.contains('webtoon')) return 'manhwa';
    if (g.contains('manhua') || g.contains('маньхуа')) return 'manhua';
    if (g.contains('comic') || g.contains('комикс')) return 'comic';
    return 'manga';
  }

  /// Открывает карточку источника как обычное произведение. Если такое уже есть, источник добавляется к нему.
  Future<int> open(ExtManga m) async {
    final key = 'ext:${m.source}';
    final known = await (db.select(
      db.workExternalIds,
    )..where((t) => t.source.equals(key) & t.externalId.equals(m.url))).getSingleOrNull();
    if (known != null) return known.workId;
    var d = m;
    try {
      d = await _watch(m.source, () => engine.details(m.source, m.url, m.title));
    } catch (_) {
      // Описание не пришло — карточка откроется с тем, что было в списке.
    }
    if (_never(m) || _never(d)) throw extError('never', '');
    final title = d.title.trim().isEmpty ? m.title : d.title;
    final same = await _same(title, key);
    if (same != null) {
      await link(same, d);
      return same;
    }
    final ru = hasCyrillic(title);
    final about = plotFirst(spaced(d.about));
    return _works.upsert(
      RemoteWork(
        source: key,
        externalId: m.url,
        title: title,
        titleRu: ru ? title : null,
        titleEn: ru ? null : title,
        kind: _kind(d.genres),
        status: _states[d.status],
        author: d.author,
        artist: d.artist,
        coverUrl: d.cover ?? m.cover,
        description: about != null && hasCyrillic(about) ? about : null,
        descriptionEn: about != null && !hasCyrillic(about) ? about : null,
        genres: [for (final g in d.genres.take(20)) (name: g, kind: 'tag', shikimoriId: null)],
      ),
    );
  }

  /// Произведение с точно таким же названием, ещё не связанное с этим источником. Двойники не угадываем.
  Future<int?> _same(String title, String key) async {
    final n = normalize(title);
    if (n.length < 3) return null;
    final ids = {
      for (final t in await (db.select(db.workTitles)..where((t) => t.norm.equals(n))).get()) t.workId,
    };
    if (ids.length != 1) return null;
    final w = await (db.select(db.works)..where((t) => t.id.equals(ids.single))).getSingle();
    if (w.kind == 'light_novel' || w.kind == 'novel') return null;
    final busy = await (db.select(
      db.workExternalIds,
    )..where((t) => t.workId.equals(w.id) & t.source.equals(key))).get();
    return busy.isEmpty ? w.id : null;
  }

  /// Читать это произведение из этого источника. Прежняя связь с тем же источником заменяется.
  Future<void> link(int workId, ExtManga m) => db.transaction(() async {
    if (_never(m)) throw extError('never', '');
    final key = 'ext:${m.source}';
    await (db.delete(db.workExternalIds)..where((t) => t.workId.equals(workId) & t.source.equals(key))).go();
    await db
        .into(db.workExternalIds)
        .insertOnConflictUpdate(
          WorkExternalIdsCompanion.insert(source: key, externalId: m.url, workId: workId),
        );
    await _works.addTitle(workId, m.title, lang: hasCyrillic(m.title) ? 'ru' : 'en');
  });

  Future<void> unlink(int workId, String source) => db.transaction(() async {
    final key = 'ext:$source';
    await (db.delete(db.workExternalIds)..where((t) => t.workId.equals(workId) & t.source.equals(key))).go();
    // Скачанное и начатое остаётся: это место чтения и файлы человека.
    final begun = {
      for (final p in await (db.select(db.chapterProgress)..where((t) => t.workId.equals(workId))).get())
        p.chapterId,
    };
    await (db.delete(db.chapters)..where(
          (t) =>
              t.workId.equals(workId) & t.source.equals(key) & t.localDir.isNull() & t.id.isIn(begun).not(),
        ))
        .go();
  });

  /// Источники произведения среди подключённых.
  Future<List<ExtSource>> linked(int workId) async {
    await load();
    return [
      for (final e in await (db.select(db.workExternalIds)..where((t) => t.workId.equals(workId))).get())
        if (e.source.startsWith('ext:')) ?source(e.source.substring(4)),
    ];
  }

  /// Начатое и отложенное на полку из подключённых сайтов: последнее — первым.
  Stream<List<(Work, String)>> watchReading() => db
      .customSelect(
        "SELECT w.*, e.source AS ext_source, "
        "(SELECT MAX(p.updated_at) FROM chapter_progress p WHERE p.work_id = w.id AND p.chapter_id LIKE e.source || ':%') AS read_at "
        "FROM work_external_ids e JOIN works w ON w.id = e.work_id LEFT JOIN library_entries l ON l.work_id = w.id "
        "WHERE e.source LIKE 'ext:%' AND (read_at IS NOT NULL OR l.work_id IS NOT NULL) "
        "ORDER BY COALESCE(read_at, l.updated_at) DESC LIMIT 60",
        readsFrom: {db.works, db.workExternalIds, db.libraryEntries, db.chapterProgress},
      )
      .watch()
      .map((rows) {
        final seen = <int>{};
        return [
          for (final r in rows)
            if (seen.add(r.read<int>('id')))
              (db.works.map(r.data), r.read<String>('ext_source').substring(4)),
        ];
      });

  /// Манга с подключённых сайтов, у которой есть скачанные главы: она читается без интернета.
  Stream<List<(Work, String, int)>> watchSaved() => db
      .customSelect(
        "SELECT w.*, c.source AS ext_source, COUNT(*) AS saved FROM chapters c JOIN works w ON w.id = c.work_id "
        "WHERE c.local_dir IS NOT NULL AND c.source LIKE 'ext:%' GROUP BY w.id, c.source ORDER BY MAX(c.rowid) DESC LIMIT 200",
        readsFrom: {db.works, db.chapters},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            (db.works.map(r.data), r.read<String>('ext_source').substring(4), r.read<int>('saved')),
        ],
      );

  // ---------- Главы ----------

  /// Язык источника подходит к языку глав. «Все языки» и так отдают то, что человек выбрал в самом источнике.
  static bool speaks(ExtSource s, String language) =>
      s.lang == 'all' || s.lang.toLowerCase().split('-').first == language;

  /// Главы связанных источников. Пустой список — связей нет; исключение — ни один источник не ответил.
  Future<Map<String, List<ChaptersCompanion>>> chapters(
    Work w,
    Map<String, String> externalIds,
    String language,
  ) async {
    if (!externalIds.keys.any((k) => k.startsWith('ext:'))) return const {};
    await load();
    final out = <String, List<ChaptersCompanion>>{};
    Object? failed;
    for (final e in externalIds.entries.where((e) => e.key.startsWith('ext:'))) {
      final s = source(e.key.substring(4));
      if (s == null || !speaks(s, language)) continue;
      // Язык таких глав неизвестен. Человек выбрал его в самом источнике, поэтому это его язык чтения, а не запасной.
      if (s.lang == 'all' && language != (own?.call() ?? language)) continue;
      try {
        final l = await _watch(s.id, () => engine.chapters(s.id, e.value, w.title));
        final seen = <String>{};
        out[e.key] = [
          for (final c in l)
            if (seen.add(c.url)) _row(w.id, s, c, language),
        ];
      } catch (x) {
        failed = x;
      }
    }
    if (out.isEmpty && failed != null) throw failed;
    return out;
  }

  /// На каком языке хранятся главы этого источника.
  String languageOf(ExtSource s) =>
      s.lang == 'all' ? own?.call() ?? 'ru' : s.lang.toLowerCase().split('-').first;

  /// Главы одного источника: для «Читать», где чужие сайты ни при чём.
  Future<List<ChaptersCompanion>> chaptersFrom(Work w, ExtSource s, String url) async {
    final l = await _watch(s.id, () => engine.chapters(s.id, url, w.title)), seen = <String>{};
    return [
      for (final c in l)
        if (seen.add(c.url)) _row(w.id, s, c, languageOf(s)),
    ];
  }

  static ChaptersCompanion _row(int workId, ExtSource s, ExtChapter c, String language) {
    final n = c.number >= 0 ? c.number : chapterNumber(c.name);
    final team = c.team?.trim() ?? '';
    // «Глава 12» повторять после номера незачем: остаётся только собственное название.
    final title = c.name
        .replaceFirst(
          RegExp(
            r'^\s*(\d+\s*[.\-–]\s*(?=глава|гл\.|chapter|ch\.))?((том|vol\.?|volume)\s*\d+\s*)?[-–:.]?\s*(глава|гл\.?|chapter|ch\.?|ep\.?|episode)\s*[\d.,]+\s*[-–:.]?\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    return ChaptersCompanion.insert(
      id: 'ext:${s.id}:${c.url}',
      workId: workId,
      source: 'ext:${s.id}',
      language: language,
      number: Value(n == null ? null : (n == n.roundToDouble() ? '${n.toInt()}' : '$n')),
      sort: Value(n ?? 0),
      title: Value(title.isEmpty ? null : title),
      team: Value(team.isEmpty ? s.name : '$team · ${s.name}'),
      publishedAt: Value(c.at),
    );
  }

  /// Номер из названия, если источник его не назвал.
  static double? chapterNumber(String name) {
    final m =
        RegExp(
          r'(?:глава|гл\.?|chapter|ch\.?|ep\.?|episode|#|№)\s*(\d+(?:[.,]\d+)?)',
          caseSensitive: false,
        ).firstMatch(name) ??
        RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(name);
    return m == null ? null : double.tryParse(m[1]!.replaceAll(',', '.'));
  }

  /// У произведения нет глав: ищем его в подключённых источниках сами. Берём только точное совпадение названия.
  Future<bool> match(Work w, List<String> titles, String language) async {
    if ((await load()).isEmpty || !await engine.ready()) return false;
    final key = 'ext_match:${w.id}:$language', mark = sources.map((s) => s.id).join(',');
    final was = (await db.syncValue(key) ?? '').split('|'), now = DateTime.now().millisecondsSinceEpoch;
    // Неудачу помним неделю, но новый источник проверяем сразу.
    if (was.length == 2 && was[1] == mark && now - (int.tryParse(was[0]) ?? 0) < 7 * 86400000) return false;
    final norms = {for (final t in titles) normalize(t)};
    final ask = titles.where((t) => hasCyrillic(t) == (language == 'ru')).firstOrNull ?? w.title;
    var tried = 0;
    await for (final (_, items, _) in searchAll(
      ask,
      where: (s) => !s.adult && !s.mixed && speaks(s, language) && tried++ < 6,
    )) {
      final hit = items.where((m) => norms.contains(normalize(m.title))).firstOrNull;
      if (hit != null) {
        await link(w.id, hit);
        return true;
      }
    }
    await db.setSyncValue(key, '$now|$mark');
    return false;
  }

  Future<List<String>> pages(String chapterId) async {
    final c = parseExtChapter(chapterId);
    if (c == null) throw extError('missing', chapterId);
    await load();
    if (source(c.source) == null) throw extError('missing', chapterId);
    final row = await (db.select(db.chapters)..where((t) => t.id.equals(chapterId))).getSingle();
    final w = await (db.select(db.works)..where((t) => t.id.equals(row.workId))).getSingle();
    final e = await (db.select(
      db.workExternalIds,
    )..where((t) => t.workId.equals(w.id) & t.source.equals('ext:${c.source}'))).getSingleOrNull();
    // О платной главе говорит значок в названии. MangaLib и соседи отдают такие без страниц.
    final name = row.title ?? row.number ?? '', pkg = source(c.source)?.pkg ?? '';
    final paid = paidMark.hasMatch(name) || RegExp(r'\.ru\.(manga|yaoi|hentai)lib$').hasMatch(pkg);
    return _watch(c.source, () async {
      final l = await engine.pages(c.source, (
        url: c.url,
        name: name,
        work: e?.externalId ?? '',
        title: w.title,
      ));
      // Пустая читалка ничего не объяснит.
      return l.isEmpty ? throw extError('nopages', '') : l;
    }).onError<AppError>((e, _) => throw paid && e.code == 'nopages' ? extError('paid', e.detail) : e);
  }

  /// Картинка источника: страница или обложка.
  Future<Uint8List> image(String address) => engine.image(address);

  @override
  void dispose() {
    unawaited(engine.close());
    super.dispose();
  }
}

/// Обложка чужого источника на устройстве, где его нет, — не ошибка: вместо неё название.
bool isExtImage(String? url) => url?.startsWith('ext://') ?? false;

String coverOf(String source, String url) => extCover(source, url, null);
