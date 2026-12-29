import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../ai/ai_client.dart' show aiWait, calm, speaks;
import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/app_dir.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/network/safe_image.dart';
import '../../shared/metered.dart';
import '../../shared/widgets.dart';
import '../../shared/format.dart';
import '../speech/speech.dart';
import '../speech/page_pixels.dart';
import '../speech/voice_engine.dart';
import 'device_translator.dart';
import 'languages.dart';
import 'terms.dart';

export 'languages.dart';

/// Включает перевод. Если переводить ещё нечем, предлагает выбор: переводчик на устройстве
/// или нейросеть через интернет — для неё нужно отдельное согласие, потому что уходит текст страниц.
Future<bool> askTranslate(BuildContext context, WidgetRef ref, {String? to}) async {
  final s = ref.read(settingsProvider), pair = pairTo(to ?? s.contentLanguage);
  if (s.usesDevice(pair) || s.usesAi) return true;
  final device = ref.read(deviceTranslatorProvider);
  final host = Uri.parse(s.aiUrl).host, google = host.endsWith('googleapis.com');
  final choice = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr('Как переводить?')),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: () => Navigator.pop(c, 'device'),
                child: Text(tr('На этом устройстве')),
              ),
              const SizedBox(height: 6),
              Text(
                tr('Бесплатно и без интернета, текст никуда не уходит. Один раз скачается {0}.', [
                  formatBytes(device.size(pair)),
                ]),
              ),
              if (s.aiPossible) ...[
                const SizedBox(height: 18),
                OutlinedButton(onPressed: () => Navigator.pop(c, 'ai'), child: Text(tr('Через интернет'))),
                const SizedBox(height: 6),
                Text(
                  tr(
                    'Текст этой и следующих страниц уйдёт в {0}. Картинки, имя и история не отправляются. Не переводите так личные письма и документы.',
                    [google ? tr('нейросеть Google') : host],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                tr('Выбор меняется в настройках, в разделе «Для опытных».'),
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c, 'no'), child: Text(tr('Не переводить')))],
    ),
  );
  final n = ref.read(settingsProvider.notifier);
  switch (choice) {
    case 'ai':
      await n.set('ai_text_ok', true);
      if (s.translator == 'device') await n.set('translator', null);
      return true;
    case 'device':
      return context.mounted && await installTranslator(context, ref, pair);
    case 'no':
      // Отказ помним: иначе вопрос повторялся бы на каждой главе. Кнопка «Перевести» остаётся.
      await n.set(translateKey, false);
  }
  // Экран закрылся сам, например вслед за ведущим комнаты: это не отказ.
  return false;
}

/// Скачивает переводчик и показывает, сколько осталось.
Future<bool> installTranslator(BuildContext context, WidgetRef ref, String pair) async {
  final d = ref.read(deviceTranslatorProvider), n = ref.read(settingsProvider.notifier);
  if (!await mayDownload(context, d.size(pair)) || !context.mounted) return false;
  var open = true;
  final nav = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(tr('Скачиваем переводчик')),
          content: ListenableBuilder(
            listenable: d,
            builder: (_, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: d.got == 0 ? null : d.got / d.size(pair)),
                const SizedBox(height: 12),
                Text(tr('{0} из {1}', [formatBytes(d.got), formatBytes(d.size(pair))])),
              ],
            ),
          ),
          actions: [TextButton(onPressed: d.cancel, child: Text(tr('Остановить')))],
        ),
      ),
    ).whenComplete(() => open = false),
  );
  var ok = false;
  try {
    ok = await d.install(pair);
    if (ok) {
      await n.set('device_$pair', deviceModel);
      if (ref.context.mounted && ref.read(settingsProvider).translator == 'ai')
        await n.set('translator', null);
    }
  } catch (e) {
    if (context.mounted) toast(context, errorText(e));
  }
  if (open && nav.mounted) nav.pop();
  return ok;
}

/// [plain] — глава из «Читать»: открывается как есть, без перевода и глав с других сайтов.
String chapterRoute(String id, {bool plain = false}) =>
    '/chapter/${Uri.encodeComponent(id)}${plain ? '?plain=1' : ''}';

/// Открывает главу. Глава на чужом языке сразу открывается с переводом, если человек его не выключал.
Future<void> openChapter(
  BuildContext context,
  WidgetRef ref,
  Chapter c, {
  bool force = false,
  bool plain = false,
}) async {
  final s = ref.read(settingsProvider);
  if (!plain && c.language == otherLanguage(s.contentLanguage) && (force || s.askTranslation)) {
    if (await askTranslate(context, ref) && context.mounted) {
      await ref.read(settingsProvider.notifier).set(translateKey, true);
    }
    if (!context.mounted) return;
  }
  await context.push(chapterRoute(c.id, plain: plain));
}

const translateKey = 'reader_translate';

/// Направление перевода по языку, на который переводим.
String pairTo(String to) => to == 'en' ? 'ru-en' : 'en-ru';

extension TranslateSetting on AppSettings {
  /// Чем переводить: '' — само, 'device' — на устройстве, 'ai' — нейросеть.
  String get translator => raw['translator'] ?? '';
  bool hasDevice(String pair) => raw['device_$pair'] == deviceModel;

  /// Само: сначала то, что работает без интернета и никуда не отправляет текст.
  bool usesDevice(String pair) => hasDevice(pair) && translator != 'ai';
  bool get usesAi => aiPossible && textAllowed && translator != 'device';

  /// Ещё не решали, переводить ли. Отказ запоминается и больше не беспокоит.
  bool get askTranslation =>
      canTranslate && raw[translateKey] != '0' && raw['ai_text_ok'] != '0' && !translateOn;
  bool get translateOn =>
      raw[translateKey] == '1' && canTranslate && (usesDevice(pairTo(contentLanguage)) || usesAi);
}

final deviceTranslatorProvider = ChangeNotifierProvider<DeviceTranslator>(
  (ref) => DeviceTranslator(ref.read(dioProvider)),
);

/// Переводит выбранным способом. Если он не смог, а второй уже разрешён, — вторым.
Future<Map<int, String>> translateBy(
  T Function<T>(ProviderListenable<T>) read,
  Map<int, String> lines,
  String to, {
  bool pictures = true,
}) async {
  final s = read(settingsProvider), pair = pairTo(to);
  Future<Map<int, String>> device() async {
    final out = await read(deviceTranslatorProvider).translate({
      // Заглавные и переносы строк сбивают переводчик: в облачках это только оформление.
      for (final e in lines.entries)
        e.key: applyTerms(pictures ? calm(e.value).replaceAll(RegExp(r'\s+'), ' ') : e.value, s.terms, to),
    }, pair);
    return out..removeWhere((_, t) => !speaks(t, to));
  }

  Future<Map<int, String>> ai() async {
    await _spend(read(dbProvider), s, lines);
    return read(aiProvider)
        .translateLines(lines, to, pictures: pictures, terms: usedTerms(lines.values, s.terms, to));
  }

  final can = [if (s.usesDevice(pair)) device, if (s.usesAi) ai];
  if (can.isEmpty) throw AppError(tr('Переводчик не выбран. Нажмите «Перевести» ещё раз.'));
  for (final (i, f) in can.indexed) {
    try {
      return await f();
    } catch (_) {
      if (i == can.length - 1) rethrow;
    }
  }
  return const {};
}

/// Переведённая реплика: где лежит, на каком фоне и что написано.
class Note {
  const Note(this.box, this.text, this.paper, [this.original = '']);
  final Rect box;
  final String text, original;
  final Color paper;
}

/// Кусок документа для перевода: абзац или страница-картинка с репликами.
class TranslatePart {
  const TranslatePart(this.texts, {this.bubbles = const [], this.papers = const []});
  final List<String> texts;
  final List<Bubble> bubbles;
  final List<Color> papers;
}

/// Переводит документ кусками вокруг места чтения. Готовое хранится на устройстве и второй раз
/// не запрашивается; наружу уходит только текст.
class ScreenTranslator extends ChangeNotifier {
  ScreenTranslator({
    required this.ask,
    required this.load,
    required this.count,
    required this.key,
    required this.to,
    this.dir,
    this.near = 3,
    this.pictures = true,
  });

  /// За сколько кусков до края готового берёмся за следующие.
  final int near;

  /// Реплики с картинок, а не абзацы книги.
  final bool pictures;

  /// Запрос к нейросети: номера и строки.
  final Future<Map<int, String>> Function(Map<int, String> lines, String to) ask;
  final Future<TranslatePart> Function(int i) load;
  final int count;
  final String key, to;

  /// Папка с готовыми переводами. Без неё перевод живёт до закрытия экрана.
  final Future<Directory> Function()? dir;

  final _parts = <int, TranslatePart>{}, _done = <int, List<String?>>{}, _failed = <int, String>{};
  Map<String, String>? _known;
  String? error;
  int _at = 0;

  /// Страница, из-за которой видна ошибка. Ушли с неё — перевод идёт дальше.
  int? _bad;
  bool _busy = false, _closed = false;
  Timer? _wait;

  /// Сколько страниц и знаков уходит за раз: запросов меньше, а связь между репликами сохраняется.
  static const _pages = 4, _letters = 4500, _ahead = 40;

  bool ready(int i) => _done.containsKey(i);
  bool waiting(int i) => !_done.containsKey(i) && !_failed.containsKey(i) && error == null;

  /// Перевод куска: null — ещё не готов.
  List<String?>? of(int i) => _done[i];

  List<Note> notes(int i) {
    final d = _done[i], q = _parts[i];
    if (d == null || q == null || q.bubbles.length != d.length) return const [];
    final names = namesIn((_known ?? const {}).values);
    // Предыдущая реплика не закончена — эта её продолжает.
    bool goes(int n) => n > 0 && RegExp(r'[\p{Ll},–—-]$', unicode: true).hasMatch((d[n - 1] ?? '').trim());
    return [
      for (final (n, b) in q.bubbles.indexed)
        // Пустой перевод — это шум распознавания: рисунок под ним не закрываем.
        if (d[n] case final String t when t.trim().isNotEmpty)
          Note(
            Rect.fromLTWH(b.x, b.y, b.w, b.h),
            sentenceCase(t.trim(), go: goes(n), names: names),
            q.papers.elementAtOrNull(n) ?? Colors.white,
            q.texts[n],
          ),
    ];
  }

  void want(int i) {
    _at = i.clamp(0, max(0, count - 1));
    // К неудачной странице вернулись — пробуем её снова.
    _failed.remove(_at);
    if (_bad != null && _bad != _at) {
      _bad = error = null;
      scheduleMicrotask(() => _closed ? null : notifyListeners());
    }
    _wait?.cancel();
    // Пока человек быстро листает, лишние страницы не переводятся.
    _wait = Timer(const Duration(milliseconds: 250), _pump);
  }

  void retry() {
    _bad = error = null;
    _failed.clear();
    notifyListeners();
    want(_at);
  }

  /// Ждёт перевод страницы: нужно, чтобы читать её вслух.
  Future<List<Note>> page(int i) async {
    if (_closed) return const [];
    if (!ready(i)) {
      want(i);
      final c = Completer<void>();
      void check() {
        if (!c.isCompleted && (ready(i) || _failed.containsKey(i) || error != null || _closed)) c.complete();
      }

      addListener(check);
      await c.future;
      if (!_closed) removeListener(check);
      if (_closed) return const [];
      if (!ready(i))
        throw AppError(_failed[i] ?? error ?? tr('Перевод пришёл не целиком. Попробуйте ещё раз.'));
    }
    return notes(i);
  }

  Future<File?> _file() async {
    final d = await dir?.call();
    // До 1.1.3 реплики могли сохраниться со сдвигом: такие переводы не берём.
    final kind = pictures ? 'tr2' : 'tr';
    return d == null ? null : File(p.join(d.path, '${kind}_${sha1.convert(utf8.encode(key))}_$to.json'));
  }

  Future<Map<String, String>> _load() async {
    try {
      final f = await _file();
      if (f != null && f.existsSync()) {
        return {
          for (final e in (jsonDecode(await f.readAsString()) as Map).entries) '${e.key}': '${e.value}',
        };
      }
    } catch (_) {
      // Испорченная копия просто создаётся заново.
    }
    return {};
  }

  Future<void> _pump() async {
    if (_busy || _closed || error != null) return;
    _busy = true;
    try {
      final known = _known ??= await _load();
      // Пустой перевод годится только для шума на картинке; абзац без перевода остаётся непереведённым.
      bool has(TranslatePart q, String t) =>
          known[t] != null && (q.bubbles.isNotEmpty || known[t]!.trim().isNotEmpty);
      while (!_closed) {
        final group = <int>[];
        var letters = 0, pictures = 0, silent = false;
        final at = _at;
        for (var i = at; i < min(count, at + _ahead) && !_closed; i++) {
          if (_done.containsKey(i) || _failed.containsKey(i)) {
            if (group.isEmpty && i < _at + near) continue;
            if (group.isEmpty) break;
            continue;
          }
          TranslatePart q;
          try {
            q = _parts[i] ??= await load(i);
          } catch (e) {
            // Одна битая картинка не останавливает остальные; а если не вышла та, что на экране, — скажем.
            _failed[i] = errorText(e);
            if (i == _at) {
              _bad = i;
              error = errorText(e);
            }
            if (!_closed) notifyListeners();
            if (error != null) return;
            continue;
          }
          if (q.texts.isEmpty) {
            // Немая страница готова сразу: из-за неё не загружаем всю главу.
            _done[i] = const [];
            silent = true;
            if (!_closed) notifyListeners();
            break;
          }
          if (q.bubbles.isNotEmpty) pictures++;
          final more = q.texts.fold(0, (n, t) => n + (has(q, t) ? 0 : t.length));
          if (group.isNotEmpty && letters + more > _letters) break;
          group.add(i);
          letters += more;
          // Первая страница приходит быстрее, если не ждать соседних.
          if (pictures >= (_done.isEmpty ? 2 : _pages) || letters >= (_done.isEmpty ? 1500 : _letters)) break;
        }
        if (_closed) return;
        if (group.isEmpty) {
          // Пока грузили, человек перешёл на другую страницу: начинаем с неё.
          if (silent || _at != at) continue;
          return;
        }
        final lines = <int, String>{}, seen = <String>{};
        for (final i in group) {
          for (final t in _parts[i]!.texts) {
            if (t.trim().isNotEmpty && !has(_parts[i]!, t) && seen.add(t)) lines[lines.length + 1] = t;
          }
        }
        if (lines.isNotEmpty) {
          final got = {...await ask(lines, to)};
          // Пропущенные и сдвинутые строки спрашиваем ещё раз; не вышло — останется оригинал.
          for (var again = 0; again < 2 && got.length < lines.length && !_closed; again++) {
            final lost = {
              for (final e in lines.entries)
                if (got[e.key] == null) e.key: e.value,
            };
            got.addAll(await ask(lost, to).catchError((_) => <int, String>{}));
          }
          final later = <int>{};
          // Короткая реплика получила фразу соседней: спрашиваем порознь, чтобы они не встретились в одном запросе.
          if (this.pictures && !_closed) {
            final fat = {
              for (final n in lines.keys)
                if (long(lines[n], got[n])) n,
            };
            final lost = merged(lines, got);
            for (final n in fat) {
              got[n] = '';
            }
            for (final part in [fat, lost]) {
              if (part.isEmpty) continue;
              Map<int, String> more;
              try {
                more = await ask({for (final n in part) n: lines[n]!}, to);
              } catch (_) {
                // Связь пропала: пустой ответ не запоминаем, в следующий раз спросим снова.
                later.addAll(part);
                continue;
              }
              got.addAll({
                for (final e in more.entries)
                  // Спрошенная отдельно, реплика бывает и вправду длиннее: «OMG» — «Боже мой, не может быть!».
                  if (part.contains(e.key) &&
                      e.value.trim().isNotEmpty &&
                      e.value.trim().length <= lines[e.key]!.trim().length * 3 + 40)
                    e.key: e.value,
              });
            }
          }
          for (final e in lines.entries) {
            if (got[e.key] case final String t when !later.contains(e.key)) known[e.value] = t;
          }
          try {
            await (await _file())?.writeAsString(jsonEncode(known));
          } on FileSystemException {
            // Диск полон: перевод всё равно виден до закрытия экрана.
          }
          // Большей части нет: не выдаём страницу за переведённую. Готовое уже сохранено.
          if (got.length * 2 < lines.length) {
            throw AppError(tr('Перевод пришёл не целиком. Попробуйте ещё раз.'));
          }
        }
        if (_closed) return;
        for (final i in group) {
          _done[i] = [for (final t in _parts[i]!.texts) has(_parts[i]!, t) ? known[t] : null];
        }
        notifyListeners();
      }
    } catch (e) {
      error = errorText(e);
      if (!_closed) notifyListeners();
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _closed = true;
    _wait?.cancel();
    notifyListeners();
    super.dispose();
  }
}

/// Переводчик экрана с настоящей нейросетью и распознаванием.
ScreenTranslator createTranslator(
  WidgetRef ref, {
  required String key,
  required String to,
  required int count,
  required Future<TranslatePart> Function(int i) load,
  int near = 3,
  bool pictures = true,
}) => ScreenTranslator(
  // Готовое хранится отдельно для каждого переводчика: смена способа видна сразу.
  key: ref.read(settingsProvider).usesDevice(pairTo(to))
      ? '$key-device${ref.read(settingsProvider).termsMark}'
      : '$key${ref.read(settingsProvider).termsMark}',
  to: to,
  count: count,
  load: load,
  near: near,
  pictures: pictures,
  ask: (lines, to) => translateBy(ref.read, lines, to, pictures: pictures),
  // Без истории прочитанное на диске не остаётся.
  dir: !ref.read(settingsProvider).saveHistory
      ? null
      : () async => Directory(p.join((await appDataDir()).path, 'ocr')).create(recursive: true),
);

/// Встроенный ключ общий на всех: одна страница или одно устройство не должны его исчерпать.
Future<void> _spend(AppDatabase db, AppSettings s, Map<int, String> lines) async {
  if (!s.sharedAi) return;
  final day = DateTime.now().toIso8601String().substring(0, 10);
  final old = (await db.syncValue('translate_day') ?? '').split(' ');
  final n =
      (old.first == day ? int.tryParse(old.last) ?? 0 : 0) + lines.values.fold(0, (n, t) => n + t.length);
  if (n > 400000) {
    throw AppError(tr('На сегодня запас перевода закончился. Завтра он появится снова.'));
  }
  await db.setSyncValue('translate_day', '$day $n');
}

/// Перевод заметно длиннее исходной строки: похоже, в него попала соседняя.
bool long(String? line, String? got) =>
    line != null && got != null && got.trim().length > line.trim().length * 1.8 + 10;

/// Читаемые строки, оставшиеся без перевода, рядом с которыми стоит слишком длинный перевод.
Set<int> merged(Map<int, String> lines, Map<int, String> got) => {
  for (final n in lines.keys)
    if ((got[n] ?? '').trim().isEmpty &&
        legible(lines[n]!) &&
        (long(lines[n - 1], got[n - 1]) || long(lines[n + 1], got[n + 1])))
      n,
};

/// Готовые переводы и распознанный текст: [all] — стереть все, иначе только старые сверх 100 МБ.
Future<void> cleanTranslations({bool all = false}) async {
  final d = Directory(p.join((await appDataDir()).path, 'ocr'));
  if (!d.existsSync()) return;
  final l = [
    await for (final f in d.list())
      if (f is File && f.path.endsWith('.json')) (f, await f.stat()),
  ]..sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
  var size = 0;
  for (final (f, s) in l) {
    size += s.size;
    if (!all && size <= 100 << 20) continue;
    try {
      // Реплики, исправленные человеком, не трогаем.
      if (!p.basename(f.path).startsWith('tr') && (await f.readAsString()).contains('"e":true')) continue;
      await f.delete();
    } on FileSystemException {
      // Файл занят: уберём в следующий раз.
    }
  }
}

/// Реплики страницы и цвет бумаги под каждой.
Future<TranslatePart> readPart(WidgetRef ref, Uint8List image, String language, {bool rtl = false}) async {
  await imageSize(image);
  final l = [
    // Одинокие числа и знаки одинаковы на всех языках.
    for (final b in await ref.read(pageTextProvider).read(image, language, rtl: rtl))
      // Нечитаемое и половину слова («WARN-») оставляем как в оригинале: перевод был бы выдумкой.
      if (RegExp(r'\p{L}{2}', unicode: true).hasMatch(b.text) &&
          (b.edited || legible(b.text) && !RegExp(r'^\p{L}{4,}-$', unicode: true).hasMatch(b.text)))
        b,
  ];
  return TranslatePart(
    [for (final b in l) b.text],
    bubbles: l,
    papers: l.isEmpty ? const [] : await oneAtATime(() => papersOf(image, l)),
  );
}

/// Самый частый цвет вокруг реплики: перевод ложится на такую же бумагу, а не белым пятном.
Future<List<Color>> papersOf(Uint8List image, List<Bubble> l) async {
  try {
    final page = await PagePixels.read(image);
    return [
      for (final b in l)
        switch (page.paper(Rect.fromLTWH(b.x, b.y, b.w, b.h))) {
          (final r, final g, final u) => Color.fromARGB(255, r, g, u),
          null => Colors.white,
        },
    ];
  } catch (_) {
    return [for (final _ in l) Colors.white];
  }
}

/// Картинка страницы появилась на экране: до этого плашки перевода висели бы в пустоте.
class PictureShown extends Notification {}

/// Страница с переводом поверх реплик. [size] — настоящий размер картинки.
class TranslatedPage extends StatefulWidget {
  const TranslatedPage(
    this.doc,
    this.index, {
    super.key,
    required this.size,
    required this.child,
    this.tap = true,
  });

  /// На страницах нажатие листает, поэтому реплику там открывает удержание.
  final bool tap;
  final ScreenTranslator doc;
  final int index;
  final Size? Function() size;
  final Widget child;

  @override
  State<TranslatedPage> createState() => _TranslatedPageState();
}

class _TranslatedPageState extends State<TranslatedPage> {
  final shown = ValueNotifier(false);

  @override
  void dispose() {
    shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.doc, shown]),
    child: NotificationListener<PictureShown>(
      onNotification: (_) {
        shown.value = true;
        return true;
      },
      child: widget.child,
    ),
    builder: (_, child) {
      final l = widget.doc.notes(widget.index), s = widget.size(), tap = widget.tap;
      return Stack(
        children: [
          child!,
          if (shown.value && l.isNotEmpty && s != null && !s.isEmpty)
            Positioned.fill(
              child: Center(
                child: AspectRatio(
                  aspectRatio: s.width / s.height,
                  child: LayoutBuilder(
                    builder: (_, c) {
                      final k = c.maxWidth / s.width;
                      return Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          for (final n in l)
                            _note(context, n, k, c.biggest, tap, [
                              for (final o in l)
                                if (o != n) o.box,
                            ]),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  static Widget _note(BuildContext context, Note n, double k, Size page, bool tap, List<Rect> near) {
    var r = noteBox(n.box, k, page);
    // Многоточие одним знаком: три точки перенос отрывал от слова.
    final text = n.text
        .replaceAll('...', '…')
        .replaceAll(RegExp(r'(?<=[!?…])\.'), '')
        .replaceAll(RegExp(r'\s+(?=[!?.,…]+(\s|$))'), '');
    final dark = n.paper.computeLuminance() < 0.35;
    final style = DefaultTextStyle.of(context).style.copyWith(
      color: dark ? Colors.white : Colors.black,
      fontWeight: FontWeight.w600,
      height: 1.15,
      decoration: TextDecoration.none,
    );
    // Крупный текст из настроек действует и здесь, но рамка не должна закрыть рисунок.
    final low = MediaQuery.textScalerOf(context).scale(9).clamp(9, 13).toDouble();
    // Длинное слово не рвём: рамка становится шире, но не больше чем в полтора раза.
    final word = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: low),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final wide = min(page.width, min(word.minIntrinsicWidth + 4, max(r.width * 1.5, low * 14)));
    word.dispose();
    if (wide > r.width) {
      r = Rect.fromLTWH((r.center.dx - wide / 2).clamp(0.0, page.width - wide), r.top, wide, r.height);
    }
    r = apart(r, n.box, near, k);
    final (top, bottom) = slot(r, n.box, near, k, page.height);
    final room = bottom - top;
    final (font, high) = fitText(text, style, Size(r.width, min(r.height, room - 6)), low: low);
    final h = max(min(r.height, room), high + 6);
    return Positioned(
      left: r.left,
      top: noteTop(r.center.dy, h, top, bottom, page.height),
      width: r.width,
      height: h,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap ? () => showNote(context, n) : null,
        onLongPress: () => showNote(context, n),
        child: DecoratedBox(
          decoration: BoxDecoration(color: n.paper, borderRadius: BorderRadius.circular(min(14, h / 4))),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: style.copyWith(fontSize: font),
            ),
          ),
        ),
      ),
    );
  }
}

/// Реплика крупно и рядом оригинал: видно, что именно перевёл компьютер.
Future<void> showNote(BuildContext context, Note n) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(n.text, style: t.headlineSmall),
              const SizedBox(height: 20),
              Text(tr('Оригинал'), style: t.labelLarge),
              const SizedBox(height: 4),
              Text(n.original, style: t.bodyLarge),
              const SizedBox(height: 16),
              Text(tr('Перевёл компьютер, возможны ошибки.'), style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  },
);

/// В манге всё набрано заглавными, и модель иногда отвечает одними строчными.
///
/// [go] — реплика продолжает предыдущую: её начало не трогаем. [names] — слова, которые в главе
/// пишутся с большой буквы.
String sentenceCase(String s, {bool go = false, Set<String> names = const {}}) {
  // Длинная реплика сплошными заглавными читается с трудом; короткий выкрик оставляем.
  final loud = s == s.toUpperCase() && s.split(RegExp(r'\s+')).length > 3;
  if (!loud) {
    // Заглавные посреди обычной фразы приходят от ошибок распознавания: «YOU should too», «in THIS ACADEMY».
    final whole = s;
    s = s.replaceAllMapped(RegExp(r"(?<![\p{L}\d'’-])\p{Lu}[\p{Lu}'’]+(?![\p{L}\d'’-])", unicode: true), (m) {
      final w = m[0]!;
      if (whole == whole.toUpperCase() || _short.contains(w)) return w;
      // Без гласных — сокращение («ПК», «ДПС», «SSS»), из одних римских цифр — номер («XIV»).
      if (!RegExp('[AEIOUYАЕЁИОУЫЭЮЯ]').hasMatch(w) || RegExp(r'^[IVX]+$').hasMatch(w)) return w;
      final big = w[0] + w.substring(1).toLowerCase();
      final start = RegExp(r'(^|[.!?…]\s+)[^\p{L}\d]*$', unicode: true).hasMatch(whole.substring(0, m.start));
      return names.contains(big) || start && !(go && m.start == 0) ? big : w.toLowerCase();
    });
  }
  var t = s.toLowerCase();
  if (s != t && !loud) return s;
  t = t.replaceAllMapped(RegExp(r"\bi\b(?=$|[^\p{L}\d]|'(?:m|ll|ve|d)\b)", unicode: true), (_) => 'I');
  if (loud && names.isNotEmpty) {
    t = t.replaceAllMapped(RegExp(r'[\p{L}\d]+', unicode: true), (m) {
      final big = m[0]![0].toUpperCase() + m[0]!.substring(1);
      return names.contains(big) ? big : m[0]!;
    });
  }
  return t.replaceAllMapped(
    // После «т. д.» и «т. п.» предложение не начинается.
    RegExp(
      go
          ? r'((?<!(?<!\p{L})[тдпе])[.!?]\s+)(\p{L})'
          : r'(^[^\p{L}\p{N}.…]*|(?<!(?<!\p{L})[тдпе])[.!?]\s+)(\p{L})',
      unicode: true,
    ),
    (m) => '${m[1]}${m[2]!.toUpperCase()}',
  );
}

/// Сокращения, которые и в обычной фразе пишутся заглавными.
const _short = {
  'США', 'СССР', 'ФБР', 'ЦРУ', 'НЛО', 'ДНК', 'ТВ', 'ОК', 'МЧС', 'СМИ', //
  'ООН', 'МГУ', 'ГИБДД', 'НАСА', 'CEO', 'UN', 'EU', //
  'USA',
  'US',
  'UK',
  'FBI',
  'CIA',
  'NASA',
  'UFO',
  'DNA',
  'TV',
  'OK',
  'VIP',
  'SOS',
  'ID',
  'HP',
  'MP',
  'XP',
  'AI',
  'II',
  'III',
  'IV',
};

/// Имена: слова, которые в обычных репликах стоят с большой буквы посреди предложения.
Set<String> namesIn(Iterable<String> texts) => {
  for (final t in texts)
    if (t != t.toUpperCase())
      for (final m in RegExp(r'(?<=[\p{Ll},]\s)\p{Lu}\p{Ll}+', unicode: true).allMatches(t)) m[0]!,
};

/// Место под перевод: чуть шире исходного текста, но не за краем страницы.
Rect noteBox(Rect box, double k, Size page) {
  final w = min(page.width, max(box.width * k * 1.16 + 8, 56.0));
  final h = box.height * k * 1.12 + 6;
  final left = (box.center.dx * k - w / 2).clamp(0.0, page.width - w);
  return Rect.fromLTWH(left, box.center.dy * k - h / 2, w, h);
}

/// Плашка [r] реплики [own] не заходит на соседние реплики сбоку: иначе она закрыла бы начало их строк.
Rect apart(Rect r, Rect own, List<Rect> near, double k) {
  var left = r.left, right = r.right;
  for (final o in near) {
    if (o.bottom * k <= r.top || o.top * k >= r.bottom) continue;
    if (o.left >= own.right) right = min(right, max(own.right * k, (own.right + o.left) / 2 * k));
    if (o.right <= own.left) left = max(left, min(own.left * k, (own.left + o.right) / 2 * k));
  }
  return right - left < 20 ? r : Rect.fromLTRB(left, r.top, right, r.bottom);
}

/// Полоса по высоте, которая принадлежит реплике [own]: до середины между ней и соседями сверху и снизу.
(double, double) slot(Rect r, Rect own, List<Rect> near, double k, double high) {
  var top = 0.0, bottom = high;
  for (final o in near) {
    if (o.left * k >= r.right || o.right * k <= r.left) continue;
    final below = (own.bottom + o.top) / 2, above = (own.top + o.bottom) / 2;
    if (o.center.dy > own.center.dy && below > own.center.dy) bottom = min(bottom, below * k);
    if (o.center.dy < own.center.dy && above < own.center.dy) top = max(top, above * k);
  }
  return (top, bottom);
}

/// Верх плашки высотой [h]: в своей полосе, а если не помещается — просто на странице.
/// `max` нужен из-за округления: `bottom - (bottom - top)` бывает чуть меньше `top`.
double noteTop(double middle, double h, double top, double bottom, double high) => h <= bottom - top
    ? (middle - h / 2).clamp(top, max(top, bottom - h))
    : (middle - h / 2).clamp(0, max(0, high - h));

/// Высота текста в рамке и помещается ли в неё самое длинное слово.
(double, bool) _measure(String text, TextStyle style, double font, double width) {
  final t = TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(fontSize: font),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();
  // Самое длинное слово меряем до переноса: в узкой рамке оно уже разорвано и кажется короче.
  final word = t.minIntrinsicWidth;
  t.layout(maxWidth: max(1, width));
  final r = (t.height, word + 1 <= width);
  t.dispose();
  return r;
}

/// Самый крупный шрифт, при котором текст помещается, и его настоящая высота: конец реплики не теряется.
/// Мельче [low] делаем, только если иначе слово рвётся или рамка закроет рисунок; мельче 9 — никогда.
(double, double) fitText(String text, TextStyle style, Size box, {double low = 9}) {
  (double, bool) at(double font) => _measure(text, style, font, box.width);
  bool fits(double font, [double k = 1]) {
    final (h, whole) = at(font);
    return whole && h <= box.height * k;
  }

  if (!fits(low)) {
    var f = low;
    while (f > 9 && !fits(f, 1.4)) {
      f = max(9, f - 1);
    }
    return (f, at(f).$1);
  }
  var lo = low, hi = 30.0;
  for (var i = 0; i < 6; i++) {
    final mid = (lo + hi) / 2;
    fits(mid) ? lo = mid : hi = mid;
  }
  return (lo, at(lo).$1);
}

/// Что происходит с переводом: ждём, готово или не вышло.
class TranslateStatus extends StatelessWidget {
  const TranslateStatus(this.doc, this.at, {super.key});
  final ScreenTranslator doc;
  final ValueListenable<int> at;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([doc, at]),
    builder: (context, _) {
      final e = doc.error;
      // Готовую страницу сбой следующей не заслоняет.
      if (doc.ready(at.value) || e == null && !doc.waiting(at.value)) return const SizedBox.shrink();
      final c = Theme.of(context).colorScheme;
      return Center(
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: c.inverseSurface,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e == null) ...[
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: c.onInverseSurface),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: ValueListenableBuilder(
                      valueListenable: aiWait,
                      builder: (_, wait, _) => Text(
                        e ??
                            (wait > 0
                                ? tr('Нейросеть просит подождать {0} с, потом продолжу сам.', [wait])
                                : tr('Перевожу страницу…')),
                        style: TextStyle(color: c.onInverseSurface),
                      ),
                    ),
                  ),
                  if (e != null)
                    TextButton(
                      onPressed: doc.retry,
                      child: Text(tr('Повторить'), style: TextStyle(color: c.inversePrimary)),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
