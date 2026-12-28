import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/backup/backup_service.dart';
import 'package:koeshelf/features/chapters/chapters_list.dart';
import 'package:koeshelf/features/reader/book.dart';
import 'package:koeshelf/features/sources/web_reader.dart';
import 'package:koeshelf/features/studio/project.dart';

import '../helpers.dart';

/// Чужие файлы, копии и сайты не должны выйти за отведённые им границы.
void main() {
  test('чужая копия не выдаёт папку человека за скачанный файл', () async {
    final home = Directory.systemTemp.createTempSync('koe_guard');
    addTearDown(() => home.deleteSync(recursive: true));
    final down = Directory('${home.path}${Platform.pathSeparator}Загрузки')..createSync();
    final mine = File('${down.path}${Platform.pathSeparator}Тест.epub')..writeAsStringSync('x');
    final docs = Directory('${home.path}${Platform.pathSeparator}Документы')..createSync();
    final from = memoryDb(), to = memoryDb();
    addTearDown(from.close);
    addTearDown(to.close);
    for (final path in [
      mine.path,
      docs.path,
      '${down.path}${Platform.pathSeparator}..${Platform.pathSeparator}Документы',
    ]) {
      await from
          .into(from.localMedia)
          .insert(
            LocalMediaCompanion.insert(
              path: path,
              title: 'Тест',
              kind: path == mine.path ? 'epub' : 'folder',
              downloaded: const Value(true),
            ),
          );
    }
    final text = await BackupService(from).export();
    final s = BackupService(to, downloads: () async => down);
    await s.apply(await s.preview(text));
    final l = await to.select(to.localMedia).get();
    expect(
      [
        for (final m in l)
          if (m.downloaded) m.path,
      ],
      [mine.path],
    );
  });

  test('сетевой путь из чужого проекта и имена файлов с путём отбрасываются', () {
    final d = Dub.parse(
      jsonEncode({
        ...jsonDecode(Dub(video: 'a').toJson()) as Map<String, dynamic>,
        'lines': [
          {...Line(id: 1, text: 'Тест').toJson(), 'file': r'\\10.0.0.1\share\x.wav', 'kind': 'voice'},
          {...Line(id: 2, text: 'Тест').toJson(), 'file': '../../x.wav', 'kind': 'voice'},
          {...Line(id: 3, text: 'Тест').toJson(), 'file': 'rec_1.wav', 'kind': 'voice'},
        ],
      }),
    );
    expect([for (final l in d.lines) l.file], [null, null, 'rec_1.wav']);
  });

  test('сетевой путь в копии отбрасывается в любом написании', () async {
    final from = memoryDb(), to = memoryDb();
    addTearDown(from.close);
    addTearDown(to.close);
    final paths = [
      r'\\127.0.0.1\нет\x.epub',
      r'\/127.0.0.1/нет/x.epub',
      r'/\127.0.0.1\нет\x.epub',
      '//127.0.0.1/нет/x.epub',
    ];
    for (final x in paths) {
      await from
          .into(from.localMedia)
          .insert(LocalMediaCompanion.insert(path: x, title: 'Тест', kind: 'epub'));
    }
    final s = BackupService(to);
    await s.apply(await s.preview(await BackupService(from).export()));
    expect(await to.select(to.localMedia).get(), isEmpty);
  });

  test('соседняя глава — только на том же сайте', () {
    const at = 'https://example.org/1';
    expect(WebArticle.near(at, 'https://example.org/2'), 'https://example.org/2');
    for (final bad in [
      'file:///C:/Windows/win.ini',
      r'\\10.0.0.1\share',
      'javascript:alert(1)',
      'https://evil.example/2',
      'intent://x#Intent;end',
      null,
      5,
    ]) {
      expect(WebArticle.near(at, bad), isNull, reason: '$bad');
    }
  });

  test('книга-бомба не распаковывается', () {
    final a = Archive()..addFile(ArchiveFile.bytes('x.xhtml', List.filled(65 * 1024 * 1024, 0)));
    final z = ZipEncoder().encodeBytes(a);
    expect(z.length, lessThan(1024 * 1024));
    expect(() => unzipSafe(z), throwsA(isA<AppError>()));
  });

  test('главная кнопка: начатая, следующая, первая', () {
    Chapter ch(String id, double n, {String? out}) => Chapter(
      id: id,
      workId: 1,
      source: 'mangadex',
      language: 'ru',
      number: '$n',
      sort: n,
      pages: 10,
      externalUrl: out,
    );
    ChapterProgressData at(String id, bool done, int day) => ChapterProgressData(
      chapterId: id,
      workId: 1,
      page: 1,
      part: 0,
      pageCount: 10,
      finished: done,
      updatedAt: DateTime(2026, 1, day),
    );
    final l = [ch('в', 3), ch('а', 1), ch('б', 2), ch('сайт', 0, out: 'https://example.org')];
    expect(nextChapter(l, {})?.id, 'а');
    expect(nextChapter(l, {'а': at('а', true, 1)})?.id, 'б');
    expect(nextChapter(l, {'а': at('а', true, 3), 'в': at('в', false, 2)})?.id, 'в');
    expect(nextChapter([ch('сайт', 1, out: 'https://example.org')], {}), isNull);
  });
}
