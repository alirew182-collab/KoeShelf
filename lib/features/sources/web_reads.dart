import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';
import 'web_reader.dart' show WebArticle;
import '../../shared/widgets.dart';
import '../reader/translate.dart' show cleanTranslations;
import 'sources.dart';

/// Начатая на сайте глава: где лежит и сколько прочитано.
class WebRead {
  const WebRead(this.url, this.title, this.part, this.at, {this.work});
  final String url, title;

  /// Прочитанная доля страницы, от 0 до 1.
  final double part;
  final DateTime at;
  final int? work;

  String get host => Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? '';

  /// Главы одной истории на одном сайте отличаются только числами.
  /// А «Глава 5» без названия ничего не говорит об истории: тогда сравнивается папка адреса.
  String get series {
    final name = title.toLowerCase().replaceAll(RegExp(r'\d+([.,]\d+)?'), '#');
    final own = name.replaceAll(
      RegExp(
        r'глава|часть|том|страница|chapter|chap|ch\.|volume|vol|part|page|читать|онлайн|бесплатно|read|online|free',
      ),
      '',
    );
    if (RegExp(r'\p{L}{2}', unicode: true).hasMatch(own)) return '$host $name';
    final path = Uri.tryParse(url)?.path ?? '';
    return '$host ${path.substring(0, path.lastIndexOf('/') + 1)} $name';
  }

  Map<String, Object?> toJson() => {
    'url': url,
    'title': title,
    'part': part,
    'at': at.millisecondsSinceEpoch,
    'work': work,
  };

  static WebRead? parse(Object? j) {
    if (j is! Map || j['url'] is! String || !'${j['url']}'.startsWith('http')) return null;
    return WebRead(
      j['url'] as String,
      '${j['title'] ?? ''}',
      j['part'] is num ? (j['part'] as num).toDouble().clamp(0, 1) : 0,
      DateTime.fromMillisecondsSinceEpoch(j['at'] is int ? j['at'] as int : 0),
      work: j['work'] is int ? j['work'] as int : null,
    );
  }
}

const _key = 'web_reads';

List<WebRead> _list(String? raw) {
  try {
    return [for (final x in jsonDecode(raw ?? '[]') as List) ?WebRead.parse(x)];
  } catch (_) {
    return const [];
  }
}

/// Запоминает место. [from] — глава, с которой перешли: новая встаёт на её место.
Future<void> saveWebRead(AppDatabase db, WebRead r, {String? from}) => db.transaction(() async {
  final l = _list(await db.syncValue(_key));
  await db.setSyncValue(
    _key,
    jsonEncode([
      r.toJson(),
      for (final x in l.where((x) => x.url != r.url && x.url != from && x.series != r.series).take(29))
        x.toJson(),
    ]),
  );
});

Future<void> forgetWebRead(AppDatabase db, String url) => db.transaction(() async {
  await (db.delete(db.syncState)..where((t) => t.key.equals(webPlaceKey(url)))).go();
  final l = _list(await db.syncValue(_key));
  await db.setSyncValue(
    _key,
    jsonEncode([
      for (final x in l)
        if (x.url != url) x.toJson(),
    ]),
  );
});

/// Список, места на страницах и сохранённые переводы.
Future<void> clearWebReads(AppDatabase db) async {
  await db.setSyncValue(_key, '[]');
  await (db.delete(
    db.syncState,
  )..where((t) => t.key.isBiggerOrEqualValue('webread:') & t.key.isSmallerThanValue('webread;'))).go();
  await cleanTranslations(all: true);
}

/// Место на странице хранится без самого адреса.
String webPlaceKey(String url) => 'webread:${sha1.convert(utf8.encode(url.split('#').first))}';

final webReadsProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.syncState)..where((t) => t.key.equals(_key))).watchSingleOrNull().map(
    (x) => _list(x?.value).where((r) => !WebArticle.guard(r.title)).toList(),
  );
});

void openWebRead(BuildContext context, WebRead x) =>
    openSource(context, query: '', source: 'web', url: x.url, work: x.work, read: true);

class WebReadTile extends ConsumerWidget {
  const WebReadTile(this.item, {super.key});
  final WebRead item;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    contentPadding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
    leading: const Icon(Icons.menu_book_rounded),
    title: Text(item.title.isEmpty ? item.host : item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text('${item.host} · ${(item.part * 100).round()}%'),
    onTap: () => openWebRead(context, item),
    trailing: IconButton(
      tooltip: tr('Убрать из списка'),
      icon: const Icon(Icons.close_rounded),
      onPressed: () => forgetWebRead(ref.read(dbProvider), item.url),
    ),
  );
}
