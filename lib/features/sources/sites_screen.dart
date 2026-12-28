import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../shared/widgets.dart';
import '../player/resume.dart';
import 'sources.dart';
import 'web_reads.dart';
import '../../core/i18n.dart';

/// Стартовая страница браузера: выбор сайта, поиск на нём и то, что там не досмотрено.
class SitesScreen extends ConsumerStatefulWidget {
  const SitesScreen({super.key, this.read = false});

  /// Открыт из раздела «Читать»: свои сайты и своё «Продолжить».
  final bool read;
  @override
  ConsumerState<SitesScreen> createState() => _SitesScreenState();
}

class _SitesScreenState extends ConsumerState<SitesScreen> {
  final text = TextEditingController();

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  /// Строка на странице — это браузер: адрес открывается, запрос ищется во всём интернете.
  void _browse() {
    final q = text.text.trim(), web = webSource(ref.read(settingsProvider));
    openSource(context, query: q, source: 'web', url: q.isEmpty ? null : addressFrom(q, web));
  }

  /// Плитка: с текстом в строке ищем на этом сайте, без него открываем главную.
  void _open(WatchSource x) {
    final q = text.text.trim();
    if (x.id != 'web' && !widget.read) ref.read(settingsProvider.notifier).set('watch_source', x.id);
    openSource(context, query: q, source: x.id, url: q.isEmpty ? x.home : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider), p = pagePadding(context);
    final recent = [if (!widget.read) ...?ref.watch(resumeProvider).value?.where((x) => x.place != null)];
    final reads = widget.read ? ref.watch(webReadsProvider).value ?? const <WebRead>[] : const <WebRead>[];
    final w = isWide(context) ? 288.0 : 232.0;
    final tools = Padding(
      padding: EdgeInsets.symmetric(horizontal: p),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: _browse,
            icon: const Icon(Icons.public_rounded),
            label: Text(tr('Открыть браузер')),
          ),
          OutlinedButton.icon(
            onPressed: () => context.push('/bookmarks'),
            icon: const Icon(Icons.bookmarks_outlined),
            label: Text(tr('Закладки и история')),
          ),
          OutlinedButton.icon(
            onPressed: () => addSource(context, ref, read: widget.read),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Добавить сайт')),
          ),
          Text(tr('Искать через:')),
          for (final e in searchEngines.entries)
            ChoiceChip(
              label: Text(e.value.$1),
              tooltip: tr('Искать через {0}', [e.value.$1]),
              selected: webSource(s).template == e.value.$2,
              onSelected: (_) => ref.read(settingsProvider.notifier).set('search_engine', e.key),
            ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.read ? tr('Читать на сайтах') : tr('Смотреть на сайтах'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(p, 8, p, 16),
            child: TextField(
              controller: text,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _browse(),
              decoration: InputDecoration(
                hintText: tr('Адрес любого сайта или запрос'),
                prefixIcon: const Icon(Icons.public_rounded),
                suffixIcon: IconButton(
                  tooltip: tr('Перейти'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: _browse,
                ),
              ),
            ),
          ),
          if (!widget.read) tools,
          if (recent.isNotEmpty) ...[
            SectionHeader(tr('Продолжить на сайтах')),
            SizedBox(
              height: rowHeight(context, w * 9 / 16 + 56, 46),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: p),
                itemCount: recent.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => SizedBox(
                  width: w,
                  child: ResumeCard(recent[i], key: ValueKey(recent[i].key)),
                ),
              ),
            ),
          ],
          if (reads.isNotEmpty) ...[
            SectionHeader(tr('Продолжить чтение')),
            for (final x in reads.take(6)) WebReadTile(x),
          ],
          SectionHeader(tr('Выберите сайт')),
          if (widget.read)
            Padding(
              padding: EdgeInsets.fromLTRB(p, 0, p, 12),
              child: Text(
                tr(
                  'Откройте главу. Когда появится «Читать удобно», нажмите: останутся текст и картинки. Чужой язык можно перевести, а текст — слушать. На некоторых сайтах есть разделы 18+.',
                ),
              ),
            ),
          SiteGrid(onOpen: _open, start: true, read: widget.read),
          if (widget.read) Padding(padding: const EdgeInsets.only(top: 24), child: tools),
        ],
      ),
    );
  }
}

/// Плитки сайтов: на стартовой странице браузера и поверх уже открытого сайта.
class SiteGrid extends ConsumerWidget {
  const SiteGrid({super.key, required this.onOpen, this.start = false, this.read = false});
  final bool read;

  /// На стартовой странице для интернета и своего сайта есть отдельные кнопки.
  final bool start;
  final void Function(WatchSource x) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), now = currentSource(s), t = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
      child: GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          // Крупным шрифтом в узкой плитке названия не различить.
          maxCrossAxisExtent: MediaQuery.textScalerOf(context).scale(10) > 12.5 ? 520 : 280,
          mainAxisExtent: rowHeight(context, 76, 44),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        children: [
          for (final x in sourcesFor(s, read: read).where((x) => !start || x.id != 'web'))
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onOpen(x),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: t.colorScheme.secondaryContainer,
                        foregroundImage: x.own
                            ? NetworkImage('${Uri.parse(x.home).origin}/favicon.ico')
                            : null,
                        onForegroundImageError: x.own ? (_, _) {} : null,
                        child: Text(x.name.characters.first.toUpperCase()),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              x.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.textTheme.titleSmall,
                            ),
                            Text(
                              x.note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (x.own)
                        PopupMenuButton<String>(
                          tooltip: tr('Настроить сайт'),
                          onSelected: (v) => switch (v) {
                            'last' => openSource(context, query: '', source: x.id, url: x.last),
                            'edit' => editSource(context, ref, x),
                            _ => removeSource(context, ref, x),
                          },
                          itemBuilder: (_) => [
                            if (x.last != null)
                              PopupMenuItem(value: 'last', child: Text(tr('Открыть последнюю страницу'))),
                            PopupMenuItem(value: 'edit', child: Text(tr('Изменить'))),
                            PopupMenuItem(value: 'remove', child: Text(tr('Убрать сайт'))),
                          ],
                        )
                      else if (!read && x.id == now.id)
                        Icon(Icons.check_circle_rounded, size: 18, color: t.colorScheme.primary),
                    ],
                  ),
                ),
              ),
            ),
          if (!start)
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => addSource(context, ref, read: read),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.add_rounded), SizedBox(width: 8), Text(tr('Свой сайт'))],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
