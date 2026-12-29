// Что расширения Mihon требуют от Android-версии. Пропажа любого пункта выключает все сайты разом,
// а тесты на компьютере этого не видят: там работает другой движок. Полная проверка — scripts/dev/android_sites.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const api = 'third_party/mihon_api/src/eu/kanade/tachiyomi/network';
  test('перехватчики, которые расширения ищут по имени, на месте', () {
    final net = File('$api/NetworkHelper.kt').readAsStringSync();
    for (final x in ['UncaughtExceptionInterceptor', 'UserAgentInterceptor', 'CloudflareInterceptor']) {
      expect(net, contains('.addInterceptor($x('), reason: x);
    }
    // Проверку сайта приложение не проходит, а сообщает о ней.
    expect(File('$api/interceptor/CloudflareInterceptor.kt').readAsStringSync(), isNot(contains('WebView')));
  });

  test('библиотеки расширений собираются в приложение и не ужимаются', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    for (final x in ['okhttp', 'okhttp-brotli', 'okhttp-zstd', 'jsoup', 'quickjs-android', 'injekt-core']) {
      expect(gradle, contains(':$x:'), reason: x);
    }
    expect(gradle, contains('minSdk = 26'));
    expect(
      File('android/app/proguard-rules.pro').readAsStringSync(),
      isNot(contains('-keep,allowoptimization')),
    );
  });
}
