import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/network/gate.dart';
import 'package:koeshelf/features/extensions/engine.dart';
import 'package:koeshelf/features/extensions/filter_names.dart';
import 'package:koeshelf/features/extensions/proven.dart';
import 'package:koeshelf/features/extensions/source_filters.dart';
import 'package:koeshelf/features/extensions/tag_rules.dart';

ExtFilter kind({List<String> values = const ['Все', 'Манга', 'Манхва']}) =>
    ExtFilter('select', 'Тест тип', value: 0, values: values);

void main() {
  test('пропавший выпадающий список с выбором считается потерей, нетронутый — нет', () {
    final a = kind()..value = 2;
    expect(carryFilters([a], []).lost, 1);
    expect(carryFilters([kind()], []).lost, 0);
    expect(
      carryFilters(
        [kind()],
        [
          kind(values: ['Любой', 'Манга']),
        ],
      ).lost,
      0,
      reason: 'сайт переименовал пункт, который не выбирали',
    );
    expect(
      carryFilters(
        [a],
        [
          kind(values: ['Все', 'Манхва']),
        ],
      ).list.single.value,
      1,
    );
    expect(carryFilters([ExtFilter('text', 'Автор', value: '')..value = 'Тест'], []).lost, 1);
  });

  test('копия помнит исходное: «Сбросить» и счёт выбранного', () {
    final g = ExtFilter(
      'group',
      'Тест',
      items: [ExtFilter('tri', 'а', value: 0)..value = 2, ExtFilter('check', 'б', value: true)],
    );
    expect(changedFilters([copyFilter(g)]), 1);
    expect(changedFilters([copyFilter(g, clean: true)]), 0);
    expect(copyFilter(g).items.first.value, 2);
  });

  test('одинаковые названия не путаются, тысячи меток переносятся быстро', () {
    final from = [for (var i = 0; i < 20000; i++) ExtFilter('tri', 'Метка ${i ~/ 2}', value: 0)];
    from[7].value = 1;
    final w = Stopwatch()..start();
    final r = carryFilters(from, [for (final f in from) copyFilter(f, clean: true)]);
    expect(w.elapsedMilliseconds, lessThan(1000));
    expect(r.list.indexWhere((f) => f.value == 1), 7);
  });

  test('перевод: разные пункты не сливаются, число работ сохраняется, поле не похоже на порядок', () {
    expect(filterLabel('Action (0)'), 'Боевик (0)');
    expect(filterLabel('Order By:'), 'Порядок');
    expect(filterLabel('Title'), 'Title');
    expect(filterLabel('Незнакомое'), 'Незнакомое');
    expect(filterLabels(['Popular', 'Most Views', 'A-Z'], options: true), [
      'Popular',
      'Most Views',
      'По алфавиту',
    ]);
    expect(filterLabels(['Thriller', 'Suspense']), ['Thriller', 'Suspense']);
  });

  test('исключение: язык и число в скобках не важны, часть слова не считается', () {
    final r = TagRules()..add('Action (749)');
    expect(r.hides('Тест', ['Боевик']), isTrue);
    expect(r.hides('Тест', ['Acción']), isTrue);
    expect(r.hides('Тест', ['Accion']), isTrue);
    expect(TagRules(['Psicológico']).hides('Тест', ['Psicologico']), isTrue);
    expect(r.hides('Тест', ['Live action']), isFalse);
    expect(r.hides('Action', ['Драма']), isFalse, reason: 'пункт сайта в названии не ищется');
    expect(r.hides('Тест', null), isNull);
    expect(r.hides('Тест', []), isNull);
    expect(TagRules([], ['гарем']).hides('Мой гарем', null), isTrue);
    expect(TagRules([], ['гарем']).hides('Тест', ['Обратный гарем']), isTrue);
    expect(TagRules([], ['гарем']).hides('Гаремник', ['Драма']), isFalse);
    expect(TagRules().hides('Тест', ['lolicon']), isTrue, reason: 'запретные метки убираются всегда');
    expect(TagRules().hides('Тест', null), isFalse);
  });

  test('слова в японских названиях, длинный мусор от сайта, запретное название', () {
    expect(TagRules([], ['学園']).hides('私立学園物語', null), isTrue);
    final w = Stopwatch()..start();
    TagRules(['Drama']).hides('Тест', ['${' ' * 200000}(', for (var i = 0; i < 50000; i++) 'жанр $i']);
    expect(w.elapsedMilliseconds, lessThan(500));
    expect(TagRules().hides('Тест lolicon', null), isTrue);
  });

  test('у сайта можно спросить только исключённый раздел', () {
    final l = [
      ExtFilter('select', 'Order by', value: 0, values: ['Drama', 'New']),
      ExtFilter('select', 'Category', value: 0, values: ['All', 'Drama (5)']),
      ExtFilter('group', 'Tags', items: [ExtFilter('tri', 'Гарем', value: 0)..value = 2]),
    ];
    final a = TagRules.only(l, 'Драма')!;
    expect([a[0].value, a[1].value, a[2].items.single.value], [0, 1, 0]);
    expect(TagRules.only(l, 'Harem')![2].items.single.value, 1);
    expect(TagRules.only(l, 'Меха'), isNull);
    expect(l[1].value, 0, reason: 'выбор человека не тронут');
  });

  test('названия фильтров MangaDex, турецкие и с ошибкой сайта — на языке программы', () {
    expect(filterLabel('Original language'), 'Язык оригинала');
    expect(filterLabel('Yetişkin İçerik'), 'Материалы 18+');
    expect(filterLabel('Колличество глав'), 'Количество глав');
    expect(filterLabel('Relevance', option: true), 'По точности совпадения');
    expect(excludable('Theme') && !excludable('Tags mode'), isTrue);
  });

  test('метки по буквам: исключение видит вложенные группы, условия поиска — нет', () {
    final l = [
      ExtFilter(
        'group',
        'Tags',
        items: [
          ExtFilter(
            'group',
            'C',
            items: [ExtFilter('tri', 'Crime', value: 0), ExtFilter('tri', 'Comedy', value: 0)],
          ),
          ExtFilter('select', 'Search mode', value: 0, values: ['And', 'Or', 'Crime']),
        ],
      ),
    ];
    expect([for (final f in excludables(l)) f.name], ['Tags', 'C']);
    final g = TagRules(['Комедия']).give(l);
    expect(g.rest.isEmpty, isTrue);
    expect(g.list.single.items.first.items.last.value, 2);
    expect(TagRules.only(l, 'Comedy')!.single.items.first.items.last.value, 1);
  });

  test('исключение по типу: сайт про тип промолчал — так и сказано', () {
    final r = TagRules(['Manhwa']);
    expect(r.hides('Тест', ['Манхва', 'Драма']), isTrue);
    expect(r.hides('Тест', ['Manga', 'Драма']), isFalse);
    expect(r.hides('Тест', ['Драма']), isNull);
  });

  test('исключённое хранится по сайтам, порча настройки не мешает', () {
    final raw = TagRules(['Drama'], ['слово']).write('{"2":{"t":["x"],"w":[]}}', '1');
    expect(TagRules.read(raw, '1').tags, ['Drama']);
    expect(TagRules.read(raw, '2').count, 1);
    expect(TagRules().write(raw, '1'), '{"2":{"t":["x"],"w":[]}}');
    expect(TagRules().write(null, '1'), isNull);
    expect(TagRules.read('мусор', '1').isEmpty, isTrue);
    expect(TagRules.read('{"1":5}', '1').isEmpty, isTrue);
  });

  test('исключать можно жанры, типы и категории, но не порядок и условия', () {
    for (final s in ['Genres', 'Género', 'Тип', 'Tipo', 'Categories', 'Теги', 'Темы', 'Format', 'Thể loại']) {
      expect(excludable(s), isTrue, reason: s);
    }
    for (final s in [
      'Genre condition',
      'Genre matching',
      'Order By',
      'Tipo de orden',
      'Status',
      'Статус тайтла',
      'Year',
      'Sort tags by',
    ]) {
      expect(excludable(s), isFalse, reason: s);
    }
  });

  test('запретные метки скрыты, обычные нет', () {
    for (final s in ['Lolicon', 'shotacon', 'Лоликон', 'Сётакон']) {
      expect(neverTag(s), isTrue, reason: s);
    }
    for (final s in ['Монополия', 'One Shot', 'Школа', 'Сёнэн']) {
      expect(neverTag(s), isFalse, reason: s);
    }
  });

  test('домашними считаются и служебные адреса', () {
    for (final h in ['0.0.0.1', '100.64.0.1', '100.127.1.1', '192.168.0.1']) {
      expect(isHome(h), isTrue, reason: h);
    }
    expect(isHome('100.128.0.1'), isFalse);
  });
}
