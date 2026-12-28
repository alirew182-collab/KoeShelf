import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/i18n.dart';

const papers = <String, (String, Color, Color)>{
  'light': ('Светлый', Color(0xFFFAF9F6), Color(0xFF1F2023)),
  'sepia': ('Сепия', Color(0xFFF1E5CE), Color(0xFF45372A)),
  'dark': ('Тёмный', Color(0xFF1B1C20), Color(0xFFD6D7DB)),
  'black': ('Чёрный', Color(0xFF000000), Color(0xFFB9BABF)),
};

/// Вид текста книги.
class TextLook {
  const TextLook(this.paper, this.text, this.size, this.line, this.width, this.serif);
  factory TextLook.of(AppSettings s, ColorScheme c) {
    final p = papers[s.readerPaper];
    return TextLook(
      p?.$2 ?? c.surface,
      p?.$3 ?? c.onSurface,
      s.readerSize,
      s.readerLine,
      s.readerWidth,
      s.readerSerif,
    );
  }
  final Color paper, text;
  final double size, line, width;
  final bool serif;

  TextStyle style(int heading) => TextStyle(
    color: text,
    fontSize:
        size *
        switch (heading) {
          0 => 1,
          1 => 1.55,
          2 => 1.3,
          3 => 1.15,
          _ => 1.05,
        },
    height: heading > 0 ? 1.3 : line,
    fontWeight: heading > 0 ? FontWeight.w700 : FontWeight.w400,
    fontFamily: serif ? 'Georgia' : null,
    fontFamilyFallback: serif ? const ['Noto Serif', 'serif'] : null,
  );
}

Future<void> showLook(BuildContext context, {required bool text}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Consumer(
    builder: (context, ref, _) {
      final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier);
      Widget slide(String label, String key, double value, double min, double max, int steps, String shown) =>
          Row(
            children: [
              SizedBox(width: 130, child: Text(label)),
              Expanded(
                child: Slider(
                  min: min,
                  max: max,
                  divisions: steps,
                  value: value.clamp(min, max),
                  onChanged: (v) => n.set(key, double.parse(v.toStringAsFixed(2))),
                ),
              ),
              SizedBox(width: 44, child: Text(shown, textAlign: TextAlign.end)),
            ],
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (text) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(tr('Как в приложении')),
                      selected: !papers.containsKey(s.readerPaper),
                      onSelected: (_) => n.set('reader_paper', 'auto'),
                    ),
                    for (final p in papers.entries)
                      ChoiceChip(
                        label: Text(tr(p.value.$1)),
                        selected: s.readerPaper == p.key,
                        onSelected: (_) => n.set('reader_paper', p.key),
                      ),
                    FilterChip(
                      label: Text(tr('С засечками')),
                      selected: s.readerSerif,
                      onSelected: (v) => n.set('reader_serif', v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                slide(
                  tr('Размер текста'),
                  'reader_size',
                  s.readerSize,
                  13,
                  34,
                  21,
                  '${s.readerSize.round()}',
                ),
                slide(
                  tr('Между строк'),
                  'reader_line',
                  s.readerLine,
                  1.2,
                  2.2,
                  10,
                  s.readerLine.toStringAsFixed(1),
                ),
                slide(tr('Ширина'), 'reader_width', s.readerWidth, 440, 1200, 19, '${s.readerWidth.round()}'),
              ],
              if (!text) ...[
                slide(
                  tr('Ширина страниц'),
                  'reader_page',
                  s.readerPage,
                  400,
                  2000,
                  32,
                  '${s.readerPage.round()}',
                ),
                slide(
                  tr('Расстояние между страницами'),
                  'reader_gap',
                  s.readerGap,
                  0,
                  60,
                  15,
                  '${s.readerGap.round()}',
                ),
              ],
              slide(
                tr('Скорость, когда листает само'),
                'reader_auto',
                s.readerAuto,
                10,
                300,
                29,
                '${s.readerAuto.round()}',
              ),
            ],
          ),
        ),
      );
    },
  ),
);
