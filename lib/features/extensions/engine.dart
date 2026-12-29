import 'dart:typed_data';

import '../../core/errors.dart';
import '../../core/i18n.dart';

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
  });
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
  };
  factory ExtSource.of(Map<String, dynamic> j) => ExtSource(
    '${j['id']}',
    '${j['name']}',
    '${j['lang']}',
    latest: j['latest'] == true,
    adult: j['adult'] == true,
    mixed: j['mixed'] == true,
    home: j['home'] as String?,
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
  });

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

  Future<List<ExtSource>> sources();
  Future<List<ExtFilter>> filters(String source);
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

/// Ошибка расширения словами читателя.
AppError extError(String code, String message) => AppError(switch (code) {
  'http403' || 'http503' => tr(
    'Сайт источника просит подтвердить, что вы не робот. Приложение такие проверки не обходит: откройте сайт в браузере или выберите другой источник.',
  ),
  'http404' => tr('На сайте источника этого больше нет.'),
  'http429' => tr('Источник просит подождать: слишком много запросов. Попробуйте через минуту.'),
  _ when code.startsWith('http') => tr('Сайт источника ответил ошибкой {0}. Попробуйте позже.', [
    code.substring(4),
  ]),
  'net' => tr('Сайт источника не отвечает. Проверьте интернет или попробуйте другой источник.'),
  'signature' => tr(
    'Подпись расширения не совпала с ключом репозитория. Мы его не установили: файл могли подменить.',
  ),
  'unsigned' => tr('У этого репозитория нет ключа подписи: проверить его расширения нельзя.'),
  'old' => tr('Это расширение сделано для другой версии приложений и здесь не работает.'),
  'broken' => tr('Файл расширения повреждён. Попробуйте установить его ещё раз.'),
  'gone' => tr('Этого расширения больше нет в репозитории.'),
  'missing' => tr('Источник этой главы не подключён. Его можно вернуть: «Читать» → «Подключить сайт».'),
  _ => tr('Источник ответил не так, как ожидалось. Возможно, сайт изменился: обновите расширение.'),
});
