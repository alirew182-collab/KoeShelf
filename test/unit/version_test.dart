import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/features/settings/settings_screen.dart' show appVersion;

void main() {
  test('версия в «О приложении» та же, что у сборки', () {
    final v = RegExp(
      r'^version:\s*([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(appVersion, v![1]);
  });
}
