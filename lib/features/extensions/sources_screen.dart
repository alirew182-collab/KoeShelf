import 'dart:io' show Platform;

import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart' show rootKey;
import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import 'engine.dart';
import 'extensions_repository.dart';
import 'languages.dart';
import 'proven.dart';
import 'source_trouble.dart';

/// «Подключить сайт»: откуда читать. Список сайтов готов сразу, выбирает из него сам человек.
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
  final busy = <String>{}, probing = <String>{};
  bool ready = false, loading = true, adult = false, more = false;

  /// Оставить в списке только сайты 18+, и сколько строк списка показано.
  bool only = false;
  int limit = _page;
  static const _page = 80;
  double? part;
  String? error;

  /// Только что подключённый сайт: кнопка внизу ведёт прямо на него.
  ExtSource? added;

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
        // Своя ссылка важнее: без готового списка экран всё равно работает.
        try {
          await repo.ensureDefault(again: refresh && (await engine.repos()).isEmpty);
        } catch (e) {
          error = errorText(e);
        }
        if (refresh) await repo.refresh(force: true);
        repos = await engine.repos();
        if (refresh && repos.isNotEmpty) await engine.extensions(refresh: true);
        exts = await repo.offers();
      }
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() => loading = false);
  }

  /// На Windows расширениям нужна отдельная программа: скачиваем её только после согласия.
  Future<bool> _prepare({bool agreed = false}) async {
    if (await engine.ready()) return true;
    if (!mounted) return false;
    final ok =
        agreed ||
        await confirm(
          context,
          tr('Скачать {0} для работы сайтов?', [formatBytes(engine.download)]),
          tr(
            'На компьютере для этого нужна бесплатная программа Suwayomi вместе с Java. Скачаем их с официальных страниц один раз и проверим, что файлы не подменили. Всё лежит в папке приложения и работает, только пока вы читаете.',
          ),
          action: tr('Скачать'),
        );
    if (!ok || !mounted) return false;
    setState(() => part = 0);
    try {
      var shown = DateTime.now();
      await repo.prepare((v) {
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
        tr('Свой список сайтов'),
        initial: fits ? copied.trim() : '',
        hint: 'https://…/index.pb',
        help: tr('Вставьте ссылку на список сайтов для Mihon. Её дают на странице самого списка.'),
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

  /// Возраст спрашиваем один раз. Ответ не переносится в копии и стирается вместе с данными.
  Future<bool> _grown() async {
    if (ref.read(settingsProvider).raw['adult_ok'] == '1') return true;
    final ok = await confirm(
      context,
      tr('Сайты для взрослых'),
      tr(
        'На них есть материалы 18+. В общий поиск и в комнаты такие сайты не попадают. Обложки начатого видны в «Моё чтение».',
      ),
      action: tr('Мне есть 18'),
    );
    if (ok && mounted) await ref.read(settingsProvider.notifier).set('adult_ok', '1');
    return ok && mounted;
  }

  Future<void> _install(Ext x) async {
    if (x.adult && !await _grown()) return;
    // Без всплывающей надписи: она закрывала бы кнопку «Читать», которая появляется в этот момент.
    final before = {for (final s in repo.sources) s.id};
    if (mounted) await _do(x, repo.install);
    // Сразу смотрим, читается ли сайт: иначе человек узнал бы об этом только в «Читать».
    if (!mounted) return;
    final want = ref.read(settingsProvider).mangaLangs;
    final fresh = [
      for (final s in repo.sources)
        if (!before.contains(s.id) && (s.pkg.isEmpty || s.pkg == x.pkg)) s,
    ];
    final s = inLangs(fresh, want).firstOrNull;
    // Сайт найден и подключён: поиск больше не нужен, иначе список под ним пуст.
    if (fresh.isNotEmpty) {
      setState(() {
        _find.clear();
        added = s ?? fresh.first;
      });
    }
    if (s == null) return;
    setState(() => probing.add(s.id));
    await repo.probe(s.id);
    if (!mounted) return;
    setState(() => probing.remove(s.id));
    // Строка с причиной вверху списка, а человек может стоять ниже.
    if (repo.problems[s.id] != null) {
      toast(
        context,
        tr('«{0}» подключён, но пока не открылся.', [s.name]),
        label: tr('Что делать'),
        onLabel: () => rootKey.currentContext?.push('/source/${s.id}'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context), r = ref.watch(extensionsProvider);
    return ListenableBuilder(
      listenable: r,
      builder: (context, _) {
        final q = normalize(_find.text), want = ref.watch(settingsProvider).mangaLangs;
        bool mine(Ext x) => fitsLangs(r.langsOf(x), want);
        // У одного сайта бывает полсотни языков: показываем выбранные. Если таких у сайта нет — все.
        final fit = {for (final s in inLangs(r.sources, want)) s.pkg};
        final joined = [
          for (final s in r.sources)
            if (!fit.contains(s.pkg) || fitsLangs([s.lang], want)) s,
        ];
        // На виду только сайты, которые у нас открылись без входа. Остальные — под кнопкой или по названию.
        bool shown(Ext x) => _tested(x) || !_main(x);
        final counts = <String, int>{};
        for (final x in exts) {
          if (!adult && x.adult || only && !x.adult || !more && !shown(x)) continue;
          for (final l in r.langsOf(x)) {
            counts[l] = (counts[l] ?? 0) + 1;
          }
        }
        final installed = [
          for (final x in exts)
            // Остальные отключаются в настройках самого сайта.
            if (x.installed && (x.update || x.error != null || !r.sources.any((s) => s.pkg == x.pkg))) x,
        ];
        final offered = [
          for (final x in exts)
            if (!x.installed &&
                (adult || !x.adult) &&
                (!only || x.adult) &&
                mine(x) &&
                (q.isEmpty ? more || shown(x) : normalize(x.name).contains(q)))
              x,
        ];
        final on = ref.watch(settingsProvider).raw['access_on'] == '1';
        // Сначала сайты только на выбранных языках, потом многоязычные.
        // Проверенные нами — выше остальных, а с разделами 18+ — ниже: в их популярном бывает откровенное.
        int rank(Ext x) =>
            (_tested(x) ? 0 : 8) +
            (needsAccess(x.pkg) && !on ? 4 : 0) +
            (x.mixed || x.adult ? 2 : 0) +
            (r.langsOf(x).every(want.contains) ? 0 : 1);
        offered.sort((a, b) {
          final x = rank(a), y = rank(b);
          return x != y ? x - y : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        final rest = more || q.isNotEmpty
            ? 0
            : exts
                  .where(
                    (x) => !x.installed && (adult || !x.adult) && (!only || x.adult) && mine(x) && !shown(x),
                  )
                  .length;
        final last = r.sources.where((s) => s.id == added?.id).firstOrNull;
        final grown = adult
            ? 0
            : exts.where((x) => !x.installed && x.adult && mine(x) && (more || shown(x))).length;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Подключить сайт')),
            actions: [
              if (ready)
                IconButton(
                  tooltip: tr('Обновить'),
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: loading ? null : () => _load(refresh: true),
                ),
              const SizedBox(width: 8),
            ],
          ),
          bottomNavigationBar: r.sources.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(p, 8, p, 12),
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (last != null) {
                          await ref.read(settingsProvider.notifier).set('manga_site', last.id);
                        }
                        if (context.mounted) context.go('/manga');
                      },
                      icon: const Icon(Icons.auto_stories_rounded),
                      label: Text(
                        last == null ? tr('Читать') : tr('Читать на «{0}»', [last.name]),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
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
                            Text(tr('Готовим программу: {0}%', [(v * 100).round()])),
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
              if (!ready && !loading && part == null)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: EmptyState(
                    icon: Icons.download_rounded,
                    title: tr('Один раз подготовим чтение'),
                    text: tr(
                      'Сайты на компьютере открывает бесплатная программа Suwayomi вместе с Java. Скачаем её с официальных страниц и проверим, что файлы не подменили. Потом появится список сайтов.',
                    ),
                    action: tr('Скачать {0}', [formatBytes(engine.download)]),
                    onAction: () async {
                      if (await _prepare(agreed: true)) await _load();
                    },
                  ),
                ),
              if (ready && r.sources.isEmpty && repos.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                  child: Text(
                    tr(
                      'Выберите, откуда читать, и нажмите «Подключить». Сначала показаны те, что открылись у нас без входа. Ведут их другие люди, за содержимое мы не отвечаем.',
                    ),
                    style: t.textTheme.bodyMedium,
                  ),
                ),
              if (r.sources.isNotEmpty) SectionHeader(tr('Подключены')),
              for (final s in joined)
                ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: p),
                  leading: Icon(
                    r.problems[s.id] == null ? Icons.extension_outlined : Icons.error_outline_rounded,
                    color: r.problems[s.id] == null ? null : t.colorScheme.error,
                  ),
                  title: Text(s.name),
                  subtitle: Text(
                    r.problem(s.id) ??
                        [
                          if (probing.contains(s.id))
                            tr('Проверяем…')
                          else if (r.working.contains(s.id))
                            tr('Работает'),
                          languageName(s.lang),
                          if (s.adult) '18+',
                          if (s.mixed) tr('есть разделы 18+'),
                        ].join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: tr('Вход и настройки сайта'),
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => context.push(sourceSettingsRoute(s)),
                  ),
                  onTap: () => context.push('/source/${s.id}'),
                ),
              if (joined.length < r.sources.length)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 4, p, 12),
                  child: Text(
                    tr('Ещё на других языках: {0}. Чтобы увидеть их, отметьте язык ниже.', [
                      r.sources.length - joined.length,
                    ]),
                    style: t.textTheme.bodySmall,
                  ),
                ),
              if (repos.isEmpty && !loading && ready)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 24, p, 0),
                  child: Text(
                    tr(
                      'Списка сайтов нет. Нажмите «Обновить» вверху или добавьте свой список по ссылке для Mihon.',
                    ),
                    style: t.textTheme.bodyMedium,
                  ),
                ),
              if (repos.isNotEmpty) ...[
                SectionHeader(tr('Можно подключить')),
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 0, p, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('На каком языке читать'), style: t.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      LanguageBar(counts),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(p, 0, p, 8),
                  child: TextField(
                    controller: _find,
                    onChanged: (_) => setState(() => limit = _page),
                    decoration: InputDecoration(
                      hintText: tr('Название сайта'),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                // Вместе с обычными сайты 18+ стоят в самом низу: без отбора до них не долистать.
                if (adult)
                  Padding(
                    padding: EdgeInsets.fromLTRB(p, 0, p, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FilterChip(
                        label: Text(tr('Только 18+')),
                        selected: only,
                        onSelected: (v) => setState(() {
                          only = v;
                          limit = _page;
                        }),
                      ),
                    ),
                  ),
                for (final x in offered.take(limit)) _row(x, p),
                if (offered.length > limit)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p, vertical: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: () => setState(() => limit += _page),
                        child: Text(tr('Показать ещё: {0}', [offered.length - limit])),
                      ),
                    ),
                  ),
                if (rest > 0 && !loading)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p - 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => more = true),
                        child: Text(tr('Показать сайты, которые у нас не открылись: {0}', [rest])),
                      ),
                    ),
                  ),
                if (offered.isEmpty && !loading)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p, vertical: 8),
                    child: Text(
                      q.isEmpty
                          ? tr('На выбранных языках ничего не нашлось. Отметьте ещё один язык.')
                          : tr('Такого сайта нет. Проверьте название или отметьте ещё один язык.'),
                    ),
                  ),
                if (grown > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p - 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () async {
                          if (await _grown()) {
                            setState(() {
                              adult = only = true;
                              limit = _page;
                            });
                          }
                        },
                        child: Text(tr('Показать сайты 18+: {0}', [grown])),
                      ),
                    ),
                  ),
                if (installed.isNotEmpty) ...[
                  SectionHeader(tr('Требуют внимания')),
                  for (final x in installed) _row(x, p),
                ],
              ],
              if (repos.isNotEmpty || part == null && (ready || widget.add != null))
                ExpansionTile(
                  tilePadding: EdgeInsets.symmetric(horizontal: p),
                  initiallyExpanded: repos.isEmpty,
                  title: Text(tr('Для опытных: списки сайтов')),
                  children: [
                    for (final x in repos)
                      ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: p),
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text(x.name),
                        subtitle: Text(
                          x.key.toLowerCase() == defaultRepoKey
                              ? tr('Подключён сразу. Сайты в нём ведут другие люди.')
                              : tr('{0} · добавили вы, мы не проверяли', [
                                  Uri.tryParse(x.url)?.host ?? x.url,
                                ]),
                        ),
                        trailing: IconButton(
                          tooltip: tr('Убрать список'),
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            if (!await confirm(
                              context,
                              tr('Убрать «{0}»?', [x.name]),
                              Platform.isAndroid
                                  ? tr('Его сайты отключатся, пока вы не добавите эту ссылку снова.')
                                  : tr('Подключённые сайты останутся, но перестанут обновляться.'),
                              action: tr('Убрать'),
                            )) {
                              return;
                            }
                            if (context.mounted) await guard(context, () => r.removeRepo(x.url));
                            await _load();
                          },
                        ),
                      ),
                    // Кнопка в самом списке: поверх него она закрывала текст.
                    if (part == null && (ready || widget.add != null))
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
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  /// Из основного списка: чужой мог взять имя проверенного сайта себе.
  bool _main(Ext x) => repos.any((r) => r.url == x.repo && r.key.toLowerCase() == defaultRepoKey);
  bool _tested(Ext x) => proven(x.pkg) && _main(x);

  Widget _row(Ext x, double p) {
    final langs = repo.langsOf(x), want = ref.read(settingsProvider).mangaLangs;
    final known = langs.where(want.contains).toList();
    final note = [
      // У многоязычного сайта называем выбранные языки, а не все сорок.
      if (langs.length == 1)
        languageName(langs.single)
      else ...[
        for (final l in known.take(3)) languageName(l),
        tr('языков: {0}', [langs.length]),
      ],
      if (repo.sites[x.pkg]?.home case final String h when h.isNotEmpty) h else x.version,
      if (_main(x) && !_tested(x)) tr('у нас не открылся'),
      if (_main(x) && needsAccess(x.pkg) && ref.read(settingsProvider).raw['access_on'] != '1')
        tr('откроется, если включить «Доступ»'),
      if (x.repo.isNotEmpty && !_main(x))
        tr('список: {0}', [repos.where((r) => r.url == x.repo).firstOrNull?.name ?? x.repo]),
      if (x.adult) '18+',
      if (x.mixed) tr('есть разделы 18+'),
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
          ? FilledButton.tonal(onPressed: () => _install(x), child: Text(tr('Подключить')))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (x.update)
                  TextButton(onPressed: () => _do(x, repo.install), child: Text(tr('Обновить версию'))),
                IconButton(
                  tooltip: tr('Отключить'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    if (await confirm(
                          context,
                          tr('Отключить «{0}»?', [x.name]),
                          tr('Скачанные главы и место чтения останутся. Новые главы оттуда не откроются.'),
                          action: tr('Отключить'),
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
    context.push('/sources');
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
            title: Text(tr('Подключить другой сайт')),
            onTap: () => Navigator.pop(c, ''),
          ),
        ],
      ),
    ),
  );
  if (id == null || !context.mounted) return false;
  if (id.isEmpty) {
    context.push('/sources');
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
