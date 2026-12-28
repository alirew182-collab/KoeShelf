import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';

typedef Guide = ({
  String id,
  String title,
  String intro,
  List<String> steps,
  String tools,
  String example,
  List<String> mistakes,
  List<String> checklist,
  List<({String title, String url})> links,
});

Future<List<Guide>> loadGuides(String language) async => [
  for (final g in jsonDecode(await rootBundle.loadString('assets/guides_$language.json')) as List)
    (
      id: (g as Map)['id'] as String,
      title: g['title'] as String,
      intro: g['intro'] as String,
      steps: (g['steps'] as List).cast<String>(),
      tools: g['tools'] as String,
      example: g['example'] as String,
      mistakes: (g['mistakes'] as List).cast<String>(),
      checklist: (g['checklist'] as List).cast<String>(),
      links: [
        for (final l in g['links'] as List) (title: (l as Map)['title'] as String, url: l['url'] as String),
      ],
    ),
];

final guidesProvider = FutureProvider<List<Guide>>(
  (ref) => loadGuides(ref.watch(settingsProvider.select((s) => s.locale))),
);

class GuidesScreen extends ConsumerWidget {
  const GuidesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(guidesProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Помощь'))),
      body: l == null
          ? const Loading()
          : ListView(
              padding: EdgeInsets.symmetric(horizontal: pagePadding(context) - 16, vertical: 8),
              children: [
                for (final (i, g) in l.indexed) ...[
                  if (i == 0 || (g.tools.isEmpty != l[i - 1].tools.isEmpty))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
                      child: Text(
                        g.tools.isEmpty ? tr('Приложение') : tr('Своя озвучка и канал'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ListTile(
                    title: Text(g.title),
                    subtitle: Text(g.intro),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/guides/${g.id}'),
                  ),
                ],
              ],
            ),
    );
  }
}

class GuideScreen extends ConsumerWidget {
  const GuideScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(guidesProvider).value?.where((g) => g.id == id).firstOrNull;
    final t = Theme.of(context).textTheme;
    if (g == null) return Scaffold(appBar: AppBar(), body: const Loading());
    // Отметки списка проверки сохраняются: к ролику возвращаются не за один раз.
    final key = 'guide_$id', done = (ref.watch(settingsProvider).raw[key] ?? '').split(',').toSet();
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 8),
      child: Text(s, style: t.titleLarge),
    );
    Widget row(String mark, String s) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 30, child: Text(mark, style: t.bodyLarge)),
          Expanded(child: Text(s, style: t.bodyLarge)),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(g.title)),
      body: SelectionArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pagePadding(context), 8, pagePadding(context), 40),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.intro, style: t.titleMedium!.copyWith(height: 1.45)),
                    head(tr('Шаги')),
                    for (final (i, s) in g.steps.indexed) row('${i + 1}.', s),
                    if (g.tools.isNotEmpty) ...[
                      head(tr('Инструменты')),
                      Text(g.tools, style: t.bodyLarge),
                      head(tr('Пример')),
                      Text(g.example, style: t.bodyLarge),
                    ],
                    if (g.mistakes.isNotEmpty) head(tr('Частые ошибки')),
                    for (final s in g.mistakes) row('—', s),
                    if (g.checklist.isNotEmpty) head(tr('Проверьте себя')),
                    for (final (i, s) in g.checklist.indexed)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(s),
                        value: done.contains('$i'),
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .set(key, ({...done, if (v!) '$i'}..removeAll([if (!v) '$i', ''])).join(',')),
                      ),
                    if (g.links.isNotEmpty) head(tr('Официальные страницы')),
                    for (final l in g.links)
                      TextButton.icon(
                        onPressed: () => openUrl(context, l.url),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(l.title),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
