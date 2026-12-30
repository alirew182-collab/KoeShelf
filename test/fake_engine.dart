import 'dart:convert';
import 'dart:typed_data';

import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart' show defaultRepo, defaultRepoKey;

/// Движок расширений для проверок: один репозиторий, расширения с источниками, всё с пометкой «Тест».
class FakeEngine implements ExtensionEngine {
  FakeEngine({this.prepared = true, List<ExtSource>? sources})
    : _all = sources ?? const [ExtSource('11', 'Тест источник', 'ru', latest: true)];
  bool prepared;

  /// Списка по ссылке не достать.
  bool offline = false;
  String key = defaultRepoKey;
  final List<ExtSource> _all;
  final repoList = <ExtRepo>[];
  final installed = <String>{};

  /// Источники, которые сейчас отвечают ошибкой.
  final down = <String>{};
  final asked = <String>[];
  List<ExtManga> catalog = [
    for (var i = 1; i <= 3; i++)
      ExtManga(
        '11',
        '/manga/$i',
        'Тест манга $i',
        about: 'Тест описание',
        genres: const ['манхва'],
        status: 1,
      ),
  ];
  List<ExtChapter> chapterList = [
    for (var i = 3; i >= 1; i--) ExtChapter('/ch/a:b/$i?x=1', 'Глава $i - Тест имя', number: i * 1.0),
  ];
  static final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
  Uint8List picture = png;

  @override
  int get download => 1000;
  @override
  Future<bool> ready() async => prepared;
  @override
  Future<void> prepare(void Function(double part) progress) async => prepared = true;
  @override
  void stopPreparing() {}
  @override
  Future<void> close() async => asked.add('close');

  @override
  Future<List<ExtRepo>> repos() async => repoList;
  @override
  Future<ExtRepo> addRepo(String url) async {
    if (offline) throw extError('net', '');
    final r = ExtRepo(url, 'Тест репозиторий', key: url == defaultRepo ? key : 'ab');
    repoList.add(r);
    return r;
  }

  @override
  Future<void> removeRepo(String url) async => repoList.removeWhere((r) => r.url == url);
  @override
  Future<List<Ext>> extensions({bool refresh = false}) async => [
    if (repoList.isNotEmpty || installed.isNotEmpty)
      for (final s in _all)
        Ext(
          'test.${s.id}',
          s.name,
          lang: s.lang,
          version: '1.4.1',
          adult: s.adult,
          mixed: s.mixed,
          repo: from ?? repoList.firstOrNull?.url ?? '',
          installed: installed.contains(s.id),
          update: newer,
        ),
  ];
  @override
  Future<void> install(String pkg) async {
    asked.add('install $pkg');
    if (offline) throw extError('net', '');
    installed.add(pkg.split('.').last);
  }

  @override
  Future<void> remove(String pkg) async => installed.remove(pkg.split('.').last);
  @override
  Future<void> wipe() async => installed.clear();
  @override
  Future<bool> signOut(String source) async => true;
  @override
  Future<List<ExtSource>> sources() async => [
    for (final s in _all)
      if (installed.contains(s.id)) ExtSource.of({...s.toJson(), 'pkg': 'test.${s.id}'}),
  ];

  /// Жанры, которые сайт называет только в карточке; список их не отдаёт.
  Map<String, List<String>> tags = const {};
  bool tagsFail = false;

  /// Свои фильтры теста и то, что в итоге ушло на сайт.
  List<ExtFilter> Function()? filterList;
  List<ExtFilter>? sent;
  final sentAll = <List<ExtFilter>>[];

  /// Ответ на список с фильтрами. null — обычный список, как у сайта, который фильтр не понял.
  List<ExtManga>? Function(List<ExtFilter> f)? only;
  @override
  Future<List<ExtFilter>> filters(String source) async =>
      filterList?.call() ??
      [
        ExtFilter('check', 'Тест завершено', value: false),
        ExtFilter('tri', 'Тест жанр', value: 0),
        ExtFilter('select', 'Тест порядок', value: 0, values: ['первый', 'второй']),
        ExtFilter(
          'group',
          'Тест жанры',
          items: [for (var i = 1; i < 9; i++) ExtFilter('tri', 'Тест жанр $i', value: 0)],
        ),
      ];

  /// Настройки сайта и причина, с которой он отвечает: код расширения и текст.
  List<ExtPref> prefList = const [];

  /// Главы платные: сайт отдаёт их без страниц.
  bool paid = false;

  /// Есть новая версия, и предлагает её другой список.
  bool newer = false;
  String? from;

  /// Файлы сайтов пропали: так бывает после переустановки.
  bool lost = false;
  final trouble = <String, (String, String)>{};

  @override
  Future<List<ExtPref>> prefs(String source) async => prefList;
  @override
  Future<void> setPref(String source, int index, String type, Object value) async {
    asked.add('set $index $value');
    final p = prefList[index];
    prefList = [...prefList]
      ..[index] = ExtPref(
        p.type,
        p.title,
        key: p.key,
        summary: p.summary,
        value: value,
        names: p.names,
        values: p.values,
      );
  }

  void _check(String source, String what) {
    asked.add('$what $source');
    if (lost && !installed.contains(source)) throw extError('missing', '');
    if (down.contains(source)) throw extError('net', '');
    if (trouble[what] case (final c, final m)) throw extError(extReason(c, m), m);
  }

  @override
  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) async {
    _check(source, 'list');
    sent = filters;
    if (filters != null) sentAll.add(filters);
    if (filters != null) {
      if (only?.call(filters) case final l?) return (items: l, more: false);
    }
    return (
      items: [
        for (final m in catalog)
          if (m.title.toLowerCase().contains(query.toLowerCase()))
            ExtManga(
              source,
              m.url,
              m.title,
              about: m.about,
              genres: tags.containsKey(m.url) ? const [] : m.genres,
              status: m.status,
            ),
      ],
      more: false,
    );
  }

  @override
  Future<ExtManga> details(String source, String url, String title) async {
    _check(source, 'details');
    if (tagsFail) throw extError('net', 'Тест: сайт не ответил');
    if (tags[url] case final g?) {
      final m = catalog.firstWhere((m) => m.url == url);
      return ExtManga(source, url, m.title, genres: g);
    }
    return catalog.firstWhere((m) => m.url == url);
  }

  @override
  Future<List<ExtChapter>> chapters(String source, String url, String title) async {
    _check(source, 'chapters');
    return chapterList;
  }

  @override
  Future<List<String>> pages(
    String source,
    ({String url, String name, String work, String title}) chapter,
  ) async {
    _check(source, 'pages');
    if (paid) return const [];
    return ['ext://$source/page?i=0', 'ext://$source/page?i=1'];
  }

  @override
  Future<Uint8List> image(String address) async {
    _check(Uri.parse(address).host, 'image');
    return picture;
  }
}
