import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'local_player.dart';
import '../../core/i18n.dart';

/// Полоса текущего файла внизу экрана.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(localPlayerProvider), t = Theme.of(context);
    return ListenableBuilder(
      listenable: p,
      builder: (_, _) {
        final m = p.current;
        if (m == null) return const SizedBox.shrink();
        return Material(
          color: t.colorScheme.surfaceContainerHigh,
          child: InkWell(
            onTap: () => context.push('/play'),
            child: Column(
              children: [
                StreamBuilder(
                  stream: p.player.stream.position,
                  builder: (_, _) {
                    final d = p.player.state.duration.inMilliseconds;
                    return LinearProgressIndicator(
                      minHeight: 2,
                      value: d == 0 ? 0 : (p.player.state.position.inMilliseconds / d).clamp(0, 1),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                  child: Row(
                    children: [
                      Icon(m.kind == 'video' ? Icons.movie_outlined : Icons.headphones_outlined, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      IconButton(
                        tooltip: p.player.state.playing ? tr('Пауза') : tr('Продолжить'),
                        icon: Icon(p.player.state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        onPressed: p.toggle,
                      ),
                      IconButton(
                        tooltip: tr('Закрыть'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: p.close,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
