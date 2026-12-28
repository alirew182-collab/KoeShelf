import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'project.dart';

/// Черновик описания ролика. Пустые места остаются в скобках: приложение их не выдумывает.
String publicationText(Dub d, String title) {
  final names = [
    for (final r in d.roles)
      if (d.lines.any((l) => l.role == r.id && l.kind == 'voice')) r.name,
  ];
  final music = d.lines.any((l) => l.kind == 'import'), synth = d.lines.any((l) => l.kind == 'tts');
  return [
    title,
    '',
    tr('Произведение: [название]'),
    tr('Автор и художник: [имена]'),
    tr('Издатель: [название и ссылка на официальное издание]'),
    tr('Перевод: [кто перевёл]'),
    if (names.isNotEmpty) '${tr('Голоса')}: ${[for (final n in names) '$n — ${tr('[имя]')}'].join(', ')}',
    if (synth) tr('Часть фраз озвучена голосом программы.'),
    if (music) tr('Музыка: [название, автор, лицензия]'),
    tr('Разрешение: [чьё и на что]'),
  ].join('\n');
}

/// Набор для публикации: описание и проверка прав. Публикует только сам человек, на сайте площадки.
class PublishSheet extends ConsumerStatefulWidget {
  const PublishSheet(this.editor, {super.key});
  final DubEditor editor;
  @override
  ConsumerState<PublishSheet> createState() => _PublishSheetState();
}

class _PublishSheetState extends ConsumerState<PublishSheet> {
  late final text = TextEditingController(text: publicationText(widget.editor.dub, widget.editor.title));
  final ok = <int>{};

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final checks = [
      tr('Картинки мои или есть письменное разрешение'),
      tr('Текст и перевод можно озвучивать'),
      tr('Все, чьи голоса звучат, согласны на публикацию'),
      tr('У музыки и звуков есть подходящая лицензия'),
      tr('В описании сказано, что читает программа'),
      tr('Проект прослушан до конца'),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(22, 20, 22, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Набор для публикации'), style: t.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: text,
            minLines: 6,
            maxLines: 14,
            decoration: InputDecoration(labelText: tr('Описание ролика')),
          ),
          const SizedBox(height: 10),
          for (final (i, s) in checks.indexed)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(s),
              value: ok.contains(i),
              onChanged: (v) => setState(() => v! ? ok.add(i) : ok.remove(i)),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: text.text));
                  toast(context, tr('Описание скопировано.'));
                },
                icon: const Icon(Icons.copy_rounded),
                label: Text(tr('Скопировать описание')),
              ),
              FilledButton.icon(
                onPressed: ok.length < checks.length
                    ? null
                    : () => openUrl(context, 'https://studio.youtube.com'),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(tr('Открыть Творческую студию')),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(tr('Приложение ничего не публикует само: ролик загружаете вы.'), style: t.bodySmall),
        ],
      ),
    );
  }
}
