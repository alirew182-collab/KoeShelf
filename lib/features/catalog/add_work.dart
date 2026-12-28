import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../shared/widgets.dart';
import 'remote_work.dart';
import '../../core/i18n.dart';

/// Ручное добавление произведения, которого нет в каталогах.
Future<void> showAddWork(BuildContext context, {String title = ''}) async {
  final id = await showDialog<int>(context: context, builder: (_) => _AddWork(title));
  if (id != null && context.mounted) await context.push('/work/$id');
}

class _AddWork extends ConsumerStatefulWidget {
  const _AddWork(this.title);
  final String title;
  @override
  ConsumerState<_AddWork> createState() => _AddWorkState();
}

class _AddWorkState extends ConsumerState<_AddWork> {
  late final title = TextEditingController(text: widget.title);
  final alt = TextEditingController(), about = TextEditingController(), tags = TextEditingController();
  String kind = 'manhwa';
  String? problem;

  @override
  void dispose() {
    for (final c in [title, alt, about, tags]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label, {String? hint, int lines = 1, String? error}) =>
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TextField(
            controller: c,
            minLines: lines,
            maxLines: lines,
            decoration: InputDecoration(labelText: label, hintText: hint, errorText: error),
          ),
        );
    return AlertDialog(
      title: Text(tr('Своё произведение')),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Если произведение есть в каталоге, быстрее найти его через поиск.')),
              field(title, tr('Название'), error: problem),
              field(alt, tr('Другое название')),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: DropdownButtonFormField(
                  initialValue: kind,
                  decoration: InputDecoration(labelText: tr('Тип')),
                  items: [
                    for (final e in kindLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => kind = v!,
                ),
              ),
              field(tags, tr('Теги через запятую'), hint: tr('Мурим, Система')),
              field(about, tr('Описание'), lines: 3),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
        FilledButton(
          onPressed: () async {
            if (title.text.trim().isEmpty) return setState(() => problem = tr('Введите название'));
            final id = await guard(
              context,
              () => ref
                  .read(worksProvider)
                  .addManual(
                    title: title.text,
                    kind: kind,
                    altTitle: alt.text,
                    description: about.text.trim().isEmpty ? null : about.text.trim(),
                    genres: {
                      for (final t in tags.text.split(','))
                        if (t.trim().isNotEmpty) t.trim(),
                    },
                  ),
            );
            if (id != null && context.mounted) Navigator.pop(context, id);
          },
          child: Text(tr('Добавить')),
        ),
      ],
    );
  }
}
