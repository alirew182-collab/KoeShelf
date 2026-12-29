import 'package:path/path.dart' as p;
import 'package:webview_windows/webview_windows.dart' as ww;

import '../../core/app_dir.dart';
import '../../core/i18n.dart';
import '../../core/network/route.dart';

Future<void>? _environment;

/// Общая среда WebView2 для плеера YouTube и сайтов. false, если компонента нет в системе.
Future<bool> ensureWebView() async {
  if (await ww.WebviewController.getWebViewVersion() == null) return false;
  await (_environment ??= () async {
    await ww.WebviewController.initializeEnvironment(
      userDataPath: p.join((await appDataDir()).path, 'webview'),
      additionalArguments:
          '--autoplay-policy=no-user-gesture-required --disable-background-networking '
          // Сайты выбирают язык по браузеру, а не по стране.
          '--renderer-process-limit=3 --lang=$lang'
          // Всегда через шлюз: путь меняется без перезапуска, а страницы не выдают адрес мимо него.
          '${NetRoute.browser == null ? '' : ' --proxy-server=http://127.0.0.1:${NetRoute.browser}'}'
          // Имена сайтов узнаёт шлюз. Сам Edge спрашивал бы их у своих серверов мимо него.
          ' --dns-over-https-mode=off --disable-features=DnsOverHttps,AsyncDns'
          ' --host-resolver-rules="MAP * ~NOTFOUND, EXCLUDE 127.0.0.1"'
          ' --force-webrtc-ip-handling-policy=disable_non_proxied_udp',
    );
  }());
  return true;
}

final _open = <ww.WebviewController>{};

/// Новое окно WebView2. Закрывать только через [releaseWebView].
Future<ww.WebviewController> openWebView() async {
  final c = ww.WebviewController();
  await c.initialize();
  _open.add(c);
  return c;
}

Future<void> releaseWebView(ww.WebviewController c) async {
  if (_open.remove(c)) await c.dispose();
}

/// Перед выходом из программы. Если движок остановится раньше страниц, Windows завершит программу с ошибкой.
Future<void> closeWebViews() => Future.wait([for (final c in _open.toList()) releaseWebView(c)]);
