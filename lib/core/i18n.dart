import 'package:intl/intl.dart';

import 'dart:convert';

/// Перевод интерфейса. Исходный язык — русский, поэтому ключом служит сама русская строка,
/// а `assets/i18n/<язык>.json` хранит её перевод. Новый язык — это ещё один такой файл.
///
/// Переменные подставляются по номеру: `tr('Глава {0}', [5])`.
const supportedLangs = {'ru': 'Русский', 'en': 'English'};

String _lang = 'ru';
Map<String, String> _dict = const {};

String get lang => _lang;
bool get isEn => _lang == 'en';

/// Русские строки, для которых не нашлось перевода. Проверяется в тестах.
final missingTranslations = <String>{};

void setLang(String code, [String? json]) {
  _lang = supportedLangs.containsKey(code) ? code : 'ru';
  _dict = json == null ? const {} : (jsonDecode(json) as Map).cast<String, String>();
}

String tr(String text, [List<Object?> args = const []]) {
  var out = text;
  if (_lang != 'ru') {
    final found = _dict[text];
    if (found == null && _cyrillic.hasMatch(text)) missingTranslations.add(text);
    out = found ?? text;
  }
  if (args.isEmpty) return out;
  return out.replaceAllMapped(_slot, (m) {
    final i = int.parse(m[1]!);
    return i < args.length ? '${args[i]}' : m[0]!;
  });
}

String? trn(String? text) => text == null ? null : tr(text);

/// «5 глав» или «5 chapters». Формы русского слова: одна, две, пять.
String plural(int n, String one, String few, String many) {
  if (_lang != 'ru') {
    final forms = tr('$one|$few|$many').split('|');
    return '$n ${n == 1 ? forms.first : forms.last}';
  }
  final m10 = n % 10, m100 = n % 100;
  final word = m10 == 1 && m100 != 11
      ? one
      : m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)
      ? few
      : many;
  return '$n $word';
}

final _slot = RegExp(r'\{(\d+)\}');
final _cyrillic = RegExp('[а-яё]', caseSensitive: false);

/// Дата так, как её пишут на языке приложения.
String shortDate(DateTime d) => DateFormat(isEn ? 'MMM d, yyyy' : 'dd.MM.yyyy').format(d);
