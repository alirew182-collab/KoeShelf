import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_windows/webview_windows.dart' as ww;
import 'package:window_manager/window_manager.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/exit.dart';
import '../../core/links.dart' show appChannel;
import '../../core/network/safe_image.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../library/library_repository.dart';
import '../player/local_player.dart';
import '../player/webview_env.dart';
import '../rooms/room_client.dart';
import '../youtube/youtube_api.dart';
import 'sites_screen.dart';
import 'sources.dart';
import 'web_place.dart';
import '../../core/i18n.dart';
import '../extensions/source_trouble.dart' show extensionAgent, visitedFor;
import 'browser_tabs.dart';
import 'web_reader.dart';
import '../../core/network/route.dart';

/// Сайт с видео внутри приложения: свой плеер сайта, полный экран, смена источника.
class WebPlayerScreen extends ConsumerStatefulWidget {
  const WebPlayerScreen({
    super.key,
    required this.query,
    this.source,
    this.url,
    this.anime,
    this.work,
    this.browser,
    this.tab,
    this.read = false,
  });

  /// Открыть удобное чтение, как только страница загрузится.
  final bool read;

  /// Окно со вкладками и вкладка этой страницы.
  final BrowserScreenState? browser;
  final BrowserTab? tab;
  final String query;
  final String? source, url, anime;
  final int? work;
  @override
  ConsumerState<WebPlayerScreen> createState() => WebPlayerState();
}

class WebPlayerState extends ConsumerState<WebPlayerScreen> with KeepsPlace implements RoomTarget {
  late final RoomClient room;

  @override
  Map<String, Object?> get content {
    final (id, title) = _shown ?? (withoutSecrets(address), widget.tab?.title ?? withoutSecrets(address));
    return {'type': 'web', 'id': id, 'title': title};
  }

  void _showRoom() {
    _shown = null;
    final c = content;
    _shown = (c['id']! as String, c['title']! as String);
    room.attach(this);
    _watchScroll();
  }

  /// Ведущий показывает комнате переходы и прокрутку, пока сам не остановит.
  bool sharing = false;

  /// Человек решил смотреть один: предложение показать страницу больше не нужно.
  bool privateShown = false;
  double _part = 0;
  Timer? _scroll;

  void share(bool on) {
    setState(() => sharing = on);
    if (on) return _showRoom();
    _scroll?.cancel();
    room.detach(this);
  }

  /// Комната закончилась или ведёт другой: в следующей комнате показ включают заново.
  bool _hosting = false;
  void _ended() {
    if (!mounted) return;
    if (sharing && !room.isHost) share(false);
    if (room.isHost == _hosting) return;
    // Новая комната — новый вопрос, показывать ли страницу.
    setState(() {
      _hosting = room.isHost;
      privateShown = false;
    });
  }

  Future<Object?> scrolled() => _read(_whereScript);

  void _watchScroll() {
    _scroll?.cancel();
    _scroll = Timer.periodic(const Duration(milliseconds: 900), (_) async {
      if (!mounted || !sharing || !room.isHost) return;
      final v = double.tryParse('${await scrolled()}');
      if (v != null) _part = v.clamp(0, 1).toDouble();
    });
  }

  /// Доля страницы, а не точки: ширина экранов разная. Введённый текст и содержимое страницы не читаются.
  static const _whereScript =
      '(function(){var e=document.scrollingElement||document.documentElement;'
      'var m=e.scrollHeight-e.clientHeight;return m>0?Math.round(e.scrollTop/m*1000)/1000:0})()';

  /// Ведущий перешёл на другую страницу: открываем её здесь же, без нового экрана.
  void follow(String url) {
    if (!_web(url)) return;
    _followed = (url, DateTime.now());
    _load(url);
  }

  /// Чужим плеером приложение не управляет: на сайтах видео сверяют по общему отсчёту.
  @override
  Map<String, Object?>? get position => sharing || !room.isHost ? {'page': 0, 'part': _part} : null;
  @override
  String get spot => place == null ? '' : formatDuration(place!.pos);
  @override
  Future<void> goTo(Map<String, dynamic> pos, double ago) async {
    final to = pos['part'];
    if (to is! num || !to.isFinite) return;
    await _js(
      '(function(){var e=document.scrollingElement||document.documentElement;'
      'e.scrollTo({top:(e.scrollHeight-e.clientHeight)*${to.clamp(0, 1)},behavior:"smooth"})})()',
    );
  }

  late WatchSource source = _first();

  /// Открыли по ссылке: в шапке имя её сайта, а не последнего выбранного.
  WatchSource _first() {
    final s = ref.read(settingsProvider), all = allSources(s);
    return all.where((x) => x.id == widget.source).firstOrNull ??
        (widget.url == null ? currentSource(s) : sourceOf(widget.url!, all) ?? webSource(s));
  }

  /// Закладка могла прийти из чужой копии: файлы и сетевые папки браузер не открывает.
  late String address = switch (widget.url ?? source.url(widget.query)) {
    final u when _web(u) => u,
    _ => 'about:blank',
  };

  /// Что ведущий показал комнате. Дальше он ходит по сайтам сам, и эти адреса никому не уходят.
  (String, String)? _shown;
  wf.WebViewController? _android;
  ww.WebviewController? _windows;
  final _subs = <StreamSubscription<Object?>>[];
  bool loading = true, full = false, canBack = false, canForward = false, pushed = false;

  /// Показан выбор сайта вместо страницы.
  bool home = false;
  final bar = TextEditingController(), barFocus = FocusNode();
  String? error;

  /// Сколько раз уже повторили сами и сколько ждём страницу.
  int tries = 0;
  bool slow = false;
  Timer? _retry, _slow;

  static const _mobile =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/140.0.0.0 Mobile Safari/537.36';

  /// Видео на странице: где остановились и что уже записано.
  late final LibraryRepository lib;
  late final AppDatabase db;
  late final bool history;
  String? placeId;
  ({int pos, int dur, bool playing, String title, String? image})? place;
  String placeUrl = '';
  int saved = 0, watched = 0;
  bool returning = false;

  /// Куда возвращаемся и сколько раз уже просили страницу.
  int? target;
  int asked = 0;

  Future<void> _message(Object? raw) async {
    if (!mounted) return;
    Object? m;
    try {
      m = jsonDecode('$raw');
    } catch (_) {
      return;
    }
    final now = parsePlace(m);
    if (now == null || returning) return;
    final url = address, id = placeKey(url);
    if (id != placeId) {
      // Новое видео: сначала возвращаемся к прошлому месту, и только потом начинаем запись.
      returning = true;
      await savePlace();
      final old = await lib.progress(id);
      placeId = id;
      placeUrl = url;
      target = null;
      saved = watched = 0;
      place = now;
      returning = false;
      if (old != null &&
          !old.finished &&
          old.positionSec >= 10 &&
          now.pos < old.positionSec - 5 &&
          ((old.durationSec ?? 0) - now.dur).abs() < 4) {
        saved = target = old.positionSec;
        asked = 1;
        place = null;
        await _js('window.__koeSeek&&__koeSeek($target,${now.dur})');
        if (mounted) toast(context, tr('Продолжаем с {0}.', [formatDuration(old.positionSec)]));
      }
      return;
    }
    // Пока страница не перешла к месту остановки, её начало не должно затереть запись.
    if (target case final int t) {
      if (now.pos < t - 5 && asked++ < 5) return _js('window.__koeSeek&&__koeSeek($t,${now.dur})');
      target = null;
    }
    place = now;
    if (now.playing) watched += 2;
    if ((now.pos - saved).abs() >= 6) await savePlace();
  }

  /// Вкладка уходит на задний план: место записано, звук остановлен.
  Future<void> rest() async {
    await savePlace();
    await _js(pauseScript);
  }

  bool get _active => widget.browser == null || widget.browser!.now == widget.tab;

  /// Страница открылась: вкладка и история узнают адрес и заголовок.
  Future<void> _visited() async {
    if (widget.tab == null) return;
    final at = address, title = '${await _read('document.title')}'.replaceAll('"', '');
    if (!mounted || at != address) return;
    widget.browser!.moved(widget.tab!, at, title == 'null' ? '' : placeTitle(title));
    if (source.own && ref.read(settingsProvider).saveHistory) {
      await updateSource(ref, source.id, {'last': withoutSecrets(at)});
    }
  }

  /// Текст страницы ждём недолго: сайты дорисовывают главу уже после загрузки.
  Future<WebArticle?> _article() async {
    WebArticle? best;
    // Время идёт с конца загрузки: медленный сайт не виноват. Но и вечно не ждём.
    for (var i = 0, all = 0; i < 16 && all < 90; all++, loading ? null : i++) {
      if (!mounted) return best;
      final a = loading ? null : WebArticle.parse(address, await _read(articleScript));
      if (a != null && best != null && a.blocks.length <= best.blocks.length) return a;
      best = a ?? best;
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
    return best;
  }

  /// На странице нашлась глава: предлагаем читать её удобно. Отказ помнится, пока открыта вкладка.
  bool chapterHere = false, notNow = false;
  late bool _autoRead = widget.read;
  int _looks = 0;

  Future<void> _look() async {
    final mine = ++_looks, at = address;
    if (chapterHere) setState(() => chapterHere = false);
    if (_autoRead) {
      _autoRead = false;
      widget.tab?.read = false;
      return _reader();
    }
    if (notNow || Uri.tryParse(at)?.path.length == 1 || _searchPage(at) || _video != null || _channel) return;
    // Главу часто дорисовывают после загрузки, поэтому смотрим дважды.
    for (final wait in const [900, 2500]) {
      await Future<void>.delayed(Duration(milliseconds: wait));
      if (!mounted || mine != _looks || reading || at != address) return;
      final a = WebArticle.parse(at, await _read(articleScript));
      if (!mounted || mine != _looks || at != address) return;
      if (a != null && a.chapterLike) return setState(() => chapterHere = true);
    }
  }

  static bool _searchPage(String url) {
    final h = Uri.tryParse(url)?.host ?? '';
    return h.contains('google.') && !isGoogleTranslated(url) ||
        h.endsWith('ya.ru') ||
        h.contains('yandex.') ||
        h.endsWith('duckduckgo.com');
  }

  bool reading = false;
  Future<void> _reader() async {
    setState(() => reading = true);
    final a = await _article();
    if (!mounted) return;
    setState(() => reading = false);
    if (a == null) return toast(context, tr('На странице не нашлось текста или ленты картинок.'));
    await rest();
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => WebReaderScreen(
          a,
          work: widget.work,
          load: (url) async {
            _load(url);
            return _article();
          },
        ),
      ),
    );
  }

  Future<void> _find() async {
    final q = await askText(context, tr('Найти на странице'), initial: needle, action: tr('Найти'));
    if (q == null || q.isEmpty) return;
    needle = q;
    final hit = '${await _read('window.find(${jsonEncode(q)},false,false,true)')}';
    if (mounted && hit == 'false') toast(context, tr('Не найдено.'));
  }

  String needle = '';

  /// Google сам открывает страницу по адресу, поэтому об этом сначала говорим.
  Future<void> _google() async {
    final secret = withoutSecrets(address) != address;
    if (secret || ref.read(settingsProvider).raw['google_ok'] != '1') {
      final ok = await confirm(
        context,
        tr('Перевести через Google?'),
        tr('Адрес этой страницы увидит Google. Не делайте так с личными страницами.'),
        action: tr('Перевести'),
      );
      if (!ok) return;
      await ref.read(settingsProvider.notifier).set('google_ok', true);
    }
    if (mounted) _load(googleTranslated(address, lang));
  }

  Future<void> _bookmark() async {
    final title = '${await _read('document.title')}'.replaceAll('"', '');
    final old = await (db.select(
      db.bookmarks,
    )..where((t) => t.kind.equals('web') & t.target.equals(address))).getSingleOrNull();
    if (!mounted) return;
    if (old != null) {
      await (db.delete(db.bookmarks)..where((t) => t.id.equals(old.id))).go();
      if (mounted) toast(context, tr('Закладка удалена.'));
      return;
    }
    final folders = await (db.selectOnly(
      db.bookmarks,
      distinct: true,
    )..addColumns([db.bookmarks.folder])).map((r) => r.read(db.bookmarks.folder)!).get();
    if (!mounted) return;
    final folder = await askText(
      context,
      tr('Папка для закладки'),
      hint: folders.where((f) => f.isNotEmpty).take(4).join(', '),
      help: tr('Можно оставить пустой.'),
      action: tr('Сохранить'),
    );
    if (folder == null) return;
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            kind: 'web',
            target: address,
            title: title.isEmpty || title == 'null' ? address : title,
            folder: Value(folder),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    if (mounted) toast(context, tr('Закладка сохранена.'));
  }

  Future<void> _js(String code) async {
    try {
      await _windows?.executeScript(code);
      await _android?.runJavaScript(code);
    } catch (_) {
      // Страница могла уже закрыться.
    }
  }

  @override
  Future<void> savePlace() async {
    final id = placeId, x = place;
    if (id == null || x == null || x.pos == saved || x.pos < 10) return;
    final w = watched;
    watched = 0;
    saved = x.pos;
    await db
        .into(db.webPlaces)
        .insertOnConflictUpdate(
          WebPlacesCompanion.insert(
            key: id,
            url: withoutSecrets(placeUrl),
            title: x.title.isEmpty ? widget.query : x.title,
            query: widget.query,
            source: source.id,
            imageUrl: Value(x.image),
            animeId: Value(widget.anime),
            workId: Value(widget.work),
          ),
        );
    await lib.saveProgress(id, x.pos, x.dur, watched: w, history: history);
  }

  void _started() {
    _slow?.cancel();
    _slow = Timer(const Duration(seconds: 12), () {
      if (mounted && loading) setState(() => slow = true);
    });
    setState(() => loading = true);
  }

  void _finished() {
    _slow?.cancel();
    setState(() {
      loading = slow = false;
    });
    // Сначала имя страницы: иначе комната увидит новый адрес с прежним заголовком.
    unawaited(
      _visited()
          .timeout(const Duration(seconds: 2), onTimeout: () {})
          .whenComplete(() => mounted ? _together() : null),
    );
    unawaited(_look());
  }

  /// Страница открылась: ведущий сообщает о ней, участник встаёт на место ведущего.
  void _together() {
    if (!room.inside) return;
    if (room.isHost) {
      // Домашние адреса — роутер, файлы на соседнем компьютере — не для чужих глаз.
      final u = Uri.tryParse(address);
      if (sharing && u != null && !privateHost(u.host)) _showRoom();
      return;
    }
    final c = room.content;
    if (c?['type'] != 'web') return;
    final id = '${c!['id']}';
    if (widget.url == id && _followed == null) _followed = (id, DateTime.now());
    // Сайт мог перенаправить на другой адрес: первые секунды это всё ещё страница ведущего.
    final f = _followed;
    if (f == null || f.$1 != id || DateTime.now().difference(f.$2).inSeconds > 6) {
      return _shown = null;
    }
    _shown = (id, '${c['title']}');
    room.attach(this);
  }

  /// Страница, на которую перешли вслед за ведущим, и когда.
  (String, DateTime)? _followed;

  /// Обрыв связи повторяем сами, сначала чаще, потом раз в полминуты, пока сайт не откроется.
  void _failed(String text, {bool network = true}) {
    // Один сбой сайт может сообщить несколько раз подряд.
    if (!mounted || (_retry?.isActive ?? false)) return;
    _slow?.cancel();
    const waits = [2, 5, 10, 20, 30];
    final wait = waits[tries < waits.length ? tries : waits.length - 1];
    setState(() {
      loading = slow = false;
      error = network ? tr('{0}\nПовторю сам через {1} с.', [text, wait]) : text;
    });
    if (network) {
      tries++;
      _retry = Timer(Duration(seconds: wait), () {
        if (mounted) _load(address, again: true);
      });
    }
  }

  /// Сайты часто обрывают собственную загрузку: перенаправляют или меняют страницу на ходу. Браузер
  /// сообщает об этом как об ошибке, хотя страница на месте. Поэтому сначала смотрим, что на экране.
  Future<void> _doubt(String text) async {
    final mine = ++_doubts;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted || mine != _doubts || loading) return;
    const look =
        "location.protocol+'|'+(document.body?document.body.innerText.trim().length+document.images.length:0)";
    final r = await _read(look);
    if (mounted && mine == _doubts && !loading && pageMissing('$r')) _failed(text);
  }

  int _doubts = 0;

  void _windowsError(ww.WebErrorStatus s) {
    switch (s) {
      // Сайт сам сменил страницу или загрузку остановили — это не ошибка.
      case ww.WebErrorStatus.WebErrorStatusOperationCanceled:
        return;
      case ww.WebErrorStatus.WebErrorStatusHostNameNotResolved:
        unawaited(_doubt(tr('Сайт не найден. Проверьте адрес и интернет.')));
      case ww.WebErrorStatus.WebErrorStatusCertificateCommonNameIsIncorrect ||
          ww.WebErrorStatus.WebErrorStatusCertificateExpired ||
          ww.WebErrorStatus.WebErrorStatusCertificateRevoked ||
          ww.WebErrorStatus.WebErrorStatusCertificateIsInvalid:
        _failed(tr('У сайта неверный сертификат, открывать его небезопасно.'), network: false);
      case ww.WebErrorStatus.WebErrorStatusTimeout ||
          ww.WebErrorStatus.WebErrorStatusServerUnreachable ||
          ww.WebErrorStatus.WebErrorStatusConnectionAborted ||
          ww.WebErrorStatus.WebErrorStatusConnectionReset ||
          ww.WebErrorStatus.WebErrorStatusDisconnected ||
          ww.WebErrorStatus.WebErrorStatusCannotConnect:
        unawaited(_doubt(tr('Связь с сайтом прервалась.')));
      default:
        // Сайт ответил кодом ошибки и обычно показывает свою страницу. А если вместо неё страница
        // ошибки браузера, повторим сами: причину WebView2 называет не всегда.
        unawaited(_doubt(tr('Страница не открылась. Проверьте интернет.')));
    }
  }

  @override
  void initState() {
    super.initState();
    lib = ref.read(libraryProvider);
    db = ref.read(dbProvider);
    room = ref.read(roomProvider)..addListener(_ended);
    _hosting = room.isHost;
    history = ref.read(settingsProvider).saveHistory;
    unawaited(ref.read(localPlayerProvider).pause());
    _show();
    barFocus.addListener(() {
      if (barFocus.hasFocus) {
        bar.selection = TextSelection(baseOffset: 0, extentOffset: bar.text.length);
      } else {
        _show();
      }
    });
    // Интернет вернулся — не ждём таймера.
    _subs.add(
      Connectivity().onConnectivityChanged.listen((c) {
        if (mounted && error != null && tries > 0 && !c.contains(ConnectivityResult.none)) {
          _load(address, again: true);
        }
      }, onError: (Object _) {}),
    );
    if (Platform.isAndroid) {
      _initAndroid();
    } else if (Platform.isWindows) {
      unawaited(_startWindows());
    }
  }

  static bool _web(String url) => url.startsWith('https:') || url.startsWith('http:') || url == 'about:blank';

  void _initAndroid() {
    if (const bool.fromEnvironment('WEB_DEBUG')) unawaited(AndroidWebViewController.enableDebugging(true));
    final c = wf.WebViewController(
      // Без этого платные кинотеатры не смогут включить защищённое видео.
      onPermissionRequest: (r) {
        final drm = r.types.every((t) => t == AndroidWebViewPermissionResourceType.protectedMediaId);
        drm ? r.grant() : r.deny();
      },
    );
    c
      ..setJavaScriptMode(wf.JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel('KoeShelf', onMessageReceived: (m) => _message(m.message))
      ..setNavigationDelegate(
        wf.NavigationDelegate(
          // Ссылки вида intent:// уводят в другие программы.
          onNavigationRequest: (r) =>
              _web(r.url) ? wf.NavigationDecision.navigate : wf.NavigationDecision.prevent,
          onPageStarted: (_) => mounted ? _started() : null,
          onPageFinished: (_) {
            if (!mounted) return;
            _finished();
            unawaited(_js(placeScript));
          },
          onUrlChange: (u) => _moved(u.url),
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? false) {
              unawaited(_doubt(tr('Страница не открылась. Проверьте интернет.')));
            }
          },
        ),
      );
    (c.platform as AndroidWebViewController)
      ..setMediaPlaybackRequiresUserGesture(false)
      ..setCustomWidgetCallbacks(onShowCustomWidget: _enter, onHideCustomWidget: _leave);
    if (visitedFor.contains(Uri.tryParse(address)?.host)) c.setUserAgent(extensionAgent);
    _android = c;
    unawaited(
      appChannel
          .invokeMethod<bool>('frames', {
            'id': (c.platform as AndroidWebViewController).webViewIdentifier,
            'script': '$noDirectScript$placeScript',
          })
          .catchError((Object _) => false)
          .then((ok) {
            _safe = ok == true;
            _openAndroid();
          }),
    );
    NetRoute.shut.addListener(_openAndroid);
  }

  /// Запрет прямых соединений поставлен до страницы.
  bool _safe = true;

  /// И заново, когда включили «Доступ»: прежняя страница держала бы старые соединения.
  void _openAndroid() {
    if (!mounted) return;
    if (NetRoute.port == null || NetRoute.webOk && _safe) {
      unawaited(_android!.loadRequest(Uri.parse(address)));
    } else {
      unawaited(_android!.loadRequest(Uri.parse('about:blank')));
      setState(() => error = oldWebView);
    }
  }

  void _enter(Widget view, void Function() hide) {
    pushed = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    Navigator.of(context, rootNavigator: true).push(videoRoute(view)).then((_) {
      _restoreUi();
      if (pushed) {
        pushed = false;
        hide();
      }
    });
  }

  void _leave() {
    if (!pushed || !mounted) return;
    pushed = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _restoreUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([]);
  }

  /// Адрес могли ввести, пока браузер ещё запускается: второй ему не нужен.
  Future<void>? _starting;
  Future<void> _startWindows() => _starting ??= _initWindows().whenComplete(() => _starting = null);

  Future<void> _initWindows() async {
    try {
      if (!await ensureWebView()) {
        setState(() => error = tr('Для просмотра нужен Microsoft Edge WebView2 Runtime.'));
        return;
      }
      final c = await openWebView();
      if (!mounted) return await releaseWebView(c);
      _subs
        ..add(c.webMessage.listen(_message, onError: (Object _) {}))
        ..add(c.url.listen(_moved))
        ..add(c.onLoadError.listen(_windowsError))
        ..add(
          c.downloadBlocked.listen((url) {
            if (!mounted) return;
            final site = Uri.tryParse(url)?.host ?? '';
            toast(
              context,
              tr('Сайт {0} хотел сохранить файл. Загрузка остановлена.', [site.isEmpty ? source.name : site]),
            );
          }),
        )
        ..add(
          c.historyChanged.listen((h) {
            if (!mounted) return;
            setState(() {
              canBack = h.canGoBack;
              canForward = h.canGoForward;
            });
          }),
        )
        ..add(
          c.loadingState.listen((s) {
            if (mounted) s == ww.LoadingState.loading ? _started() : _finished();
          }),
        )
        ..add(
          c.containsFullScreenElementChanged.listen((v) async {
            await windowManager.setFullScreen(v);
            if (mounted) setState(() => full = v);
          }),
        );
      await c.setBackgroundColor(Colors.white);
      await c.setPopupWindowPolicy(ww.WebviewPopupWindowPolicy.sameWindow);
      await c.addScriptToExecuteOnDocumentCreated(placeScript);
      if (ref.read(settingsProvider).liteWeb) await c.setUserAgent(_mobile);
      if (!mounted) return await releaseWebView(c);
      setState(() => _windows = c);
      _started();
      await c.loadUrl(address);
    } catch (_) {
      _failed(tr('Не удалось запустить встроенный браузер.'), network: false);
    }
  }

  void _moved(String? url) {
    if (url == null || !mounted || url == address || !_web(url) || url == 'about:blank') return;
    // Новая страница начинается сверху: прежнее место к ней не относится.
    _part = 0;
    setState(() {
      address = url;
      // По ссылке можно уйти на другой сайт: в шапке должно быть его имя.
      source = sourceOf(url, allSources(ref.read(settingsProvider))) ?? webSource(ref.read(settingsProvider));
    });
    _show();
  }

  void _load(String url, {bool again = false}) {
    if (!_web(url)) return toast(context, tr('Эта ссылка ведёт не на сайт, поэтому не открыта.'));
    _retry?.cancel();
    if (!again) tries = 0;
    if (_windows == null && Platform.isWindows) {
      setState(() => error = null);
      address = url;
      unawaited(_startWindows());
      return;
    }
    setState(() {
      address = url;
      home = false;
      error = null;
      loading = true;
    });
    _windows?.loadUrl(url);
    if (_android != null) _openAndroid();
    _show();
  }

  void _show() {
    if (barFocus.hasFocus) return;
    try {
      bar.text = Uri.decodeFull(address);
    } catch (_) {
      bar.text = address;
    }
  }

  void _pick(WatchSource x) {
    source = x;
    if (!x.read && x.id != 'web') unawaited(ref.read(settingsProvider.notifier).set('watch_source', x.id));
    _load(widget.query.isEmpty ? x.home : x.url(widget.query));
  }

  /// Стартовая страница. Видео под ней не должно звучать дальше.
  Future<void> _home() async {
    setState(() => home = !home);
    if (home) {
      await savePlace();
      await _js(pauseScript);
    }
  }

  Future<void> _forward() async {
    await _windows?.goForward();
    if (_android != null && await _android!.canGoForward()) await _android!.goForward();
  }

  /// Как в обычном браузере: адрес открывается, всё остальное ищется в интернете.
  void _go(String t) {
    if (t.trim().isEmpty) return;
    barFocus.unfocus();
    _load(addressFrom(t, webSource(ref.read(settingsProvider))));
  }

  /// Сайт из адресной строки — в список.
  Future<void> _star() => guard(
    context,
    () => saveSource(ref, Uri.parse(address).origin),
    done: tr('Сайт добавлен. Он появится на странице «Сайты».'),
  );

  Future<void> _lite() async {
    final on = !ref.read(settingsProvider).liteWeb;
    await ref.read(settingsProvider.notifier).set('web_lite', on);
    // Без перезапуска страницы сайт останется прежним.
    if (_windows != null) {
      await _windows!.setUserAgent(on ? _mobile : _desktop);
    }
    if (mounted) _load(address);
  }

  static const _desktop =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/140.0.0.0 Safari/537.36 Edg/140.0.0.0';

  Future<void> _back() async {
    if (!_active) return;
    if (home) return setState(() => home = false);
    if (_windows != null && canBack) return _windows!.goBack();
    if (_android != null && await _android!.canGoBack()) return _android!.goBack();
    if (mounted) context.pop();
  }

  /// Открытое видео YouTube можно оставить в приложении: дальше оно играет во встроенном плеере.
  String? get _video => switch (YtRef.parse(address)) {
    YtVideoId(:final id) => id,
    _ => null,
  };

  bool get _channel => switch (YtRef.parse(address)) {
    YtChannelId() || YtHandle() => true,
    _ => false,
  };

  bool adding = false;

  /// Подключает открытый канал. Номер канала страница объявляет сама в служебной ссылке; YouTube меняет
  /// страницы без перезагрузки и её не обновляет, поэтому перед чтением страница открывается заново.
  Future<void> _addChannel() async {
    setState(() => adding = true);
    final c = await guard(context, () async {
      var id = switch (YtRef.parse(address)) {
        YtChannelId(:final id) => id,
        _ => null,
      };
      if (id == null) {
        final from = address;
        _load(from);
        for (var i = 0; i < 40 && id == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          if (!mounted) return null;
          if (address != from && !_channel) throw AppError(tr('Страница канала закрыта.'));
          if (loading) continue;
          id = channelIdIn('${await _read(_canonical)}');
        }
      }
      if (id == null) {
        throw AppError(tr('Не удалось узнать канал. Обновите страницу и попробуйте ещё раз.'));
      }
      final name = placeTitle('${await _read('document.title')}'.replaceAll('"', ''));
      return ref.read(channelsProvider).add(id, title: name.isEmpty ? tr('Канал YouTube') : name);
    });
    if (!mounted) return;
    setState(() => adding = false);
    if (c != null) {
      toast(
        context,
        c.checkedAt == null
            ? tr('Канал «{0}» добавлен. YouTube пока не отдал его видео, приложение повторит само.', [
                c.title,
              ])
            : tr('Канал «{0}» добавлен, его видео — в «Озвучка манги».', [c.title]),
      );
    }
  }

  static const _canonical =
      "(function(){var l=document.querySelector('link[rel=\"canonical\"]');return l?l.href:''})()";

  Future<Object?> _read(String code) async {
    try {
      return await _windows?.executeScript(code) ?? await _android?.runJavaScriptReturningResult(code);
    } catch (_) {
      return null;
    }
  }

  Future<void> _keep(String id) => guard(
    context,
    () async {
      if (widget.anime == null) {
        await ref.read(channelsProvider).addVideo('https://www.youtube.com/watch?v=$id', workId: widget.work);
        return;
      }
      final db = ref.read(dbProvider);
      final title = (await ref.read(youtubeProvider).oembed(id)).title;
      await db
          .into(db.animeVideos)
          .insertOnConflictUpdate(
            AnimeVideosCompanion.insert(animeId: widget.anime!, videoId: id, title: title),
          );
    },
    done: widget.work != null
        ? tr('Озвучка добавлена в карточку.')
        : widget.anime != null
        ? tr('Серия сохранена.')
        : tr('Видео добавлено в «Озвучки».'),
  );

  @override
  void dispose() {
    NetRoute.shut.removeListener(_openAndroid);
    room.removeListener(_ended);
    room.detach(this);
    _scroll?.cancel();
    unawaited(savePlace());
    _retry?.cancel();
    _slow?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    bar.dispose();
    barFocus.dispose();
    if (pushed) _restoreUi();
    if (full) unawaited(windowManager.setFullScreen(false));
    if (_windows case final c?) unawaited(releaseWebView(c));
    _android?.loadRequest(Uri.parse('about:blank'));
    super.dispose();
  }

  static Widget _action(bool wide, IconData icon, String text, VoidCallback? go) => wide
      ? FilledButton.icon(onPressed: go, icon: Icon(icon), label: Text(text))
      // В шапке значки серые, а на цветной кнопке такой не разглядеть.
      : Builder(
          builder: (c) => IconButton.filled(
            tooltip: text,
            onPressed: go,
            icon: Icon(icon),
            style: IconButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.onPrimary),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final view = home
        ? ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              SectionHeader(tr('Читать')),
              SiteGrid(onOpen: _pick, start: true, read: true),
              SectionHeader(tr('Смотреть')),
              SiteGrid(onOpen: _pick),
            ],
          )
        : error != null
        ? EmptyState(
            icon: Icons.cloud_off_rounded,
            title: tr('Не открывается'),
            text: error,
            action: tr('Повторить'),
            onAction: () => _load(address),
          )
        : _android != null
        ? wf.WebViewWidget(controller: _android!)
        : _windows != null
        ? ww.Webview(
            _windows!,
            // Как на Android: камера, микрофон и место сайтам не даются.
            permissionRequested: (_, _, _) => ww.WebviewPermissionDecision.deny,
          )
        : const Loading();
    if (full) return Scaffold(backgroundColor: Colors.black, body: view);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final video = _video, sources = sourcesFor(ref.watch(settingsProvider), read: source.read);
    final sites = PopupMenuButton<WatchSource>(
      tooltip: tr('Выбрать сайт'),
      initialValue: source,
      onSelected: _pick,
      itemBuilder: (_) => [
        for (final x in sources)
          PopupMenuItem(
            value: x,
            child: ListTile(contentPadding: EdgeInsets.zero, title: Text(x.name), subtitle: Text(x.note)),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(source.name, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_drop_down_rounded),
        ],
      ),
    );
    final field = SizedBox(
      height: 42,
      child: TextField(
        controller: bar,
        focusNode: barFocus,
        autofocus: widget.source == 'web' && widget.query.isEmpty && widget.url == null,
        autocorrect: false,
        keyboardType: TextInputType.webSearch,
        style: Theme.of(context).textTheme.bodyMedium,
        textInputAction: TextInputAction.go,
        onSubmitted: _go,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          hintText: tr('Адрес любого сайта или запрос'),
          prefixIcon: Icon(
            address.startsWith('https:') ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
            size: 18,
          ),
        ),
      ),
    );
    return PopScope(
      canPop: !_active,
      onPopInvokedWithResult: (did, _) => did ? null : _back(),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: tr('Закрыть'),
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.pop(),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              IconButton(
                tooltip: tr('Назад на сайте'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: home || canBack || _android != null ? _back : null,
              ),
              if (wide)
                IconButton(
                  tooltip: tr('Вперёд'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: canForward ? _forward : null,
                ),
              if (wide)
                IconButton(
                  tooltip: tr('Обновить страницу'),
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => _load(address),
                ),
              IconButton(
                tooltip: tr('Все сайты'),
                isSelected: home,
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                onPressed: _home,
              ),
              const SizedBox(width: 4),
              Flexible(child: sites),
              if (wide) ...[const SizedBox(width: 12), Expanded(flex: 4, child: field)],
            ],
          ),
          actions: [
            if (video != null)
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: _action(wide, Icons.playlist_add_rounded, tr('Сохранить'), () => _keep(video)),
              ),
            if (_channel)
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: _action(
                  wide,
                  Icons.person_add_alt_1_rounded,
                  tr('Добавить канал'),
                  adding ? null : _addChannel,
                ),
              ),
            if (widget.browser case final BrowserScreenState b)
              wide
                  ? TextButton(
                      onPressed: () => b.list(context),
                      child: Text(tr('Вкладки: {0}', [b.tabs.length])),
                    )
                  : IconButton(
                      tooltip: tr('Вкладки: {0}', [b.tabs.length]),
                      icon: Badge(
                        label: Text('${b.tabs.length}', textScaler: TextScaler.noScaling),
                        child: const Icon(Icons.filter_none_rounded),
                      ),
                      onPressed: () => b.list(context),
                    ),
            // На телефоне рядом с «Сохранить» и «Добавить канал» места для чтения нет, да и читать там нечего.
            if (wide || video == null && !_channel)
              IconButton(
                tooltip: tr('Читать удобно'),
                icon: reading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.chrome_reader_mode_outlined),
                onPressed: reading || home ? null : _reader,
              ),
            PopupMenuButton<String>(
              tooltip: tr('Ещё'),
              onSelected: (v) => switch (v) {
                'mark' => guard(context, _bookmark),
                'shelf' => context.push('/bookmarks'),
                'find' => _find(),
                'google' => _google(),
                'site' => _star(),
                'lite' => _lite(),
                'room' => share(!sharing),
                'tab' => widget.browser?.add(),
                'forward' => _forward(),
                'again' => _load(address),
                _ => openUrl(context, address),
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'mark', child: Text(tr('Закладка: поставить или убрать'))),
                PopupMenuItem(value: 'shelf', child: Text(tr('Закладки и история'))),
                PopupMenuItem(value: 'find', child: Text(tr('Найти на странице'))),
                if (address.startsWith('http') &&
                    !isGoogleTranslated(address) &&
                    !privateHost(Uri.parse(address).host))
                  PopupMenuItem(value: 'google', child: Text(tr('Перевести страницу (Google)'))),
                if (widget.browser != null) PopupMenuItem(value: 'tab', child: Text(tr('Новая вкладка'))),
                if (!wide) ...[
                  PopupMenuItem(value: 'again', child: Text(tr('Обновить страницу'))),
                  PopupMenuItem(value: 'forward', child: Text(tr('Вперёд'))),
                ],
                if (source.id == 'web' && address.startsWith('http') && sourceOf(address, [source]) == null)
                  PopupMenuItem(value: 'site', child: Text(tr('Добавить сайт в список'))),
                if (Platform.isWindows)
                  CheckedPopupMenuItem(
                    value: 'lite',
                    checked: ref.read(settingsProvider).liteWeb,
                    child: Text(tr('Лёгкие страницы для слабого интернета')),
                  ),
                // Адреса из браузера комната видит только по прямому желанию ведущего.
                if (room.isHost)
                  CheckedPopupMenuItem(
                    value: 'room',
                    checked: sharing,
                    child: Text(tr('Листать вместе с комнатой')),
                  ),
                PopupMenuItem(value: 'out', child: Text(tr('Открыть в другом браузере'))),
              ],
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(wide ? 2 : 54),
            child: Column(
              children: [
                if (!wide) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: field),
                loading && error == null
                    ? const LinearProgressIndicator(minHeight: 2)
                    : const SizedBox(height: 2),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            // Адреса уходят другим людям: это видно всё время и выключается одним касанием.
            if (!sharing && room.isHost && !privateShown && !home)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.groups_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tr('Комната не видит эту страницу.'))),
                    TextButton(onPressed: () => share(true), child: Text(tr('Показать комнате'))),
                    IconButton(
                      tooltip: tr('Скрыть'),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => privateShown = true),
                    ),
                  ],
                ),
              ),
            if (sharing && room.isHost)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.groups_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tr('Комната видит адреса страниц и прокрутку.'))),
                    TextButton(onPressed: () => share(false), child: Text(tr('Остановить'))),
                  ],
                ),
              ),
            if (slow && error == null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(tr('Интернет медленный, страница ещё грузится. Можно подождать.')),
              ),
            Expanded(child: view),
            if (chapterHere && !home && error == null)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: reading ? null : _reader,
                          icon: const Icon(Icons.menu_book_rounded),
                          label: Text(tr('Читать удобно')),
                        ),
                      ),
                      IconButton(
                        tooltip: tr('Не предлагать'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          chapterHere = false;
                          notNow = true;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
