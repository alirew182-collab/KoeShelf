import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../reader/formats.dart' show decodeText;
import '../voices/voices_screen.dart';
import 'speech.dart';
import 'speech_bar.dart';

/// Читает вслух вставленный текст, файл TXT или субтитры. Озвучиваемое предложение подсвечено.
class ReadAloudScreen extends ConsumerStatefulWidget {
  const ReadAloudScreen({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<ReadAloudScreen> createState() => _ReadAloudScreenState();
}

class _ReadAloudScreenState extends ConsumerState<ReadAloudScreen> {
  late final text = TextEditingController(text: widget.initial);
  late bool editing = widget.initial == null;
  final scroll = ScrollController();
  final keys = <int, GlobalKey>{};
  int seen = -1;

  List<String> get paragraphs => [
    for (final p in plainText(text.text).split(RegExp(r'\n+')))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  @override
  void dispose() {
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _read(int? from, [int offset = 0]) async {
    final l = paragraphs;
    if (l.isEmpty) return toast(context, tr('Вставьте или откройте текст.'));
    final lang = ref.read(settingsProvider).ttsLanguage;
    if (!await ensureVoice(context, ref, lang) || !mounted) return;
    setState(() => editing = false);
    await ref
        .read(speechProvider)
        .open(
          title: l.first.length > 60 ? '${l.first.substring(0, 60)}…' : l.first,
          key: 'text:${sha1.convert(text.text.codeUnits.map((e) => e & 0xff).toList())}',
          paragraphs: l,
          language: lang,
          from: from,
          offset: offset,
        );
  }

  bool _reveal(int i) {
    final c = keys[i]?.currentContext;
    if (c == null) return false;
    unawaited(Scrollable.ensureVisible(c, alignment: 0.3, duration: const Duration(milliseconds: 260)));
    return true;
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    if ((d?.text ?? '').isEmpty) {
      return toast(context, tr('Сначала скопируйте текст, потом нажмите «Вставить».'));
    }
    setState(() => text.text = d!.text!);
  }

  Future<void> _file() => guard(context, () async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['txt', 'srt', 'vtt', 'md'],
    );
    if (f == null) return;
    final d = decodeText(await f.xFile.readAsBytes());
    if (mounted) setState(() => text.text = d);
  });

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(speechProvider), t = Theme.of(context), l = editing ? const <String>[] : paragraphs;
    final now = s.active && s.paragraphs.length == l.length ? s.current : null;
    if (now != null && now.paragraph != seen) {
      seen = now.paragraph;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_reveal(now.paragraph) && scroll.hasClients) {
          // Абзац далеко и ещё не построен: сначала прыжок примерно к нему.
          scroll.jumpTo(scroll.position.maxScrollExtent * now.paragraph / l.length);
          WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(now.paragraph));
        }
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Чтение вслух')),
        actions: [
          if (!editing)
            TextButton(onPressed: () => setState(() => editing = true), child: Text(tr('Изменить текст'))),
          TextButton(onPressed: () => showSpeechSettings(context), child: Text(tr('Голос'))),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: editing
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _paste,
                            icon: const Icon(Icons.content_paste_rounded),
                            label: Text(tr('Вставить')),
                          ),
                          OutlinedButton.icon(
                            onPressed: _file,
                            icon: const Icon(Icons.folder_open_rounded),
                            label: Text(tr('Открыть файл')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: TextField(
                          controller: text,
                          expands: true,
                          maxLines: null,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: InputDecoration(
                            hintText: tr('Вставьте текст главы, статьи или субтитры'),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      // Место под кнопкой «Читать вслух».
                      const SizedBox(height: 68),
                    ],
                  ),
                )
              : SelectionArea(
                  // Целая книга: строятся только видимые абзацы.
                  child: ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    itemCount: l.length,
                    itemBuilder: (_, i) {
                      final p = l[i];
                      return Padding(
                        key: keys[i] ??= GlobalKey(),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectionContainer.disabled(
                              child: IconButton(
                                tooltip: tr('Читать отсюда'),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                onPressed: () => _read(i),
                              ),
                            ),
                            Expanded(
                              child: Text.rich(
                                spokenSpan(
                                  p,
                                  now?.paragraph == i ? now : null,
                                  t.colorScheme.primaryContainer,
                                ),
                                style: t.textTheme.bodyLarge!.copyWith(height: 1.6),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
      floatingActionButton: s.active && !editing
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _read(null),
              icon: const Icon(Icons.record_voice_over_rounded),
              label: Text(tr('Читать вслух')),
            ),
      bottomNavigationBar: const SpeechBar(),
    );
  }
}

/// Абзац с подсвеченным предложением.
TextSpan spokenSpan(String p, Sentence? now, Color mark) => now == null || now.end > p.length
    ? TextSpan(text: p)
    : TextSpan(
        children: [
          TextSpan(text: p.substring(0, now.start)),
          TextSpan(
            text: p.substring(now.start, now.end),
            style: TextStyle(backgroundColor: mark),
          ),
          TextSpan(text: p.substring(now.end)),
        ],
      );

/// Из субтитров остаются только слова: номера, время и разметка не читаются.
String plainText(String s) {
  if (!s.contains('-->')) return s;
  return [
    for (final l in s.replaceAll('\r', '').split('\n'))
      if (!l.contains('-->') && !RegExp(r'^\s*(\d+|WEBVTT.*|NOTE.*)\s*$').hasMatch(l))
        l.replaceAll(RegExp(r'<[^>]+>|\{[^}]*\}'), ''),
  ].join('\n');
}
