import 'dart:convert';

import 'package:flutter/services.dart';

import 'engine.dart';

/// Расширения внутри приложения: загрузчик в `Extensions.kt`, интерфейс источников — из Mihon.
class AndroidEngine implements ExtensionEngine {
  static const _ch = MethodChannel('koeshelf/extensions');

  Future<T> _ask<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args) as T;
    } on PlatformException catch (e) {
      final m = e.message ?? '';
      throw extError(extReason(e.code, m), m);
    }
  }

  Future<List<Map<String, dynamic>>> _rows(String method, [Map<String, Object?>? args]) async => [
    for (final x in jsonDecode(await _ask<String>(method, args)) as List) (x as Map).cast(),
  ];

  @override
  int get download => 0;
  @override
  Future<bool> ready() async => true;
  @override
  Future<void> prepare(void Function(double part) progress) async {}
  @override
  void stopPreparing() {}
  @override
  Future<void> close() async {}

  ExtRepo _repo(Map<String, dynamic> j) =>
      ExtRepo('${j['url']}', '${j['name']}', site: '${j['site'] ?? ''}', key: '${j['key'] ?? ''}');

  @override
  Future<List<ExtRepo>> repos() async => [for (final j in await _rows('repos')) _repo(j)];
  @override
  Future<ExtRepo> addRepo(String url) async =>
      _repo((jsonDecode(await _ask<String>('addRepo', {'url': url})) as Map).cast());
  @override
  Future<void> removeRepo(String url) => _ask('removeRepo', {'url': url});

  @override
  Future<List<Ext>> extensions({bool refresh = false}) async => [
    for (final j in await _rows('extensions', {'refresh': refresh}))
      Ext(
        '${j['pkg']}',
        '${j['name']}',
        lang: '${j['lang']}',
        version: '${j['version']}',
        adult: j['adult'] == true,
        mixed: j['mixed'] == true,
        installed: j['installed'] == true,
        update: j['update'] == true,
        obsolete: j['obsolete'] == true,
        repo: '${j['repo']}',
        error: j['error'] as String?,
      ),
  ];
  @override
  Future<void> install(String pkg) => _ask('install', {'pkg': pkg});
  @override
  Future<void> remove(String pkg) => _ask('remove', {'pkg': pkg});
  @override
  Future<void> wipe() => _ask('wipe');
  @override
  Future<bool> signOut(String source) => _ask<bool>('signOut', {'source': source});

  @override
  Future<List<ExtSource>> sources() async => [for (final j in await _rows('sources')) ExtSource.of(j)];
  @override
  Future<List<ExtFilter>> filters(String source) async => [
    for (final j in await _rows('filters', {'source': source})) ExtFilter.of(j),
  ];

  @override
  Future<List<ExtPref>> prefs(String source) async => [
    for (final j in await _rows('prefs', {'source': source})) ExtPref.of(j),
  ];
  @override
  Future<void> setPref(String source, int index, String type, Object value) =>
      _ask('setPref', {'source': source, 'index': index, 'value': value});

  /// Обложка хранит и адрес карточки: на другом устройстве картинку найдут по нему.
  ExtManga _manga(String source, Map<String, dynamic> j) => ExtManga(
    source,
    '${j['url']}',
    '${j['title']}',
    cover: extCover(source, '${j['url']}', j['cover'] as String?),
    author: j['author'] as String?,
    artist: j['artist'] as String?,
    about: j['about'] as String?,
    genres: [for (final g in j['genres'] as List? ?? const []) '$g'],
    status: j['status'] as int? ?? 0,
  );

  @override
  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) async {
    final j = jsonDecode(
      await _ask<String>('list', {
        'source': source,
        'mode': mode.name,
        'page': page,
        'query': query,
        if (filters != null) 'filters': jsonEncode([for (final f in filters) f.toJson()]),
      }),
    ) as Map;
    return (
      items: [for (final m in j['items'] as List) _manga(source, (m as Map).cast())],
      more: j['more'] == true,
    );
  }

  @override
  Future<ExtManga> details(String source, String url, String title) async => _manga(
    source,
    (jsonDecode(await _ask<String>('details', {'source': source, 'url': url, 'title': title})) as Map).cast(),
  );

  @override
  Future<List<ExtChapter>> chapters(String source, String url, String title) => noChapters(
    () async => [
      for (final j in await _rows('chapters', {'source': source, 'url': url, 'title': title}))
        ExtChapter(
          '${j['url']}',
          '${j['name']}',
          number: (j['n'] as num).toDouble(),
          team: j['team'] as String?,
          at: (j['at'] as int? ?? 0) > 0 ? DateTime.fromMillisecondsSinceEpoch(j['at'] as int) : null,
        ),
    ],
  );

  @override
  Future<List<String>> pages(
    String source,
    ({String url, String name, String work, String title}) chapter,
  ) async => (jsonDecode(
    await _ask<String>('pages', {
      'source': source,
      'url': chapter.url,
      'name': chapter.name,
      'work': chapter.work,
      'title': chapter.title,
    }),
  ) as List).cast();

  @override
  Future<Uint8List> image(String address) async {
    var u = Uri.parse(address);
    if (u.path == '/cover' && (u.queryParameters['img'] ?? '').isEmpty) {
      final d = await details(u.host, u.queryParameters['u'] ?? '', '');
      u = Uri.parse(d.cover ?? '');
      if ((u.queryParameters['img'] ?? '').isEmpty) throw extError('http404', '');
    }
    return _ask<Uint8List>('image', {'address': '$u'});
  }
}

/// Адрес обложки, который не зависит от устройства: источник, карточка и, если известна, сама картинка.
String extCover(String source, String url, String? image) => Uri(
  scheme: 'ext',
  host: source,
  path: '/cover',
  queryParameters: {'u': url, 'img': image ?? ''},
).toString();
