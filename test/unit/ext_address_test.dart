import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/extensions/extensions_repository.dart';

void main() {
  test('адрес из чужой копии или комнаты не уводит на другой сервер', () {
    for (final bad in [
      '@evil.test/x',
      '.evil.test/x',
      '-evil.test/x',
      '//evil.test/x',
      r'\\evil.test/x',
      r'/\evil.test',
      ':80@evil.test/',
      'https://evil.test/x',
      'a%2Eevil%2Etest/x',
      'a。evil。test/x',
      ' .evil.test',
      'pany/x',
      '',
      '/${'x' * 1000}',
    ]) {
      expect(safeExtUrl(bad), isFalse, reason: bad);
    }
  });

  test('настоящие адреса карточек сайтов проходят', () {
    for (final ok in [
      '/manga/123',
      '/title/ab-c.html?x=1',
      '/user/@name/work',
      '?id=5',
      '123',
      'one-piece',
      'TWFuZ2E6MQ==,,one-piece',
      'берсерк/1',
      '{"id":7}',
      '9a4f-77ab#tab',
    ]) {
      expect(safeExtUrl(ok), isTrue, reason: ok);
    }
  });

  test('обложка из копии теряет прямой адрес картинки, но остаётся обложкой', () {
    final got = Uri.parse(safeExtCover('ext://11/cover?u=%2Fmanga%2F1&img=https%3A%2F%2Fevil.test%2Fx.png')!);
    expect(got.queryParameters['u'], '/manga/1');
    expect(got.queryParameters['img'], isEmpty);
    expect(safeExtCover('ext://11/cover?u=%40evil.test'), isNull);
    expect(safeExtCover('https://a.test/c.png'), 'https://a.test/c.png');
    expect(safeExtCover(null), isNull);
  });
}
