import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/network/safe_image.dart';
import '../youtube/youtube_api.dart';

/// Следит за видео на странице и возвращает к месту остановки.
///
/// Скрипт работает во всех окнах страницы: плеер часто лежит во вложенном окне и сообщает о себе через
/// родительское. Он только читает время и переставляет его; само видео, защита и реклама сайта не меняются.
/// Прямые соединения страниц между устройствами выдали бы адрес мимо «Доступа». Windows запрещает их сама.
const noDirectScript = 'try{delete window.RTCPeerConnection;delete window.webkitRTCPeerConnection}catch(e){}';

const placeScript = r"""
(function(){if(window.__koe)return;window.__koe=1;var root=window===window.top,last=-1;
function out(o){if(!root){window.parent.postMessage({__koe:1,o:o},'*');return}
var m=document.querySelector('meta[property="og:image"]');o.n=document.title;o.i=m?m.content:'';var s=JSON.stringify(o);
if(window.KoeShelf)KoeShelf.postMessage(s);else if(window.chrome&&chrome.webview)chrome.webview.postMessage(s)}
// VK и часть других сайтов держат плеер в скрытой части страницы: обычный поиск его не видит.
var roots=[document];
function scan(){roots=[document];for(var i=0;i<roots.length;i++)roots[i].querySelectorAll('*').forEach(function(e){
if(e.shadowRoot)roots.push(e.shadowRoot)})}
function each(what,f){roots.forEach(function(r){r.querySelectorAll(what).forEach(f)})}
function best(){var b=null,a=0;each('video',function(v){
var r=v.getBoundingClientRect(),s=r.width*r.height;if(isFinite(v.duration)&&v.duration>=180&&s>=a){a=s;b=v}});return b}
function seek(p,d){var v=best();if(v&&Math.abs(v.duration-d)<4)v.currentTime=p;
for(var i=0;i<window.frames.length;i++)window.frames[i].postMessage({__koeSeek:[p,d]},'*')}
window.__koeSeek=seek;
function stop(){scan();each('video,audio',function(v){v.pause()});
for(var i=0;i<window.frames.length;i++)window.frames[i].postMessage({__koePause:1},'*')}
window.__koePause=stop;
// Android на миг прячет страницу, когда видео уходит на полный экран и обратно, и сайт сам ставит паузу.
// Такую паузу снимаем. Если человек остановил видео раньше или свернул приложение, не трогаем.
var seen=0,hid=0;
setInterval(function(){var v=best();if(v&&!v.paused)seen=Date.now()},250);
document.addEventListener('visibilitychange',function(){var n=Date.now();if(document.hidden){hid=n;return}
if(n-hid>1500||seen<hid-700)return;setTimeout(function(){var v=best();if(v&&v.paused&&!v.ended)v.play()},700)},true);
window.addEventListener('message',function(e){var x=e.data;if(!x||typeof x!=='object')return;
if(x.__koe===1&&x.o)out({t:'vid',p:+x.o.p,d:+x.o.d,s:!!x.o.s});
else if(x.__koePause&&e.source===window.parent&&!root)stop();
else if(x.__koeSeek&&e.source===window.parent&&!root)seek(+x.__koeSeek[0],+x.__koeSeek[1])});
setInterval(function(){scan();var v=best();if(!v||v.currentTime===last)return;last=v.currentTime;
out({t:'vid',p:v.currentTime,d:v.duration,s:!v.paused})},2000)})();
""";

/// Остановить всё, что звучит на странице.
const pauseScript =
    "window.__koePause?__koePause():document.querySelectorAll('video,audio').forEach(function(v){v.pause()})";

/// На месте страницы ошибка браузера или пусто. [look] — «протокол|сколько на странице текста и картинок».
bool pageMissing(String look) {
  final l = look.replaceAll('"', '').split('|');
  return l.length != 2 || !l.first.startsWith('http') || (int.tryParse(l.last) ?? 0) == 0;
}

/// Один и тот же ролик при разных служебных хвостах адреса. У YouTube место общее с плеером приложения.
String placeKey(String url) {
  if (YtRef.parse(url) case YtVideoId(:final id)) return 'yt:$id';
  final u = Uri.tryParse(url);
  if (u == null || !u.hasAuthority) return 'web:$url';
  String query;
  try {
    final q = {
      for (final e in u.queryParameters.entries)
        if (!e.key.startsWith('utm_') &&
            !const {'t', 'pp', 'si', 'start', 'feature', 'search_track_code', 'from', 'ref'}.contains(e.key))
          e.key: e.value,
    };
    query = q.isEmpty ? '' : '?${Uri(queryParameters: q).query}';
  } catch (_) {
    // Запрос в старой кодировке (windows-1251): берём как есть.
    query = '?${u.query}';
  }
  final at = 'https://${u.host.replaceFirst('www.', '')}${u.path}$query';
  // Ключ входа на диск не пишем, но две страницы, которые различаются только им, не смешиваем.
  final clean = withoutSecrets(at),
      secret = clean == at ? '' : '~${sha1.convert(utf8.encode(at)).toString().substring(0, 12)}';
  return 'web:${clean.substring(8)}$secret';
}

/// Название страницы без счётчика уведомлений и имени сайта.
String placeTitle(String raw) {
  final t = raw
      .replaceFirst(RegExp(r'^\(\d+\)\s*'), '')
      .replaceFirst(RegExp(r'\s+[-—|]\s+(YouTube|RUTUBE|VK Видео|Платформа).*$', caseSensitive: false), '')
      .replaceFirst(RegExp(r'\s+[-—]\s+смотреть (видео )?онлайн.*$', caseSensitive: false), '')
      .trim();
  return t.length > 160 ? t.substring(0, 160) : t;
}

/// Сообщение скрипта. Страница чужая, поэтому проверяем каждое поле.
({int pos, int dur, bool playing, String title, String? image})? parsePlace(Object? m) {
  if (m is! Map || m['t'] != 'vid') return null;
  final p = m['p'], d = m['d'];
  if (p is! num ||
      d is! num ||
      !p.isFinite ||
      !d.isFinite ||
      p < 0 ||
      d < 180 ||
      d > 86400 * 3 ||
      p > d + 1) {
    return null;
  }
  final i = '${m['i'] ?? ''}';
  return (
    pos: p.round(),
    dur: d.round(),
    playing: m['s'] == true,
    title: placeTitle('${m['n'] ?? ''}'),
    image: i.startsWith('https://') && i.length < 1000 ? i : null,
  );
}

/// Номер канала в адресе, который объявляет страница YouTube.
String? channelIdIn(String text) => RegExp(r'/channel/(UC[\w-]{22})(?![\w-])').firstMatch(text)?[1];
