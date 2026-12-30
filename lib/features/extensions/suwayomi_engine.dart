import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:dio/dio.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../core/app_dir.dart';
import '../../core/device.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/route.dart';
import '../../core/network/verified.dart';
import '../../shared/format.dart';
import 'android_engine.dart' show extCover;
import 'engine.dart';

/// Официальная сборка Suwayomi-Server (MPL-2.0) и среда Java от Adoptium (GPLv2 с исключением Classpath).
/// Суммы взяты из выпусков проектов 28.12.2026.
const suwayomiFile = VerifiedFile(
  'https://github.com/Suwayomi/Suwayomi-Server/releases/download/v2.4.2373/Suwayomi-Server-v2.4.2373.jar',
  182957524,
  'dd05d523cc785b7acf90c9feac0bc84c53d5fb3af5ab2a33653646e2076e5217',
);
const javaFile = VerifiedFile(
  'https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jre_x64_windows_hotspot_21.0.13.1_2.zip',
  49108427,
  'e15ee1e54a5a3b38027a09cedfa87bc3348d7dd3ce50866dd3d9671d7fffc6c1',
);
const _version = 'v2.4.2373';

/// Расширения на Windows: свой процесс Suwayomi на этом же компьютере. Слушает только 127.0.0.1, случайный порт
/// и случайный пароль на каждый запуск. Засыпает сам, когда не нужен.
class SuwayomiEngine implements ExtensionEngine {
  SuwayomiEngine(
    this._dio, {
    this.root,
    this.command,
    this.browser,
    this.idle = const Duration(minutes: 10),
    this.java = javaFile,
    this.program = suwayomiFile,
  });

  /// Что скачивается перед первым чтением.
  final VerifiedFile java, program;
  final Dio _dio;

  /// Подмена папки и запуска — для проверок.
  final Future<Directory> Function()? root;
  final List<String>? command;
  final bool? browser;
  final Duration idle;

  Process? _process;
  Future<void>? _starting;
  Dio? _http;
  Timer? _sleep;
  int _busy = 0;
  bool _closed = false;

  Future<Directory> _root() async =>
      root == null ? Directory(p.join((await appDataDir()).path, 'extensions')) : await root!();

  // ---------- Установка ----------

  @override
  int get download => program.size + java.size;

  Future<File> _mark() async => File(p.join((await _root()).path, 'ready'));

  @override
  Future<bool> ready() async {
    if (command != null) return true;
    final m = await _mark();
    return m.existsSync() && m.readAsStringSync() == _version;
  }

  CancelToken? _cancel;
  @override
  void stopPreparing() => _cancel?.cancel();

  @override
  Future<void> prepare(void Function(double part) progress) async {
    if (await ready()) return;
    final d = await (await _root()).create(recursive: true), cancel = _cancel = CancelToken();
    final free = await freeSpace(d.path), need = download + 200 * 1024 * 1024;
    if (free != null && free < need) {
      throw AppError(
        tr('Не хватает места: нужно ещё {0}. Освободите его и попробуйте снова.', [formatBytes(need - free)]),
      );
    }
    final zip = File(p.join(d.path, 'java.zip'));
    await fetchVerified(_dio, java, zip, cancel: cancel, progress: (n) => progress(n / download));
    await fetchVerified(
      _dio,
      program,
      File(p.join(d.path, 'suwayomi.jar')),
      cancel: cancel,
      progress: (n) => progress((java.size + n) / download),
    );
    await _unpack(zip.path, p.join(d.path, 'java'));
    await zip.delete();
    if (_java(d) == null) throw AppError(tr('Файл скачался с ошибкой. Попробуйте ещё раз.'));
    await (await _mark()).writeAsString(_version, flush: true);
  }

  // Отдельная функция: вложенная потянула бы в изолят отмену загрузки и экран, и распаковка не началась бы.
  static Future<void> _unpack(String from, String to) => Isolate.run(() => extractFileToDisk(from, to));

  static File? _java(Directory d) {
    final home = Directory(p.join(d.path, 'java'));
    if (!home.existsSync()) return null;
    return [for (final x in home.listSync().whereType<Directory>()) File(p.join(x.path, 'bin', 'javaw.exe'))]
        .where((f) => f.existsSync())
        .firstOrNull;
  }

  // ---------- Процесс ----------

  Future<Dio> _live() async {
    if (_closed) throw extError('net', '');
    while (_http == null) {
      await (_starting ??= _start().whenComplete(() => _starting = null));
    }
    return _http!;
  }

  Future<void> _start() async {
    if (!await ready()) throw AppError(tr('Расширения ещё не подключены.'));
    final d = await _root(), data = await Directory(p.join(d.path, 'data')).create(recursive: true);
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port = s.port;
    await s.close();
    final rnd = Random.secure(),
        pass = [for (var i = 0; i < 32; i++) rnd.nextInt(16).toRadixString(16)].join();
    await _configure(File(p.join(data.path, 'server.conf')), port, pass, browser ?? false);
    final cmd =
        command ??
        [
          _java(d)!.path,
          '-Xmx512m',
          // Java 21 иначе занимает память, которая ей не нужна.
          '-XX:+UseSerialGC',
          // Сайты расширений — через шлюз приложения, чтобы «Доступ» действовал и на них.
          if (NetRoute.browser case final p?)
            for (final s in ['http', 'https']) ...['-D$s.proxyHost=127.0.0.1', '-D$s.proxyPort=$p'],
          '-Dsuwayomi.tachidesk.config.server.rootDir=${data.path}',
          '-jar',
          p.join(d.path, 'suwayomi.jar'),
        ];
    final run = await Process.start(cmd.first, [
      for (final a in cmd.skip(1)) a.replaceAll('{data}', data.path),
    ], workingDirectory: data.path);
    // Вывод читаем, чтобы процесс не встал на полном буфере; пароль в журнал приложения не попадает.
    unawaited(run.stdout.drain<void>());
    unawaited(run.stderr.drain<void>());
    if (Platform.isWindows) dieTogether(run.pid);
    _process = run;
    var alive = true;
    unawaited(
      run.exitCode.then((_) {
        alive = false;
        if (_process == run) {
          _process = null;
          _http = null;
        }
      }),
    );
    final http = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:$port',
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 90),
        headers: {'Authorization': 'Basic ${base64Encode(utf8.encode('koeshelf:$pass'))}'},
      ),
    );
    final from = DateTime.now();
    while (alive && DateTime.now().difference(from) < const Duration(seconds: 90)) {
      try {
        await _query(http, '{aboutServer{version}}');
        _http = http;
        _rest();
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    run.kill();
    throw AppError(tr('Не удалось запустить расширения. Перезапустите приложение и попробуйте ещё раз.'));
  }

  /// Настройки, которые мы задаём; остальное Suwayomi хранит в том же файле сам.
  static Future<void> _configure(File f, int port, String pass, bool browser) async {
    final ours = {
      'ip': '"127.0.0.1"',
      'port': '$port',
      'authMode': '"basic_auth"',
      'authUsername': '"koeshelf"',
      'authPassword': '"$pass"',
      'webUIEnabled': 'false',
      'initialOpenInBrowserEnabled': 'false',
      'systemTrayEnabled': 'false',
      // Браузер нужен сайтам вроде MangaLib. Обход проверок сайтов не включаем.
      'kcefEnabled': '$browser',
      'flareSolverrEnabled': 'false',
      'syncYomiEnabled': 'false',
      'globalUpdateInterval': '0',
      'backupInterval': '0',
      'autoDownloadNewChapters': 'false',
    };
    final old = f.existsSync() ? await f.readAsLines() : const <String>[];
    final mine = RegExp('^\\s*server\\.(${ours.keys.join('|')})\\s*=');
    await f.writeAsString(
      [
        ...old.where((l) => !mine.hasMatch(l)),
        for (final e in ours.entries) 'server.${e.key} = ${e.value}',
        '',
      ].join('\n'),
      flush: true,
    );
  }

  void _rest() {
    _sleep?.cancel();
    if (!_closed) _sleep = Timer(idle, () => _busy == 0 ? _stop() : _rest());
  }

  Future<void> _stop() async {
    _sleep?.cancel();
    final run = _process;
    _process = null;
    _http = null;
    if (run == null) return;
    run.kill();
    await run.exitCode.timeout(const Duration(seconds: 5), onTimeout: () => -1);
  }

  @override
  Future<void> close() async {
    _closed = true;
    await _stop();
  }

  /// Работает ли процесс сейчас: для экрана состояния и проверок.
  @visibleForTesting
  int? get pid => _process?.pid;

  // ---------- Запросы ----------

  static Future<Map<String, dynamic>> _query(Dio http, String q, [Map<String, Object?>? v]) async {
    final Response<Map<String, dynamic>> r;
    try {
      r = await http.post('/api/graphql', data: {'query': q, 'variables': v ?? const <String, Object?>{}});
    } on DioException catch (e) {
      // Программа ждёт сайт дольше, чем мы её. Остальное — беда самой программы, а не интернета.
      if (e.type == DioExceptionType.receiveTimeout) throw extError('net', '');
      if (e.response != null) rethrow;
      throw AppError(tr('Не удалось запустить расширения. Перезапустите приложение и попробуйте ещё раз.'));
    }
    final errors = r.data?['errors'] as List?;
    if (errors != null && errors.isNotEmpty) throw _reason('${(errors.first as Map)['message']}');
    return (r.data!['data'] as Map).cast();
  }

  static AppError _reason(String m) => extError(extReason('source', m), m);

  Future<T> _use<T>(Future<T> Function(Dio http) f) async {
    _busy++;
    try {
      return await f(await _live());
    } finally {
      _busy--;
      _rest();
    }
  }

  Future<Map<String, dynamic>> _ask(String q, [Map<String, Object?>? v]) => _use((h) => _query(h, q, v));

  static List<Map<String, dynamic>> _maps(Object? l) => [for (final x in l as List) (x as Map).cast()];

  static ExtRepo _repo(Map<String, dynamic> j) =>
      ExtRepo('${j['indexUrl']}', '${j['name']}', site: '${j['contactWebsite']}', key: '${j['signingKey']}');

  static const _repoFields = 'name indexUrl contactWebsite signingKey';

  @override
  Future<List<ExtRepo>> repos() async => [
    for (final j in _maps(
      ((await _ask('{extensionStores{nodes{$_repoFields}}}'))['extensionStores'] as Map)['nodes'],
    ))
      _repo(j),
  ];

  @override
  Future<ExtRepo> addRepo(String url) async {
    final d = await _ask(
      'mutation(\$u:String!){addExtensionStore(input:{indexUrl:\$u}){extensionStore{$_repoFields}}}',
      {'u': url},
    );
    final r = _repo(((d['addExtensionStore'] as Map)['extensionStore'] as Map).cast());
    if (r.key.isEmpty) {
      await removeRepo(r.url);
      throw extError('unsigned', '');
    }
    return r;
  }

  @override
  Future<void> removeRepo(String url) => _ask(
    r'mutation($u:String!){removeExtensionStore(input:{indexUrl:$u}){extensionStore{name}}}',
    {'u': url},
  );

  @override
  Future<List<Ext>> extensions({bool refresh = false}) async {
    if (refresh) await _ask('mutation{fetchExtensions(input:{}){extensions{pkgName}}}');
    final d = await _ask(
      '{extensions{nodes{pkgName name lang versionName isInstalled hasUpdate isObsolete contentWarning storeIndexUrl}}}',
    );
    return [
      for (final j in _maps((d['extensions'] as Map)['nodes']))
        if (j['name'] != 'Local source')
          Ext(
            '${j['pkgName']}',
            '${j['name']}',
            lang: '${j['lang']}',
            version: '${j['versionName']}',
            adult: j['contentWarning'] == 'NSFW',
            mixed: j['contentWarning'] == 'MIXED',
            installed: j['isInstalled'] == true,
            update: j['hasUpdate'] == true,
            obsolete: j['isObsolete'] == true,
            repo: '${j['storeIndexUrl'] ?? ''}',
          ),
    ];
  }

  Future<void> _patch(String pkg, String patch) => _ask(
    'mutation(\$p:String!){updateExtension(input:{id:\$p,patch:{$patch}}){extension{isInstalled}}}',
    {'p': pkg},
  );

  @override
  Future<void> install(String pkg) async {
    final d = await _ask(r'query($p:String!){extension(pkgName:$p){isInstalled hasUpdate}}', {'p': pkg});
    final e = d['extension'] as Map;
    await _patch(pkg, e['isInstalled'] == true ? 'update:true' : 'install:true');
  }

  @override
  Future<void> remove(String pkg) => _patch(pkg, 'uninstall:true');

  /// Всё лежит в папке приложения: её стирают целиком.
  @override
  Future<void> wipe() async {}
  @override
  Future<bool> signOut(String source) async => false;

  @override
  Future<List<ExtSource>> sources() async {
    const q = '{sources{nodes{id name lang supportsLatest contentWarning homeUrl extension{pkgName}}}}';
    late Map<String, dynamic> d;
    for (var i = 0; ; i++) {
      try {
        d = await _ask(q);
        break;
      } on AppError catch (e) {
        // Пока ставится другой сайт, у его строки ещё нет расширения, и движок отказывает во всём списке.
        if (i == 5 || !e.detail.contains("/extension'")) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
    final all = [
      for (final j in _maps((d['sources'] as Map)['nodes']))
        // Номер 0 — папка с файлами самого Suwayomi: свои файлы у нас открываются без неё.
        if (j['id'] != '0')
          ExtSource(
            '${j['id']}',
            '${j['name']}',
            '${j['lang']}',
            latest: j['supportsLatest'] == true,
            adult: j['contentWarning'] == 'NSFW',
            mixed: j['contentWarning'] == 'MIXED',
            home: j['homeUrl'] as String?,
            pkg: '${(j['extension'] as Map?)?['pkgName'] ?? ''}',
          ),
    ];
    return all;
  }

  static const _simple =
      '__typename ...on HeaderFilter{name} ...on SeparatorFilter{name} ...on SelectFilter{name values select:default} '
      '...on TextFilter{name text:default} ...on CheckBoxFilter{name check:default} '
      '...on TriStateFilter{name tri:default} ...on SortFilter{name values sort:default{index ascending}}';

  /// Группа в группе: сайты раскладывают метки по буквам.
  @override
  Future<List<ExtFilter>> filters(String source) async {
    final d = await _ask(
      'query(\$s:LongString!){source(id:\$s){filters{$_simple ...on GroupFilter{name filters{$_simple ...on GroupFilter{name filters{$_simple}}}}}}}',
      {'s': source},
    );
    ExtFilter of(Map<String, dynamic> j) {
      final name = '${j['name'] ?? ''}', values = [for (final v in j['values'] as List? ?? const []) '$v'];
      return switch (j['__typename']) {
        'SelectFilter' => ExtFilter('select', name, value: j['select'], values: values),
        'TextFilter' => ExtFilter('text', name, value: j['text']),
        'CheckBoxFilter' => ExtFilter('check', name, value: j['check']),
        'TriStateFilter' => ExtFilter(
          'tri',
          name,
          value: const ['IGNORE', 'INCLUDE', 'EXCLUDE'].indexOf('${j['tri']}'),
        ),
        'SortFilter' => ExtFilter(
          'sort',
          name,
          value: (j['sort'] as Map?)?['index'] ?? -1,
          up: (j['sort'] as Map?)?['ascending'] == true,
          values: values,
        ),
        'GroupFilter' => ExtFilter(
          'group',
          name,
          items: [for (final x in _maps(j['filters'] ?? const [])) of(x)],
        ),
        'SeparatorFilter' => ExtFilter('line', name),
        _ => ExtFilter('header', name),
      };
    }

    return [for (final j in _maps((d['source'] as Map)['filters'] ?? const [])) of(j)];
  }

  static const _prefFields =
      '__typename ...on SwitchPreference{key title summary b:currentValue bd:default} '
      '...on CheckBoxPreference{key title summary b:currentValue bd:default} '
      '...on EditTextPreference{key title summary t:currentValue td:default} '
      '...on ListPreference{key title summary t:currentValue td:default entries entryValues} '
      '...on MultiSelectListPreference{key title summary m:currentValue md:default entries entryValues}';

  /// MangaLib и его соседи открывают страницу браузера, только чтобы узнать, вошёл ли человек. В Suwayomi её нет,
  /// и сайт не читался совсем. В настройке самого расширения отвечаем заранее: это гость. Свой токен не трогаем.
  static const _askLogin = ['.ru.mangalib', '.ru.yaoilib', '.ru.hentailib'];
  final _guests = <String, Future<void>>{};
  Future<void> _ready(String source) => _guests[source] ??= _guest(source).catchError((Object _) {
    // Не вышло — спросим при следующем обращении.
    _guests.remove(source);
  });
  Future<void> _guest(String source) async {
    final d = await _ask(r'query($s:LongString!){source(id:$s){extension{pkgName}}}', {'s': source});
    final pkg = '${((d['source'] as Map?)?['extension'] as Map?)?['pkgName']}';
    if (!_askLogin.any(pkg.endsWith)) return;
    final all = await prefs(source), i = all.indexWhere((x) => x.key == 'bearer_token' && x.value == '');
    if (i >= 0) await _setPref(source, i, 'text', 'guest');
  }

  @override
  Future<List<ExtPref>> prefs(String source) async {
    final d = await _ask('query(\$s:LongString!){source(id:\$s){preferences{$_prefFields}}}', {'s': source});
    List<String> list(Object? l) => [for (final x in l as List? ?? const []) '$x'];
    return [
      for (final j in _maps((d['source'] as Map)['preferences']))
        ExtPref(
          switch (j['__typename']) {
            'SwitchPreference' || 'CheckBoxPreference' => 'check',
            'ListPreference' => 'list',
            'MultiSelectListPreference' => 'multi',
            _ => 'text',
          },
          '${j['title'] ?? j['key'] ?? ''}',
          key: '${j['key'] ?? ''}',
          summary: '${j['summary'] ?? ''}',
          value: switch (j['__typename']) {
            'SwitchPreference' || 'CheckBoxPreference' => j['b'] ?? j['bd'] ?? false,
            'MultiSelectListPreference' => list(j['m'] ?? j['md']),
            _ => '${j['t'] ?? j['td'] ?? ''}',
          },
          names: list(j['entries']),
          values: list(j['entryValues']),
        ),
    ];
  }

  @override
  Future<void> setPref(String source, int index, String type, Object value) async {
    await _setPref(source, index, type, value);
    _guests.remove(source)?.ignore();
  }

  Future<void> _setPref(String source, int index, String type, Object value) async {
    // Переключатель и флажок Suwayomi различает: смотрим, что стоит на этом месте. Заодно он готовит сам список.
    final d = await _ask(r'query($s:LongString!){source(id:$s){preferences{__typename}}}', {'s': source});
    final kind = '${_maps((d['source'] as Map)['preferences'])[index]['__typename']}';
    final field = switch (kind) {
      'SwitchPreference' => 'switchState',
      'CheckBoxPreference' => 'checkBoxState',
      'ListPreference' => 'listState',
      'MultiSelectListPreference' => 'multiSelectState',
      _ => 'editTextState',
    };
    await _ask(r'mutation($i:UpdateSourcePreferenceInput!){updateSourcePreference(input:$i){source{id}}}', {
      'i': {
        'source': source,
        'change': {'position': index, field: value},
      },
    });
  }

  /// Значения фильтров в том виде, который ждёт Suwayomi: по одному изменению на позицию.
  @visibleForTesting
  static List<Map<String, Object?>> changes(List<ExtFilter> l) => [
    for (final (i, f) in l.indexed)
      ...switch (f.type) {
        'select' => [
          {'position': i, 'selectState': f.value},
        ],
        'text' => [
          {'position': i, 'textState': f.value},
        ],
        'check' => [
          {'position': i, 'checkBoxState': f.value},
        ],
        'tri' => [
          {
            'position': i,
            'triState': const ['IGNORE', 'INCLUDE', 'EXCLUDE'][f.value! as int],
          },
        ],
        'sort' when f.value != -1 => [
          {
            'position': i,
            'sortState': {'index': f.value, 'ascending': f.up},
          },
        ],
        'group' => [
          for (final c in changes(f.items)) {'position': i, 'groupChange': c},
        ],
        _ => const <Map<String, Object?>>[],
      },
  ];

  static const _status = {
    'ONGOING': 1,
    'COMPLETED': 2,
    'LICENSED': 3,
    'PUBLISHING_FINISHED': 4,
    'CANCELLED': 5,
    'ON_HIATUS': 6,
  };
  static const _mangaFields = 'id url title author artist description genre status thumbnailUrl';

  static ExtManga _manga(String source, Map<String, dynamic> j) => ExtManga(
    source,
    '${j['url']}',
    '${j['title']}',
    cover: j['thumbnailUrl'] == null ? null : extCover(source, '${j['url']}', null),
    author: j['author'] as String?,
    artist: j['artist'] as String?,
    about: j['description'] as String?,
    genres: [for (final g in j['genre'] as List? ?? const []) '$g'],
    status: _status[j['status']] ?? 0,
  );

  Future<ExtPage> _list(String source, ExtList mode, int page, String query, List<ExtFilter>? filters) async {
    final d = await _ask(
      'mutation(\$i:FetchSourceMangaInput!){fetchSourceManga(input:\$i){hasNextPage mangas{$_mangaFields}}}',
      {
        'i': {
          'source': source,
          'type': mode.name.toUpperCase(),
          'page': page,
          if (mode == ExtList.search) 'query': query,
          if (mode == ExtList.search && filters != null) 'filters': changes(filters),
        },
      },
    );
    final r = d['fetchSourceManga'] as Map;
    return (items: [for (final m in _maps(r['mangas'])) _manga(source, m)], more: r['hasNextPage'] == true);
  }

  @override
  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  }) async {
    await _ready(source);
    return _list(source, mode, page, query, filters);
  }

  /// Номер карточки в базе Suwayomi. Если его базу удалили, карточку находим поиском по названию.
  Future<int> _mangaId(String source, String url, String title) async {
    Future<int?> known() async {
      final d = await _ask(
        r'query($s:LongString!,$u:String!){mangas(condition:{sourceId:$s,url:$u}){nodes{id}}}',
        {'s': source, 'u': url},
      );
      return (((d['mangas'] as Map)['nodes'] as List).firstOrNull as Map?)?['id'] as int?;
    }

    final id = await known();
    if (id != null) return id;
    if (title.isNotEmpty) await _list(source, ExtList.search, 1, title, null);
    return await known() ?? (throw extError('http404', url));
  }

  @override
  Future<ExtManga> details(String source, String url, String title) async {
    await _ready(source);
    final d = await _ask('mutation(\$i:Int!){fetchManga(input:{id:\$i}){manga{$_mangaFields}}}', {
      'i': await _mangaId(source, url, title),
    });
    return _manga(source, ((d['fetchManga'] as Map)['manga'] as Map).cast());
  }

  Future<List<Map<String, dynamic>>> _chapters(String source, String url, String title) async {
    await _ready(source);
    final d = await _ask(
      r'mutation($i:Int!){fetchChapters(input:{mangaId:$i}){chapters{id url name chapterNumber scanlator uploadDate}}}',
      {'i': await _mangaId(source, url, title)},
    );
    return _maps((d['fetchChapters'] as Map)['chapters']);
  }

  @override
  Future<List<ExtChapter>> chapters(String source, String url, String title) => noChapters(
    () async => [
      for (final j in await _chapters(source, url, title))
        ExtChapter(
          '${j['url']}',
          '${j['name']}',
          number: (j['chapterNumber'] as num).toDouble(),
          team: j['scanlator'] as String?,
          at: switch (int.tryParse('${j['uploadDate']}') ?? 0) {
            > 0 && final n => DateTime.fromMillisecondsSinceEpoch(n),
            _ => null,
          },
        ),
    ],
  );

  @override
  Future<List<String>> pages(
    String source,
    ({String url, String name, String work, String title}) chapter,
  ) async {
    await _ready(source);
    final d = await _ask(r'query($u:String!){chapters(condition:{url:$u}){nodes{id manga{sourceId}}}}', {
      'u': chapter.url,
    });
    var id = _maps((d['chapters'] as Map)['nodes'])
        .where((c) => '${(c['manga'] as Map)['sourceId']}' == source)
        .firstOrNull?['id'];
    id ??= (await _chapters(
      source,
      chapter.work,
      chapter.title,
    )).where((c) => c['url'] == chapter.url).firstOrNull?['id'];
    if (id == null) throw extError('http404', chapter.url);
    final r = await _ask(r'mutation($i:Int!){fetchChapterPages(input:{chapterId:$i}){pages}}', {'i': id});
    return [
      for (final x in (r['fetchChapterPages'] as Map)['pages'] as List)
        Uri(scheme: 'ext', host: source, path: '/page', queryParameters: {'p': '$x'}).toString(),
    ];
  }

  @override
  Future<Uint8List> image(String address) async {
    final u = Uri.parse(address), q = u.queryParameters;
    final path = u.path == '/cover'
        ? '/api/v1/manga/${await _mangaId(u.host, q['u'] ?? '', '')}/thumbnail'
        : q['p'] ?? '';
    // Адрес мог прийти из чужой резервной копии: спрашиваем только картинки.
    if (!RegExp(r'^/api/v1/manga/\d+/(thumbnail|chapter/\d+/page/\d+)(\?[\w=&.-]*)?$').hasMatch(path)) {
      throw extError('source', path);
    }
    return _use((h) async {
      try {
        final r = await h.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
        return Uint8List.fromList(r.data!);
      } on DioException catch (e) {
        throw _reason(
          e.response?.data is List<int>
              ? utf8.decode(e.response!.data as List<int>, allowMalformed: true)
              : '$e',
        );
      }
    });
  }
}

/// Привязывает процесс к нашему: если приложение упадёт, Windows закроет и его.
void dieTogether(int pid) {
  final k = DynamicLibrary.open('kernel32.dll');
  _job ??= () {
    final job = k
        .lookupFunction<
          IntPtr Function(Pointer<Void>, Pointer<Utf16>),
          int Function(Pointer<Void>, Pointer<Utf16>)
        >('CreateJobObjectW')(nullptr, nullptr);
    // JOBOBJECT_EXTENDED_LIMIT_INFORMATION на x64 — 144 байта, LimitFlags — по смещению 16.
    final info = calloc<Uint8>(144);
    (info + 16).cast<Uint32>().value = 0x2000; // KILL_ON_JOB_CLOSE
    k.lookupFunction<
      Int32 Function(IntPtr, Int32, Pointer<Uint8>, Uint32),
      int Function(int, int, Pointer<Uint8>, int)
    >('SetInformationJobObject')(job, 9, info, 144);
    calloc.free(info);
    return job;
  }();
  final h =
      k.lookupFunction<IntPtr Function(Uint32, Int32, Uint32), int Function(int, int, int)>('OpenProcess')(
        0x0101, // SET_QUOTA | TERMINATE
        0,
        pid,
      );
  if (h == 0) return;
  k.lookupFunction<Int32 Function(IntPtr, IntPtr), int Function(int, int)>('AssignProcessToJobObject')(
    _job!,
    h,
  );
  k.lookupFunction<Int32 Function(IntPtr), int Function(int)>('CloseHandle')(h);
}

int? _job;
