import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/i18n.dart';

/// Словарь имён: как передавать имена и термины, чтобы на всех страницах они были одинаковыми.
/// Один на оба направления: русское и английское написание.
extension Terms on AppSettings {
  /// Английское написание → русское.
  Map<String, String> get terms {
    try {
      final j = jsonDecode(raw['terms'] ?? '{}');
      return {
        if (j is Map)
          for (final e in j.entries)
            if (e.value is String && '${e.key}'.trim().isNotEmpty && (e.value as String).trim().isNotEmpty)
              '${e.key}': e.value as String,
      };
    } on FormatException {
      return const {};
    }
  }

  /// Отметка для готовых переводов: словарь изменился — страницы переводятся заново.
  String get termsMark => terms.isEmpty ? '' : '-${sha1.convert(utf8.encode(raw['terms']!))}'.substring(0, 9);
}

/// Подставляет перевод имён прямо в исходный текст: переводчик на устройстве переносит их как есть.
/// Меняются только целые слова, длинные записи раньше коротких.
String applyTerms(String text, Map<String, String> terms, String to) {
  final pairs = [for (final e in terms.entries) to == 'ru' ? (e.key, e.value) : (e.value, e.key)]
    ..sort((a, b) => b.$1.length.compareTo(a.$1.length));
  if (pairs.isEmpty) return text;
  final by = {for (final (from, x) in pairs) from.toLowerCase(): x};
  return text.replaceAllMapped(
    RegExp(
      '(?<![\\p{L}\\p{N}])(${pairs.map((x) => RegExp.escape(x.$1)).join('|')})(?![\\p{L}\\p{N}])',
      unicode: true,
      caseSensitive: false,
    ),
    (m) => by[m[0]!.toLowerCase()] ?? m[0]!,
  );
}

/// Записи словаря, которые встречаются в этих строках, уже в нужном направлении: что → как передать.
Map<String, String> usedTerms(Iterable<String> lines, Map<String, String> terms, String to) => {
  for (final e in terms.entries)
    // Имя из двух слов в облачке часто разорвано переносом строки.
    if (lines
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' '))
        .any((l) => applyTerms(l, {e.key: e.value}, to) != l))
      to == 'ru' ? e.key : e.value: to == 'ru' ? e.value : e.key,
};

class TermsDialog extends ConsumerStatefulWidget {
  const TermsDialog({super.key});
  @override
  ConsumerState<TermsDialog> createState() => _TermsDialogState();
}

class _TermsDialogState extends ConsumerState<TermsDialog> {
  final en = TextEditingController(), ru = TextEditingController();
  String? problem;
  late final list = {...ref.read(settingsProvider).terms};

  @override
  void dispose() {
    en.dispose();
    ru.dispose();
    super.dispose();
  }

  Future<void> _put() =>
      ref.read(settingsProvider.notifier).set('terms', list.isEmpty ? null : jsonEncode(list));

  void _add() {
    final a = en.text.trim(), b = ru.text.trim();
    if (a.isEmpty && b.isEmpty) return setState(() => problem = null);
    if (a.isEmpty || b.isEmpty) return setState(() => problem = tr('Заполните оба поля.'));
    // Больше двухсот записей замедлили бы каждую страницу.
    if (list.length >= 200) return setState(() => problem = tr('В словаре уже 200 записей: удалите лишнее.'));
    setState(() {
      problem = null;
      list[a] = b;
    });
    en.clear();
    ru.clear();
    _put();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Словарь имён')),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Имена и термины из словаря переводятся одинаково на всех страницах.')),
            const SizedBox(height: 12),
            TextField(
              controller: en,
              maxLength: 60,
              decoration: InputDecoration(labelText: tr('По-английски'), counterText: ''),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ru,
              maxLength: 60,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(labelText: tr('По-русски'), counterText: '', errorText: problem),
            ),
            const SizedBox(height: 10),
            FilledButton.tonal(onPressed: _add, child: Text(tr('Добавить'))),
            for (final e in list.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${e.key} — ${e.value}'),
                trailing: IconButton(
                  tooltip: tr('Удалить'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    setState(() => list.remove(e.key));
                    _put();
                  },
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      FilledButton(
        onPressed: () {
          _add();
          if (problem == null) Navigator.pop(context);
        },
        child: Text(tr('Готово')),
      ),
    ],
  );
}
