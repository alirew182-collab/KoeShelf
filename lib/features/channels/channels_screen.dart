import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../home/home_screen.dart' show refreshChannels;
import '../youtube/video_tile.dart';
import '../sources/sources.dart';
import '../youtube/youtube_api.dart';
import 'channels_repository.dart';
import '../../core/i18n.dart';

final channelListProvider = StreamProvider.autoDispose.family<List<ChannelStats>, String>(
  (ref, state) => ref.watch(channelsProvider).watch(state),
);

class ChannelAvatar extends StatelessWidget {
  const ChannelAvatar(this.c, {super.key, this.size = 48});
  final Channel c;
  final double size;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    // Без ключа API аватара нет: показываем первую букву.
    final letter = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(c.title)?[0] ?? '?';
    return SizedBox.square(
      dimension: size,
      child: c.avatarUrl != null
          ? Cover(c.avatarUrl, title: letter, radius: size / 2, width: size)
          : CircleAvatar(
              backgroundColor: s.surfaceContainerHigh,
              child: Text(
                letter.toUpperCase(),
                style: TextStyle(fontSize: size * 0.4, fontWeight: FontWeight.w700, color: s.primary),
              ),
            ),
    );
  }
}

class ChannelsScreen extends ConsumerStatefulWidget {
  const ChannelsScreen({super.key});
  @override
  ConsumerState<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends ConsumerState<ChannelsScreen> {
  String tab = 'tracked', sort = 'last';
  String? type;
  late String? language = switch (ref.read(settingsProvider).dubLanguage) {
    'all' => null,
    final l => l,
  };
  bool busy = false;

  Future<void> _add() async {
    final v = await askText(
      context,
      tr('Добавить канал'),
      hint: tr('Ссылка, @имя или ID канала'),
      help: tr('Можно вставить несколько ссылок через пробел.'),
      action: tr('Добавить'),
    );
    if (v == null || v.isEmpty || !mounted) return;
    final items = v.split(RegExp(r'[\s,;]+')).where((x) => x.isNotEmpty).toList();
    // Без ключа имя канала узнаём на его странице.
    if (items.length == 1 && !ref.read(youtubeProvider).hasKey) {
      if (YtRef.parse(items.first) case YtHandle(:final handle)) {
        toast(context, tr('Нажмите «Добавить канал» на странице канала.'));
        return openSource(context, query: '', source: 'youtube', url: 'https://www.youtube.com/$handle');
      }
    }
    await _import(items);
  }

  Future<void> _import(List<String> items) async {
    setState(() => busy = true);
    var ok = 0;
    String? last;
    for (final i in items.where((e) => e.isNotEmpty)) {
      try {
        await ref.read(channelsProvider).add(i);
        ok++;
      } catch (e) {
        last = errorText(e);
      }
    }
    if (!mounted) return;
    setState(() => busy = false);
    final done = tr('Добавлено: {0}.', [plural(ok, 'канал', 'канала', 'каналов')]);
    toast(
      context,
      last == null
          ? done
          : ok == 0
          ? last
          : '$done $last',
    );
  }

  Future<void> _importFile() => guard(context, () async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['txt', 'json', 'csv']);
    if (f == null) return;
    final s = utf8.decode(await f.xFile.readAsBytes(), allowMalformed: true);
    final found = RegExp(r'(?:https?://)?(?:www\.)?youtube\.com/[^\s",;]+|UC[\w-]{22}|(?<![\w.])@[\w.\-]{3,}')
        .allMatches(s)
        .map((m) => m[0]!)
        .toSet();
    if (found.isEmpty) throw AppError(tr('В файле нет ссылок на каналы YouTube.'));
    await _import(found.toList());
  });

  Future<void> _discover([String? custom]) async {
    if (!ref.read(youtubeProvider).hasKey) {
      // Без ключа ищем на самом YouTube: на странице канала есть кнопка «Добавить канал».
      toast(context, tr('Откройте канал и нажмите «Добавить канал».'));
      openYoutube(context, custom ?? tr('озвучка манхвы'), channels: true);
      return;
    }
    setState(() => busy = true);
    final lang = ref.read(settingsProvider).dubLanguage;
    final n = await guard(
      context,
      () => ref.read(channelsProvider).discover(language: lang == 'en' ? 'en' : 'ru', custom: custom),
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (n != null) {
      toast(
        context,
        n == 0
            ? tr('Новых каналов не нашлось. Следующий поиск возьмёт другие запросы.')
            : tr('Найдено: {0}.', [plural(n, 'канал', 'канала', 'каналов')]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context);
    final data = ref.watch(channelListProvider(tab));
    var list = [...?data.value];
    if (type != null) list = list.where((c) => c.channel.contentType == type).toList();
    if (language != null) list = list.where((c) => c.channel.language == language).toList();
    if (sort == 'videos') list.sort((a, b) => b.videos.compareTo(a.videos));
    if (sort == 'title') {
      list.sort((a, b) => a.channel.title.toLowerCase().compareTo(b.channel.title.toLowerCase()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Каналы')),
        actions: [
          if (tab == 'candidate')
            IconButton(
              tooltip: tr('Найти новые каналы'),
              icon: const Icon(Icons.travel_explore_rounded),
              onPressed: busy ? null : _discover,
            ),
          IconButton(
            tooltip: tr('Добавить канал'),
            icon: const Icon(Icons.add_rounded),
            onPressed: busy ? null : _add,
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'refresh':
                  await refreshChannels(context, ref);
                case 'import':
                  await _importFile();
                case 'copy':
                  final all =
                      await (ref.read(dbProvider).select(ref.read(dbProvider).channels)
                            ..where((c) => c.state.equals('tracked')))
                          .get();
                  await Clipboard.setData(
                    ClipboardData(
                      text: [for (final c in all) 'https://www.youtube.com/channel/${c.id}'].join('\n'),
                    ),
                  );
                  if (context.mounted) toast(context, tr('Ссылки на каналы скопированы.'));
                case 'query':
                  final q = await askText(
                    context,
                    tr('Поиск каналов'),
                    hint: tr('Например: озвучка манхвы башня'),
                    action: tr('Искать'),
                  );
                  if (q != null && q.isNotEmpty) await _discover(q);
                case _:
                  setState(() => sort = v);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'refresh', child: Text(tr('Обновить все'))),
              PopupMenuItem(value: 'query', child: Text(tr('Искать по своему запросу'))),
              PopupMenuItem(value: 'import', child: Text(tr('Импорт из файла'))),
              PopupMenuItem(value: 'copy', child: Text(tr('Скопировать список'))),
              const PopupMenuDivider(),
              for (final e in {
                'last': tr('Сначала недавние'),
                'videos': tr('По числу озвучек'),
                'title': tr('По названию'),
              }.entries)
                CheckedPopupMenuItem(value: e.key, checked: sort == e.key, child: Text(e.value)),
            ],
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: p, vertical: 4),
              children: [
                Center(
                  child: SegmentedButton(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 'tracked', label: Text(tr('Мои'))),
                      ButtonSegment(value: 'candidate', label: Text(tr('Предложения'))),
                      ButtonSegment(value: 'ignored', label: Text(tr('Скрытые'))),
                    ],
                    selected: {tab},
                    onSelectionChanged: (v) => setState(() => tab = v.first),
                  ),
                ),
                const SizedBox(width: 12),
                for (final k in const ['dub', 'recap', 'audiobook'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(videoTypeLabels[k]!),
                      showCheckmark: false,
                      selected: type == k,
                      onSelected: (v) => setState(() => type = v ? k : null),
                    ),
                  ),
                for (final e in {'ru': tr('Русский'), 'en': tr('Английский')}.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(e.value),
                      showCheckmark: false,
                      selected: language == e.key,
                      onSelected: (v) => setState(() => language = v ? e.key : null),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: data.isLoading
                ? const Loading()
                : list.isEmpty
                ? switch (tab) {
                    'tracked' => EmptyState(
                      icon: Icons.graphic_eq_rounded,
                      title: tr('Вы пока ни на кого не подписаны'),
                      text: tr('Выберите каналы на русском из готового списка или вставьте ссылку на канал.'),
                      action: tr('Открыть предложения'),
                      onAction: () => setState(() => tab = 'candidate'),
                    ),
                    'candidate' => EmptyState(
                      icon: Icons.travel_explore_rounded,
                      title: tr('Предложений не осталось'),
                      text: tr('Поищите новые каналы с озвучкой на YouTube.'),
                      action: tr('Найти каналы'),
                      onAction: _discover,
                    ),
                    _ => EmptyState(icon: Icons.visibility_off_outlined, title: tr('Скрытых каналов нет')),
                  }
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(p - 8, 4, p - 8, 32),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _tile(list[i], t),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tile(ChannelStats s, ThemeData t) {
    final c = s.channel, repo = ref.read(channelsProvider);
    final info = [
      if (c.contentType != null) videoTypeLabels[c.contentType]!,
      if (s.videos > 0) plural(s.videos, 'озвучка', 'озвучки', 'озвучек'),
      if (c.lastVideoAt != null) formatAgo(c.lastVideoAt),
      if (c.dubScore != null) tr('совпадение {0}%', [(c.dubScore! * 100).round()]),
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: ChannelAvatar(c),
      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        c.lastError ?? info,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: c.lastError == null ? null : TextStyle(color: t.colorScheme.error),
      ),
      onTap: () => context.push('/channel/${Uri.encodeComponent(c.id)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: switch (tab) {
          'tracked' => [
            IconButton(
              tooltip: c.favorite ? tr('Убрать из любимых') : tr('В любимые'),
              icon: Icon(
                c.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: c.favorite ? t.colorScheme.primary : null,
              ),
              onPressed: () => repo.update(c.id, ChannelsCompanion(favorite: Value(!c.favorite))),
            ),
          ],
          'candidate' => [
            IconButton(
              tooltip: tr('Скрыть'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () => repo.setState(c.id, 'ignored'),
            ),
            FilledButton.tonal(
              onPressed: () => followChannel(context, ref, c),
              child: Text(tr('Подписаться')),
            ),
          ],
          _ => [TextButton(onPressed: () => repo.setState(c.id, 'candidate'), child: Text(tr('Вернуть')))],
        },
      ),
    );
  }
}

/// Подписка: канал сразу загружается, а названия сопоставляются с каталогом.
Future<void> followChannel(BuildContext context, WidgetRef ref, Channel c) async {
  final repo = ref.read(channelsProvider), matching = ref.read(matchingProvider);
  await repo.setState(c.id, 'tracked');
  if (!context.mounted) return;
  await guard(context, () async {
    await repo.refreshChannel(c.id);
    await matching.run(onlineLimit: 15);
  });
}

Future<void> saveTextFile(BuildContext context, String name, String text) => guard(context, () async {
  final uri = await FilePicker.saveFile(
    fileName: name,
    bytes: utf8.encode(text),
    mimeType: 'application/json',
  );
  if (uri != null && context.mounted) {
    toast(context, Platform.isWindows ? tr('Сохранено: {0}', [uri.toFilePath()]) : tr('Файл сохранён.'));
  }
});
