import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/sources/sources.dart';

void main() {
  final rutube = builtInSources.firstWhere((s) => s.id == 'rutube');

  test('строка браузера понимает ссылку, имя сайта и запрос', () {
    expect(addressFrom(' https://site.ru/a?b=1 ', rutube), 'https://site.ru/a?b=1');
    expect(addressFrom('site.ru', rutube), 'https://site.ru');
    expect(addressFrom('site.ru/anime/5', rutube), 'https://site.ru/anime/5');
    expect(addressFrom('поднятие уровня 2.0', rutube), startsWith('https://rutube.ru/search/?query=%D0%BF'));
    expect(addressFrom('Lirik_2.0', rutube), contains('query=Lirik_2.0'));
  });

  test('опасные адреса не открываются, а уходят в поиск', () {
    for (final x in ['javascript:alert(1)', 'file:///C:/secret.txt', 'intent://x#Intent;end']) {
      expect(addressFrom(x, rutube), startsWith('https://rutube.ru/search/'), reason: x);
    }
    expect(() => checkTemplate('file:///C:/{q}'), throwsA(isA<AppError>()));
  });

  test('у встроенных сайтов защищённый адрес, запрос и свой код', () {
    expect({for (final s in builtInSources) s.id}, hasLength(builtInSources.length));
    for (final s in builtInSources) {
      expect(s.template, allOf(startsWith('https://'), contains('{q}')), reason: s.name);
      expect(Uri.parse(s.url('Тест & проба')).hasAuthority, isTrue, reason: s.name);
    }
  });

  test('в браузере открывается любой адрес, а запрос ищется в интернете', () {
    final web = webSource(const AppSettings({}));
    expect(addressFrom('ru.wikipedia.org/wiki/Манхва', web), 'https://ru.wikipedia.org/wiki/Манхва');
    expect(addressFrom('что почитать', web), startsWith('https://www.google.com/search?q='));
    expect(webSource(const AppSettings({'search_engine': 'yandex'})).template, contains('ya.ru'));
    expect(webSource(const AppSettings({'search_engine': 'мусор'})).template, contains('google'));
  });

  test('сайт узнаётся по адресу и добавляется коротким именем', () {
    final all = allSources(const AppSettings({}));
    expect(sourceOf('https://m.vkvideo.ru/video1', all)?.id, 'vk');
    expect(sourceOf('https://notrutube.ru/', all), isNull);
    expect(checkTemplate(' site.ru '), 'https://site.ru');
    expect(() => checkTemplate('просто слова'), throwsA(isA<AppError>()));
  });

  test('список каналов без повторов и с верными адресами', () {
    final l = (jsonDecode(File('assets/channels_ru.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    expect({for (final c in l) c['id']}, hasLength(l.length));
    expect(l.length, greaterThan(80));
    for (final c in l) {
      expect(c['id'], matches(RegExp(r'^UC[\w-]{22}$')), reason: '${c['title']}');
      expect(const {'dub', 'recap', 'audiobook'}, contains(c['type']));
      expect((c['title'] as String).trim(), isNotEmpty);
    }
  });

  test('лёгкие страницы выключены, пока их не включили', () {
    expect(const AppSettings({}).liteWeb, isFalse);
    expect(const AppSettings({'web_lite': '1'}).liteWeb, isTrue);
  });
}
