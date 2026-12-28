import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/text/normalize.dart';
import 'package:koeshelf/features/matching/matcher.dart';
import 'package:koeshelf/features/matching/title_parser.dart';

void main() {
  group('нормализация', () {
    test('регистр, ё и знаки', () => expect(normalize('  Всё — «Ёлка»!! '), 'все елка'));
    test('транслитерация', () => expect(transliterate('Башня Бога'), 'bashnya boga'));
    test('опечатка', () {
      expect(searchScore('паднятие уровня', 'поднятие уровня в одиночку'), greaterThan(0.6));
      expect(searchScore('паднятие уровня', 'берсерк'), lessThan(0.3));
    });
  });

  // (название видео, ожидаемое произведение, от, до, тип)
  const cases = <(String, String, double?, double?, String)>[
    ('Поднятие уровня — главы 1–25', 'Поднятие уровня', 1, 25, 'dub'),
    ('Поднятие уровня | Гл. 26–50', 'Поднятие уровня', 26, 50, 'dub'),
    ('Поднятие уровня [1-100]', 'Поднятие уровня', 1, 100, 'dub'),
    ('Solo Leveling Chapter 1-30', 'Solo Leveling', 1, 30, 'dub'),
    ('Solo Leveling Episodes 1–12', 'Solo Leveling', 1, 12, 'dub'),
    ('Берсерк глава 10.5 озвучка', 'Берсерк', 10.5, 10.5, 'dub'),
    ('Берсерк глава 0', 'Берсерк', 0, 0, 'dub'),
    // Реальные форматы названий с русскоязычных каналов.
    (
      'К черту быть наследником! Я хочу отдыхать. | 1-45 Главы | Озвучка манги',
      'К черту быть наследником! Я хочу отдыхать',
      1,
      45,
      'dub',
    ),
    (
      'Некромант, нарушивший все правила 1-47 главы \\ Озвучка манги',
      'Некромант, нарушивший все правила',
      1,
      47,
      'dub',
    ),
    ('⚡️Регрессор падшего дома [1-164 главы] | Манга с озвучкой', 'Регрессор падшего дома', 1, 164, 'dub'),
    (
      'Озвучка манги | Король Монстров Возрождается | 1 - 136  Главы',
      'Король Монстров Возрождается',
      1,
      136,
      'dub',
    ),
    ('Царство боевых искусств / 1-631 главы / Озвучка маньхуа', 'Царство боевых искусств', 1, 631, 'dub'),
    (
      'ВОЗВРАЩЕНИЕ БЕССМЕРТНОГО МАСТЕРА КОПЬЯ 1-35 ГЛАВЫ. ОЗВУЧКА МАНХВЫ',
      'ВОЗВРАЩЕНИЕ БЕССМЕРТНОГО МАСТЕРА КОПЬЯ',
      1,
      35,
      'dub',
    ),
    (
      'Озвучка манги |💍Я стала невесткой семьи главной героини👑「1 - 23 главы」',
      'Я стала невесткой семьи главной героини',
      1,
      23,
      'dub',
    ),
    ('Гнев Небес и Тьмы | Судьба непобедимого • Озвучка манги 1–67', 'Гнев Небес и Тьмы', 1, 67, 'dub'),
    ('Цивилизация мудрецов Главы 1-120| Озвучка манги | 1-2 сезон.', 'Цивилизация мудрецов', 1, 120, 'dub'),
    (
      'Национальная симуляция: Я обладаю бесчисленными талантами. Главы 1-50. АУДИОКНИГА. РАНОБЭ.',
      'Национальная симуляция: Я обладаю бесчисленными талантами',
      1,
      50,
      'audiobook',
    ),
    (
      'ПСИХОПАТ УБИЙЦА ПЕРЕРОДИЛСЯ В МИР МУРИМА!! | ПЕРЕСКАЗ МАНХВЫ',
      'ПСИХОПАТ УБИЙЦА ПЕРЕРОДИЛСЯ В МИР МУРИМА',
      null,
      null,
      'recap',
    ),
  ];
  group('разбор названий', () {
    for (final (raw, title, from, to, type) in cases) {
      test(raw, () {
        final p = parseTitle(raw);
        expect(p.title, title);
        expect((p.from, p.to, p.type), (from, to, type));
      });
    }
    test('сезон, часть, сборник', () {
      expect(parseTitle('Башня Бога — Часть 3').part, 3);
      expect(parseTitle('Башня Бога 2 сезон 5 глава').season, 2);
      expect(parseTitle('Башня Бога 2 сезон 5 глава').from, 5);
      final c = parseTitle('Башня Бога — сборник 12 часов');
      expect((c.compilation, c.from, c.title), (true, null, 'Башня Бога'));
      expect(parseTitle('Башня Бога — полный сезон').full, isTrue);
      expect(parseTitle('Берсерк. Пролог. Озвучка манги').extra, 'prologue');
      expect(parseTitle('Берсерк эпилог').extra, 'epilogue');
      expect(parseTitle('Берсерк [перезалив] глава 3').reupload, isTrue);
    });
    test('язык', () {
      expect(parseTitle('Берсерк глава 3').language, 'ru');
      expect(parseTitle('Berserk chapter 3').language, 'en');
    });
  });

  group('сопоставление', () {
    final m = TitleMatcher([
      TitleRef(1, normalize('Поднятие уровня в одиночку')),
      TitleRef(1, normalize('Solo Leveling')),
      TitleRef(2, normalize('Поднятие уровня в одиночку: Рагнарёк')),
      TitleRef(3, normalize('Бесконечное поднятие уровня в Муриме')),
      TitleRef(3, normalize('Infinite Level Up in Murim')),
      TitleRef(4, normalize('Башня Бога')),
      TitleRef(5, normalize('Герой')),
      TitleRef(6, normalize('Герой')),
    ]);
    test('альтернативное название', () {
      expect(m.match(['Infinite Level Up in Murim'])!.workId, 3);
      expect(m.match(['Бесконечное поднятие уровня в Муриме'])!.auto, isTrue);
    });
    test('продолжение не сливается с оригиналом', () {
      expect(m.match(['Поднятие уровня в одиночку Рагнарек'])!.workId, 2);
      expect(m.match(['Поднятие уровня в одиночку'])!.workId, 1);
      expect(m.match(['Башня Бога 2'])?.auto ?? false, isFalse);
    });
    test('одно название у двух произведений требует подтверждения', () {
      expect(m.match(['Герой'])!.auto, isFalse);
    });
    test('незнакомое название', () => expect(m.match(['Ван Пис']), isNull));
  });

  group('пропуски глав', () {
    test('1–25 и 31–50', () {
      expect(chapterGaps([(from: 31, to: 50), (from: 1, to: 25)]), [(from: 26.0, to: 30.0)]);
    });
    test('перекрытие и дробные главы', () {
      expect(chapterGaps([(from: 0, to: 10.5), (from: 5, to: 8), (from: 11, to: 12)]), isEmpty);
    });
    test('подпись', () {
      expect(chapterLabel(1, 25), 'Главы 1–25');
      expect(chapterLabel(10.5, 10.5), 'Глава 10.5');
    });
  });
}
