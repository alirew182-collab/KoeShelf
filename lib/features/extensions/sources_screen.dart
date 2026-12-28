import 'dart:io' show Platform;

import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../chapters/chapters_list.dart' show chapterLanguages;
import 'engine.dart';
import 'extensions_repository.dart';

String languageName(String code) => switch (code.toLowerCase()) {
  'all' || 'multi' || '' => tr('Все языки'),
  final c => chapterLanguages[c.split('-').first] ?? c.toUpperCase(),
};

/// «Источники»: откуда приложение берёт главы. MangaDex встроен, остальное подключает сам человек.
class SourcesScreen extends ConsumerStatefulWidget {
  const SourcesScreen({super.key, this.add});

  /// Ссылка на репозиторий, с которой приложение открыли.
  final String? add;
  @override
  ConsumerState<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends ConsumerState<SourcesScreen> {
  final _find = TextEditingController();
  var repos = <ExtRepo>[];
  var exts = <Ext>[];
  final busy = <String>{};
  bool ready = false, loading = true, any = false;
  double? part;
  String? error;

  ExtensionsRepository get repo => ref.read(extensionsProvider);
  ExtensionEngine get engine => ref.read(extensionEngineProvider);

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (mounted && widget.add != null) _add(widget.add);
    });
  }

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await repo.load();
      ready = await engine.ready();
      if (ready) {
        if (refresh) await repo.refresh(force: true);
        repos = await engine.repos();
        exts = await engine.extensions(refresh: refresh && repos.isNotEmpty);
      }
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() => loading = false);
  }

  /// На Windows расширениям нужна отдельная программа: скачиваем её только после согласия.
  Future<bool> _prepare() async {
    if (await engine.ready()) return true;
    if (!mounted) return false;
    final ok = await confirm(
      context,
      tr('Скачать {0} для работы источников?', [formatBytes(engine.download)]),
      tr(
        'На компьютере источники выполняет открытая программа Suwayomi вместе с Java. Скачаем их с официальных страниц один раз и проверим, что файлы не подменили. Всё лежит в папке приложения и работает, только пока вы читаете.',
      ),
      action: tr('Скачать'),
    );
    if (!ok || !mounted) return false;
    setState(() => part = 0);
    try {
      var shown = DateTime.now();
      await engine.prepare((v) {
        if (!mounted || DateTime.now().difference(shown).inMilliseconds < 200) return;
        shown = DateTime.now();
        setState(() => part = v);
      });
      return true;
    } catch (e) {
      if (mounted && !(e is DioException && e.type == DioExceptionType.cancel)) {
        toast(context, errorText(e));
      }
      return false;
    } finally {
      if (mounted) setState(() => part = null);
    }
  }

  Future<void> _add([String? given]) async {
    var link = given;
    if (link == null) {
      final copied =
          (await Clipboard.getData(Clipboard.kTextPlain).catchError((Object _) => null))?.text ?? '';
      if (!mounted) return;
      final fits =
          ExtensionsRepository.repoAddress(copied) != null &&
          (copied.contains('.json') || copied.contains('.pb') || copied.contains('url='));
      link = await askText(
        context,
        tr('Добавить репозиторий'),
        initial: fits ? copied.trim() : '',
        hint: 'https://…/index.min.json',
        help: tr('Вставьте ссылку на репозиторий расширений. Её дают на странице самого репозитория.'),
        action: tr('Дальше'),
      );
    }
    if (link == null || link.isEmpty || !mounted) return;
    final url = ExtensionsRepository.repoAddress(link);
    if (url == null) {
      return toast(context, tr('Это не адрес репозитория. Нужна ссылка, которая начинается с https://'));
    }
    final ok = await confirm(
      context,
      tr('Подключить {0}?', [Uri.parse(url).host]),
      tr(
        'Адрес: {0}\n\nМы этот репозиторий не проверяли. Расширение — это программа: она работает с правами приложения и сама решает, на какие сайты ходить. Подключайте только то, чему доверяете.',
        [url],
      ),
      action: tr('Подключить'),
    );
    if (!ok || !mounted || !await _prepare() || !mounted) return;
    setState(() => loading = true);
    final r = await guard(context, () => repo.addRepo(url));
    await _load();
    if (r != null && mounted) {
      toast(context, tr('«{0}» подключён. Теперь выберите, что установить.', [r.name]));
    }
  }

  Future<void> _do(Ext x, Future<void> Function(String pkg) f, {String? done}) async {
    if (!busy.add(x.pkg)) return;
    setState(() {});
    await guard(context, () => f(x.pkg), done: done);
    busy.remove(x.pkg);
    await _load();
  }

  Future<void> _install(Ext x) async {
    if (x.adult &&
        !await confirm(
          context,
          tr('Источник для взрослых'),
          tr('«{0}» помечен как источник с материалами 18+. Он не попадёт в общий поиск.', [x.name]),
          action: tr('Мне есть 18, установить'),
        )) {
      return;
    }
    if (mounted) await _do(x, repo.install, done: tr('«{0}» установлен. Можно искать и читать.', [x.name]));
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context), r = ref.watch(extensionsProvider);
    return ListenableBuilder(
      listenable: r,
      builder: (context, _) {
        final q = normalize(_find.text), lang = ref.watch(settingsProvider).contentLanguage;
        bool mine(Ext x) =>
            any || q.isNotEmpty || {'all', 'multi', lang}.contains(x.lang.toLowerCase().split('-').first);
        final installed = [
          for (final x in exts)
            if (x.installed) x,
        ];
        final offered = [
          for (final x in exts)
            if (!x.installed && mine(x) && (q.isEmpty || normalize(x.name).contains(q))) x,
        ];
        final hidden = exts.where((x) => !x.installed && !mine(x)).length;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Источники')),
            actions: [
              if (repos.isNotEmpty)
                IconButton(
                  tooltip: tr('Проверить обновления'),
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: loading ? null : () => _load(refresh: true),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              if (loading) const LinearProgressIndicator(minHeight: 2) else const SizedBox(height: 2),
              if (part case final v?)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Готовим источники: {0}%', [(v * 100).round()])),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: v),
                          ],
                        ),
                      ),
                      TextButton(onPressed: engine.stopPreparing, child: Text(tr('Отмена'))),
                    ],
                  ),
                ),
              if (error case final e?)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                  child: Text(e, style: TextStyle(color: t.colorScheme.error)),
                ),
              SectionHeader(tr('Подключены')),
              ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: p),
                leading: const Icon(Icons.verified_outlined),
                title: const Text('MangaDex'),
                subtitle: Text(tr('Встроен и работает сразу. Главы на многих языках, без оплаты.')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.go('/catalog'),
              ),
              for (final s in r.sources)
                ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: p),
                  leading: Icon(
                    r.problems[s.id] == null ? Icons.extension_outlined : Icons.error_outline_rounded,
                    color: r.problems[s.id] == null ? null : t.colorScheme.error,
                  ),
                  title: Text(s.name),
                  subtitle: Text(
                    r.problems[s.id] ??
                        [languageName(s.lang), if (s.adult) '18+', tr('добавили вы')].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/source/${s.id}'),
                ),
              if (installed.isNotEmpty) ...[
                SectionHeader(tr('Установленные расширения')),
                for (final x in installed) _row(x, p),
              ],
              if (repos.isEmpty && !loading)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 24, p, 0),
                  child: Text(
                    tr(
                      'Не хватает произведений? Другие сайты подключаются по ссылке на набор источников для Mihon. Есть такая ссылка — нажмите «Добавить по ссылке», и сайты появятся здесь, в поиске и на карточках. Без неё всё остальное работает как обычно.',
                    ),
                    style: t.textTheme.bodyMedium,
                  ),
                ),
              // Кнопка в самом списке: поверх него она закрывала текст.
              if (part == null)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: loading ? null : _add,
                      icon: const Icon(Icons.add_link_rounded),
                      label: Text(tr('Добавить по ссылке')),
                    ),
                  ),
                ),
              if (repos.isNotEmpty) ...[
                SectionHeader(tr('Можно установить')),
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 0, p, 8),
                  child: TextField(
                    controller: _find,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: tr('Название расширения'),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                for (final x in offered.take(80)) _row(x, p),
                if (offered.length > 80)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p, vertical: 8),
                    child: Text(tr('Показаны первые 80. Уточните название.'), style: t.textTheme.bodySmall),
                  ),
                if (offered.isEmpty && !loading)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p, vertical: 8),
                    child: Text(tr('Ничего не нашлось')),
                  ),
                if (hidden > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p - 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => any = true),
                        child: Text(tr('Показать на других языках: {0}', [hidden])),
                      ),
                    ),
                  ),
                SectionHeader(tr('Репозитории')),
                for (final x in repos)
                  ListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: p),
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(x.name),
                    subtitle: Text(
                      tr('{0} · добавили вы, мы не проверяли', [Uri.tryParse(x.url)?.host ?? x.url]),
                    ),
                    trailing: IconButton(
                      tooltip: tr('Убрать репозиторий'),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (!await confirm(
                          context,
                          tr('Убрать «{0}»?', [x.name]),
                          Platform.isAndroid
                              ? tr('Его источники выключатся, пока вы не добавите эту ссылку снова.')
                              : tr('Установленные расширения останутся, но перестанут обновляться.'),
                          action: tr('Убрать'),
                        )) {
                          return;
                        }
                        if (context.mounted) await guard(context, () => r.removeRepo(x.url));
                        await _load();
                      },
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _row(Ext x, double p) {
    final note = [
      languageName(x.lang),
      x.version,
      if (x.adult) '18+',
      if (x.obsolete) tr('больше не поддерживается'),
    ].join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: p),
      title: Text(x.name),
      subtitle: Text(
        x.error == null ? note : extError(x.error!, '').message,
        style: x.error == null ? null : TextStyle(color: Theme.of(context).colorScheme.error),
      ),
      trailing: busy.contains(x.pkg)
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
          : !x.installed
          ? FilledButton.tonal(onPressed: () => _install(x), child: Text(tr('Установить')))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (x.update) TextButton(onPressed: () => _do(x, repo.install), child: Text(tr('Обновить'))),
                IconButton(
                  tooltip: tr('Удалить расширение'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    if (await confirm(
                          context,
                          tr('Удалить «{0}»?', [x.name]),
                          tr('Скачанные главы и место чтения останутся. Новые главы из него не откроются.'),
                          action: tr('Удалить'),
                        ) &&
                        mounted) {
                      await _do(x, repo.remove);
                    }
                  },
                ),
              ],
            ),
    );
  }
}

/// «Читать из…»: где искать это произведение. Возвращает true, если источник выбран.
Future<bool> pickSource(
  BuildContext context,
  WidgetRef ref, {
  required int work,
  required String title,
}) async {
  final r = ref.read(extensionsProvider);
  await r.load();
  final linked = {for (final s in await r.linked(work)) s.id};
  if (!context.mounted) return false;
  if (r.sources.isEmpty) {
    context.go('/sources');
    return false;
  }
  final id = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.8),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          for (final s in r.sources)
            ListTile(
              leading: Icon(linked.contains(s.id) ? Icons.check_circle_rounded : Icons.extension_outlined),
              title: Text(s.name),
              subtitle: Text(
                linked.contains(s.id)
                    ? tr('Главы уже берутся отсюда. Нажмите, чтобы выбрать другое произведение.')
                    : languageName(s.lang),
              ),
              trailing: linked.contains(s.id)
                  ? IconButton(
                      tooltip: tr('Не брать отсюда'),
                      icon: const Icon(Icons.link_off_rounded),
                      onPressed: () => Navigator.pop(c, '-${s.id}'),
                    )
                  : null,
              onTap: () => Navigator.pop(c, s.id),
            ),
          ListTile(
            leading: const Icon(Icons.add_rounded),
            title: Text(tr('Все источники')),
            onTap: () => Navigator.pop(c, ''),
          ),
        ],
      ),
    ),
  );
  if (id == null || !context.mounted) return false;
  if (id.isEmpty) {
    context.go('/sources');
    return false;
  }
  if (id.startsWith('-')) {
    await r.unlink(work, id.substring(1));
    return true;
  }
  return await context.push<bool>(
        Uri(path: '/source/$id', queryParameters: {'q': title, 'work': '$work'}).toString(),
      ) ??
      false;
}
