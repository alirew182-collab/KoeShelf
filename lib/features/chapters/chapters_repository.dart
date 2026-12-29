import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';
import 'dart:math' show min;

import 'package:crypto/crypto.dart' show sha1;
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;

import '../../core/app_dir.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import '../catalog/mangadex_api.dart';
import '../catalog/works_repository.dart';
import '../extensions/engine.dart' show extError;
import '../extensions/extensions_repository.dart';
import '../reader/book.dart';
import '../reader/languages.dart';

/// Страница главы: файл на устройстве или адрес картинки.
class PageRef {
  const PageRef(this.uri, {this.file = false});
  final String uri;
  final bool file;
}

/// Источник глав, которые разрешено читать внутри приложения. Новый источник — новая реализация.
abstract interface class ChapterSource {
  String get id;
  String get name;
  String get home;

  /// Языки перевода, которые отдаёт источник.
  Set<String> get languages;
  bool get offline;

  /// Условия источника, которые видит читатель.
  String get terms;

  Future<String?> find(Work w, Map<String, String> externalIds, List<String> titles);
  Future<List<ChaptersCompanion>> chapters(int workId, String sourceId, String language);
  Future<List<String>> pages(String chapterId, {bool saver = false});
}

/// MangaDex: официальный открытый API. Условия: указывать MangaDex и команду перевода, без рекламы и платы.
class MangaDexChapters implements ChapterSource {
  MangaDexChapters(this._api);
  final MangaDexApi _api;
  @override
  String get id => 'mdx';
  @override
  String get name => 'MangaDex';
  @override
  String get home => 'https://mangadex.org';
  @override
  Set<String> get languages => const {'ru', 'en', 'ja', 'ko', 'uk', 'es', 'fr', 'de', 'pt-br', 'it', 'pl'};
  @override
  bool get offline => true;
  @override
  String get terms => tr('Переводы сделали команды с MangaDex. Чтение бесплатное, без рекламы.');

  @override
  Future<String?> find(Work w, Map<String, String> externalIds, List<String> titles) async {
    if (externalIds['mangadex'] case final String known) return known;
    final mal = externalIds['mal'] ?? externalIds['shikimori'];
    final names = {for (final t in titles) normalize(t)};
    for (final q in {?w.titleEn, w.title}.take(2)) {
      final found = await _api.search(q, limit: 10);
      for (final r in found) {
        if (mal != null && r.malId == mal) return r.externalId;
      }
      // Без общего номера MyAnimeList верим только точному названию и тому же виду: иначе это другое произведение.
      for (final r in found) {
        if (r.malId != null && mal != null) continue;
        final same = {r.title, ?r.titleEn, ?r.titleRu, ...r.synonyms}.map(normalize).any(names.contains);
        if (same && r.kind == w.kind) return r.externalId;
      }
    }
    return null;
  }

  @override
  Future<List<ChaptersCompanion>> chapters(int workId, String sourceId, String language) async => [
    for (final c in await _api.feed(sourceId, language))
      if (c.pages > 0 || c.externalUrl != null) row(c, workId, language),
  ];

  ChaptersCompanion row(MdxChapter c, int workId, String language) => ChaptersCompanion.insert(
    id: '$id:${c.id}',
    workId: workId,
    source: id,
    language: language,
    number: Value(c.number),
    sort: Value(double.tryParse(c.number ?? '') ?? 0),
    volume: Value(c.volume),
    title: Value(c.title),
    team: Value(c.team),
    pages: Value(c.pages),
    externalUrl: Value(c.externalUrl),
    publishedAt: Value(c.publishedAt),
  );

  @override
  Future<List<String>> pages(String chapterId, {bool saver = false}) =>
      _api.pages(chapterId.substring(id.length + 1), saver: saver);
}

/// Главы подключённых источников: сами связи с произведением ведёт [ExtensionsRepository].
class ExtChapters implements ChapterSource {
  ExtChapters(this._ext);
  final ExtensionsRepository _ext;
  @override
  String get id => 'ext';
  @override
  String get name => tr('Подключённые сайты');
  @override
  String get home => '';
  @override
  Set<String> get languages => const {};
  @override
  bool get offline => true;
  @override
  String get terms => tr('Часть глав — с сайтов, которые подключили вы. За содержимое отвечает сам сайт.');
  @override
  Future<String?> find(Work w, Map<String, String> externalIds, List<String> titles) async => null;
  @override
  Future<List<ChaptersCompanion>> chapters(int workId, String sourceId, String language) async => const [];
  @override
  Future<List<String>> pages(String chapterId, {bool saver = false}) => _ext.pages(chapterId);
}

typedef NewChapters = ({int workId, String title, int count, String last});

class ChaptersRepository {
  ChaptersRepository(this.db, this._works, this._dio, this._mdx, {this.online, this.ext})
    : sources = [MangaDexChapters(_mdx), if (ext != null) ExtChapters(ext)];

  /// Источники, подключённые человеком; null — на этом устройстве расширений нет.
  final ExtensionsRepository? ext;
  final MangaDexApi _mdx;

  /// Можно ли сейчас скачивать: сеть есть и настройка «только по Wi-Fi» не мешает.
  final Future<bool> Function()? online;
  final AppDatabase db;
  final WorksRepository _works;
  final Dio _dio;
  final List<ChapterSource> sources;

  ChapterSource sourceOf(String chapterId) => sources.firstWhere((s) => chapterId.startsWith('${s.id}:'));

  Stream<List<Chapter>> watchSite(int workId, String site) =>
      (db.select(db.chapters)
            ..where((t) => t.workId.equals(workId) & t.source.equals('ext:$site'))
            ..orderBy([
              (t) => OrderingTerm(expression: t.sort),
              (t) => OrderingTerm(expression: t.publishedAt),
            ]))
          .watch();

  Stream<List<Chapter>> watch(int workId, String language) =>
      (db.select(db.chapters)
            ..where((t) => t.workId.equals(workId) & t.language.equals(language))
            ..orderBy([
              (t) => OrderingTerm(expression: t.sort),
              (t) => OrderingTerm(expression: t.publishedAt),
            ]))
          .watch();

  Stream<Map<String, ChapterProgressData>> watchProgress(int workId) => (db.select(
    db.chapterProgress,
  )..where((t) => t.workId.equals(workId))).watch().map((l) => {for (final x in l) x.chapterId: x});

  /// Загружает список глав. Возвращает число глав; null — источники этого произведения не знают.
  Future<int?> sync(int workId, String language, {bool force = false}) async {
    final key = 'chapters:$workId:$language';
    final at = int.tryParse(await db.syncValue(key) ?? '') ?? 0;
    if (!force && DateTime.now().millisecondsSinceEpoch - at < const Duration(hours: 6).inMilliseconds) {
      return (db.selectOnly(db.chapters)
            ..addColumns([db.chapters.id.count()])
            ..where(db.chapters.workId.equals(workId) & db.chapters.language.equals(language)))
          .map((r) => r.read(db.chapters.id.count()) ?? 0)
          .getSingle();
    }
    final w = await (db.select(db.works)..where((t) => t.id.equals(workId))).getSingleOrNull();
    if (w == null || w.kind == 'light_novel' || w.kind == 'novel') return null;
    final ext = {
      for (final e in await (db.select(db.workExternalIds)..where((t) => t.workId.equals(workId))).get())
        e.source: e.externalId,
    };
    final titles = [
      for (final t in await (db.select(db.workTitles)..where((t) => t.workId.equals(workId))).get()) t.value,
    ];
    int? total;
    Object? failed;
    for (final s in sources) {
      if (!s.languages.contains(language)) continue;
      final List<ChaptersCompanion> list;
      try {
        final id = await s.find(w, ext, titles);
        if (id == null) continue;
        await db
            .into(db.workExternalIds)
            .insert(
              WorkExternalIdsCompanion.insert(source: 'mangadex', externalId: id, workId: workId),
              mode: InsertMode.insertOrIgnore,
            );
        list = await s.chapters(workId, id, language);
      } catch (e) {
        failed = e;
        continue;
      }
      total = (total ?? 0) + list.length;
      await _store(workId, language, s.id, list);
    }
    // Один сломанный сайт не прячет главы остальных.
    final own = this.ext;
    if (own != null) {
      try {
        if (failed == null && (total ?? 0) == 0 && !ext.keys.any((k) => k.startsWith('ext:'))) {
          if (await own.match(w, [w.title, ...titles], language)) {
            for (final e in await (db.select(
              db.workExternalIds,
            )..where((t) => t.workId.equals(workId))).get()) {
              ext[e.source] = e.externalId;
            }
          }
        }
        for (final e in (await own.chapters(w, ext, language)).entries) {
          total = (total ?? 0) + e.value.length;
          await _store(workId, language, e.key, e.value);
        }
      } catch (e) {
        failed ??= e;
      }
    }
    if (failed != null) {
      if (total == null) throw failed;
      // Часть источников не ответила: показываем что есть и спросим их снова в следующий раз.
      return total;
    }
    await db.setSyncValue(key, '${DateTime.now().millisecondsSinceEpoch}');
    return total;
  }

  /// Обновляет главы только одного подключённого источника.
  Future<void> syncSource(int workId, String source) async {
    final own = ext;
    if (own == null) return;
    await own.load();
    final s = own.source(source), key = 'ext:$source';
    if (s == null) throw extError('missing', '');
    final w = await (db.select(db.works)..where((t) => t.id.equals(workId))).getSingle();
    final e = await (db.select(
      db.workExternalIds,
    )..where((t) => t.workId.equals(workId) & t.source.equals(key))).getSingle();
    await _store(workId, own.languageOf(s), key, await own.chaptersFrom(w, s, e.externalId));
  }

  Future<void> _store(
    int workId,
    String language,
    String source,
    List<ChaptersCompanion> list,
  ) => db.transaction(() async {
    final fresh = {for (final c in list) c.id.value};
    final begun = {
      for (final p in await (db.select(db.chapterProgress)..where((t) => t.workId.equals(workId))).get())
        p.chapterId,
    };
    // Главу убрали с сайта: убираем и её, если она не скачана и не начата.
    for (final old in await (db.select(
      db.chapters,
    )..where((t) => t.workId.equals(workId) & t.language.equals(language) & t.source.equals(source))).get()) {
      if (!fresh.contains(old.id) && old.localDir == null && !begun.contains(old.id)) {
        await (db.delete(db.chapters)..where((t) => t.id.equals(old.id))).go();
      }
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.chapters, list));
  });

  /// Проверяет произведения, за которыми следят, и возвращает вышедшие главы. Первый список — не новость.
  /// [also] — второй язык: его главы читают с переводом.
  Future<List<NewChapters>> refreshFollowed(String language, {String? also}) async {
    final out = await _followed(language);
    final told = {for (final x in out) x.workId};
    if (also == null) return out;
    return [
      ...out,
      for (final x in await _followed(also, known: language))
        if (!told.contains(x.workId)) x,
    ];
  }

  /// Глава, которая уже есть на языке [known], — не новость.
  Future<List<NewChapters>> _followed(String language, {String? known}) async {
    final ids = [
      for (final s in await (db.select(db.subscriptions)..where((t) => t.kind.equals('work'))).get())
        ?int.tryParse(s.target),
    ];
    final now = DateTime.now().millisecondsSinceEpoch, out = <NewChapters>[];
    var asked = 0;
    for (final id in ids) {
      final at = int.tryParse(await db.syncValue('chapters:$id:$language') ?? '') ?? 0;
      if (now - at < const Duration(hours: 6).inMilliseconds) continue;
      // За один раз не больше двадцати: MangaDex ограничивает частоту запросов.
      if (++asked > 20) break;
      final before = {
        for (final c in await (db.select(
          db.chapters,
        )..where((t) => t.workId.equals(id) & t.language.isIn([language, ?known]))).get())
          c.number ?? c.id,
      };
      try {
        await sync(id, language, force: true);
      } on Exception catch (e) {
        // Нет сети или просят подождать — остальное в следующий раз. Одно удалённое произведение не помеха.
        if (_offline(e) || e is DioException && e.response?.statusCode == 429) break;
        continue;
      }
      if (at == 0) continue;
      final list =
          await (db.select(db.chapters)
                ..where((t) => t.workId.equals(id) & t.language.equals(language))
                ..orderBy([(t) => OrderingTerm.desc(t.sort)]))
              .get();
      final fresh = {
        for (final c in list)
          if (!before.contains(c.number ?? c.id)) c.number ?? tr('ваншот'),
      };
      if (fresh.isEmpty) continue;
      final w = await (db.select(db.works)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (w != null) out.add((workId: id, title: w.name, count: fresh.length, last: fresh.first));
    }
    return out;
  }

  /// Описание и названия на английском: Shikimori их не хранит.
  Future<void> fillEnglish(int workId) async {
    final w = await (db.select(db.works)..where((t) => t.id.equals(workId))).getSingleOrNull();
    if (w == null || w.descriptionEn != null || await db.syncValue('en:$workId') != null) return;
    final d = await _works.englishDescription(w);
    if (d != null) {
      await (db.update(
        db.works,
      )..where((t) => t.id.equals(workId))).write(WorksCompanion(descriptionEn: Value(d)));
    }
    await db.setSyncValue('en:$workId', '1');
  }

  /// Книга для читалки: со скачанной копии или из сети.
  Future<ImageBook> open(Chapter c, {bool saver = false}) async {
    final l = await pages(c, saver: saver);
    if (l.first.file) return ImageBook.open(c.localDir!, 'folder');
    return NetBook(
      [for (final p in l) p.uri],
      _page,
      () async => [for (final u in await sourceOf(c.id).pages(c.id, saver: saver)) u],
    );
  }

  Future<Uint8List> _page(String url) async {
    if (isExtImage(url)) return ext!.image(url);
    final at = Stopwatch()..start();
    try {
      final r = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final b = Uint8List.fromList(r.data!);
      unawaited(
        _mdx.report(
          url,
          ok: true,
          cached: (r.headers.value('x-cache') ?? '').startsWith('HIT'),
          bytes: b.length,
          ms: at.elapsedMilliseconds,
        ),
      );
      return b;
    } catch (_) {
      unawaited(_mdx.report(url, ok: false, ms: at.elapsedMilliseconds));
      rethrow;
    }
  }

  Future<List<PageRef>> pages(Chapter c, {bool saver = false}) async {
    final local = c.localDir;
    if (local != null) {
      final d = Directory(local);
      final files = d.existsSync()
          ? (d.listSync().whereType<File>().where((f) => !f.path.endsWith('.part')).toList()
              ..sort((a, b) => a.path.compareTo(b.path)))
          : const <File>[];
      if (files.length >= c.pages && files.isNotEmpty) {
        return [for (final f in files) PageRef(f.path, file: true)];
      }
    }
    final l = await sourceOf(c.id).pages(c.id, saver: saver);
    if (l.isEmpty) throw AppError(tr('В этой главе нет страниц.'));
    return [for (final u in l) PageRef(u)];
  }

  /// Глава, которую открыл ведущий комнаты: если её нет в каталоге, добавляет вместе с произведением.
  /// Описание главы источника для комнаты: по нему другой участник найдёт её в своём таком же источнике.
  Future<String> shared(Chapter c) async {
    final e = parseExtChapter(c.id);
    if (e == null) return c.id;
    final card = await (db.select(
      db.workExternalIds,
    )..where((t) => t.workId.equals(c.workId) & t.source.equals('ext:${e.source}'))).getSingleOrNull();
    final w = await (db.select(db.works)..where((t) => t.id.equals(c.workId))).getSingle();
    final names = <String>{w.title, ?w.titleRu, ?w.titleEn}..remove('');
    String link(List<String> titles) => Uri(
      scheme: 'ext',
      host: e.source,
      path: '/chapter',
      queryParameters: {
        'c': e.url,
        'm': card?.externalId ?? '',
        'l': c.language,
        'n': ext?.source(e.source)?.name ?? '',
        // У друга эту мангу ещё не открывали: по названию его приложение найдёт ту же карточку.
        if (titles.isNotEmpty) 't': titles,
      },
    ).toString();
    final full = link([for (final t in names.take(2)) _short(t)]);
    // Комната не принимает адреса длиннее 2048 знаков.
    return full.length <= 2048 ? full : link(const []);
  }

  static String _short(String t) => String.fromCharCodes(t.runes.take(80));

  /// Глава из комнаты. Возвращает её номер на этом устройстве.
  Future<String> adoptShared(String id) async {
    if (!id.startsWith('ext:')) {
      await adopt(id);
      return id;
    }
    final u = Uri.tryParse(id), q = u?.queryParameters ?? const <String, String>{};
    final own = ext, chapter = q['c'] ?? '', card = q['m'] ?? '', language = q['l'] ?? '';
    if (own == null ||
        u == null ||
        !RegExp(r'^\d{1,20}$').hasMatch(u.host) ||
        !safeExtUrl(chapter) ||
        !safeExtUrl(card)) {
      throw AppError(tr('Сайт этой главы приложению неизвестен.'));
    }
    await own.load();
    if (own.source(u.host) == null) {
      final name = (q['n'] ?? '').replaceAll(RegExp(r'[^\w\s.\-А-Яа-яЁё]'), '');
      throw AppError(
        tr(
          'Ведущий читает из источника «{0}», у вас его нет. Подключите такой же в «Читать» → «Подключить сайт».',
          [name.length > 40 ? name.substring(0, 40) : name],
        ),
      );
    }
    final key = 'ext:${u.host}:$chapter';
    Future<bool> have() async =>
        await (db.select(db.chapters)..where((t) => t.id.equals(key))).getSingleOrNull() != null;
    if (!await have()) {
      final workId = await own.open(
        await own.details(
          u.host,
          card,
          titles: switch ([...?u.queryParametersAll['t']?.take(2).map(_short)]) {
            [] => const [''],
            final l => l,
          },
        ),
      );
      await sync(workId, RegExp(r'^[a-z]{2}$').hasMatch(language) ? language : 'ru', force: true);
      if (!await have()) throw extError('http404', '');
    }
    return key;
  }

  Future<void> adopt(String chapterId) async {
    if (await (db.select(db.chapters)..where((t) => t.id.equals(chapterId))).getSingleOrNull() != null) {
      return;
    }
    if (parseExtChapter(chapterId) != null) throw extError('missing', '');
    final m = RegExp(r'^mdx:([0-9a-f-]{36})$').firstMatch(chapterId);
    if (m == null) throw AppError(tr('Сайт этой главы приложению неизвестен.'));
    final r = await _mdx.chapter(m[1]!);
    final known = await (db.select(
      db.workExternalIds,
    )..where((t) => t.source.equals('mangadex') & t.externalId.equals(r.work.externalId))).getSingleOrNull();
    final workId = known?.workId ?? await _works.upsert(r.work);
    await db
        .into(db.chapters)
        .insertOnConflictUpdate((sources.first as MangaDexChapters).row(r.chapter, workId, r.language));
  }

  /// Соседние главы того же языка. Из нескольких переводов одной главы берётся та же команда.
  /// [own] — язык читателя: тогда глав, которых на нём нет, не хватать не будет, они идут с переводом.
  /// [alone] — только главы того же источника.
  Future<({Chapter? prev, Chapter? next})> around(Chapter c, {String? own, bool alone = false}) async {
    Future<List<Chapter>> of(String language) =>
        (db.select(db.chapters)
              ..where(
                (t) =>
                    t.workId.equals(c.workId) &
                    t.language.equals(language) &
                    (alone ? t.source.equals(c.source) : const Constant(true)),
              )
              ..orderBy([(t) => OrderingTerm(expression: t.sort)]))
            .get();
    final other = own == null ? null : otherLanguage(own);
    final all = own != null && (c.language == own || c.language == other)
        ? withTranslated(await of(own), await of(other!))
        : await of(c.language);
    Chapter? pick(Iterable<Chapter> l, double n) {
      final same = l.where((x) => x.sort == n && x.externalUrl == null);
      return same.where((x) => x.team == c.team).firstOrNull ?? same.firstOrNull;
    }

    final readable = all.where((x) => x.externalUrl == null);
    final after = readable.where((x) => x.sort > c.sort).map((x) => x.sort).firstOrNull;
    final before = readable.where((x) => x.sort < c.sort).map((x) => x.sort).lastOrNull;
    return (prev: before == null ? null : pick(all, before), next: after == null ? null : pick(all, after));
  }

  /// [counted] — человек читал сам, а не поставил отметку: только такое идёт в статистику по дням.
  Future<void> saveProgress(Chapter c, int page, double part, int count, {bool counted = true}) async {
    // Глава прочитана, когда человек дошёл до последней страницы. Вернулся назад — отметка остаётся.
    final old = await (db.select(
      db.chapterProgress,
    )..where((t) => t.chapterId.equals(c.id))).getSingleOrNull();
    final done = (old?.finished ?? false) || count > 0 && page >= count - 1;
    await db
        .into(db.chapterProgress)
        .insertOnConflictUpdate(
          ChapterProgressCompanion.insert(
            chapterId: c.id,
            workId: c.workId,
            page: page,
            part: Value(part),
            pageCount: count,
            finished: Value(done),
            updatedAt: Value(DateTime.now()),
          ),
        );
    if (done && counted && !(old?.finished ?? false)) {
      final key = readDay(DateTime.now());
      await db.setSyncValue(key, '${(int.tryParse(await db.syncValue(key) ?? '') ?? 0) + 1}');
    }
    if (done) {
      await db.customUpdate(
        'UPDATE library_entries SET chapter_read = MAX(COALESCE(chapter_read, 0), ?), updated_at = ? WHERE work_id = ?',
        variables: [
          Variable.withReal(c.sort),
          Variable.withDateTime(DateTime.now()),
          Variable.withInt(c.workId),
        ],
        updates: {db.libraryEntries},
      );
    }
  }

  /// Под этим ключом — сколько глав дочитано за день.
  static String readDay(DateTime d) =>
      'read_day:${DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10)}';

  /// Начал читать — произведение встаёт на полку. Только один раз: убранное человеком не возвращается.
  Future<bool> shelve(int workId) => db.transaction(() async {
    final key = 'shelved:$workId';
    if (await db.syncValue(key) != null) return false;
    await db.setSyncValue(key, '1');
    if (await (db.select(db.libraryEntries)..where((t) => t.workId.equals(workId))).getSingleOrNull() !=
        null) {
      return false;
    }
    await db
        .into(db.libraryEntries)
        .insert(LibraryEntriesCompanion.insert(workId: Value(workId), status: const Value('reading')));
    return true;
  });

  /// Отмечает главы прочитанными. Возвращает отмену: начатые главы и счёт на полке станут прежними.
  Future<Future<void> Function()> markRead(List<Chapter> l) async {
    final ids = [for (final c in l) c.id], work = l.first.workId;
    final old = await (db.select(db.chapterProgress)..where((t) => t.chapterId.isIn(ids))).get();
    final shelf = await (db.select(db.libraryEntries)..where((t) => t.workId.equals(work))).getSingleOrNull();
    Future<List<Chapter>> done() async => [
      for (final r in await (db.select(db.chapters).join([
        innerJoin(db.chapterProgress, db.chapterProgress.chapterId.equalsExp(db.chapters.id)),
      ])..where(db.chapters.workId.equals(work) & db.chapterProgress.finished.equals(true))).get())
        r.readTable(db.chapters),
    ];
    final before = {for (final c in await done()) c.id};
    await markAll(l, true);
    final marked = {
      for (final p in await (db.select(db.chapterProgress)..where((t) => t.chapterId.isIn(ids))).get())
        p.chapterId: p,
    };
    return () => db.transaction(() async {
      // Главу, которую после отметки открыли снова, не трогаем.
      final same = {
        for (final p in await (db.select(db.chapterProgress)..where((t) => t.chapterId.isIn(ids))).get())
          if (p == marked[p.chapterId]) p.chapterId,
      };
      await (db.delete(db.chapterProgress)..where((t) => t.chapterId.isIn(same))).go();
      for (final p in old) {
        if (!same.contains(p.chapterId)) continue;
        await db.into(db.chapterProgress).insertOnConflictUpdate(p);
      }
      if (shelf != null) {
        // За эти секунды человек мог дочитать ещё главу: её счёт остаётся.
        final read = [
          ?shelf.chapterRead,
          for (final c in await done())
            if (!before.contains(c.id) && !ids.contains(c.id)) c.sort,
        ];
        await (db.update(db.libraryEntries)..where((t) => t.workId.equals(work))).write(
          LibraryEntriesCompanion(
            chapterRead: Value(read.isEmpty ? null : read.reduce((a, b) => a > b ? a : b)),
          ),
        );
      }
    });
  }

  Future<void> markAll(Iterable<Chapter> l, bool read) => db.transaction(() async {
    for (final c in l) {
      await mark(c, read);
    }
  });

  Future<void> mark(Chapter c, bool read) async {
    if (read)
      return saveProgress(c, c.pages > 0 ? c.pages - 1 : 0, 0, c.pages > 0 ? c.pages : 1, counted: false);
    // Прочитанное на другом языке считалось прочитанным и здесь: снимаем обе отметки.
    final same = c.number == null
        ? const <Chapter>[]
        : await (db.select(db.chapters)..where(
                (t) =>
                    t.workId.equals(c.workId) & t.sort.equals(c.sort) & t.language.equals(c.language).not(),
              ))
              .get();
    await (db.delete(
      db.chapterProgress,
    )..where((t) => t.chapterId.isIn([c.id, for (final x in same) x.id]))).go();
  }

  // ---------- Офлайн ----------

  final _queue = <Chapter>[];
  final _stop = <String>{};
  bool _busy = false;

  /// Ход загрузок: глава → доля. Значение −1 — ошибка, 0 — в очереди.
  final loading = <String, double>{};
  final _changes = StreamController<int>.broadcast();
  int _tick = 0;

  /// Каждый раз новое число: одинаковые сигналы экран не различает, и ход загрузки на нём замирал.
  Stream<int> get changes => _changes.stream;
  final errors = <String, String>{};

  /// Появилось, что скачать: на Android просим систему закончить работу, если приложение закроют.
  static void Function()? onQueued;

  /// Стирание данных: очередь пустеет, начатая глава прерывается на ближайшей странице.
  Future<void> stopAll() async {
    loading.keys.toList().forEach(cancel);
    for (var i = 0; i < 100 && _busy; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await _remember();
  }

  /// В фоне сервер попросил зайти позже: глава осталась в списке до следующего раза.
  bool postponed = false;

  /// Всё, что можно, уже скачано.
  bool get idle => !_busy && _queue.isEmpty;

  void download(Iterable<Chapter> list) {
    for (final c in list) {
      if (c.localDir != null || c.externalUrl != null || (loading[c.id] ?? -1) >= 0) continue;
      _stop.remove(c.id);
      errors.remove(c.id);
      loading[c.id] = 0;
      _queue.add(c);
    }
    _changes.add(++_tick);
    unawaited(_remember());
    if (_queue.isNotEmpty) onQueued?.call();
    unawaited(pump());
  }

  void cancel(String id) {
    _stop.add(id);
    _queue.removeWhere((c) => c.id == id);
    loading.remove(id);
    if (id != _now) unawaited(_clear(id));
    _changes.add(++_tick);
    unawaited(_remember());
  }

  Future<void> _remember() => db.setSyncValue(
    'chapter_queue',
    [
      for (final e in loading.entries)
        if (e.value >= 0) e.key,
    ].join('\n'),
  );

  /// После перезапуска очередь продолжается с того же места.
  /// [background] — приложение закрыто, работает фоновая задача: расширения источников там недоступны,
  /// поэтому их главы остаются в очереди до следующего запуска.
  Future<void> restore({bool background = false}) async {
    final ids = (await db.syncValue('chapter_queue') ?? '').split('\n').where((x) => x.isNotEmpty).toList();
    if (ids.isEmpty) return;
    if (background) {
      _part = '.bg.part';
      for (final id in ids.where((x) => x.startsWith('ext:'))) {
        loading[id] = 0;
      }
    }
    download(await (db.select(db.chapters)..where((t) => t.id.isIn(ids))).get());
  }

  /// У фоновой задачи свои недокачанные файлы: открытое в это время приложение их не испортит.
  String _part = '.part';

  /// Почему очередь стоит; null — всё идёт.
  String? waiting;

  Future<Directory> _root() async => Directory(p.join((await appDataDir()).path, 'chapters'));

  /// Папка главы. Номер главы источника — это адрес, для имени папки он не годится.
  Future<Directory> _folder(String id) async => Directory(
    p.join(
      (await _root()).path,
      id.startsWith('ext:') ? 'ext_${sha1.convert(utf8.encode(id))}' : id.replaceAll(':', '_'),
    ),
  );

  Timer? _again;
  bool _closed = false;

  /// Глава, которая скачивается сейчас.
  String? _now;

  /// Неполная глава нигде не видна, а место занимает: после отмены её страницы убираются.
  Future<void> _clear(String id) async {
    try {
      final c = await (db.select(db.chapters)..where((t) => t.id.equals(id))).getSingleOrNull();
      final dir = await _folder(id);
      // Пока искали, главу могли поставить снова.
      if (c?.localDir != null || loading.containsKey(id) || !dir.existsSync()) return;
      await dir.delete(recursive: true);
    } catch (e) {
      debugPrint('неполная глава: $e');
    }
  }

  /// Хранилище больше не нужно: повтор загрузки не должен проснуться после него.
  void close() {
    _closed = true;
    _again?.cancel();
  }

  int _fails = 0;
  static bool _offline(Object e) =>
      e is SocketException ||
      e is DioException &&
          e.response == null &&
          e.type != DioExceptionType.cancel &&
          // Диск полон: связь ни при чём.
          e.error is! FileSystemException;

  Future<void> pump() async {
    if (_busy || _closed) return;
    _busy = true;
    try {
      while (_queue.isNotEmpty && !_closed) {
        waiting = online == null || await online!() ? null : tr('Ждёт разрешённую сеть');
        if (waiting != null) break;
        final c = _queue.removeAt(0);
        _now = c.id;
        try {
          await _download(c);
          _fails = 0;
          loading.remove(c.id);
        } catch (e) {
          if (!_stop.contains(c.id) && _offline(e)) {
            // Связь пропала: глава остаётся первой в очереди, пробуем снова сами.
            _queue.insert(0, c);
            loading[c.id] = 0;
            waiting = tr('Нет связи. Загрузка продолжится сама, когда она появится.');
            _again?.cancel();
            if (_closed) break;
            _again = Timer(Duration(seconds: min(60, 5 << min(_fails++, 4))), pump);
            await _remember();
            break;
          }
          final code = e is DioException ? e.response?.statusCode ?? 0 : 0;
          if (!_stop.contains(c.id) && _part == '.bg.part' && (code >= 500 || code == 429)) {
            // Объяснить это сейчас некому: приложение закрыто.
            loading[c.id] = 0;
            postponed = true;
          } else if (!_stop.contains(c.id)) {
            loading[c.id] = -1;
            errors[c.id] = e is FileSystemException
                ? tr('Не удалось записать файл: {0}', [e.message])
                : errorText(e);
          }
        }
        if (_stop.contains(c.id)) await _clear(c.id);
        _now = null;
        await _remember();
        _changes.add(++_tick);
      }
    } finally {
      _busy = false;
      _now = null;
      _changes.add(++_tick);
    }
  }

  Future<void> _download(Chapter c) async {
    final dir = await _folder(c.id);
    await dir.create(recursive: true);
    var urls = await sourceOf(c.id).pages(c.id);
    for (var i = 0; i < urls.length; i++) {
      if (_stop.contains(c.id)) return;
      if (isExtImage(urls[i])) {
        await _extPage(dir, i, urls[i]);
        loading[c.id] = (i + 1) / urls.length;
        _changes.add(++_tick);
        continue;
      }
      final ext = p.extension(Uri.parse(urls[i]).path);
      final file = File(p.join(dir.path, '${'${i + 1}'.padLeft(4, '0')}$ext'));
      if (!file.existsSync()) {
        final part = '${file.path}$_part';
        for (var tries = 0; ; tries++) {
          try {
            await _dio.download(urls[i], part);
            break;
          } on DioException {
            if (tries >= 2) rethrow;
            // Адреса живут 15 минут: берём новые.
            urls = await sourceOf(c.id).pages(c.id);
          }
        }
        await File(part).rename(file.path);
      }
      loading[c.id] = (i + 1) / urls.length;
      _changes.add(++_tick);
    }
    await (db.update(db.chapters)..where((t) => t.id.equals(c.id))).write(
      ChaptersCompanion(localDir: Value(dir.path), pages: Value(urls.length)),
    );
  }

  /// Страница источника: расширение файла узнаём по содержимому, адрес его не называет.
  Future<void> _extPage(Directory dir, int i, String url) async {
    final name = '${i + 1}'.padLeft(4, '0');
    if (dir.listSync().whereType<File>().any(
      (f) => p.basenameWithoutExtension(f.path) == name && !f.path.endsWith('.part'),
    )) {
      return;
    }
    for (var tries = 0; ; tries++) {
      try {
        final b = await ext!.image(url);
        final file = File(p.join(dir.path, '$name.${imageType(b)}')), part = File('${file.path}.part');
        await part.writeAsBytes(b, flush: true);
        await part.rename(file.path);
        return;
      } on AppError {
        if (tries >= 2) rethrow;
        await Future<void>.delayed(Duration(seconds: 1 << tries));
      }
    }
  }

  static String imageType(List<int> b) {
    bool at(int i, List<int> v) =>
        b.length >= i + v.length && [for (var k = 0; k < v.length; k++) b[i + k] == v[k]].every((x) => x);
    if (at(0, [0xff, 0xd8])) return 'jpg';
    if (at(0, [0x89, 0x50, 0x4e, 0x47])) return 'png';
    if (at(0, [0x47, 0x49, 0x46])) return 'gif';
    if (at(8, [0x57, 0x45, 0x42, 0x50])) return 'webp';
    if (at(4, [0x66, 0x74, 0x79, 0x70])) return 'avif';
    throw AppError(tr('Сайт прислал не картинку. Попробуйте позже.'));
  }

  /// Удаляет скачанные приложением страницы. Прогресс чтения остаётся.
  Future<void> removeLocal(Chapter c) async {
    final dir = await _folder(c.id);
    if (dir.existsSync()) await dir.delete(recursive: true);
    await (db.update(
      db.chapters,
    )..where((t) => t.id.equals(c.id))).write(const ChaptersCompanion(localDir: Value(null)));
  }
}
