@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/settings.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/network/http.dart';
import 'package:koeshelf/features/catalog/mangadex_api.dart';
import 'package:koeshelf/features/catalog/shikimori_api.dart';
import 'package:koeshelf/features/catalog/works_repository.dart';
import 'package:koeshelf/features/channels/channels_repository.dart';
import 'package:koeshelf/features/matching/matching_service.dart';
import 'package:koeshelf/features/notifications/notification_service.dart';
import 'package:koeshelf/features/youtube/youtube_api.dart';

import '../helpers.dart';

/// Проверка на настоящих сервисах. Запуск: KOESHELF_LIVE=1 flutter test test/live
void main() {
  test(
    'каналы → видео → произведения',
    () async {
      final db = memoryDb(), dio = createDio();
      const settings = AppSettings({'refresh_on_start': '1'});
      final works = WorksRepository(db, ShikimoriApi(dio), MangaDexApi(dio), () => settings);
      final yt = YoutubeApi(dio, db, () => settings);
      final m = MatchingService(db, works);
      final ch = ChannelsRepository(db, yt, m, NotificationService(db, () => settings), () => settings);
      final list = (jsonDecode(File('assets/channels_ru.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();
      var alive = 0;
      Future<void> one(Map<String, dynamic> c) async {
        final id = c['id'] as String;
        await db
            .into(db.channels)
            .insert(
              ChannelsCompanion.insert(id: id, title: c['title'] as String, state: const Value('tracked')),
            );
        try {
          await ch.refreshChannel(id);
          alive++;
        } catch (e) {
          stdout.writeln('НЕ ОТВЕТИЛ: ${c['title']} — $e');
        }
      }

      for (var i = 0; i < list.length; i += 4) {
        await Future.wait(list.skip(i).take(4).map(one));
      }
      final n = await m.run(onlineLimit: 70);
      final v = await db.select(db.videos).get();
      final dubs = v.where((x) => x.type != 'review' && x.type != 'other').toList();
      final matched = v.where((x) => x.workId != null).toList();
      stdout.writeln(
        'каналов $alive/${list.length}, видео ${v.length}, озвучек ${dubs.length}, сопоставлено $n (${matched.length})',
      );
      final src = {for (final w in await db.select(db.works).get()) w.id: w.source};
      final names = {for (final w in await db.select(db.works).get()) w.id: w.title};
      for (final x in matched.take(30)) {
        stdout.writeln(
          '  ${x.title}  →  ${names[x.workId]} ${x.chapterFrom}-${x.chapterTo} ${x.confidence?.toStringAsFixed(2)}',
        );
      }
      if (Platform.environment['KOESHELF_DUMP'] case final String f) {
        File(f).writeAsStringSync(
          [
            for (final x in v)
              '${x.workId != null && src[x.workId] == 'video' ? 'own-' : ''}${x.type}\t${x.language}\t${x.confidence?.toStringAsFixed(2) ?? '-'}\t${x.parsedTitle}\t${x.chapterFrom}-${x.chapterTo}\t${names[x.workId ?? x.suggestedWorkId] ?? ''}\t${x.title}',
          ].join('\n'),
        );
      }
      final page = await works.fetchPage(const CatalogFilter(kinds: {'manhwa'}), 1);
      final cards = await works.query(const CatalogFilter(kinds: {'manhwa'}), limit: 5);
      stdout.writeln('каталог: $page; ${cards.map((c) => c.work.title).join(' | ')}');
      expect(alive, greaterThan(list.length ~/ 2));
      expect(matched, isNotEmpty);
      expect(page, greaterThan(0));
      await db.update(db.works).write(const WorksCompanion(author: Value.absent()));
      await db.close();
    },
    skip: Platform.environment['KOESHELF_LIVE'] != '1',
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
