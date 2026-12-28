@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:koeshelf/core/network/http.dart';
import 'package:koeshelf/features/catalog/remote_work.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';

/// Проверка на настоящем Shikimori. Запуск: KOESHELF_LIVE=1 flutter test test/live
void main() {
  test(
    'аниме по популярным произведениям',
    () async {
      await initializeDateFormatting('ru');
      final api = ShikimoriApi(createDio());
      final page = await api.browse();
      final with_ = page.where((w) => w.anime.isNotEmpty).toList();
      stdout.writeln('страница: ${page.length}, с аниме: ${with_.length}');
      expect(with_, isNotEmpty);
      final manhwa = await api.browse(kind: 'manhwa');
      stdout.writeln('манхва: ${manhwa.length}, с аниме: ${manhwa.where((w) => w.anime.isNotEmpty).length}');
      for (final w in [...with_.take(2), ...manhwa.where((w) => w.anime.isNotEmpty).take(2)]) {
        final a = w.anime.first, d = (await api.anime(a.id))!;
        stdout.writeln(
          '${w.title} → ${d.anime.title}: '
          '${animeProgress(status: a.status, episodes: a.episodes, aired: a.aired, nextAt: a.nextAt)}; '
          'видео ${d.videos.length}, площадки ${d.services.map((s) => s.name).toList()}, сезоны ${d.seasons.length}',
        );
      }
      for (final (order, kind, status) in [
        ('popularity', null, 'ongoing'),
        ('popularity', 'tv', null),
        ('ranked', 'tv', 'released'),
        ('popularity', 'movie', null),
        ('popularity', null, 'anons'),
      ]) {
        final l = await api.animes(order: order, kind: kind, status: status);
        stdout.writeln('аниме $order/$kind/$status: ${l.length}, первое ${l.first.title}');
      }
      expect((await api.animes(search: 'ванпанчмен')).first.title, contains('Ванпанчмен'));
      expect((await api.byIds([for (final w in page.take(5)) w.externalId])).length, 5);
    },
    skip: Platform.environment['KOESHELF_LIVE'] == null,
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
