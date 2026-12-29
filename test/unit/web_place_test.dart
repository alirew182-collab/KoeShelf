import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/library/library_repository.dart';
import 'package:koeshelf/features/sources/web_place.dart';

void main() {
  test('одно видео VK с разными метками поиска помнит одно место', () {
    const v = 'https://m.vkvideo.ru/video-1_2';
    expect(placeKey('$v?search_track_code=abc'), placeKey(v));
    expect(placeKey('$v?from=search'), placeKey(v));
  });

  test('одно видео узнаётся при разных адресах', () {
    final a = placeKey('https://www.youtube.com/watch?v=abc&t=120s&pp=x');
    expect(a, placeKey('https://youtube.com/watch?v=abc#top'));
    expect(a, isNot(placeKey('https://youtube.com/watch?v=abd')));
    expect(placeKey('https://rutube.ru/video/1/'), 'web:rutube.ru/video/1/');
  });

  test('место на YouTube общее с плеером приложения', () {
    expect(placeKey('https://m.youtube.com/watch?v=ckIPvA4g23w&t=5'), 'yt:ckIPvA4g23w');
    expect(placeKey('https://www.youtube.com/@test'), startsWith('web:'));
  });

  test('номер канала берётся только из служебного адреса', () {
    const id = 'UC_x5XG1OV2P6uZZ5FSM9Ttw';
    expect(channelIdIn('"https://www.youtube.com/channel/$id"'), id);
    expect(channelIdIn('https://www.youtube.com/@test'), isNull);
    expect(channelIdIn('/channel/${id}xx'), isNull);
  });

  test('пустая страница отличается от рабочей', () {
    expect(pageMissing('"https:|1200"'), isFalse);
    expect(pageMissing('https:|0'), isTrue);
    expect(pageMissing('chrome-error:|300'), isTrue);
    expect(pageMissing('null'), isTrue);
  });

  test('сообщение чужой страницы проверяется', () {
    final ok = parsePlace({
      't': 'vid',
      'p': 61.4,
      'd': 1440.2,
      's': true,
      'n': '(3) Тест: серия 5 - YouTube',
      'i': 'https://site.ru/a.jpg',
    })!;
    expect(
      (ok.pos, ok.dur, ok.playing, ok.title, ok.image),
      (61, 1440, true, 'Тест: серия 5', 'https://site.ru/a.jpg'),
    );
    // Реклама, трансляция, неверные типы и чужая схема картинки.
    expect(parsePlace({'t': 'vid', 'p': 5, 'd': 30}), isNull);
    expect(parsePlace({'t': 'vid', 'p': 5, 'd': double.infinity}), isNull);
    expect(parsePlace({'t': 'vid', 'p': '5', 'd': 600}), isNull);
    expect(parsePlace('vid'), isNull);
    expect(parsePlace({'t': 'vid', 'p': 5, 'd': 600, 'i': 'javascript:1'})!.image, isNull);
  });

  test('шестичасовая озвучка не считается досмотренной за двадцать минут до конца', () {
    expect(LibraryRepository.isFinished(22400, 23579), isFalse);
    expect(LibraryRepository.isFinished(23500, 23579), isTrue);
    expect(LibraryRepository.isFinished(580, 600), isTrue);
    expect(LibraryRepository.isFinished(400, 600), isFalse);
  });
}
