import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/extensions/languages.dart';
import 'package:koeshelf/features/extensions/store_index.dart';

List<int> field(int n, List<int> b) {
  List<int> v(int x) => x < 128 ? [x] : [x & 127 | 128, ...v(x >> 7)];
  return [...v(n << 3 | 2), ...v(b.length), ...b];
}

List<int> text(int n, String s) => field(n, utf8.encode(s));

void main() {
  final site = [
    ...text(1, 'Тест'),
    ...text(2, 'test.multi'),
    // Номер версии: число, его пропускаем.
    5 << 3, 200, 1,
    for (final l in ['ru', 'pt-BR', 'en'])
      ...field(8, [...text(2, 'Тест'), ...text(3, l), ...text(4, 'https://a.test/x')]),
  ];
  final index = [...text(1, 'Тест список'), ...field(101, field(1, site))];

  test('языки и адрес сайта, сжатый и несжатый список', () {
    for (final b in [index, gzip.encode(index)]) {
      final x = readStoreIndex(b)['test.multi']!;
      expect(x.langs, ['ru', 'pt', 'en']);
      expect(x.home, 'a.test');
    }
  });

  test('обрезанный список — ошибка, а не зависание', () {
    expect(() => readStoreIndex(index.sublist(0, index.length - 5)), throwsFormatException);
    expect(readStoreIndex(const []), isEmpty);
  });

  test('подходящие языки', () {
    expect(fitsLangs(['ru', 'en'], {'ru'}), isTrue);
    expect(fitsLangs(['en'], {'ru'}), isFalse);
    expect(fitsLangs(['all'], {'ru'}), isTrue);
    expect(fitsLangs(['ja'], {'*'}), isTrue);
  });
}
