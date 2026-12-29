import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/errors.dart';
import 'package:koeshelf/features/extensions/engine.dart';

void main() {
  // Настоящие ответы сайтов, 29.12.2026.
  const suwa = 'Exception while fetching data (/fetchChapters) : ';
  test('причина ошибки сайта узнаётся по его словам', () {
    for (final (text, code) in [
      ('${suwa}No chapters found\r\n\r\njava.lang.Exception: No chapters found\r\n\tat a.b(C.kt:1)', 'empty'),
      (
        '${suwa}Для просмотра контента необходима авторизация через WebView🌍 или включите автоматическую',
        'login',
      ),
      ('${suwa}Open in WebView to bypass site protection\r\n\r\njava.io.IOException: x', 'check'),
      ('${suwa}Пройдите проверку сайта в WebView', 'check'),
      ('${suwa}suwayomi.tachidesk.server.util.CEFManager\$CefException: CEF is disabled', 'webview'),
      ('${suwa}CloudflareInterceptor must be present in default client', 'old'),
      ('${suwa}java.lang.LinkageError: Method a overrides final method', 'old'),
      ('${suwa}keiyoushi.b.A: Timed out waiting for WebView after 10s', 'webview'),
      ('${suwa}Лицензировано - Главы удалены по требованию правообладателя.', 'licensed'),
      ('${suwa}Failed to connect to api.novelcool.com/88.99.252.86:443', 'net'),
      ('${suwa}HTTP error 522', 'http522'),
      // Через шлюз приложения молчащий сайт выглядит так.
      ('${suwa}Unexpected response code for CONNECT: 502', 'net'),
      ('${suwa}Chapter locked', 'paid'),
      (
        "${suwa}Field 'pages' is required for type with serial name 'x.libgroup.Pages', but it was missing",
        'nopages',
      ),
      ('${suwa}This chapter must be purchased on Kodansha to read', 'paid'),
      ('${suwa}Log in via WebView and purchase this chapter to read.', 'paid'),
      ('${suwa}Bu bölüm kilitli, açmak için sitede oturum açıp satın almanız gerekiyor', 'paid'),
      ('${suwa}You are blocked', 'source'),
      // Слова об оплате и входе в адресе сайта ни о чём не говорят.
      ('${suwa}Unable to resolve host "premiumscans.com": No address', 'net'),
      ('${suwa}Unable to resolve host "login.site.test"', 'net'),
      ('${suwa}Failed to connect to webviewscans.test/1.2.3.4:443', 'net'),
      ('${suwa}The database file is locked', 'source'),
      ('${suwa}Seu IP foi bloqueado', 'source'),
      ('${suwa}Este capítulo está bloqueado', 'paid'),
      ('${suwa}Could not find catalog in response', 'source'),
      ('${suwa}Remote host terminated the handshake', 'net'),
      ('${suwa}Trust anchor for certification path not found', 'net'),
      ('${suwa}Socket closed', 'net'),
      ('${suwa}No such host is known (site.test)', 'net'),
      ('${suwa}(internal_error) Received fatal alert: internal_error', 'net'),
      ('${suwa}HTTP error 401', 'login'),
      ('${suwa}null\r\n\r\njava.lang.ExceptionInInitializerError\r\n\tat login.webview(X)', 'source'),
    ]) {
      expect(extReason('source', text), code, reason: text);
      // На Android то же самое приходит обычной ошибкой связи и без служебных слов.
      if (code != 'source' && !text.contains('LinkageError'))
        expect(extReason('net', extDetail(text)), code, reason: text);
    }
    expect(extReason('net', ''), 'net');
    expect(extReason('source', 'java.net.UnknownHostException: a.test'), 'net');
    expect(extReason('signature', 'login'), 'signature');
    expect(extDetail('${suwa}Нет\r\n\tat a'), 'Нет');
  });

  test('пустой список глав — не ошибка, остальное остаётся ошибкой', () async {
    expect(await noChapters(() => throw extError('empty', '')), isEmpty);
    await expectLater(noChapters(() => throw extError('login', '')), throwsA(isA<AppError>()));
  });

  test('слипшиеся предложения описания разделяются, сокращения и числа — нет', () {
    expect(spaced('Реальный мир.И это не всё.Пустив'), 'Реальный мир. И это не всё. Пустив');
    expect(spaced('Глава 1.5, U.S.A., т.е. так… Да'), 'Глава 1.5, U.S.A., т.е. так… Да');
    expect(spaced(null), isNull);
  });

  test('описание начинается с сюжета, а не с оценки', () {
    expect(
      plotFirst('★ 9.2 (452)\n👁 32 494\n\nЯпония\n\nСборная Японии проиграла. Что дальше?'),
      'Сборная Японии проиграла. Что дальше?\n\n★ 9.2 (452)\n👁 32 494\nЯпония',
    );
    expect(plotFirst('Просто сюжет.\nИ ещё.'), 'Просто сюжет.\nИ ещё.');
    expect(plotFirst('Коротко'), 'Коротко');
    expect(plotFirst(null), isNull);
  });

  test('закрытая глава узнаётся по значку', () {
    expect(['🔒 Chapter 3860', '💴 第4話①'].every(paidMark.hasMatch), isTrue);
    expect(['Chapter 1', '第1話', 'Глава 12 ⭐'].any(paidMark.hasMatch), isFalse);
  });

  test('пароль узнаётся по названию', () {
    expect(const ExtPref('text', 'Пароль для авторизации').secret, isTrue);
    expect(const ExtPref('text', 'Домен', key: 'url').secret, isFalse);
  });
}
