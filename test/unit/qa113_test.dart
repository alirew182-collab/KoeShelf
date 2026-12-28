import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/core/network/safe_image.dart';
import 'package:koeshelf/features/reader/translate.dart';
import 'package:koeshelf/features/sources/web_reads.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('G1: «Слушать» ждёт следующую страницу, экран на прежней, следующая битая', () async {
    final t = ScreenTranslator(
      key: 'k',
      to: 'ru',
      count: 9,
      ask: (l, _) async => {for (final k in l.keys) k: 'п'},
      load: (i) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (i == 3) throw StateError('бита');
        return TranslatePart(['p$i']);
      },
    );
    t.want(2);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final wait = t.page(3);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    t.want(2);
    Object r;
    try {
      r = await wait.timeout(const Duration(seconds: 4));
    } catch (e) {
      r = e;
    }
    print('G1: ${r.runtimeType} waiting=${t.waiting(3)} error=${t.error}');
    t.dispose();
    expect('${r.runtimeType}', isNot('TimeoutException'));
  });
  test('Z1: удаление большой базы', () async {
    final d = Directory.systemTemp.createTempSync('qbz'), f = File('${d.path}/koeshelf.sqlite');
    final db = AppDatabase(NativeDatabase(f, setup: (r) => r.execute('PRAGMA journal_mode=WAL')));
    final blob = 'QA-SECRET-${'x' * 4000}';
    await db.transaction(() async {
      for (var i = 0; i < 40000; i++) {
        await db.customStatement('INSERT INTO sync_state(key,value,updated_at) VALUES (?,?,0)', [
          'k$i',
          '$blob$i',
        ]);
      }
    });
    print('Z1 size ${f.lengthSync() >> 20} MB');
    final w = Stopwatch()..start();
    await db.wipe();
    print('Z1 wipe ${w.elapsedMilliseconds} ms');
    final left = [
      for (final x in d.listSync().whereType<File>())
        '${x.uri.pathSegments.last} ${x.lengthSync()} ${latin1.decode(x.readAsBytesSync()).contains('QA-SECRET')}',
    ];
    print('Z1 $left');
    await db.close();
    d.deleteSync(recursive: true);
    expect(left.any((x) => x.endsWith('true')), isFalse);
  }, timeout: const Timeout(Duration(minutes: 5)));
  test('U1: главы, различимые параметром code, не слипаются', () {
    print(
      'U1 ${withoutSecrets('https://a.ru/read?code=12&x=1')} ${withoutSecrets('https://a.ru/r?book_key=5')}',
    );
    expect(webPlaceKey('https://a.ru/read?code=12'), isNot(webPlaceKey('https://a.ru/read?code=13')));
  });
}
