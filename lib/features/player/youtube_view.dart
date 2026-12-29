import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_windows/webview_windows.dart' as ww;
import 'package:window_manager/window_manager.dart';

import 'webview_env.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import '../../core/network/route.dart';
import '../../core/errors.dart';

/// Адрес приложения, который YouTube требует от встроенного плеера.
const _origin = 'https://app.koeshelf';

/// Страница с официальным IFrame Player API. Поверх плеера ничего не рисуем.
String playerHtml(String id, int start) {
  final vars = jsonEncode({'start': start, 'autoplay': 1, 'playsinline': 1, 'rel': 0, 'hl': lang, 'fs': 1});
  return '''<!doctype html><html lang="ru"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body,#p{margin:0;width:100%;height:100%;background:#000;overflow:hidden;border:0}</style></head>
<body><div id="p"></div><script>
var pl;
function post(o){var s=JSON.stringify(o);if(window.KoeShelf)KoeShelf.postMessage(s);else if(window.chrome&&chrome.webview)chrome.webview.postMessage(s)}
function tick(){if(pl&&pl.getCurrentTime)post({t:'time',p:pl.getCurrentTime()||0,d:pl.getDuration()||0,s:pl.getPlayerState()})}
function onYouTubeIframeAPIReady(){var v=$vars;v.origin=location.origin;
pl=new YT.Player('p',{width:'100%',height:'100%',videoId:${jsonEncode(id)},playerVars:v,events:{
onReady:function(){post({t:'ready'});setInterval(tick,1000)},
onStateChange:function(e){tick();if(e.data===0)post({t:'end'})},
onError:function(e){post({t:'error',c:e.data})}}})}
var s=document.createElement('script');s.src='https://www.youtube.com/iframe_api';
s.onerror=function(){post({t:'error',c:-1})};document.body.appendChild(s);
</script></body></html>''';
}

String playerError(int code) => switch (code) {
  -1 => tr('Нет связи с YouTube. Проверьте интернет.'),
  2 => tr('Неверная ссылка на видео.'),
  5 => tr('Плеер YouTube не смог показать это видео.'),
  100 => tr('Видео удалено или закрыто автором.'),
  101 || 150 => tr('Автор запретил показ этого видео вне YouTube.'),
  153 => tr('YouTube не принял запрос плеера. Откройте видео на YouTube.'),
  _ => tr('Ошибка плеера YouTube ({0}).', [code]),
};

class YoutubeController {
  Future<void> Function(String js)? _run;
  Future<void> seek(int sec) async => _run?.call('pl&&pl.seekTo($sec,true)');
  Future<void> play() async => _run?.call('pl&&pl.playVideo&&pl.playVideo()');
  Future<void> rate(double v) async => _run?.call('pl&&pl.setPlaybackRate&&pl.setPlaybackRate($v)');
  Future<void> pause() async => _run?.call('pl&&pl.pauseVideo&&pl.pauseVideo()');
  Future<void> toggle() async => _run?.call('pl&&(pl.getPlayerState()===1?pl.pauseVideo():pl.playVideo())');
}

class YoutubeView extends StatefulWidget {
  const YoutubeView({
    super.key,
    required this.id,
    required this.start,
    required this.controller,
    required this.onTime,
    required this.onEnd,
    required this.onError,
    this.onFullscreen,
  });
  final String id;
  final int start;
  final YoutubeController controller;
  final void Function(double pos, double dur, bool playing) onTime;
  final VoidCallback onEnd;
  final void Function(String text) onError;

  /// Windows: страница сама разворачивает плеер на всё окно.
  final ValueChanged<bool>? onFullscreen;

  @override
  State<YoutubeView> createState() => _YoutubeViewState();
}

class _YoutubeViewState extends State<YoutubeView> with WidgetsBindingObserver {
  Future<void> Function(String js)? _mine;
  void _control(Future<void> Function(String js) f) => widget.controller._run = _mine = f;

  wf.WebViewController? _android;
  ww.WebviewController? _windows;
  HttpServer? _server;
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid) {
      _initAndroid();
    } else if (Platform.isWindows) {
      unawaited(_initWindows());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Правила YouTube: в фоне встроенный плеер играть не должен.
    if (Platform.isAndroid && s == AppLifecycleState.paused) unawaited(widget.controller.pause());
  }

  void _message(Object? raw) {
    if (!mounted) return;
    final Map<String, dynamic> m;
    try {
      m = jsonDecode('$raw') as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (m['t']) {
      case 'time':
        if (m['s'] == 1) _played = DateTime.now();
        widget.onTime((m['p'] as num).toDouble(), (m['d'] as num).toDouble(), m['s'] == 1);
      case 'end':
        widget.onEnd();
      case 'error':
        widget.onError(playerError((m['c'] as num?)?.toInt() ?? 0));
    }
  }

  void _initAndroid() {
    final c = wf.WebViewController()
      ..setJavaScriptMode(wf.JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('KoeShelf', onMessageReceived: (m) => _message(m.message))
      ..setNavigationDelegate(
        wf.NavigationDelegate(
          onNavigationRequest: (r) {
            if (!r.isMainFrame || r.url.startsWith(_origin)) return wf.NavigationDecision.navigate;
            final u = Uri.tryParse(r.url);
            if (u != null && (u.isScheme('https') || u.isScheme('http'))) {
              if (mounted) unawaited(openUrl(context, r.url));
            }
            return wf.NavigationDecision.prevent;
          },
        ),
      );
    final a = c.platform as AndroidWebViewController;
    a.setMediaPlaybackRequiresUserGesture(false);
    a.setCustomWidgetCallbacks(onShowCustomWidget: _enter, onHideCustomWidget: _leave);
    _control(c.runJavaScript);
    _android = c;
    _openAndroid();
    NetRoute.shut.addListener(_openAndroid);
  }

  /// И заново, когда включили «Доступ»: прежняя страница держала бы старые соединения.
  void _openAndroid() {
    if (NetRoute.port == null || NetRoute.webOk) {
      unawaited(_android!.loadHtmlString(playerHtml(widget.id, widget.start), baseUrl: _origin));
    } else {
      unawaited(_android!.loadRequest(Uri.parse('about:blank')));
      scheduleMicrotask(() => mounted ? widget.onError(oldWebView) : null);
    }
  }

  bool _full = false;

  /// Когда видео в последний раз играло.
  DateTime _played = DateTime(0);

  /// Android на миг прячет страницу при переходе на полный экран и обратно, и YouTube ставит паузу сам. Снимаем её.
  void _resume() {
    if (DateTime.now().difference(_played) > const Duration(milliseconds: 1500)) return;
    Timer(const Duration(milliseconds: 900), () {
      if (mounted && WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused) {
        unawaited(widget.controller.play());
      }
    });
  }

  void _enter(Widget view, void Function() hide) {
    _full = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _resume();
    Navigator.of(context, rootNavigator: true).push(videoRoute(view)).then((_) {
      _restoreUi();
      _resume();
      if (_full) {
        _full = false;
        hide();
      }
    });
  }

  void _leave() {
    if (!_full || !mounted) return;
    _full = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _restoreUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([]);
  }

  Future<void> _initWindows() async {
    ww.WebviewController? page;
    try {
      if (!await ensureWebView()) {
        return widget.onError(
          tr('Для просмотра нужен Microsoft Edge WebView2 Runtime. Обычно он уже есть в Windows 11.'),
        );
      }
      // YouTube принимает только страницы с настоящим адресом, поэтому отдаём её с локального адреса.
      final server = _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) {
        r.response
          ..headers.contentType = ContentType.html
          ..headers.set('Cache-Control', 'no-store')
          ..write(playerHtml(widget.id, widget.start))
          ..close();
      });
      if (!mounted) return await server.close(force: true);
      final c = page = await openWebView();
      if (!mounted) return await releaseWebView(c);
      _subs
        ..add(c.webMessage.listen(_message))
        ..add(
          c.containsFullScreenElementChanged.listen((v) async {
            await windowManager.setFullScreen(v);
            widget.onFullscreen?.call(v);
          }),
        );
      await c.setBackgroundColor(Colors.black);
      await c.setPopupWindowPolicy(ww.WebviewPopupWindowPolicy.deny);
      if (!mounted) return await releaseWebView(c);
      await c.loadUrl('http://127.0.0.1:${server.port}/');
      // Экран закрыли, пока страница открывалась: иначе видео играло бы невидимо.
      if (!mounted) return await releaseWebView(c);
      _control((js) async => c.executeScript(js));
      setState(() => _windows = c);
    } catch (_) {
      if (page != null && _windows == null) await releaseWebView(page);
      if (mounted) widget.onError(tr('Не удалось запустить плеер. Откройте видео на YouTube.'));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Следующее видео уже могло занять пульт: чужое управление не отключаем.
    if (widget.controller._run == _mine) widget.controller._run = null;
    for (final s in _subs) {
      s.cancel();
    }
    if (_full) _restoreUi();
    if (_windows case final c?) unawaited(releaseWebView(c));
    NetRoute.shut.removeListener(_openAndroid);
    _android?.loadRequest(Uri.parse('about:blank'));
    _server?.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: _android != null
        ? wf.WebViewWidget(controller: _android!)
        : _windows != null
        ? ww.Webview(
            _windows!,
            // Как на Android: камера, микрофон и место сайтам не даются.
            permissionRequested: (_, _, _) => ww.WebviewPermissionDecision.deny,
          )
        : const Center(child: CircularProgressIndicator()),
  );
}
