import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import 'speech.dart';

/// Полоса чтения вслух: кнопки, скорость, голос, таймер сна. Видна, пока что-то читается.
class SpeechBar extends ConsumerWidget {
  const SpeechBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(speechProvider), t = Theme.of(context);
    if (!s.active && s.error == null) return const SizedBox.shrink();
    return Material(
      color: t.colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (s.active)
              LinearProgressIndicator(
                minHeight: 2,
                value: s.loading ? null : (s.index + 1) / s.sentences.length,
                semanticsLabel: tr('Прочитано вслух'),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(
                s.error ?? tr('Читает программа · {0} из {1}', [s.index + 1, s.sentences.length]),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.bodySmall!.copyWith(color: s.error == null ? null : t.colorScheme.error),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: tr('Предыдущий абзац'),
                    icon: const Icon(Icons.first_page_rounded),
                    onPressed: () => s.paragraph(-1),
                  ),
                  IconButton(
                    tooltip: tr('Предыдущее предложение'),
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: s.previous,
                  ),
                  IconButton.filled(
                    tooltip: s.playing ? tr('Пауза') : tr('Читать'),
                    icon: Icon(s.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    onPressed: s.toggle,
                  ),
                  IconButton(
                    tooltip: tr('Следующее предложение'),
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: s.next,
                  ),
                  IconButton(
                    tooltip: tr('Следующий абзац'),
                    icon: const Icon(Icons.last_page_rounded),
                    onPressed: () => s.paragraph(1),
                  ),
                  PopupMenuButton<double>(
                    tooltip: tr('Скорость чтения'),
                    onSelected: (v) async {
                      await s.set('tts_rate', v);
                      if (s.playing) await s.go(s.index);
                    },
                    itemBuilder: (_) => [
                      for (final v in const [0.7, 0.85, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0, 2.5])
                        CheckedPopupMenuItem(value: v, checked: v == s.rate, child: Text('$v×')),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('${s.rate}×', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  PopupMenuButton<int>(
                    tooltip: tr('Таймер сна'),
                    icon: Icon(
                      Icons.bedtime_outlined,
                      color: s.sleepAt == null ? null : t.colorScheme.primary,
                    ),
                    onSelected: (v) => s.sleep(v == 0 ? null : Duration(minutes: v)),
                    itemBuilder: (_) => [
                      for (final m in const [10, 20, 30, 45, 60])
                        PopupMenuItem(value: m, child: Text(plural(m, 'минута', 'минуты', 'минут'))),
                      if (s.sleepAt != null) PopupMenuItem(value: 0, child: Text(tr('Выключить'))),
                    ],
                  ),
                  IconButton(
                    tooltip: tr('Голос'),
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => showSpeechSettings(context),
                  ),
                  IconButton(
                    tooltip: tr('Закончить чтение вслух'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: s.stop,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showSpeechSettings(BuildContext context) => context.push('/voices');
