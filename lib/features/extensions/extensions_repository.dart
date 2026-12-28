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

/// Устройства, где расширения вообще возможны.
bool get extensionsPossible => Platform.isAndroid || Platform.isWindows;

/// Глава источника: `ext:<номер источника>:<адрес главы>`. Одинакова на Android и Windows.
({String source, String url})? parseExtChapter(String id) {
  final m = RegExp(r'^ext:(\d{1,20}):(.+)$', dotAll: true).firstMatch(id);
  return m == null ? null : (source: m[1]!, url: m[2]!);
}

/// Связывает расширения с библиотекой: карточки, главы, обложки, обновления и состояние источников.
class ExtensionsRepository extends ChangeNotifier {
  ExtensionsRepository(this.db, this._works, this.engine);
  final AppDatabase db;
  final WorksRepository _works;
  final ExtensionEngine engine;

  /// Подключённые источники. Помним их в базе: движок ради списка не запускается.
  List<ExtSource> sources = const [];

  /// Почему источник не ответил в последний раз.
  final problems = <String, String>{};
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

  Future<void> _remember() async {
    sources = await engine.sources();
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

  Future<void> removeRepo(String url) async {
    await engine.removeRepo(url);
    await _remember();
  }

  Future<void> install(String pkg) async {
    await engine.install(pkg);
    await _remember();
  }

  Future<void> remove(String pkg) async {
    await engine.remove(pkg);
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
        await engine.install(x.pkg);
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

  Future<T> _watch<T>(String source, Future<T> Function() f) async {
    try {
      final r = await f();
      if (problems.remove(source) != null) notifyListeners();
      return r;
    } catch (e) {
      final text = errorText(e);
      if (problems[source] != text) {
        problems[source] = text;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<ExtManga> details(String source, String url) =>
      _watch(source, () => engine.details(source, url, ''));

  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) => _watch(source, () => engine.list(source, mode, page: page, query: query, filters: filters));

  /// Ищет во всех подключённых источниках. Результаты приходят по мере ответа, медленный сайт не держит остальные.
  Stream<(ExtSource, List<ExtManga>)> searchAll(String query, {bool Function(ExtSource s)? where}) async* {
    final queue = [
      for (final s in await load())
        if (where?.call(s) ?? true) s,
    ];
    final out = StreamController<(ExtSource, List<ExtManga>)>();
    Future<void> worker() async {
      while (queue.isNotEmpty && !out.isClosed) {
        final s = queue.removeAt(0);
        try {
          final r = await list(s.id, ExtList.search, query: query).timeout(const Duration(seconds: 40));
          if (!out.isClosed) out.add((s, r.items));
        } catch (_) {
          if (!out.isClosed) out.add((s, const []));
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
    final title = d.title.trim().isEmpty ? m.title : d.title;
    final same = await _same(title, key);
    if (same != null) {
      await link(same, d);
      return same;
    }
    final ru = hasCyrillic(title);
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
        description: d.about != null && hasCyrillic(d.about!) ? d.about : null,
        descriptionEn: d.about != null && !hasCyrillic(d.about!) ? d.about : null,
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
      if (s.lang == 'all') {
        // Язык таких глав неизвестен: он тот, на котором их запросили впервые, и второй запрос его не меняет.
        final had =
            await (db.select(db.chapters)
                  ..where((t) => t.workId.equals(w.id) & t.source.equals(e.key))
                  ..limit(1))
                .getSingleOrNull();
        if (had != null && had.language != language) continue;
      }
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

  static ChaptersCompanion _row(int workId, ExtSource s, ExtChapter c, String language) {
    final n = c.number >= 0 ? c.number : chapterNumber(c.name);
    final team = c.team?.trim() ?? '';
    // «Глава 12» повторять после номера незачем: остаётся только собственное название.
    final title = c.name
        .replaceFirst(
          RegExp(
            r'^\s*((том|vol\.?|volume)\s*\d+\s*)?[-–:.]?\s*(глава|гл\.?|chapter|ch\.?|ep\.?|episode)\s*[\d.,]+\s*[-–:.]?\s*',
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
    await for (final (_, items) in searchAll(
      ask,
      where: (s) => !s.adult && speaks(s, language) && tried++ < 6,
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
    return _watch(
      c.source,
      () => engine.pages(c.source, (
        url: c.url,
        name: row.title ?? row.number ?? '',
        work: e?.externalId ?? '',
        title: w.title,
      )),
    );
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
