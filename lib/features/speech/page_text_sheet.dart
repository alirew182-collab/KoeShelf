import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../reader/translate.dart' show askTranslate, translateBy;
import '../voices/voices_screen.dart' show ensureVoice;
import 'speech.dart';
import 'voice_engine.dart';

/// Распознанный текст страницы: порядок, правка, сомнительные места.
Future<void> showPageText(
  BuildContext context, {
  required Future<Uint8List> Function() image,
  required String language,
  required bool rtl,
  required String title,
  bool guess = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 720),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.85,
    child: _PageText(image: image, language: language, rtl: rtl, title: title, guess: guess),
  ),
);

class _PageText extends ConsumerStatefulWidget {
  const _PageText({
    required this.image,
    required this.language,
    required this.rtl,
    required this.title,
    required this.guess,
  });

  /// Язык файла неизвестен: определить по самой странице.
  final bool guess;
  final Future<Uint8List> Function() image;
  final String language, title;
  final bool rtl;
  @override
  ConsumerState<_PageText> createState() => _PageTextState();
}

class _PageTextState extends ConsumerState<_PageText> {
  late String language = widget.language;
  List<Bubble>? list;
  String? error;
  late Uint8List bytes;

  /// Перевод рядом с исходным текстом: язык и строки по порядку.
  String? to;
  List<String>? other;
  bool translating = false;

  Future<void> _translate(String v) async {
    if (!await askTranslate(context, ref, to: v) || !mounted) return;
    setState(() => translating = true);
    await guard(context, () async {
      final l = [for (final b in list!) b.text];
      final got = await translateBy(ref.read, {for (final (i, t) in l.indexed) i: t}, v);
      to = v;
      // Чего перевести не удалось, остаётся как в оригинале.
      other = [for (final (i, t) in l.indexed) got[i] ?? t];
    });
    if (mounted) setState(() => translating = false);
  }

  @override
  void initState() {
    super.initState();
    _load(guess: widget.guess);
  }

  Future<void> _load({bool again = false, bool guess = false}) async {
    setState(() {
      other = null;
      list = null;
      error = null;
    });
    try {
      bytes = await widget.image();
      if (guess) language = await ref.read(pageTextProvider).languageOf(bytes, language, rtl: widget.rtl);
      list = [...await ref.read(pageTextProvider).read(bytes, language, rtl: widget.rtl, again: again)];
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    // Текст изменился — прежний перевод к нему больше не подходит.
    setState(() => other = null);
    await ref.read(pageTextProvider).save(bytes, language, list!);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), l = list;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.viewInsetsOf(context).bottom + 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Текст на странице'), style: t.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            tr(
              'Распознано на устройстве, картинка никуда не отправлялась. Ошибки можно поправить — правки сохранятся.',
            ),
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'ru', label: Text(tr('Русский'))),
                  ButtonSegment(value: 'en', label: Text(tr('Английский'))),
                ],
                selected: {language},
                onSelectionChanged: (v) {
                  language = v.first;
                  _load();
                },
              ),
              if (l != null && l.isNotEmpty) ...[
                FilledButton.icon(
                  onPressed: () async {
                    final code = other == null ? language : to!;
                    if (!await ensureVoice(context, ref, code)) return;
                    await ref
                        .read(speechProvider)
                        .open(
                          title: widget.title,
                          key: 'page:${widget.title}',
                          paragraphs: other ?? [for (final b in l) b.text],
                          language: code,
                          from: 0,
                        );
                  },
                  icon: const Icon(Icons.record_voice_over_rounded),
                  label: Text(tr('Читать вслух')),
                ),
                PopupMenuButton<String>(
                  enabled: !translating,
                  tooltip: tr('Перевести'),
                  onSelected: _translate,
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'ru', child: Text(tr('На русский'))),
                    PopupMenuItem(value: 'en', child: Text(tr('На английский'))),
                  ],
                  child: Chip(
                    avatar: translating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.translate_rounded, size: 18),
                    label: Text(tr('Перевести')),
                  ),
                ),
                IconButton(
                  tooltip: tr('Копировать текст'),
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: (other ?? [for (final b in l) b.text]).join('\n\n')),
                    );
                    toast(context, tr('Текст скопирован.'));
                  },
                ),
              ],
              IconButton(
                tooltip: tr('Распознать заново'),
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _load(again: true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: error != null
                ? EmptyState(icon: Icons.document_scanner_outlined, title: tr('Не вышло'), text: error)
                : l == null
                ? const Loading()
                : l.isEmpty
                ? EmptyState(
                    icon: Icons.document_scanner_outlined,
                    title: tr('Текст не найден'),
                    text: tr('На странице нет текста или шрифт слишком необычный.'),
                  )
                : ReorderableListView.builder(
                    itemCount: l.length,
                    onReorder: (a, b) {
                      l.insert(b > a ? b - 1 : b, l.removeAt(a));
                      _save();
                    },
                    itemBuilder: (_, i) => ListTile(
                      key: ObjectKey(l[i]),
                      contentPadding: const EdgeInsets.only(right: 40),
                      leading: l[i].doubtful
                          ? Icon(
                              Icons.help_outline_rounded,
                              color: t.colorScheme.error,
                              semanticLabel: tr('Проверьте текст'),
                            )
                          : Text('${i + 1}'),
                      title: Text(other?[i] ?? l[i].text),
                      subtitle: other != null
                          ? Text(l[i].text)
                          : l[i].doubtful
                          ? Text(tr('Распознано неуверенно, проверьте'))
                          : null,
                      onTap: () async {
                        final v = await askText(context, tr('Исправить текст'), initial: l[i].text, lines: 4);
                        if (v == null) return;
                        v.trim().isEmpty ? l.removeAt(i) : l[i].text = v.trim();
                        if (v.trim().isNotEmpty) l[i].edited = true;
                        await _save();
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
