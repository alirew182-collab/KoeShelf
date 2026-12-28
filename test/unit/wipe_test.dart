import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/app/startup.dart';
import 'package:koeshelf/core/app_dir.dart';

void main() {
  test('«Удалить все данные» не оставляет прежних баз и входов на сайты', () async {
    final d = Directory.systemTemp.createTempSync('koewipe');
    customDataDir = d.path;
    addTearDown(() {
      customDataDir = null;
      d.deleteSync(recursive: true);
    });
    for (final n in [
      'koeshelf.sqlite',
      'koeshelf.sqlite.v3.bak',
      'koeshelf.sqlite.v3.bak-wal',
      'Тест книга.epub',
    ]) {
      File('${d.path}/$n').writeAsStringSync('Тест');
    }
    File('${d.path}/webview/Cookies').createSync(recursive: true);
    await wipeTraces();
    await finishWipe();
    expect(d.listSync().map((x) => x.uri.pathSegments.where((s) => s.isNotEmpty).last).toSet(), {
      'koeshelf.sqlite',
      'Тест книга.epub',
    });
  });
}
