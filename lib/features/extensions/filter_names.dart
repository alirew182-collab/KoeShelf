import '../../core/i18n.dart';

// Частые названия фильтров и жанров. Сайт получает своё слово, переводится только надпись.
// Незнакомое остаётся как на сайте.
String? _known(String s) => switch (s) {
  'жанры' ||
  'genres' ||
  'genre' ||
  'géneros' ||
  'género' ||
  'genero' ||
  'gêneros' ||
  'gênero' ||
  'generos' ||
  'thể loại' ||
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
  'año' ||
  'año de lanzamiento' ||
  'ano' ||
  'год выпуска' => tr('Год выхода'),
  'категория' ||
  'category' ||
  'categories' ||
  'categoria' ||
  'categoría' ||
  'categorias' ||
  'категории' => tr('Категория'),
  'язык' || 'language' || 'languages' || 'idioma' => tr('Язык'),
  'аудитория' || 'demographic' || 'demographics' || 'demografía' || 'demografia' => tr('Аудитория'),
  'материалы 18+' || 'adult content' || 'contenido adulto' || 'conteúdo adulto' => tr('Материалы 18+'),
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
  'terminé' ||
  'tamat' => tr('Завершён'),
  'на паузе' || 'hiatus' || 'on hiatus' || 'on hold' || 'en pausa' || 'en espera' => tr('На паузе'),
  'брошен' || 'canceled' || 'cancelled' || 'cancelado' || 'dropped' => tr('Брошен'),
  'боевик' || 'action' || 'acción' || 'ação' || 'aksi' || 'экшен' || 'экшн' => tr('Боевик'),
  'приключения' || 'adventure' || 'aventura' || 'aventure' || 'petualangan' => tr('Приключения'),
  'комедия' || 'comedy' || 'comedia' || 'comédia' || 'comédie' || 'komedi' => tr('Комедия'),
  'драма' || 'drama' || 'drame' => tr('Драма'),
  'фэнтези' || 'fantasy' || 'fantasía' || 'fantasia' || 'fantastique' => tr('Фэнтези'),
  'романтика' || 'romance' => tr('Романтика'),
  'ужасы' || 'horror' || 'terror' || 'horreur' => tr('Ужасы'),
  'детектив' || 'mystery' || 'misterio' || 'mistério' || 'mystère' || 'misteri' => tr('Детектив'),
  'психология' || 'psychological' || 'psicológico' || 'psychologique' => tr('Психология'),
  'фантастика' || 'sci-fi' || 'sci fi' || 'science fiction' || 'ciencia ficción' => tr('Фантастика'),
  'повседневность' || 'slice of life' || 'recuentos de la vida' || 'vida cotidiana' => tr('Повседневность'),
  'спорт' || 'sports' || 'sport' || 'deportes' || 'esportes' || 'deporte' => tr('Спорт'),
  'сверхъестественное' || 'supernatural' || 'sobrenatural' || 'surnaturel' => tr('Сверхъестественное'),
  'триллер' || 'thriller' || 'suspense' || 'suspenso' => tr('Триллер'),
  'трагедия' || 'tragedy' || 'tragedia' || 'tragédia' => tr('Трагедия'),
  'история' || 'historical' || 'histórico' || 'historique' || 'historia' => tr('История'),
  'школа' || 'school life' || 'vida escolar' => tr('Школа'),
  'боевые искусства' || 'martial arts' || 'artes marciales' || 'artes marciais' => tr('Боевые искусства'),
  'меха' || 'mecha' => tr('Меха'),
  'гарем' || 'harem' => tr('Гарем'),
  'исекай' || 'isekai' => tr('Исекай'),
  'музыка' || 'music' || 'música' => tr('Музыка'),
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
  final w = (m?[1] ?? s).trim().toLowerCase(), word = (option ? _order(w) : null) ?? _known(w);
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
