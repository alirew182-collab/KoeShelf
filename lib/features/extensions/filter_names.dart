import '../../core/i18n.dart';

// Частые названия фильтров и жанров. Сайт получает своё слово, переводится только надпись.
// Незнакомое остаётся как на сайте.
const _marks = {
  'àáâãäåāăąǎǟǡǻȁȃȧḁạảấầẩẫậắằẳẵặ': 'a',
  'ḃḅḇ': 'b',
  'çćĉċčḉ': 'c',
  'ďḋḍḏḑḓđ': 'd',
  'èéêëēĕėęěȅȇȩḕḗḙḛḝẹẻẽếềểễệ': 'e',
  'ḟ': 'f',
  'ĝğġģǧǵḡ': 'g',
  'ĥȟḣḥḧḩḫẖ': 'h',
  'ìíîïĩīĭįǐȉȋḭḯỉịı': 'i',
  'ĵǰ': 'j',
  'ķǩḱḳḵ': 'k',
  'ĺļľḷḹḻḽł': 'l',
  'ḿṁṃ': 'm',
  'ñńņňǹṅṇṉṋ': 'n',
  'òóôõöōŏőơǒǫǭȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợø': 'o',
  'ṕṗ': 'p',
  'ŕŗřȑȓṙṛṝṟ': 'r',
  'śŝşšșṡṣṥṧṩ': 's',
  'ţťțṫṭṯṱẗ': 't',
  'ùúûüũūŭůűųưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự': 'u',
  'ṽṿ': 'v',
  'ŵẁẃẅẇẉẘ': 'w',
  'ẋẍ': 'x',
  'ýÿŷȳẏẙỳỵỷỹ': 'y',
  'źżžẑẓẕ': 'z',
};
final _plain = {
  for (final e in _marks.entries)
    for (final c in e.key.split('')) c: e.value,
};

/// Латиница без ударений: «acción» и «accion» — одно слово.
String foldMarks(String s) => s.split('').map((c) => _plain[c] ?? c).join();

String? _known(String s) => switch (s) {
  'жанры' ||
  'genres' ||
  'genre' ||
  'generos' ||
  'genero' ||
  'the loai' ||
  'genre (any)' ||
  '题材' ||
  '類型' ||
  'genres filter' ||
  'жанр' => tr('Жанры'),
  'метки' || 'tags' || 'tag' || 'теги' || 'etiquetas' => tr('Метки'),
  'тип' || 'type' || 'types' || 'tipo' || 'tipe' || 'tipos' => tr('Тип'),
  'формат' || 'format' || 'formats' || 'formato' => tr('Формат'),
  'состояние' || 'status' || 'estado' || 'statut' || 'الحالة' || 'статус' || 'durum' => tr('Состояние'),
  'порядок' ||
  'order by' ||
  'sort by' ||
  'sort' ||
  'order' ||
  'ordenar por' ||
  'urutkan' ||
  'trier par' ||
  '排序' ||
  'sort order' ||
  'сортировка' ||
  'сортировать по' => tr('Порядок'),
  'автор' || 'author' || 'autor' || 'authors' || 'auteur' => tr('Автор'),
  'художник' || 'artist' || 'artista' || 'artists' || 'artiste' => tr('Художник'),
  'год выхода' ||
  'year of released' ||
  'year' ||
  'ano' ||
  'ano de lanzamiento' ||
  'год выпуска' => tr('Год выхода'),
  'категория' || 'category' || 'categories' || 'categoria' || 'categorias' || 'категории' => tr('Категория'),
  'язык' || 'language' || 'languages' || 'idioma' => tr('Язык'),
  'аудитория' || 'demographic' || 'demographics' || 'demografia' => tr('Аудитория'),
  'материалы 18+' || 'adult content' || 'contenido adulto' || 'conteudo adulto' => tr('Материалы 18+'),
  'как сочетать жанры' || 'genre condition' || 'genre matching' => tr('Как сочетать жанры'),
  'все' || 'all' || 'todos' || 'todo' || 'tous' || 'semua' || 'any' || '<select>' => tr('Все'),
  'манга' || 'manga' => tr('Манга'),
  'манхва' || 'manhwa' => tr('Манхва'),
  'маньхуа' || 'manhua' => tr('Маньхуа'),
  'комикс' || 'comic' || 'comics' => tr('Комикс'),
  'выходит' || 'ongoing' || 'en curso' || 'em andamento' || 'en cours' => tr('Выходит'),
  'завершён' ||
  'completed' ||
  'completado' ||
  'finalizado' ||
  'completo' ||
  'termine' ||
  'tamat' => tr('Завершён'),
  'на паузе' || 'hiatus' || 'on hiatus' || 'on hold' || 'en pausa' || 'en espera' => tr('На паузе'),
  'брошен' || 'canceled' || 'cancelled' || 'cancelado' || 'dropped' => tr('Брошен'),
  'боевик' || 'action' || 'accion' || 'acao' || 'aksi' || 'экшен' || 'экшн' => tr('Боевик'),
  'приключения' || 'adventure' || 'aventura' || 'aventure' || 'petualangan' => tr('Приключения'),
  'комедия' || 'comedy' || 'comedia' || 'comedie' || 'komedi' => tr('Комедия'),
  'драма' || 'drama' || 'drame' => tr('Драма'),
  'фэнтези' || 'fantasy' || 'fantasia' || 'fantastique' => tr('Фэнтези'),
  'романтика' || 'romance' => tr('Романтика'),
  'ужасы' || 'horror' || 'terror' || 'horreur' => tr('Ужасы'),
  'детектив' || 'mystery' || 'misterio' || 'mystere' || 'misteri' => tr('Детектив'),
  'психология' || 'psychological' || 'psicologico' || 'psychologique' => tr('Психология'),
  'фантастика' || 'sci-fi' || 'sci fi' || 'science fiction' || 'ciencia ficcion' => tr('Фантастика'),
  'повседневность' || 'slice of life' || 'recuentos de la vida' || 'vida cotidiana' => tr('Повседневность'),
  'спорт' || 'sports' || 'sport' || 'deportes' || 'esportes' || 'deporte' => tr('Спорт'),
  'сверхъестественное' || 'supernatural' || 'sobrenatural' || 'surnaturel' => tr('Сверхъестественное'),
  'триллер' || 'thriller' || 'suspense' || 'suspenso' => tr('Триллер'),
  'трагедия' || 'tragedy' || 'tragedia' => tr('Трагедия'),
  'история' || 'historical' || 'historico' || 'historique' || 'historia' => tr('История'),
  'школа' || 'school life' || 'vida escolar' => tr('Школа'),
  'боевые искусства' || 'martial arts' || 'artes marciales' || 'artes marciais' => tr('Боевые искусства'),
  'меха' || 'mecha' => tr('Меха'),
  'гарем' || 'harem' => tr('Гарем'),
  'исекай' || 'isekai' => tr('Исекай'),
  'музыка' || 'music' || 'musica' => tr('Музыка'),
  'сёнэн' || 'shounen' || 'shonen' => tr('Сёнэн'),
  'сёдзё' || 'shoujo' || 'shojo' => tr('Сёдзё'),
  'сэйнэн' || 'seinen' => tr('Сэйнэн'),
  'дзёсэй' || 'josei' => tr('Дзёсэй'),
  _ => null,
};

/// Пункты списков «Порядок»: поле «Title» или «Rating» они не называют.
String? _order(String s) => switch (s) {
  'по популярности' ||
  'popular' ||
  'popularity' ||
  'most views' ||
  'most viewed' ||
  'views' ||
  'populer' => tr('По популярности'),
  'по алфавиту' || 'a-z' || 'alphabetical' || 'alphabet' || 'title' || 'az' => tr('По алфавиту'),
  'сначала новые' || 'new' || 'newest' || 'added' || 'latest added' => tr('Сначала новые'),
  'недавно обновлённые' ||
  'update' ||
  'updated' ||
  'latest' ||
  'latest update' ||
  'latest updates' ||
  'recently updated' => tr('Недавно обновлённые'),
  'по оценке' || 'rating' || 'score' || 'top rated' => tr('По оценке'),
  _ => null,
};

/// Надпись фильтра на языке программы. Число работ в скобках сохраняется: «Action (0)» → «Боевик (0)».
String filterLabel(String s, {bool option = false}) {
  if (s.length > 60) return s;
  final m = RegExp(r'^([^(:：]*)[:：]?\s*(\(\d+\))?$').firstMatch(s);
  final w = (m?[1] ?? s).trim().toLowerCase(),
      k = foldMarks(w),
      word = (option ? _order(k) : null) ?? _known(k);
  return word == null ? s : [word, ?m?[2]].join(' ');
}

/// Надписи одного списка. Если перевод у двух пунктов совпал, у них остаются слова сайта.
List<String> filterLabels(List<String> l, {bool options = false}) {
  final names = [for (final s in l) filterLabel(s, option: options)], n = <String, int>{};
  for (final s in names) {
    n[s] = (n[s] ?? 0) + 1;
  }
  return [for (final (i, s) in names.indexed) n[s]! > 1 ? l[i] : s];
}
