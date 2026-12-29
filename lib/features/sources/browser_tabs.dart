import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show OrderingMode, OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../app/startup.dart' show forgetBrowser;
import '../../core/i18n.dart';
import '../../core/network/safe_image.dart' show withoutSecrets;
import '../../shared/widgets.dart';
import 'sources.dart';
import 'web_player.dart';
import 'web_reads.dart';

class BrowserTab {
  BrowserTab({
    required this.url,
    this.title = '',
    this.query = '',
    this.source,
    this.anime,
    this.work,
    this.read = false,
  }) : id = ++_n;
  static int _n = 0;
  final int id;
  String url, title;
  final String query;
  final String? source, anime;
  final int? work;

  /// Сразу открыть удобное чтение: пришли из «Продолжить чтение».
  bool read;
  final page = GlobalKey<WebPlayerState>();

  /// Когда вкладку показывали. null — осталась с прошлого раза и ещё не открывалась: сама она не загружается,
  /// иначе видео в ней заиграет незаметно.
  DateTime? used = DateTime.now();

  /// Адрес, вернувшийся с прошлого раза: его повторная загрузка — не новое посещение.
  String? back;

  Map<String, Object?> toJson() => {
    'url': withoutSecrets(url),
    'title': title,
    'query': query,
    'source': source,
    'anime': anime,
    'work': work, //
  };
  static BrowserTab fromJson(Map<String, dynamic> j) =>
      BrowserTab(
          url: j['url'] as String,
          title: j['title'] as String? ?? '',
          query: j['query'] as String? ?? '',
          source: j['source'] as String?,
          anime: j['anime'] as String?,
          work: j['work'] as int?,
        )
        ..back = j['url'] as String
        ..used = null;
}

/// Вкладки встроенного браузера. Живых страниц не больше трёх: остальные помнят только адрес
/// и загружаются снова, когда их открывают. Набор вкладок переживает перезапуск.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({
    super.key,
    required this.query,
    this.source,
    this.url,
    this.anime,
    this.work,
    this.read = false,
  });
  final bool read;
  final String query;
  final String? source, url, anime;
  final int? work;
  @override
  ConsumerState<BrowserScreen> createState() => BrowserScreenState();
}

class BrowserScreenState extends ConsumerState<BrowserScreen> {
  final tabs = <BrowserTab>[];
  late BrowserTab now;
  late final AppDatabase db = ref.read(dbProvider);
  static const _live = 3, _most = 30;
  static const _key = 'web_tabs';
  bool restored = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    final src = allSources(s).firstWhere((x) => x.id == widget.source, orElse: () => currentSource(s));
    now = BrowserTab(
      url: widget.url ?? (widget.query.isEmpty ? src.home : src.url(widget.query)),
      query: widget.query,
      source: widget.source,
      anime: widget.anime,
      work: widget.work,
      read: widget.read,
    );
    tabs.add(now);
    unawaited(_restore());
  }

  /// «Открыть браузер» без адреса возвращает прошлые вкладки; ссылка открывается рядом с ними.
  Future<void> _restore() async {
    try {
      final j = jsonDecode(await db.syncValue(_key) ?? 'null');
      if (!mounted || j is! Map) return;
      final old = [for (final t in j['tabs'] as List) BrowserTab.fromJson(t as Map<String, dynamic>)];
      // Та же страница и прежняя серия или глава уступают место новой; остальные вкладки сайта остаются.
      String series(String url) => url.split('?').first.replaceAll(RegExp(r'\d+'), '#');
      final blank = widget.url == null && widget.query.isEmpty && widget.source == 'web';
      setState(() {
        if (blank && old.isNotEmpty) {
          tabs
            ..clear()
            ..addAll(old);
          now = old[(j['at'] as int? ?? 0).clamp(0, old.length - 1)]..used = DateTime.now();
          return;
        }
        // Новая страница того же сайта занимает место прежней: иначе вкладки копились бы от каждой серии.
        final last = old.lastIndexWhere((t) => t.url == now.url || series(t.url) == series(now.url));
        if (last >= 0) old.removeAt(last);
        tabs.insertAll(
          0,
          old.where((t) => t.url != now.url).toList().reversed.take(_most - 1).toList().reversed,
        );
      });
    } catch (_) {
      // Нечитаемый список вкладок не мешает открыть страницу.
    } finally {
      restored = true;
    }
  }

  Future<void> save() async {
    if (!restored) return;
    await db.setSyncValue(
      _key,
      // История выключена — вкладки живут до закрытия программы.
      !ref.read(settingsProvider).saveHistory
          ? 'null'
          : jsonEncode({
              'at': tabs.indexOf(now),
              'tabs': [for (final t in tabs) t.toJson()],
            }),
    );
  }

  void moved(BrowserTab t, String url, String title) {
    t.url = url;
    if (title.isNotEmpty) t.title = title;
    unawaited(save());
    if (t.back == withoutSecrets(url)) return;
    t.back = null;
    if (!ref.read(settingsProvider).saveHistory || url == 'about:blank') return;
    unawaited(
      db
          .into(db.webHistory)
          .insertOnConflictUpdate(
            WebHistoryCompanion.insert(
              url: withoutSecrets(url),
              title: t.title.isEmpty ? withoutSecrets(url) : t.title,
              visitedAt: Value(DateTime.now()),
            ),
          ),
    );
  }

  Future<void> show(BrowserTab t) async {
    if (t != now) await now.page.currentState?.rest();
    if (!mounted) return;
    setState(() {
      now = t;
      t.used = DateTime.now();
    });
    unawaited(save());
  }

  Future<void> add([String? url]) => show(() {
    final t = BrowserTab(url: url ?? webSource(ref.read(settingsProvider)).home, source: 'web');
    tabs.add(t);
    return t;
  }());

  void remove(BrowserTab t) {
    final i = tabs.indexOf(t);
    tabs.remove(t);
    if (tabs.isEmpty) {
      unawaited(db.setSyncValue(_key, 'null'));
      return context.pop();
    }
    if (t == now) {
      now = tabs[i.clamp(0, tabs.length - 1)];
      now.used = DateTime.now();
    }
    setState(() {});
    unawaited(save());
  }

  Future<void> list(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, redraw) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          ListTile(
            leading: const Icon(Icons.add_rounded),
            title: Text(tr('Новая вкладка')),
            onTap: () {
              Navigator.pop(c);
              add();
            },
          ),
          for (final t in tabs)
            ListTile(
              selected: t == now,
              leading: const Icon(Icons.tab_rounded),
              title: Text(t.title.isEmpty ? t.url : t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(Uri.tryParse(t.url)?.host ?? t.url),
              trailing: IconButton(
                tooltip: tr('Закрыть вкладку'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  if (tabs.length == 1) Navigator.pop(c);
                  remove(t);
                  if (tabs.isNotEmpty) redraw(() {});
                },
              ),
              onTap: () {
                Navigator.pop(c);
                show(t);
              },
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final seen = tabs.where((t) => t.used != null).toList()..sort((a, b) => b.used!.compareTo(a.used!));
    final live = seen.take(_live).toSet()..add(now);
    return Stack(
      children: [
        for (final t in tabs)
          if (live.contains(t))
            Positioned.fill(
              key: ValueKey(t.id),
              child: Offstage(
                offstage: t != now,
                child: TickerMode(
                  enabled: t == now,
                  child: ExcludeFocus(
                    excluding: t != now,
                    child: WebPlayerScreen(
                      key: t.page,
                      query: t.query,
                      source: t.source,
                      url: t.url,
                      anime: t.anime,
                      work: t.work,
                      read: t.read,
                      browser: this,
                      tab: t,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

/// Закладки по папкам и история посещений.
class WebShelfScreen extends ConsumerStatefulWidget {
  const WebShelfScreen({super.key, this.history = false});
  final bool history;
  @override
  ConsumerState<WebShelfScreen> createState() => _WebShelfScreenState();
}

class _WebShelfScreenState extends ConsumerState<WebShelfScreen> {
  late final AppDatabase db = ref.read(dbProvider);
  late final marks = (db.select(
    db.bookmarks,
  )..orderBy([(t) => OrderingTerm(expression: t.folder), (t) => OrderingTerm(expression: t.title)])).watch();
  late final visits =
      (db.select(db.webHistory)
            ..orderBy([(t) => OrderingTerm(expression: t.visitedAt, mode: OrderingMode.desc)])
            ..limit(500))
          .watch();
  String filter = '';

  /// Закладка внутри страницы: удобное чтение откроется на том же абзаце.
  Future<void> _page(String target) async {
    final [url, ...at] = target.split('#koe=');
    if (at.isNotEmpty) await db.setSyncValue(webPlaceKey(url), at.first);
    if (mounted) openSource(context, query: '', source: 'web', url: url, read: true);
  }

  /// Закладка сайта открывается в браузере, закладка страницы — в читалке.
  void _open(Bookmark b) => b.kind == 'web'
      ? openSource(context, query: '', source: 'web', url: b.target)
      : b.target.startsWith('http')
      ? _page(b.target)
      : context.push(b.target);

  Future<void> _edit(Bookmark b, String what) async {
    final v = await askText(
      context,
      switch (what) {
        'name' => tr('Название закладки'),
        'folder' => tr('Папка'),
        _ => tr('Заметка'),
      },
      initial: switch (what) {
        'name' => b.title,
        'folder' => b.folder,
        _ => b.note ?? '',
      },
      help: what == 'folder' ? tr('Новая папка появится сама. Пустое поле — без папки.') : null,
      lines: what == 'note' ? 4 : 1,
    );
    if (v == null || what == 'name' && v.isEmpty) return;
    await (db.update(db.bookmarks)..where((t) => t.id.equals(b.id))).write(switch (what) {
      'name' => BookmarksCompanion(title: Value(v)),
      'folder' => BookmarksCompanion(folder: Value(v)),
      _ => BookmarksCompanion(note: Value(v.isEmpty ? null : v)),
    });
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex: widget.history ? 1 : 0,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('Закладки и история')),
        bottom: TabBar(
          tabs: [
            Tab(text: tr('Закладки')),
            Tab(text: tr('История браузера')),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => filter = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: tr('Найти по названию или адресу'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(child: TabBarView(children: [_marks(), _history()])),
        ],
      ),
    ),
  );

  bool _fits(String a, String b) => '$a $b'.toLowerCase().contains(filter);

  Widget _marks() => StreamBuilder(
    stream: marks,
    builder: (context, s) {
      final l = [
        for (final b in s.data ?? const <Bookmark>[])
          if (_fits('${b.title} ${b.note ?? ''}', b.target)) b,
      ];
      if (l.isEmpty) {
        return EmptyState(
          icon: Icons.bookmark_border_rounded,
          title: tr('Закладок нет'),
          text: tr('Их ставят в меню «Ещё» браузера и кнопкой в читалке.'),
        );
      }
      return ListView(
        children: [
          for (final (i, b) in l.indexed) ...[
            if (i == 0 || l[i - 1].folder != b.folder)
              SectionHeader(b.folder.isEmpty ? tr('Без папки') : b.folder),
            ListTile(
              leading: Icon(b.kind == 'web' ? Icons.public_rounded : Icons.menu_book_rounded),
              title: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                b.note ?? (b.kind == 'web' ? Uri.tryParse(b.target)?.host ?? b.target : tr('страница')),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) => v == 'delete'
                    ? (db.delete(db.bookmarks)..where((t) => t.id.equals(b.id))).go()
                    : _edit(b, v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'name', child: Text(tr('Переименовать'))),
                  PopupMenuItem(value: 'folder', child: Text(tr('Папка'))),
                  PopupMenuItem(value: 'note', child: Text(tr('Заметка'))),
                  PopupMenuItem(value: 'delete', child: Text(tr('Удалить'))),
                ],
              ),
              onTap: () => _open(b),
            ),
          ],
        ],
      );
    },
  );

  Widget _history() => StreamBuilder(
    stream: visits,
    builder: (context, s) {
      final l = [
        for (final h in s.data ?? const <WebHistoryData>[])
          if (_fits(h.title, h.url)) h,
      ];
      if (l.isEmpty) return EmptyState(icon: Icons.history_rounded, title: tr('История пуста'));
      return ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text(tr('Очистить историю браузера')),
            onTap: () async {
              final ok = await confirm(
                context,
                tr('Очистить историю браузера?'),
                tr(
                  'Список «Продолжить чтение» и сохранённые переводы тоже очистятся. Закладки, вкладки и места в видео останутся.',
                ),
                action: tr('Очистить'),
              );
              if (ok) {
                await db.delete(db.webHistory).go();
                await clearWebReads(db);
                await forgetBrowser();
              }
            },
          ),
          for (final h in l)
            ListTile(
              leading: const Icon(Icons.public_rounded),
              title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '${shortDate(h.visitedAt)} ${DateFormat.Hm().format(h.visitedAt)} · ${Uri.tryParse(h.url)?.host ?? ''}',
              ),
              trailing: IconButton(
                tooltip: tr('Удалить из истории'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => (db.delete(db.webHistory)..where((t) => t.url.equals(h.url))).go(),
              ),
              onTap: () => openSource(context, query: '', source: 'web', url: h.url),
            ),
        ],
      );
    },
  );
}
