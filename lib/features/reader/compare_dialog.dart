import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import 'translate.dart';

/// Одна фраза двумя переводчиками: время измерено на этом устройстве, а не обещано.
class CompareDialog extends ConsumerStatefulWidget {
  const CompareDialog({super.key});
  @override
  ConsumerState<CompareDialog> createState() => _CompareDialogState();
}

class _CompareDialogState extends ConsumerState<CompareDialog> {
  final text = TextEditingController();
  final results = <String, String>{};
  bool busy = false;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final line = text.text.trim();
    if (line.isEmpty) return;
    final s = ref.read(settingsProvider), to = RegExp('[А-Яа-яЁё]').hasMatch(line) ? 'en' : 'ru';
    final device = ref.read(deviceTranslatorProvider), ai = ref.read(aiProvider);
    setState(() {
      busy = true;
      results.clear();
    });
    Future<void> one(String name, Future<Map<int, String>> Function() f) async {
      final clock = Stopwatch()..start();
      String r;
      try {
        r = (await f())[0] ?? tr('Перевода нет.');
      } catch (e) {
        r = errorText(e);
      }
      if (!mounted) return;
      final sec = (clock.elapsedMilliseconds / 1000).toStringAsFixed(1);
      setState(() => results['$name · ${tr('{0} с', [sec])}'] = r);
    }

    if (s.hasDevice(pairTo(to))) {
      await one(tr('На устройстве'), () => device.translate({0: line}, pairTo(to)));
    }
    if (s.aiPossible && s.textAllowed) {
      await one(tr('Нейросеть'), () => ai.translateLines({0: line}, to, pictures: false));
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      if (results.isEmpty) results[tr('Для этого языка')] = tr('переводчик не подключён.');
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Сравнить переводчики')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: text,
              autofocus: true,
              maxLength: 300,
              minLines: 1,
              maxLines: 4,
              onSubmitted: busy ? null : (_) => _go(),
              decoration: InputDecoration(labelText: tr('Фраза на русском или английском')),
            ),
            for (final e in results.entries) ...[
              const SizedBox(height: 12),
              Text(e.key, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              SelectableText(e.value),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Закрыть'))),
      FilledButton(onPressed: busy ? null : _go, child: Text(busy ? tr('Переводим…') : tr('Перевести'))),
    ],
  );
}
