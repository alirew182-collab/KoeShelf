import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/i18n.dart';
import '../chapters/chapters_list.dart' show chapterLanguages;
import 'engine.dart';
import 'store_index.dart';

Map<String, String> get _more => {
  'pt': tr('Португальский'),
  'zh': tr('Китайский'),
  'tr': tr('Турецкий'),
  'id': tr('Индонезийский'),
  'vi': tr('Вьетнамский'),
  'ar': tr('Арабский'),
  'th': tr('Тайский'),
  'it': tr('Итальянский'),
  'pl': tr('Польский'),
  'cs': tr('Чешский'),
  'hu': tr('Венгерский'),
  'hi': tr('Хинди'),
  'bg': tr('Болгарский'),
  'nl': tr('Нидерландский'),
  'ca': tr('Каталанский'),
  'el': tr('Греческий'),
  'da': tr('Датский'),
  'fi': tr('Финский'),
  'ro': tr('Румынский'),
  'he': tr('Иврит'),
  'sr': tr('Сербский'),
  'sv': tr('Шведский'),
  'ms': tr('Малайский'),
  'no': tr('Норвежский'),
  'fa': tr('Персидский'),
  'sk': tr('Словацкий'),
  'mn': tr('Монгольский'),
  'lt': tr('Литовский'),
  'lv': tr('Латышский'),
  'et': tr('Эстонский'),
  'be': tr('Белорусский'),
  'ka': tr('Грузинский'),
  'kk': tr('Казахский'),
  'az': tr('Азербайджанский'),
  'uz': tr('Узбекский'),
  'hy': tr('Армянский'),
};

String languageName(String code) => switch (baseLang(code)) {
  'all' => tr('Много языков'),
  final c => chapterLanguages[c] ?? _more[c] ?? c.toUpperCase(),
};

/// В видео язык дорожки записан тремя буквами.
const _three = {
  'rus': 'ru',
  'eng': 'en',
  'jpn': 'ja',
  'kor': 'ko',
  'chi': 'zh',
  'zho': 'zh',
  'ukr': 'uk',
  'fre': 'fr',
  'fra': 'fr', //
  'ger': 'de',
  'deu': 'de',
  'spa': 'es',
  'por': 'pt',
  'ita': 'it',
  'pol': 'pl',
  'tur': 'tr',
  'kaz': 'kk',
  'bel': 'be', //
};

/// Дорожка в видео: язык словом и подпись автора файла, например «Русский · AniLibria».
String trackName(String? title, String? language, String id) {
  final code = (language ?? '').toLowerCase();
  final name = code.isEmpty || code == 'und' ? null : languageName(_three[code] ?? code);
  final parts = [?name, if (title != null && title.isNotEmpty && title != name) title];
  return parts.isEmpty ? tr('Дорожка {0}', [id]) : parts.join(' · ');
}

const langsKey = 'manga_langs';

extension MangaLanguages on AppSettings {
  /// Языки, на которых человек читает в «Читать». Пока не выбирал — язык приложения. `*` — любые.
  Set<String> get mangaLangs {
    final l = {
      for (final x in (raw[langsKey] ?? '').split(','))
        if (x.isNotEmpty) x,
    };
    return l.isEmpty ? {contentLanguage} : l;
  }
}

/// Сайт подходит, если читается хотя бы на одном выбранном языке. Язык «все» человек выбирает на самом сайте.
bool fitsLangs(Iterable<String> langs, Set<String> want) =>
    want.contains('*') || langs.map(baseLang).any((l) => l == 'all' || want.contains(l));

List<ExtSource> inLangs(List<ExtSource> l, Set<String> want) => [
  for (final s in l)
    if (fitsLangs([s.lang], want)) s,
];

/// Выбор языков: самые нужные — кнопками, остальные — в списке. [counts] — сколько сайтов на каждом языке.
class LanguageBar extends ConsumerWidget {
  const LanguageBar(this.counts, {super.key});
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider), want = s.mangaLangs, any = want.contains('*');
    final quick = {
      s.contentLanguage,
      ...want.where((l) => l != '*'),
      for (final l in const ['ru', 'en'])
        if (counts.containsKey(l)) l,
    };
    String label(String l) => counts[l] == null ? languageName(l) : '${languageName(l)} · ${counts[l]}';
    void save(Set<String> l) =>
        ref.read(settingsProvider.notifier).set(langsKey, l.isEmpty ? null : l.join(','));
    void toggle(String l) {
      final n = {...want}..remove('*');
      n.contains(l) && !any ? n.remove(l) : n.add(l);
      save(n);
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final l in quick)
          FilterChip(
            label: Text(label(l)),
            selected: !any && want.contains(l),
            onSelected: (_) => any ? save({l}) : toggle(l),
          ),
        if (any) FilterChip(label: Text(tr('Любой язык')), selected: true, onSelected: (_) => save({})),
        ActionChip(
          avatar: const Icon(Icons.language_rounded, size: 18),
          label: Text(tr('Другие языки')),
          onPressed: () async {
            final l = await showModalBottomSheet<Set<String>>(
              context: context,
              useRootNavigator: true,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => _LanguageSheet(counts, want),
            );
            if (l != null) save(l);
          },
        ),
      ],
    );
  }
}

class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet(this.counts, this.want);
  final Map<String, int> counts;
  final Set<String> want;
  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  late final want = {...widget.want};

  @override
  Widget build(BuildContext context) {
    // Выбранные и частые — выше.
    final l = {...widget.want.where((x) => x != '*'), ...widget.counts.keys.where((x) => x != 'all')}.toList()
      ..sort((a, b) {
        final x = widget.want.contains(a) ? 0 : 1, y = widget.want.contains(b) ? 0 : 1;
        return x != y ? x - y : (widget.counts[b] ?? 0).compareTo(widget.counts[a] ?? 0);
      });
    final any = want.contains('*');
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                CheckboxListTile(
                  title: Text(tr('Любой язык')),
                  value: any,
                  onChanged: (v) => setState(
                    () => want
                      ..clear()
                      ..addAll({if (v ?? false) '*'}),
                  ),
                ),
                for (final x in l)
                  CheckboxListTile(
                    title: Text(languageName(x)),
                    secondary: Text('${widget.counts[x] ?? 0}'),
                    value: !any && want.contains(x),
                    onChanged: (v) => setState(() {
                      want.remove('*');
                      v ?? false ? want.add(x) : want.remove(x);
                    }),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.pop(context, want), child: Text(tr('Показать'))),
            ),
          ),
        ],
      ),
    );
  }
}
