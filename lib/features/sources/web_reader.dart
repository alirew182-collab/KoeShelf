import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/safe_image.dart';
import '../../shared/widgets.dart';
import '../reader/ribbon.dart';
import '../reader/text_look.dart';
import '../voices/voices_screen.dart' show ensureVoice;
import '../reader/translate.dart';
import '../speech/read_aloud_screen.dart' show spokenSpan;
import '../speech/speech.dart';
import '../speech/speech_bar.dart';
import 'web_reads.dart';

/// Кусок страницы: абзац, заголовок или картинка.
class WebBlock {
  const WebBlock(this.kind, this.value, [this.ratio]);

  /// p, h, img.
  final String kind, value;
  final double? ratio;
}

/// Страница сайта без оформления: текст и картинки по порядку.
class WebArticle {
  const WebArticle(this.url, this.title, this.blocks, this.next, this.prev);
  final String url, title;
  final List<WebBlock> blocks;
  final String? next, prev;

  int get letters => blocks.where((b) => b.kind != 'img').fold(0, (n, b) => n + b.value.length);
  int get pictures => blocks.where((b) => b.kind == 'img').length;

  /// Похоже на главу, а не на новость или витрину.
  bool get chapterLike => letters > 2500 || pictures > 5 && letters < 1500;

  /// Соседняя глава — только на том же сайте и только обычная страница.
  static String? near(String url, Object? to) {
    final a = Uri.tryParse(url), b = to is String ? Uri.tryParse(to) : null;
    return a != null && b != null && (b.isScheme('https') || b.isScheme('http')) && a.host == b.host
        ? '$b'
        : null;
  }

  /// Страница чужая: её размеры ограничивает приложение, а не она сама. Длинный абзац делится по словам.
  static List<WebBlock> _limited(List<dynamic> raw) {
    const most = 4000, letters = 4000;
    final out = <WebBlock>[];
    var left = 2000000;
    for (final b in raw.take(most)) {
      final kind = (b as Map)['t'] as String;
      var v = b['v'] as String;
      if (kind == 'img') {
        if (v.length < 8000) out.add(WebBlock(kind, v, (b['r'] as num?)?.toDouble()));
        continue;
      }
      while (v.isNotEmpty && left > 0 && out.length < most) {
        var cut = v.length;
        if (cut > letters) {
          cut = v.lastIndexOf(' ', letters);
          if (cut < letters ~/ 2) cut = letters;
        }
        out.add(WebBlock(kind, v.substring(0, cut)));
        left -= cut;
        v = v.substring(cut).trimLeft();
      }
    }
    return out;
  }

  /// Проверка перед сайтом, а не сама страница.
  static bool guard(String title) => RegExp(
    r'^(ddos-guard|just a moment|один момент|attention required|проверка браузера|checking your browser)',
    caseSensitive: false,
  ).hasMatch(title.trim());

  static WebArticle? parse(String url, Object? raw) {
    try {
      var j = raw;
      // Android отдаёт строку в кавычках, Windows — уже разобранный ответ.
      while (j is String) {
        j = jsonDecode(j);
      }
      final m = j as Map<String, dynamic>;
      final a = WebArticle(
        url,
        (m['title'] as String? ?? '').trim(),
        _limited(m['blocks'] as List),
        near(url, m['next']),
        near(url, m['prev']),
      );
      if (guard(a.title)) return null;
      return a.letters > 200 || a.pictures > 1 ? a : null;
    } catch (_) {
      return null;
    }
  }
}

/// Находит на странице основной текст или ленту картинок. Берёт только то, что сайт уже показал.
const articleScript = r'''
(function(){
  function vis(e){var r=e.getBoundingClientRect();return r.width>0&&r.height>0&&getComputedStyle(e).visibility!='hidden'}
  var bad=/comment|footer|sidebar|menu|nav|share|related|advert|banner|cookie|popup|promo|subscribe|recommend/i;
  function junk(e){for(;e&&e!=document.body;e=e.parentElement){if(/^(NAV|FOOTER|ASIDE|FORM|HEADER)$/.test(e.tagName)||bad.test((e.id||'')+' '+(typeof e.className=='string'?e.className:'')))return true}return false}
  function src(i){
    var l=['data-src','data-original','data-lazy-src','data-url','data-image'];
    for(var k=0;k<l.length;k++){var v=i.getAttribute(l[k]);if(v&&!/^data:/.test(v))return new URL(v.trim(),location.href).href}
    var s=i.currentSrc||i.src;return s&&!/^(data|blob):/.test(s)?s:null}
  function big(i){var w=i.naturalWidth||+i.getAttribute('width')||i.clientWidth,h=i.naturalHeight||+i.getAttribute('height')||i.clientHeight;
    return !junk(i)&&(w>=400&&h>=300||!i.complete&&i.getAttribute('data-src')||i.naturalWidth<=1&&i.getAttribute('data-src'))}
  var score=new Map(),imgs=new Map();
  document.querySelectorAll('p,div,section,article,td,pre,blockquote').forEach(function(p){
    if(junk(p))return;var own=0;p.childNodes.forEach(function(n){if(n.nodeType==3)own+=n.textContent.trim().length;else if(/^(B|I|EM|STRONG|SPAN|A|U|SMALL|FONT|SUP|MARK)$/.test(n.nodeName)&&n.nodeName!='A')own+=n.textContent.trim().length});
    if(own<25)return;var a=p.parentElement;var s=own;
    for(var d=0;a&&d<3;d++,a=a.parentElement){score.set(a,(score.get(a)||0)+s);s*=.45}
    score.set(p,(score.get(p)||0)+own*.9)});
  document.querySelectorAll('img').forEach(function(i){if(!src(i)||!big(i))return;var a=i.parentElement,s=1;
    for(var d=0;a&&d<5;d++,a=a.parentElement){imgs.set(a,(imgs.get(a)||0)+s);s*=.8}});
  function top(m){var b=null,v=0;m.forEach(function(x,e){if(x>v){v=x;b=e}});return [b,v]}
  var t=top(score),p=top(imgs),comic=p[1]>=3&&t[1]<1500;
  var root=comic?p[0]:t[0];if(!root)return JSON.stringify({title:document.title,blocks:[]});
  var out=[],seen={};
  function own(e){if(!e.querySelector('style,script,noscript'))return e.innerText;var c=e.cloneNode(true);c.querySelectorAll('style,script,noscript').forEach(function(x){x.remove()});return c.textContent}
  function text(s){s=s.replace(/\u00ad/g,'').replace(/[ \t\u00a0]+/g,' ').trim();if(s)out.push({t:'p',v:s})}
  function walk(e){
    if(e.nodeType==3){return}
    if(e.nodeType!=1||/^(SCRIPT|STYLE|NOSCRIPT|IFRAME|BUTTON|SELECT|INPUT|FORM|NAV|SVG)$/i.test(e.tagName))return;
    if(e!=root&&/^(navigation|note|presentation)$/.test(e.getAttribute('role')||''))return;
    if(e!=root&&bad.test((e.id||'')+' '+(typeof e.className=='string'?e.className:'')))return;
    if(e.tagName=='IMG'){var u=src(e);if(u&&!seen[u]&&(comic||big(e))){seen[u]=1;out.push({t:'img',v:u,r:e.naturalWidth>1?e.naturalHeight/e.naturalWidth:null})}return}
    if(comic){e.childNodes.forEach(walk);return}
    if(!vis(e)&&e.tagName!='BR')return;
    if(/^H[1-6]$/.test(e.tagName)){var h=own(e).trim();if(h)out.push({t:'h',v:h});return}
    var blocks=e.querySelector('p,div,section,article,h1,h2,h3,h4,ul,ol,table,blockquote,pre,img');
    if(!blocks){own(e).split(/\n+/).forEach(text);return}
    var buf='';e.childNodes.forEach(function(n){
      if(n.nodeType==3){buf+=n.textContent}
      else if(n.nodeType==1&&/^(B|I|EM|STRONG|SPAN|A|U|SMALL|FONT|SUP|MARK)$/.test(n.nodeName)&&!n.querySelector('img,div,p')){buf+=own(n)}
      else{if(buf.trim())text(buf);buf='';walk(n)}});
    if(buf.trim())text(buf)}
  walk(root);
  function link(rel,re){var l=document.querySelector('link[rel="'+rel+'"],a[rel~="'+rel+'"]');if(l&&l.href&&l.href!=location.href)return l.href;
    var hit=null;document.querySelectorAll('a[href]').forEach(function(a){var s=(a.innerText||a.title||a.getAttribute('aria-label')||'').trim();
      if(s&&s.length<40&&re.test(s)&&a.host==location.host&&a.href.split('#')[0]!=location.href.split('#')[0]&&!hit)hit=a.href});return hit}
  return JSON.stringify({title:document.title,blocks:out.slice(0,4000),
    next:link('next',/^(→|›|»)?\s*(след(ующая|\.)?|вперед|вперёд|next)(\s+(глава|часть|chapter|part|page|страница|>|»|→))*\s*(→|›|»|>)?$/i),
    prev:link('prev',/^(←|‹|«)?\s*(пред(ыдущая|\.)?|назад|prev(ious)?)(\s+(глава|часть|chapter|part|page|страница))*\s*$/i)});
})()
''';

/// Режим чтения страницы сайта: свой шрифт и фон, место, закладки с заметками, поиск, чтение вслух.
class WebReaderScreen extends ConsumerStatefulWidget {
  const WebReaderScreen(this.article, {super.key, required this.load, this.work});
  final int? work;
  final WebArticle article;

  /// Открывает соседнюю главу в той же вкладке и возвращает её содержимое.
  final Future<WebArticle?> Function(String url) load;
  @override
  ConsumerState<WebReaderScreen> createState() => _WebReaderScreenState();
}

class _WebReaderScreenState extends ConsumerState<WebReaderScreen> {
  late final AppDatabase db = ref.read(dbProvider);
  late WebArticle a = widget.article;
  var ribbon = GlobalKey<RibbonState>();
  int start = 0, page = 0;
  bool ready = false, busy = false, finding = false;
  String needle = '';
  Timer? _save;
  final _at = ValueNotifier(0);

  /// Перевод: абзацы заменяются на месте, на картинках ложится поверх реплик.
  ScreenTranslator? doc;
  final _sizes = <int, Size>{};
  late final bool history;

  /// Страницы переводим на русский или английский: язык чтения, а если он иной — язык приложения.
  String get _own {
    final v = ref.read(settingsProvider).contentLanguage;
    return otherLanguage(v).isEmpty ? lang : v;
  }

  String get _language =>
      speechLanguage(a.blocks.where((b) => b.kind == 'p').take(5).map((b) => b.value).join(), lang);

  /// Текст на своём языке переводить незачем. Язык картинок заранее неизвестен.
  bool get _foreign {
    if (a.letters < 200) return true;
    final s = a.blocks.where((b) => b.kind != 'img').take(30).map((b) => b.value).join();
    int n(String r) => RegExp(r, caseSensitive: false, unicode: true).allMatches(s).length;
    return n(_own == 'en' ? '[a-z]' : '[а-яё]') * 2 < n(r'\p{L}');
  }

  Future<void> _translate(bool on, {bool remember = true}) async {
    if (on && !await askTranslate(context, ref) || !mounted) return;
    final now = a, old = doc;
    setState(
      () => doc = on
          ? createTranslator(
              ref,
              key: now.url,
              to: _own,
              count: now.blocks.length,
              near: now.letters > now.pictures * 200 ? 14 : 3,
              pictures: now.letters < now.pictures * 200,
              load: (i) => _part(now, i),
            )
          : null,
    );
    old?.dispose();
    doc?.want(page);
    if (remember) await ref.read(settingsProvider.notifier).set(translateKey, on);
  }

  Future<TranslatePart> _part(WebArticle a, int i) async {
    final b = a.blocks[i];
    if (b.kind != 'img') return TranslatePart([b.value]);
    final bytes = await _pic(i);
    if (a == this.a) _sizes[i] = await imageSize(bytes);
    return readPart(ref, bytes, otherLanguage(_own));
  }

  /// Картинка нужна и показу, и переводу: загружается один раз. В памяти только соседние.
  final _pics = <int, Future<Uint8List>>{};
  Future<Uint8List> _pic(int i) {
    final old = _pics.remove(i), f = old ?? loadPageImage(ref.read(dioProvider), a.blocks[i].value, a.url);
    _pics[i] = f;
    if (_pics.length > 14) _pics.remove(_pics.keys.first);
    // Неудачу не запоминаем: при возвращении к картинке попробуем снова.
    if (old == null)
      f.then(
        (_) {},
        onError: (_) {
          if (identical(_pics[i], f)) _pics.remove(i);
        },
      );
    return f;
  }

  Future<void> _keep() async {
    // Экран мог уже закрываться: всё нужное берём до первого ожидания.
    final last = a.blocks.length - 1, from = _before;
    final now = WebRead(
      withoutSecrets(a.url),
      a.title,
      last < 1 ? 1 : page / last,
      DateTime.now(),
      work: widget.work,
    );
    // Дочитанная страница в следующий раз откроется с начала, а закладка — на своём месте.
    await db.setSyncValue(key, last > 3 && page > last - 2 ? '0' : '$page');
    if (history) await saveWebRead(db, now, from: from);
  }

  /// Глава, с которой перешли сюда.
  String? _before;

  String get key => webPlaceKey(a.url);

  @override
  void initState() {
    super.initState();
    history = ref.read(settingsProvider).saveHistory;
    _place();
    if (_foreign && a.letters >= 200 && ref.read(settingsProvider).translateOn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _translate(true, remember: false));
    }
  }

  Future<void> _place() async {
    final v = int.tryParse(await db.syncValue(key) ?? '') ?? 0;
    if (!mounted) return;
    setState(() {
      start = page = v < a.blocks.length ? v : 0;
      ribbon = GlobalKey();
      ready = true;
    });
    // Глава попадает в «Продолжить чтение» сразу, даже если её не листали.
    await _keep();
  }

  void _go(int i) => setState(() {
    start = page = i.clamp(0, a.blocks.length - 1);
    ribbon = GlobalKey();
  });

  Future<void> _open(String url) async {
    setState(() => busy = true);
    await guard(context, () async {
      final n = await widget.load(url);
      if (n == null) {
        throw AppError(tr('На этой странице не нашлось текста главы. Вернитесь к сайту и посмотрите там.'));
      }
      unawaited(ref.read(speechProvider).stop());
      _before = a.url;
      a = n;
      _sizes.clear();
      _pics.clear();
      ready = false;
      final on = doc != null;
      await _place();
      if (on) await _translate(true, remember: false);
      await _keep();
    });
    if (mounted) setState(() => busy = false);
  }

  /// Перевод готов не весь сразу, поэтому вслух идёт кусками.
  Future<void> _aloudTranslated(int from) async {
    final by = doc!, now = a;
    if (from >= now.blocks.length) return;
    await by.page(from);
    var to = from;
    while (to < now.blocks.length && by.ready(to)) {
      to++;
    }
    if (!mounted || doc != by) return;
    await ref
        .read(speechProvider)
        .open(
          title: now.title,
          key: key,
          language: by.to,
          from: from,
          paragraphs: [
            for (var i = 0; i < to; i++)
              i < from || now.blocks[i].kind == 'img' ? '' : by.of(i)?.firstOrNull ?? now.blocks[i].value,
          ],
          onEnd: () async {
            if (!mounted || doc != by || to >= now.blocks.length) return false;
            await _aloudTranslated(to);
            return true;
          },
        );
  }

  Future<void> _aloud(int from) async {
    if (!await ensureVoice(context, ref, (doc?.to ?? _language) == 'en' ? 'en' : 'ru') || !mounted) return;
    return doc != null
        ? _aloudTranslated(from)
        : ref
              .read(speechProvider)
              .open(
                title: a.title,
                key: key,
                language: _language,
                from: from,
                // Картинки остаются пустыми абзацами: так номера абзацев и блоков совпадают.
                paragraphs: [for (final b in a.blocks) b.kind == 'img' ? '' : b.value],
              );
  }

  void _search() => setState(() {
    finding = !finding;
    needle = '';
  });

  Future<void> _mark() async {
    final note = await askText(context, tr('Закладка'), hint: tr('Заметка, можно оставить пустой'), lines: 3);
    if (note == null) return;
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            kind: 'page',
            target: '${a.url}#koe=$page',
            title: a.title,
            folder: Value(tr('Чтение')),
            note: Value(note.isEmpty ? null : note),
          ),
          mode: InsertMode.insertOrReplace,
        );
    if (mounted) toast(context, tr('Закладка сохранена.'));
  }

  void _next(int d) {
    final n = needle.trim().toLowerCase();
    if (n.isEmpty) return;
    for (var k = 1; k <= a.blocks.length; k++) {
      final i = (page + d * k) % a.blocks.length;
      final text = doc?.of(i)?.firstOrNull ?? a.blocks[i].value;
      if (a.blocks[i].kind != 'img' && text.toLowerCase().contains(n)) return _go(i);
    }
    toast(context, tr('Не найдено.'));
  }

  @override
  void dispose() {
    _save?.cancel();
    unawaited(_keep());
    doc?.dispose();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider), look = TextLook.of(s, Theme.of(context).colorScheme);
    final texts = a.letters > 0;
    ref.listen(speechProvider.select((s) => s.key == key ? s.current?.paragraph : null), (_, at) {
      if (at != null && !(ribbon.currentState?.shows(at) ?? true)) _go(at);
    });
    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        title: finding
            ? TextField(
                autofocus: true,
                onChanged: (v) => setState(() => needle = v),
                onSubmitted: (_) => _next(1),
                decoration: InputDecoration(hintText: tr('Найти на странице')),
              )
            : Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (finding) ...[
            IconButton(
              tooltip: tr('Предыдущее совпадение'),
              icon: const Icon(Icons.keyboard_arrow_up_rounded),
              onPressed: () => _next(-1),
            ),
            IconButton(
              tooltip: tr('Следующее совпадение'),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              onPressed: () => _next(1),
            ),
          ],
          if (_foreign && !finding)
            TextButton(
              onPressed: () => guard(context, () => _translate(doc == null)),
              child: Text(doc == null ? tr('Перевести') : tr('Оригинал')),
            ),
          if (texts && !finding)
            IconButton(
              tooltip: tr('Слушать отсюда'),
              icon: const Icon(Icons.record_voice_over_outlined),
              onPressed: () => guard(context, () => _aloud(page)),
            ),
          if (finding)
            IconButton(
              tooltip: tr('Закрыть поиск'),
              icon: const Icon(Icons.close_rounded),
              onPressed: _search,
            )
          else
            PopupMenuButton<VoidCallback>(
              tooltip: tr('Ещё'),
              onSelected: (f) => f(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => showLook(context, text: true),
                  child: Text(tr('Размер текста и фон')),
                ),
                if (texts) PopupMenuItem(value: _search, child: Text(tr('Найти на странице'))),
                PopupMenuItem(value: _mark, child: Text(tr('Закладка с заметкой'))),
              ],
            ),
          const SizedBox(width: 8),
        ],
        bottom: busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      bottomNavigationBar: const SpeechBar(),
      body: !ready
          ? const Loading()
          : _withStatus(
              SelectionArea(
                child: Ribbon(
                  key: ribbon,
                  start: start,
                  count: a.blocks.length,
                  onPage: (i) {
                    page = _at.value = i;
                    doc?.want(i);
                    _save?.cancel();
                    _save = Timer(const Duration(milliseconds: 600), _keep);
                  },
                  end: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 100),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      children: [
                        if (a.prev != null)
                          OutlinedButton(
                            onPressed: busy ? null : () => _open(a.prev!),
                            child: Text(tr('Предыдущая глава')),
                          ),
                        if (a.next != null)
                          FilledButton.icon(
                            onPressed: busy ? null : () => _open(a.next!),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(tr('Следующая глава')),
                          ),
                      ],
                    ),
                  ),
                  builder: (_, i) => _block(i, look),
                ),
              ),
            ),
    );
  }

  Widget _withStatus(Widget child) => doc == null
      ? child
      : Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(left: 24, right: 24, bottom: 20, child: TranslateStatus(doc!, _at)),
          ],
        );

  /// Перед началом честно сказано, что текст перевёл компьютер.
  Widget _block(int i, TextLook look) => i > 0 || doc == null
      ? _blockAt(i, look)
      : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Text(
                tr('Перевёл компьютер, возможны ошибки.'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: look.text),
              ),
            ),
            _blockAt(i, look),
          ],
        );

  Widget _blockAt(int i, TextLook look) {
    final b = a.blocks[i];
    if (b.kind == 'img') {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: ref.watch(settingsProvider.select((s) => s.readerPage))),
          child: doc == null
              ? _WebImage(b, () => _pic(i), key: ValueKey('${a.url}#$i'))
              : TranslatedPage(
                  doc!,
                  i,
                  size: () => _sizes[i],
                  child: _WebImage(b, () => _pic(i), key: ValueKey('${a.url}#$i')),
                ),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: look.width),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, b.kind == 'h' ? 26 : 7, 20, b.kind == 'h' ? 10 : 7),
          child: SizedBox(
            width: double.infinity,
            child: ListenableBuilder(
              listenable: doc ?? _at,
              builder: (_, _) => Consumer(
                builder: (context, ref, _) {
                  final text = doc?.of(i)?.firstOrNull ?? b.value;
                  final now = ref.watch(speechProvider.select((s) => s.key == key ? s.current : null));
                  final accent = Theme.of(context).colorScheme.primary.withValues(alpha: 0.32);
                  return Text.rich(
                    now?.paragraph == i
                        ? spokenSpan(text, now, accent)
                        : needle.trim().isEmpty
                        ? TextSpan(text: text)
                        : _found(text, needle.trim(), accent),
                    style: look.style(b.kind == 'h' ? 2 : 0),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  static TextSpan _found(String s, String needle, Color mark) {
    final low = s.toLowerCase(), n = needle.toLowerCase(), out = <TextSpan>[];
    var at = 0;
    for (var i = low.indexOf(n); i >= 0 && low.length == s.length; i = low.indexOf(n, at)) {
      out
        ..add(TextSpan(text: s.substring(at, i)))
        ..add(
          TextSpan(
            text: s.substring(i, i + n.length),
            style: TextStyle(backgroundColor: mark),
          ),
        );
      at = i + n.length;
    }
    return TextSpan(
      children: [
        ...out,
        TextSpan(text: s.substring(at)),
      ],
    );
  }
}

/// Картинка страницы. Место под неё известно заранее, если сайт его сообщил, — лента не прыгает.
class _WebImage extends StatefulWidget {
  const _WebImage(this.b, this.load, {super.key});
  final WebBlock b;
  final Future<Uint8List> Function() load;
  @override
  State<_WebImage> createState() => _WebImageState();
}

class _WebImageState extends State<_WebImage> {
  ui.Image? image;
  bool bad = false, started = false;

  Future<void> _load(int width) async {
    try {
      final f = await firstFrame(await widget.load(), width);
      if (!mounted) return f.dispose();
      setState(() => image = f);
      PictureShown().dispatch(context);
    } catch (_) {
      if (mounted) setState(() => bad = true);
    }
  }

  @override
  void dispose() {
    image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (!started) {
        started = true;
        unawaited(_load((c.maxWidth * MediaQuery.devicePixelRatioOf(context)).round()));
      }
      if (image case final ui.Image f) {
        return AspectRatio(
          aspectRatio: f.width / f.height,
          child: RawImage(image: f, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
        );
      }
      if (bad) {
        return SizedBox(
          height: 120,
          child: Center(child: Text(tr('Сайт не отдал картинку. Она видна на самой странице.'))),
        );
      }
      final r = widget.b.ratio;
      return SizedBox(
        height: c.maxWidth * (r != null && r.isFinite && r > 0 && r < 60 ? r : 1.4),
        child: const Loading(),
      );
    },
  );
}
