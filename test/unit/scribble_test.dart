// Android принимал штрихи рисунка за буквы, и голос читал «[7», «и», «Й». Уверенность — из настоящего распознавания.
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';

void main() {
  List<String> read(List<(int?, String)> l) => [
    for (final b in groupLines([
      for (final (i, (sure, t)) in l.indexed) OcrLine(10, i * 300, 200, 30, t, sure),
    ]))
      b.text,
  ];

  test('обрывки рисунка не читаются', () {
    expect(
      read([
        for (final x in [
          (91, 'А'),
          (91, '7'),
          (75, 'р'),
          (67, '"5'),
          (62, 'Рг ля'),
          (62, r'9 \'),
          (58, '“4'),
          (56, 'АА мо"'),
          (54, '272 777'),
          (46, '53'),
          (38, 'ба'),
          (35, '5 рн - рр'),
          (24, 'рой 7'),
          (22, '7, Ко'),
          (15, 'ое к'),
          (12, 'АИС'),
          (0, r'соА% К” \'),
          (0, r'рычаЧь \ \ 7.'),
          (0, 'ыы'),
          (0, ';окаавинИНИЬ,'),
          (1, 'я)'),
        ])
          x,
      ]),
      isEmpty,
    );
  });

  test('настоящие реплики остаются, даже короткие и распознанные плохо', () {
    expect(
      read([
        (93, 'Почему ты согласился?!'),
        (41, 'Ну и что?'),
        (70, 'Сисконцик ФУ'),
        (45, 'А?'),
        (35, 'Эй!'),
      ]),
      hasLength(5),
    );
    expect(read([(0, 'НУ, ПОГОДИ, ЦИНЬ ФЭН!')]), hasLength(1));
  });

  test('мусорная строка не портит реплику рядом', () {
    final l = groupLines([
      const OcrLine(10, 10, 300, 30, 'НУ, ПОГОДИ,', 88),
      const OcrLine(10, 45, 300, 30, 'ЦИНЬ ФЭН!', 90),
      const OcrLine(10, 80, 300, 30, 'Пь 206 Й', 0),
    ]);
    expect((l.single.text.contains('206'), l.single.sure), (false, 88));
  });

  test('без уверенности (Windows) отбор прежний', () {
    expect(read([(null, 'ОН'), (null, 'НУ ДА')]), hasLength(2));
  });
}
