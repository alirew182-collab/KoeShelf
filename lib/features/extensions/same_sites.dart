import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../rooms/room_client.dart';
import '../../shared/format.dart' show formatBytes;
import 'extensions_repository.dart';

/// Сайты ведущего, которых у этого участника нет.
List<RoomSource> missingSites(RoomClient room, ExtensionsRepository repo) =>
    room.isHost || !extensionsPossible
    ? const []
    : [
        for (final s in room.sources)
          if (repo.source(s.id) == null) s,
      ];

Future<void>? _offering;

/// «Подключить те же сайты?» Сам вопрос задаётся про каждый сайт один раз за комнату; [again] — человек нажал кнопку.
Future<void> offerSameSites(BuildContext context, WidgetRef ref, {bool again = false}) =>
    _offering ??= _offer(context, ref, again).whenComplete(() => _offering = null);

Future<void> _offer(BuildContext context, WidgetRef ref, bool again) async {
  final room = ref.read(roomProvider), repo = ref.read(extensionsProvider);
  final engine = ref.read(extensionEngineProvider);
  if (!extensionsPossible) return;
  await repo.load();
  final ready = await engine.ready();
  final missing = [
    for (final s in missingSites(room, repo))
      if (room.asked.add(s.id) || again) s,
  ];
  if (missing.isEmpty || !context.mounted) return;
  final host = room.members.where((m) => m.id == room.host).firstOrNull?.name ?? '—';
  final chosen = {for (final s in missing) s.pkg};
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(tr('Подключить те же сайты?')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Отсюда читает {0}. С ними главы откроются и у вас.', [host])),
                const SizedBox(height: 8),
                for (final s in missing)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.name),
                    value: chosen.contains(s.pkg),
                    onChanged: (v) => set(() => v! ? chosen.add(s.pkg) : chosen.remove(s.pkg)),
                  ),
                if (!ready) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Один раз скачаем программу, которая открывает сайты на компьютере: Suwayomi и Java, {0}.',
                      [formatBytes(engine.download)],
                    ),
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Не сейчас'))),
          FilledButton(
            onPressed: chosen.isEmpty ? null : () => Navigator.pop(c, true),
            child: Text(tr('Подключить')),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  final now = ValueNotifier(tr('Готовим список сайтов…'));
  final failed = <String>[];
  final nav = Navigator.of(context, rootNavigator: true);
  final wait = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _Progress(now, engine.stopPreparing),
  );
  nav.push(wait);
  String? wrong;
  try {
    if (!ready) await engine.prepare((v) => now.value = tr('Готовим программу: {0}%', [(v * 100).round()]));
    now.value = tr('Готовим список сайтов…');
    await repo.ensureDefault();
    // Имя расширения пришло от другого человека: ставим только то, что есть в основном списке, и не 18+.
    final main = {
      for (final r in await engine.repos())
        if (r.key.toLowerCase() == defaultRepoKey) r.url,
    };
    final all = {
      for (final x in await repo.offers())
        if (main.contains(x.repo) && !x.adult) x.pkg: x,
    };
    final todo = missing.where((s) => chosen.contains(s.pkg)).toList();
    for (final (i, s) in todo.indexed) {
      final x = all[s.pkg];
      if (x == null) {
        failed.add(s.name);
        continue;
      }
      now.value = tr('Подключаем {0}: {1} из {2}', [x.name, i + 1, todo.length]);
      try {
        await repo.install(s.pkg);
        if (repo.source(s.id) == null) failed.add(x.name);
      } catch (_) {
        failed.add(x.name);
      }
    }
  } on DioException catch (e) {
    if (e.type != DioExceptionType.cancel) wrong = errorText(e);
  } catch (e) {
    wrong = errorText(e);
  }
  if (wait.isActive) nav.removeRoute(wait);
  if (!context.mounted) return;
  if (wrong != null) return toast(context, wrong);
  if (failed.isNotEmpty) toast(context, tr('Не подключились: {0}. Остальное готово.', [failed.join(', ')]));
  if (again && room.inside && room.mode == RoomMode.follow) room.resync();
}

class _Progress extends StatelessWidget {
  const _Progress(this.now, this.onStop);
  final ValueListenable<String> now;
  final VoidCallback onStop;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      content: Row(
        children: [
          const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 20),
          Expanded(
            child: ValueListenableBuilder(valueListenable: now, builder: (_, v, _) => Text(v)),
          ),
        ],
      ),
      actions: [TextButton(onPressed: onStop, child: Text(tr('Отмена')))],
    ),
  );
}
