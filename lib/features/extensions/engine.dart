import 'dart:typed_data';

import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/route.dart';

/// Репозиторий: список расширений, который добавил сам человек.
class ExtRepo {
  const ExtRepo(this.url, this.name, {this.site = '', this.key = ''});
  final String url, name, site, key;
}

/// Расширение: программа, которая умеет читать один или несколько сайтов.
class Ext {
  const Ext(
    this.pkg,
    this.name, {
    this.lang = 'all',
    this.version = '',
    this.adult = false,
    this.mixed = false,
    this.installed = false,
    this.update = false,
    this.obsolete = false,
    this.repo = '',
    this.error,
  });
  final String pkg, name, lang, version, repo;
  final bool adult, installed, update, obsolete;

  /// Обычный сайт, на котором есть и разделы 18+.
  final bool mixed;

  /// Почему установленное расширение не работает.
  final String? error;
}

/// Источник: сайт, который читает установленное расширение. Номер одинаков на всех устройствах.
class ExtSource {
  const ExtSource(
    this.id,
    this.name,
    this.lang, {
    this.latest = false,
    this.adult = false,
    this.mixed = false,
    this.home,
    this.pkg = '',
  });

  /// Расширение, которое читает этот сайт. Пусто — список запомнен старой версией приложения.
  final String pkg;
  final String id, name, lang;
  final bool latest, adult, mixed;
  final String? home;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'lang': lang,
    'latest': latest,
    'adult': adult,
    'mixed': mixed,
    'home': home,
    'pkg': pkg,
  };
  factory ExtSource.of(Map<String, dynamic> j) => ExtSource(
    '${j['id']}',
    '${j['name']}',
    '${j['lang']}',
    latest: j['latest'] == true,
    adult: j['adult'] == true,
    mixed: j['mixed'] == true,
    home: j['home'] as String?,
    pkg: '${j['pkg'] ?? ''}',
  );
}

class ExtManga {
  const ExtManga(
    this.source,
    this.url,
    this.title, {
    this.cover,
    this.author,
    this.artist,
    this.about,
    this.genres = const [],
    this.status = 0,
  });
  final String source, url, title;
  final String? cover, author, artist, about;
  final List<String> genres;

  /// Как в Mihon: 1 — выходит, 2 — завершено, 4 — издание окончено, 5 — прекращено, 6 — пауза.
  final int status;
}

class ExtChapter {
  const ExtChapter(this.url, this.name, {this.number = -1, this.team, this.at});
  final String url, name;
  final double number;
  final String? team;
  final DateTime? at;
}

typedef ExtPage = ({List<ExtManga> items, bool more});

enum ExtList { popular, latest, search }

/// Фильтр источника. Значение меняется на месте, список всегда отправляется целиком.
class ExtFilter {
  ExtFilter(
    this.type,
    this.name, {
    this.value,
    this.values = const [],
    this.items = const [],
    this.up = false,
  }) : base = value,
       baseUp = up;

  /// Что стояло на сайте до выбора человека.
  final Object? base;
  final bool baseUp;
  bool get changed => type == 'group' ? items.any((x) => x.changed) : value != base || up != baseUp;

  /// header, line, select, text, check, tri, group, sort.
  final String type, name;
  Object? value;
  bool up;
  final List<String> values;
  final List<ExtFilter> items;

  factory ExtFilter.of(Map<String, dynamic> j) => ExtFilter(
    '${j['t']}',
    '${j['name']}',
    value: j['v'],
    up: j['up'] == true,
    values: [for (final v in j['values'] as List? ?? const []) '$v'],
    items: [for (final x in j['items'] as List? ?? const []) ExtFilter.of((x as Map).cast())],
  );
  Map<String, Object?> toJson() => {
    't': type,
    'v': value,
    'up': up,
    if (type == 'group') 'items': [for (final x in items) x.toJson()],
  };
}

/// Настройка сайта: зеркало, логин, качество картинок. Их список задаёт само расширение.
class ExtPref {
  const ExtPref(
    this.type,
    this.title, {
    this.key = '',
    this.summary = '',
    this.value,
    this.names = const [],
    this.values = const [],
  });

  /// check, text, list, multi.
  final String type, title, key, summary;
  final Object? value;
  final List<String> names, values;

  /// Пароль на экране не показываем.
  bool get secret =>
      type == 'text' &&
      RegExp(
        r'парол|pass|token|токен|cookie|secret|session|api.?key',
        caseSensitive: false,
      ).hasMatch('$title $key');

  factory ExtPref.of(Map<String, dynamic> j) => ExtPref(
    '${j['t']}',
    '${j['title'] ?? ''}',
    key: '${j['key'] ?? ''}',
    summary: '${j['summary'] ?? ''}',
    value: j['v'],
    names: [for (final v in j['names'] as List? ?? const []) '$v'],
    values: [for (final v in j['values'] as List? ?? const []) '$v'],
  );
}

/// Чем расширения выполняются на этом устройстве. На Android — в самом приложении, на Windows — в Suwayomi.
abstract interface class ExtensionEngine {
  /// Что нужно скачать до первого запуска, в байтах; 0 — ничего.
  int get download;
  Future<bool> ready();
  Future<void> prepare(void Function(double part) progress);
  void stopPreparing();

  Future<List<ExtRepo>> repos();
  Future<ExtRepo> addRepo(String url);
  Future<void> removeRepo(String url);
  Future<List<Ext>> extensions({bool refresh = false});
  Future<void> install(String pkg);
  Future<void> remove(String pkg);

  /// Стирает расширения вместе с настройками и паролями сайтов.
  Future<void> wipe();

  /// Забывает вход на сайт. false — сайт мог его запомнить.
  Future<bool> signOut(String source);

  Future<List<ExtSource>> sources();
  Future<List<ExtFilter>> filters(String source);

  /// Настройки сайта и запись одной из них по месту в списке.
  Future<List<ExtPref>> prefs(String source);
  Future<void> setPref(String source, int index, String type, Object value);
  Future<ExtPage> list(
    String source,
    ExtList mode, {
    int page = 1,
    String query = '',
    List<ExtFilter>? filters,
  });
  Future<ExtManga> details(String source, String url, String title);
  Future<List<ExtChapter>> chapters(String source, String url, String title);

  /// Адреса страниц вида `ext://…`: их понимает только [image].
  Future<List<String>> pages(String source, ({String url, String name, String work, String title}) chapter);
  Future<Uint8List> image(String address);
  Future<void> close();
}

/// Suwayomi и часть расширений сообщают о пустом списке ошибкой. Для читателя это просто «глав пока нет».
Future<List<ExtChapter>> noChapters(Future<List<ExtChapter>> Function() f) async {
  try {
    return await f();
  } on AppError catch (e) {
    if (e.code == 'empty') return const [];
    rethrow;
  }
}

/// Так расширения помечают главы, за которые на сайте платят.
final paidMark = RegExp('🔒|🔐|💴|💰|💵|💲|🪙|💎', unicode: true);

/// Сайты теряют переносы строк, и предложения слипаются: «мир.И это».
String? spaced(String? s) =>
    s?.replaceAllMapped(RegExp(r'([a-zа-яё»)][.!?…]+)([A-ZА-ЯЁ«])', unicode: true), (m) => '${m[1]} ${m[2]}');

/// Сначала сюжет: строки с оценкой, просмотрами и страной переезжают в конец.
String? plotFirst(String? s) {
  if (s == null) return null;
  final all = s.trim().split('\n'), short = RegExp(r'[.!?…»"]$');
  final at = all.indexWhere((l) => l.trim().length > 60 || short.hasMatch(l.trim()));
  if (at <= 0) return s.trim();
  final head = [
    for (final l in all.take(at))
      if (l.trim().isNotEmpty) l.trim(),
  ];
  return '${all.skip(at).join('\n').trim()}\n\n${head.join('\n')}'.trim();
}

/// Первая строка настоящей причины: без служебных слов движка и следа вызовов.
String extDetail(String message) => message
    .split(RegExp(r'[\r\n]'))
    .first
    .replaceFirst(RegExp(r'^Exception while fetching data \([^)]*\) : '), '')
    .replaceFirst(RegExp(r'^(?:[\w$]+\.)+[\w$]*(?:Exception|Error|\w): '), '')
    .trim();

/// Что на самом деле случилось. Расширения сообщают о входе, проверке и закрытых главах обычной ошибкой связи,
/// поэтому смотрим на текст, а не только на её вид.
String extReason(String code, String message) {
  if (code != 'net' && code != 'source') return code;
  final m = extDetail(message), line = message.split(RegExp(r'[\r\n]')).first;
  bool has(String re) => RegExp(re, caseSensitive: false).hasMatch(m);
  if (RegExp(r'HTTP error (\d{3})').firstMatch(m)?[1] case final c?) return c == '401' ? 'login' : 'http$c';
  if (has('no chapters found|главы? не найден')) return 'empty';
  if (has('лицензир|правообладател|licensed|DMCA')) return 'licensed';
  // Расширение не нашло нужной детали в самом приложении: сайт тут ни при чём.
  if (has('present in default client') || message.contains('LinkageError')) return 'old';
  // MangaLib отвечает так о платных главах издательств.
  if (has("Field 'pages' is required")) return 'nopages';
  if (has('CEF is disabled|waiting for WebView')) return 'webview';
  // Связь — раньше слов о входе и оплате: они бывают и в самом адресе сайта. Вид ошибки стоит перед её текстом.
  if (RegExp(
    'UnknownHost|Unable to resolve|SocketTimeout|ConnectException|SocketException|SSLHandshake|SSLException|InterruptedIO|'
    'timed? ?out|failed to connect|response code for CONNECT|connection (reset|closed|refused)|unexpected end of stream|'
    'stream was reset|No such host|fatal alert|No address associated|CertPath|trust anchor|handshake|socket closed|broken pipe|no route to host|unreachable',
    caseSensitive: false,
  ).hasMatch(line)) {
    return 'net';
  }
  const chapter = '(?:chapter|episode|cap[ií]tulo|bölüm|глав)',
      shut = r'(?:\blocked\b|premium|bloquead|kilitli|закрыт|платн)';
  if (has('$chapter.{0,40}$shut|$shut.{0,40}$chapter|purchas|satın al|🔒|付费|購入')) return 'paid';
  if (has(r'авториз|войдите|войти в|\blog ?in\b|\bsign ?in\b|not logged|unauthorized')) return 'login';
  if (has('webview|cloudflare|captcha|капч|проверку сайта|not a robot|ddos')) return 'check';
  if (has('network')) return 'net';
  if (has('NoSuchMethod|NoClassDefFound|AbstractMethod|ExceptionInInitializer|lib version')) return 'old';
  // Ошибка связи без объяснений остаётся ошибкой связи; с объяснением сайта — его ответ.
  return code == 'net' && (m.isEmpty || m == 'null') ? 'net' : 'source';
}

/// Ошибка расширения словами читателя.
AppError extError(String code, String message) => AppError(
  switch (code) {
    'login' => tr(
      'Сайт показывает это только тем, кто вошёл в свой аккаунт. Остальное на нём может читаться без входа.',
    ),
    'licensed' => tr('Главы убраны с этого сайта по требованию правообладателя. Поищите на другом сайте.'),
    'paid' => tr(
      'Эта глава на сайте платная или пока закрыта. Откройте другую: у закрытых в названии обычно есть замок или значок денег.',
    ),
    'nopages' => tr(
      'Сайт не отдал страницы этой главы. Она может быть платной, или сайт изменился. Попробуйте другую главу или другой сайт.',
    ),
    'never' => tr('Такие работы программа не показывает.'),
    'filters' => tr('Жанры на сайте изменились. Откройте «Фильтры», нажмите «Сбросить» и выберите заново.'),
    'blank' => tr('Сайт открылся, но список пуст. Попробуйте поиск или другой сайт.'),
    'slow' => tr('Сайт отвечает слишком долго. Попробуйте позже или подключите другой.'),
    'empty' => tr('На этом сайте глав пока нет.'),
    'webview' => tr(
      'Этот сайт не читается внутри приложения на компьютере. Откройте его в браузере приложения или подключите другой сайт.',
    ),
    'check' => tr('Он показывает страницы только в браузере. То же самое можно найти на другом сайте.'),
    'install' => tr(
      'Не удалось скачать файл сайта: он лежит на GitHub, а тот не отвечает. Проверьте интернет или VPN и попробуйте ещё раз.',
    ),
    'http403' || 'http503' => tr(
      'Сайт отказал в доступе: он может быть закрыт для вашей страны или временно перегружен. Попробуйте другой сайт или другой способ во вкладке «Доступ».',
    ),
    'http404' => tr('На сайте этого больше нет.'),
    'http429' => tr('Сайт просит подождать: слишком много запросов. Попробуйте через минуту.'),
    _ when code.startsWith('http') => tr('Сайт ответил ошибкой {0}. Попробуйте позже.', [code.substring(4)]),
    'net' when NetRoute.port != null => tr(
      'Этот сайт не отвечает и через «Доступ». Попробуйте в нём другой способ или другой сайт.',
    ),
    'net' => tr(
      'Этот сайт сейчас не отвечает. Если интернет есть, сайт может закрывать ваш провайдер: включите «Доступ» или попробуйте другой сайт.',
    ),
    'signature' => tr(
      'Подпись расширения не совпала с ключом репозитория. Мы его не установили: файл могли подменить.',
    ),
    'unsigned' => tr('У этого репозитория нет ключа подписи: проверить его расширения нельзя.'),
    'old' => tr('Это расширение сделано для другой версии приложений и здесь не работает.'),
    'broken' => tr('Файл расширения повреждён. Попробуйте установить его ещё раз.'),
    'big' => tr('Сайт прислал слишком большой файл. Мы его не открыли.'),
    'older' => tr('Уже стоит более новая версия.'),
    'gone' => tr('Этого расширения больше нет в репозитории.'),
    'missing' => tr('Сайт этой главы не подключён. Его можно вернуть: «Читать» → «Подключить сайт».'),
    _ => tr('Сайт ответил не так, как ожидалось. Попробуйте другую мангу или обновите список сайтов.'),
  },
  code: code,
  detail: extDetail(message),
);
