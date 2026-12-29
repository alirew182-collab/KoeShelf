import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' hide Block;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../shared/widgets.dart';
import '../../shared/smooth_scroll.dart';
import '../chapters/chapters_list.dart' show chapterLabel;
import '../chapters/chapters_repository.dart';
import '../library/library_repository.dart';
import '../rooms/room_client.dart';
import '../spaces/together_screen.dart' show readTogether;
import 'book.dart';
import '../speech/page_text_sheet.dart';
import '../speech/read_aloud_screen.dart' show spokenSpan;
import '../speech/speech.dart';
import '../speech/speech_bar.dart';
import '../speech/voice_engine.dart';
import 'ribbon.dart';
import 'text_look.dart';
import 'translate.dart';
import '../voices/voices_screen.dart' show ensureVoice;
import 'zoom.dart';
import '../../core/i18n.dart';
import '../extensions/extensions_repository.dart' show parseExtChapter;
import '../extensions/source_trouble.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen(this.id, {super.key, this.at}) : chapter = null, plain = false;

  /// Глава из онлайн-источника: та же читалка, страницы берутся из сети или со скачанной копии.
  const ReaderScreen.chapter(String this.chapter, {super.key, this.at, this.plain = false}) : id = -1;
  final int id;
  final String? chapter;

  /// Страница из закладки.
  final int? at;

  /// Открыта из «Читать»: перевод сам не включается, соседние главы — с того же сайта.
  final bool plain;
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> implements RoomTarget {
  late final RoomClient room;

  /// Глава подключённого источника называется в комнате подробнее, чем у нас.
  String? _shared;

  /// Книги у участников могут отличаться адресом, но не размером файла.
  @override
  Map<String, Object?> get content => chapter != null
      ? {'type': 'chapter', 'id': _shared ?? chapter!.id, 'title': title}
      : {'type': 'file', 'id': '${media?.sizeBytes ?? 0}', 'title': title};
  @override
  Map<String, Object?> get position => {'page': page, 'part': double.parse(part.toStringAsFixed(3))};
  @override
  String get spot => epub != null ? _place(page) : tr('страница {0} из {1}', [page + 1, count]);

  /// Страница и доля внутри неё: у участников разная ширина экрана, точки не совпали бы.
  @override
  Future<void> goTo(Map<String, dynamic> p, double ago) async {
    if (count < 1) return;
    final to = (p['page'] as num).toInt().clamp(0, count - 1), inside = (p['part'] as num).toDouble();
    if (!mounted || to == page && (inside - part).abs() < 0.03) return;
    if (_paged || kind == 'pdf') return _go(to);
    if (ribbon.currentState?.reach(to, inside) ?? false) return;
    setState(() {
      start = shown.value = page = to;
      part = inside;
      ribbon = GlobalKey();
    });
  }

  late final AppDatabase db = ref.read(dbProvider);
  LocalMediaData? media;
  Chapter? chapter;
  int? workId;
  String kind = '', title = '';

  /// Манга, манхва или маньхуа: от этого зависит, как листать, пока человек не выбрал сам.
  String? style;
  String? hint;
  Timer? _hint;

  /// Короткая подсказка поверх страницы. Показывается не больше [times] раз.
  Future<void> _tip(String key, String text, int times) async {
    final s = ref.read(settingsProvider), n = int.tryParse(s.raw['tip_$key'] ?? '') ?? 0;
    if (n >= times) return;
    _hint?.cancel();
    setState(() => hint = text);
    _hint = Timer(const Duration(seconds: 5), () => mounted ? setState(() => hint = null) : null);
    await ref.read(settingsProvider.notifier).set('tip_$key', n + 1);
  }

  /// Глава на другом языке, и её перевод поверх страниц.
  bool foreign = false;
  ScreenTranslator? doc;

  Future<void> _translate(bool on) async {
    if (on && chapter == null) {
      await _guess();
      if (!mounted) return;
      if (guessed == null || guessed == ref.read(settingsProvider).contentLanguage) {
        return toast(context, tr('Переводить нечего: текст страницы уже на вашем языке или не нашёлся.'));
      }
      setState(() => foreign = true);
    }
    if (on && !await askTranslate(context, ref) || !mounted) return;
    final from = chapter?.language ?? guessed!, book = images!, rtl = _rtl;
    final old = doc;
    setState(
      () => doc = on
          ? createTranslator(
              ref,
              key: chapter?.id ?? 'file-${widget.id}',
              to: ref.read(settingsProvider).contentLanguage,
              count: count,
              load: (i) async => readPart(ref, await book.page(i), from, rtl: rtl),
            )
          : null,
    );
    old?.dispose();
    doc?.want(page);
    if (speech.key.split('#').first == route) unawaited(speech.stop());
    spokenPage = -1;
    await ref.read(settingsProvider.notifier).set(translateKey, on);
  }

  void _follow() => doc?.want(shown.value);

  Widget _translated(int i, Widget child) =>
      doc == null ? child : TranslatedPage(doc!, i, size: () => images!.sizes[i], tap: !_paged, child: child);

  /// Адреса соседних глав.
  String? prev, next;
  late bool plain = widget.plain;
  bool ready = false;
  double part = 0;
  // Нужны и при закрытии экрана, когда ref уже недоступен.
  late final LibraryRepository lib;
  late final Speech speech;
  late final ChaptersRepository chapters;
  ImageBook? images;
  EpubBook? epub;
  Object? error;
  int page = 0, count = 0, start = 0;

  /// Число переходов ползунком и по оглавлению.
  int jump = 0;
  bool bars = true, full = false, auto = false;

  /// Номер страницы на панели. Отдельно от экрана, чтобы прокрутка не перестраивала книгу.
  final shown = ValueNotifier(0);
  final pages = GlobalKey<PagesState>();

  /// Новый ключ после перехода: лента создаётся заново от нужного места.
  var ribbon = GlobalKey<RibbonState>();
  Timer? _save;
  PageController? pager;
  final pdf = PdfViewerController();

  @override
  void initState() {
    super.initState();
    lib = ref.read(libraryProvider);
    speech = ref.read(speechProvider);
    room = ref.read(roomProvider);
    chapters = ref.read(chaptersProvider);
    shown.addListener(_follow);
    if (_keepFull) {
      _keepFull = false;
      full = true;
      bars = false;
    }
    _open();
  }

  String get route => chapter != null ? '/chapter/${Uri.encodeComponent(chapter!.id)}' : '/read/${widget.id}';

  Future<void> _openChapter() async {
    final c = await (db.select(db.chapters)..where((t) => t.id.equals(widget.chapter!))).getSingleOrNull();
    if (c == null) throw AppError(tr('Глава не найдена. Обновите список глав.'));
    final p = await (db.select(db.chapterProgress)..where((t) => t.chapterId.equals(c.id))).getSingleOrNull();
    final w = await (db.select(db.works)..where((t) => t.id.equals(c.workId))).getSingle();
    // Карточка с подключённого сайта: всё как там, откуда бы главу ни открыли.
    plain = plain || w.source.startsWith('ext:');
    images = await chapters.open(c, saver: ref.read(settingsProvider).dataSaver);
    count = images!.length;
    // Дочитанная глава открывается с начала.
    if (p != null && !p.finished) {
      page = p.page;
      part = p.part;
    }
    kind = 'images';
    style = w.kind;
    title = '${w.name} · ${chapterLabel(c)}';
    workId = c.workId;
    chapter = c;
    _shared = await chapters.shared(c);
    final own = ref.read(settingsProvider).contentLanguage;
    foreign = c.language == otherLanguage(own);
    // Глав на своём языке не хватило — следующая откроется с переводом.
    final both = !plain && ref.read(settingsProvider).canTranslate ? own : null;
    final n = await chapters.around(c, own: both, alone: plain);
    if (n.next == null) unawaited(_fresh(c, both));
    String? to(Chapter? x) => x == null ? null : chapterRoute(x.id, plain: plain);
    prev = to(n.prev);
    next = to(n.next);
  }

  /// Дальше глав нет: пока человек читает, проверяем, не вышла ли новая.
  Future<void> _fresh(Chapter c, String? own) async {
    final chapters = ref.read(chaptersProvider);
    try {
      plain
          ? await chapters.syncSource(c.workId, c.source.substring(4))
          : await chapters.sync(c.workId, c.language, force: true);
      final n = (await chapters.around(c, own: own, alone: plain)).next;
      if (n != null && mounted) setState(() => next = chapterRoute(n.id, plain: plain));
    } catch (_) {
      // Без сети остаётся то, что известно.
    }
  }

  Future<void> _open() async {
    try {
      if (widget.chapter != null) {
        await _openChapter();
      } else {
        await _openFile();
      }
      if (widget.at != null) {
        page = widget.at!;
        part = 0;
      }
      if (count > 0) page = page.clamp(0, count - 1);
      start = page;
      // Размер первой страницы нужен до показа: иначе место внутри неё не восстановить.
      if (images != null) await images!.page(page).then((_) {}, onError: (_) {});
      if (!mounted) return images?.close();
      pager = PageController(initialPage: page);
      shown.value = page;
      setState(() => ready = true);
      _awake();
      // PDF ещё не знает числа страниц: место ведущего примем, когда он загрузится.
      if (kind != 'pdf') room.attach(this);
      final s = ref.read(settingsProvider);
      // Сюда приходят и кнопкой «Следующая глава», и с главной: вопрос о переводе один на все пути.
      if (foreign && !plain && (s.translateOn || s.askTranslation)) {
        unawaited(
          guard(context, () => _translate(true)).then(
            (_) => mounted && doc != null
                ? _tip(
                    'note',
                    _paged
                        ? tr('Перевёл компьютер. Удерживайте реплику, чтобы увидеть её крупно и в оригинале.')
                        : tr('Перевёл компьютер. Нажмите на реплику, чтобы увидеть её крупно и в оригинале.'),
                    3,
                  )
                : null,
          ),
        );
      } else if (foreign && !plain) {
        unawaited(_tip('translate', tr('Глава на другом языке. Нажмите «Перевести» вверху.'), 5));
      } else if (images != null) {
        unawaited(
          _tip(
            _paged ? 'pages' : 'ribbon',
            _paged
                ? tr('Нажимайте на край страницы, чтобы листать. Поменять можно в «Ещё».')
                : tr('Листайте вниз. Поменять можно в «Ещё».'),
            1,
          ),
        );
      }
      if (images != null && count == 1) unawaited(_store());
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  Future<void> _openFile() async {
    final m = await (db.select(db.localMedia)..where((t) => t.id.equals(widget.id))).getSingleOrNull();
    if (m == null) throw AppError(tr('Файл не найден на полке.'));
    if (!(m.kind == 'folder' ? Directory(m.path).existsSync() : File(m.path).existsSync())) {
      throw AppError(tr('Файл не найден. Возможно, его переместили или удалили.'));
    }
    final p = await (db.select(db.readingProgress)..where((t) => t.mediaId.equals(m.id))).getSingleOrNull();
    page = p?.page ?? 0;
    if (m.kind == 'epub') {
      epub = await EpubBook.open(m.path);
      count = epub!.blocks.length;
    } else if (m.kind != 'pdf') {
      images = await ImageBook.open(m.path, m.kind);
      count = images!.length;
    }
    if (m.workId != null) {
      // Соседние главы — файлы того же произведения.
      final all = await (db.select(
        db.localMedia,
      )..where((t) => t.workId.equals(m.workId!) & t.kind.isIn(['cbz', 'pdf', 'epub', 'folder']))).get();
      all.sort(
        (a, b) => a.chapter != null && b.chapter != null
            ? a.chapter!.compareTo(b.chapter!)
            : naturalCompare(a.title, b.title),
      );
      final i = all.indexWhere((x) => x.id == m.id);
      prev = i > 0 ? '/read/${all[i - 1].id}' : null;
      next = i + 1 < all.length ? '/read/${all[i + 1].id}' : null;
    }
    if (m.workId != null) {
      style = (await (db.select(db.works)..where((t) => t.id.equals(m.workId!))).getSingleOrNull())?.kind;
    }
    media = m;
    kind = m.kind;
    title = m.title;
    workId = m.workId;
  }

  void _at(int i) {
    if (!mounted) return;
    final inside = ribbon.currentState?.part ?? 0;
    if (i == page && (inside - part).abs() < 0.02) return;
    part = inside;
    shown.value = page = i;
    _awake();
    if (chapter case final Chapter c when i > 0 && !_shelved) unawaited(_shelve(c));
    // Во время долгой прокрутки место тоже сохраняется, а не только после остановки.
    if (!(_save?.isActive ?? false)) _save = Timer(const Duration(seconds: 1), _store);
  }

  bool _shelved = false;

  /// Вторая страница — человек и правда читает: ставим на полку сами и говорим об этом.
  Future<void> _shelve(Chapter c) async {
    _shelved = true;
    if (!await chapters.shelve(c.workId) || !mounted) return;
    toast(context, tr('Добавлено на полку: «Читаю».'), undo: () => lib.remove(c.workId));
  }

  Future<void> _store() async {
    if (!ready || count == 0) return;
    if (chapter case final Chapter c) return chapters.saveProgress(c, page, part, count);
    await db
        .into(db.readingProgress)
        .insertOnConflictUpdate(
          ReadingProgressCompanion.insert(
            mediaId: Value(media!.id),
            page: page,
            pageCount: count,
            updatedAt: Value(DateTime.now()),
          ),
        );
    final m = media!;
    if (page >= count - 1 && m.workId != null && m.chapter != null) {
      final e = await lib.watchEntry(m.workId!).first;
      if ((e?.chapterRead ?? -1) < m.chapter!) {
        await lib.save(m.workId!, LibraryEntriesCompanion(chapterRead: Value(m.chapter)));
      }
    }
  }

  void _go(int i) {
    if (count < 1) return;
    final to = i.clamp(0, count - 1);
    if (kind == 'pdf') {
      unawaited(pdf.goToPage(pageNumber: to + 1));
    } else if (_paged) {
      pager!.jumpToPage(to);
    } else {
      setState(() {
        start = shown.value = page = to;
        part = 0;
        jump++;
        ribbon = GlobalKey();
      });
      unawaited(_store());
    }
  }

  /// Вид и направление: свои у произведения, если их задали, иначе общие.
  String _own(String key, String common) => ref.read(settingsProvider).raw['$key:$workId'] ?? common;
  bool get _hasOwn => ref.read(settingsProvider).raw['reader_mode:$workId'] != null;
  bool get _rtl {
    final common = ref.read(settingsProvider).raw['reader_rtl'];
    return _own('reader_rtl', common ?? (style == 'manga' ? '1' : '0')) == '1';
  }

  bool get _paged {
    final common = ref.read(settingsProvider).raw['reader_mode'];
    // Манхву и маньхуа рисуют длинной лентой, мангу — страницами.
    final usual = const {'manhwa', 'manhua'}.contains(style) ? 'scroll' : 'pages';
    return images != null && _own('reader_mode', common ?? usual) == 'pages';
  }

  /// Дальше или назад: страница в книжном режиме, почти экран — в ленте.
  void _step(int d, [double part = 0.88]) {
    if (_paged) {
      // Лист «Глава прочитана»: тот же жест открывает следующую.
      if (atEnd && d > 0) {
        next == null ? setState(() => bars = true) : _turn(next!);
        return;
      }
      return pages.currentState?.step(d);
    }
    if (kind == 'pdf') {
      if (page + d >= 0 && page + d < count) _go(page + d);
      return;
    }
    if (!(ribbon.currentState?.screen(d * part) ?? true) && d > 0) setState(() => bars = true);
  }

  bool atEnd = false;
  Timer? _rest;

  /// Кто сейчас держит экран: прежняя глава закрывается позже, чем открылась следующая.
  static Object? _holder;
  void _sleepy() {
    if (_holder != this) return;
    _holder = null;
    unawaited(WakelockPlus.disable().catchError((_) {}));
  }

  /// Пока читают, экран не гаснет. Десять минут без движения — человек отложил книгу.
  void _awake() {
    _rest?.cancel();
    _holder = this;
    unawaited(WakelockPlus.enable().catchError((_) {}));
    _rest = Timer(const Duration(minutes: 10), () {
      if (!auto) _sleepy();
    });
  }

  void _tap(TapUpDetails e) {
    _awake();
    final x = e.localPosition.dx / context.size!.width;
    if (!_paged || x > 0.28 && x < 0.72) return _toggleBars();
    _step((x > 0.5) == _rtl ? -1 : 1);
  }

  void _toggleBars() {
    setState(() => bars = !bars);
    if (!bars) unawaited(_tip('bars', tr('Нажмите на середину, чтобы вернуть кнопки.'), 3));
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(bars ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
    }
  }

  void _setAuto(bool on) {
    if (!mounted || on == auto) return;
    setState(() => auto = on);
    _awake();
  }

  bool _pdfBy(double dy) {
    if (!pdf.isReady) return false;
    if (dy == 0) return true;
    final m = pdf.value.clone()..storage[13] -= dy;
    final to = pdf.makeMatrixInSafeRange(m);
    if ((to.storage[13] - pdf.value.storage[13]).abs() < 0.01) return false;
    pdf.value = to;
    return true;
  }

  /// Полный экран переходит к следующей главе вместе с человеком.
  static bool _keepFull = false;
  bool _handed = false;

  void _turn(String to) {
    _keepFull = _handed = full;
    context.pushReplacement(to);
  }

  Future<void> _fullscreen() async {
    full = !full;
    if (Platform.isWindows) {
      await windowManager.setFullScreen(full);
    } else {
      await SystemChrome.setEnabledSystemUIMode(
        full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
    if (mounted) setState(() => bars = !full);
  }

  @override
  void dispose() {
    room.detach(this);
    _save?.cancel();
    _hint?.cancel();
    if (page != start || part > 0 || jump > 0) unawaited(_store());
    if (images != null && speech.key.split('#').first == route) unawaited(speech.stop());
    _rest?.cancel();
    _sleepy();
    if (_handed) {
      // Полный экран принимает следующая глава.
    } else if (Platform.isAndroid) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    } else if (full) {
      unawaited(windowManager.setFullScreen(false));
    }
    doc?.dispose();
    shown.dispose();
    images?.close();
    pager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (error case final e?) {
      void again() {
        setState(() => error = null);
        _open();
      }

      final from = parseExtChapter(widget.chapter ?? '')?.source;
      final site = from == null ? null : ref.watch(extensionsProvider).source(from);
      if (site != null && e is AppError && e.code.isNotEmpty) {
        return Scaffold(
          appBar: AppBar(),
          body: SourceTrouble(e, site, onRetry: again, onList: () => Navigator.maybePop(context)),
        );
      }
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.broken_image_outlined,
          title: tr('Не открывается'),
          text: errorText(e),
          action: tr('Повторить'),
          onAction: again,
        ),
      );
    }
    if (!ready) return const Scaffold(body: Loading());
    ref.listen(speechProvider.select((s) => s.key == route ? s.current?.paragraph : null), (_, at) {
      if (epub != null && at != null && !(ribbon.currentState?.shows(at) ?? true)) _go(at);
    });
    final s = ref.watch(settingsProvider);
    final paged = _paged, rtl = _rtl, t = Theme.of(context);
    final look = TextLook.of(s, t.colorScheme);
    final top = MediaQuery.viewPaddingOf(context).top + kToolbarHeight + 8;
    final speed = auto ? s.readerAuto : 0.0;
    final end = Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 120),
      child: Center(
        child: Column(
          children: [
            if (_paged) ...[
              Text(tr('Глава прочитана'), style: t.textTheme.titleLarge),
              const SizedBox(height: 16),
            ],
            next == null
                ? Column(
                    children: [
                      Text(
                        chapter == null ? tr('Конец') : tr('Это последняя глава, которая нашлась.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: epub == null ? null : look.text),
                      ),
                      if (chapter != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: FilledButton(
                            onPressed: () => context.pushReplacement('/work/$workId?list=1'),
                            child: Text(tr('К списку глав')),
                          ),
                        ),
                    ],
                  )
                : FilledButton.icon(
                    onPressed: () => _turn(next!),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(tr('Следующая глава')),
                  ),
            if (foreign && doc != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(tr('Перевёл компьютер, возможны ошибки.'), style: t.textTheme.bodySmall),
              ),
            // Источник отвечает за свои главы сам: у него нет страницы на MangaDex.
            if (chapter case final Chapter c when !c.id.startsWith('mdx:'))
              if (c.team case final String team)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Text(tr('Перевод: {0}', [team]), style: t.textTheme.bodySmall),
                ),
            if (chapter case final Chapter c when c.id.startsWith('mdx:'))
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: TextButton(
                  onPressed: () => openUrl(context, 'https://mangadex.org/chapter/${c.id.split(':').last}'),
                  child: Text(tr('Перевод: {0} · MangaDex', [c.team ?? tr('без команды')])),
                ),
              ),
          ],
        ),
      ),
    );
    final body = kind == 'pdf'
        ? MiddleScroll(
            scrollBy: _pdfBy,
            auto: speed,
            onEnd: () => _setAuto(false),
            child: PdfViewer.file(
              media!.path,
              controller: pdf,
              initialPageNumber: start + 1,
              params: PdfViewerParams(
                backgroundColor: t.colorScheme.surface,
                scrollByMouseWheel: 0.6,
                onViewerReady: (d, _) {
                  setState(() => count = d.pages.length);
                  room.attach(this);
                },
                errorBannerBuilder: (_, e, _, _) => EmptyState(
                  icon: Icons.broken_image_outlined,
                  title: tr('PDF не открывается'),
                  text: tr('Файл повреждён или защищён паролем. Попробуйте скачать его заново.'),
                ),
                onPageChanged: (n) => _at((n ?? 1) - 1),
                onGeneralTap: (_, _, d) {
                  if (d.type == PdfViewerGeneralTapType.tap) _toggleBars();
                  return false;
                },
              ),
            ),
          )
        : epub != null
        ? Ribbon(
            key: ribbon,
            start: start,
            count: count,
            top: top,
            auto: speed,
            onEnd: () => _setAuto(false),
            onPage: _at,
            end: end,
            builder: (_, i) => Consumer(
              builder: (_, ref, _) {
                final s = ref.watch(speechProvider.select((s) => s.key == route ? s.current : null));
                return _block(epub!.blocks[i], look, s?.paragraph == i ? s : null);
              },
            ),
          )
        : paged
        ? Pages(
            images!,
            pager!,
            key: pages,
            rtl: rtl,
            onPage: _at,
            wrap: _translated,
            end: end,
            onEnd: (v) => atEnd = v,
          )
        : Ribbon(
            key: ribbon,
            start: start,
            count: count,
            top: top,
            auto: speed,
            onEnd: () => _setAuto(false),
            onPage: _at,
            end: end,
            zoom: true,
            part: part,
            gap: s.readerGap,
            builder: (_, i) => Consumer(
              builder: (_, _, _) =>
                  _framed(i, _translated(i, PageImage(images!, i, scroll: true, maxWidth: s.readerPage))),
            ),
          );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(rtl && paged ? -1 : 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(rtl && paged ? 1 : -1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _step(1, 0.2),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(-1, 0.2),
        const SingleActivator(LogicalKeyboardKey.space): () => _step(1),
        const SingleActivator(LogicalKeyboardKey.space, shift: true): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.keyA): () => paged ? null : _setAuto(!auto),
        const SingleActivator(LogicalKeyboardKey.pageDown): () => _step(1),
        const SingleActivator(LogicalKeyboardKey.pageUp): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.home): () => _go(0),
        const SingleActivator(LogicalKeyboardKey.end): () => _go(count - 1),
        const SingleActivator(LogicalKeyboardKey.keyF): _fullscreen,
        const SingleActivator(LogicalKeyboardKey.enter): _toggleBars,
        // Сначала возвращаются кнопки, потом окно, потом закрывается книга.
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            full ? _fullscreen() : (bars ? Navigator.maybePop(context) : _toggleBars()),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: epub != null ? look.paper : null,
          // Панели лежат поверх страницы: когда они прячутся, текст остаётся на месте.
          bottomNavigationBar: const SpeechBar(),
          body: Stack(
            children: [
              Positioned.fill(
                child: kind == 'pdf'
                    ? Padding(
                        padding: EdgeInsets.only(top: bars ? top - 8 : 0),
                        child: body,
                      )
                    : GestureDetector(behavior: HitTestBehavior.translucent, onTapUp: _tap, child: body),
              ),
              // Бледный скан: серое в чёрном темнеет, желтоватая бумага белеет. Текст книг и так чёткий.
              if (epub == null && s.readerContrast > 0)
                for (final (mode, k) in [
                  (BlendMode.colorBurn, 1 - s.readerContrast * 0.3),
                  (BlendMode.colorDodge, s.readerContrast * 0.25),
                ])
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          backgroundBlendMode: mode,
                          color: Color.from(alpha: 1, red: k, green: k, blue: k),
                        ),
                      ),
                    ),
                  ),
              if (s.readerDim > 0 || s.readerWarm > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    // Умножение, а не краска сверху: чёрное остаётся чёрным.
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        backgroundBlendMode: BlendMode.multiply,
                        color: Color.lerp(
                          Color.lerp(Colors.white, const Color(0xFFFFB066), s.readerWarm),
                          Colors.black,
                          s.readerDim * 0.7,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _bar(
                  bars,
                  -1,
                  AppBar(
                    // Номер главы впереди: на узком экране обрезается название, а не он.
                    title: Text(
                      chapter == null ? title : '${chapterLabel(chapter!)} · ${title.split(' · ').first}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    actions: [
                      if (auto) TextButton(onPressed: () => _setAuto(false), child: Text(tr('Стоп'))),
                      if (foreign)
                        doc == null
                            ? FilledButton(
                                onPressed: () => guard(context, () => _translate(true)),
                                child: Text(tr('Перевести')),
                              )
                            : TextButton(
                                onPressed: () => guard(context, () => _translate(false)),
                                child: Text(tr('Оригинал')),
                              ),
                      if (kind != 'pdf' && (!foreign || MediaQuery.sizeOf(context).width >= 600))
                        TextButton(
                          onPressed: scanning != null ? null : () => guard(context, _aloud),
                          child: Text(scanning != null ? tr('Ищу текст…') : tr('Слушать')),
                        ),
                      TextButton(onPressed: () => _more(context), child: Text(tr('Ещё'))),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
              if (doc != null && hint == null)
                Positioned(left: 24, right: 24, bottom: bars ? 150 : 24, child: TranslateStatus(doc!, shown)),
              if (hint != null)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 150,
                  child: IgnorePointer(
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        child: Material(
                          color: t.colorScheme.inverseSurface,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            child: Text(
                              hint!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: t.colorScheme.onInverseSurface, fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (count > 0)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _bar(
                    bars,
                    1,
                    Material(
                      color: t.colorScheme.surface,
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  const SizedBox(width: 8),
                                  ValueListenableBuilder(
                                    valueListenable: shown,
                                    builder: (_, page, _) => Text(
                                      epub != null
                                          ? '${((page + 1) * 100 / count).round()}%'
                                          : tr('{0} из {1}', [page + 1, count]),
                                    ),
                                  ),
                                  Expanded(
                                    child: ValueListenableBuilder(
                                      valueListenable: shown,
                                      builder: (_, page, _) => Slider(
                                        max: count > 1 ? count - 1.0 : 1,
                                        value: page.clamp(0, count > 1 ? count - 1 : 1).toDouble(),
                                        onChanged: count < 2 ? null : (v) => shown.value = v.round(),
                                        onChangeEnd: (v) => _go(v.round()),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (prev != null || next != null)
                                Row(
                                  children: [
                                    if (prev != null)
                                      Expanded(
                                        child: TextButton(
                                          onPressed: () => _turn(prev!),
                                          child: Text(
                                            chapter == null ? tr('Предыдущая') : tr('Предыдущая глава'),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      )
                                    else
                                      const Spacer(),
                                    if (next != null)
                                      Expanded(
                                        child: TextButton(
                                          onPressed: () => _turn(next!),
                                          child: Text(
                                            chapter == null ? tr('Следующая') : tr('Следующая глава'),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      )
                                    else
                                      const Spacer(),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Меняет вид на месте: лента и страницы открываются там же, где человек читает.
  void _view(String key, String? value) {
    setState(() {
      start = page;
      jump++;
      ribbon = GlobalKey();
      pager?.dispose();
      pager = PageController(initialPage: page);
    });
    ref.read(settingsProvider.notifier).set('$key${_hasOwn ? ':$workId' : ''}', value);
  }

  Future<void> _light(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    barrierColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (c) => Consumer(
      builder: (c, ref, _) {
        final s = ref.watch(settingsProvider), n = ref.read(settingsProvider.notifier);
        Widget one(String name, String key, double v) => Row(
          children: [
            SizedBox(width: 110, child: Text(name)),
            Expanded(
              child: Slider(
                value: v,
                divisions: 10,
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                onChanged: (v) => n.set(key, v == 0 ? null : v),
              ),
            ),
          ],
        );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                one(tr('Темнее'), 'reader_dim', s.readerDim),
                one(tr('Теплее'), 'reader_warm', s.readerWarm),
                if (epub == null) one(tr('Контраст'), 'reader_contrast', s.readerContrast),
              ],
            ),
          ),
        );
      },
    ),
  );

  /// Всё остальное — одним списком с подписями.
  Future<void> _more(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (c) => Consumer(
      builder: (c, ref, _) {
        ref.watch(settingsProvider);
        final paged = _paged, rtl = _rtl, t = Theme.of(c);
        Widget row(IconData i, String name, VoidCallback f, {String? sub, bool stay = false}) => ListTile(
          leading: Icon(i),
          title: Text(name),
          subtitle: sub == null ? null : Text(sub),
          onTap: () {
            if (!stay) Navigator.pop(c);
            f();
          },
        );
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.85),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 20),
            children: [
              if (images != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(tr('Как листать'), style: t.textTheme.titleMedium),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: FittedBox(child: Text(tr('По страницам')))),
                      ButtonSegment(value: false, label: FittedBox(child: Text(tr('Лентой вниз')))),
                    ],
                    selected: {paged},
                    onSelectionChanged: (v) => _view('reader_mode', v.first ? 'pages' : 'scroll'),
                  ),
                ),
                if (paged)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: true, label: Text(tr('Справа налево'))),
                        ButtonSegment(value: false, label: Text(tr('Слева направо'))),
                      ],
                      selected: {rtl},
                      onSelectionChanged: (v) => _view('reader_rtl', v.first ? '1' : '0'),
                    ),
                  ),
                if (workId != null)
                  SwitchListTile(
                    title: Text(tr('Только для этого произведения')),
                    value: _hasOwn,
                    onChanged: (v) {
                      final n = ref.read(settingsProvider.notifier);
                      n.set('reader_mode:$workId', v ? (paged ? 'pages' : 'scroll') : null);
                      n.set('reader_rtl:$workId', v ? rtl : null);
                    },
                  ),
              ],
              if (foreign)
                row(
                  Icons.record_voice_over_outlined,
                  tr('Слушать отсюда'),
                  scanning != null ? () {} : () => guard(context, _aloud),
                ),
              if (epub != null)
                row(Icons.text_fields_rounded, tr('Размер текста и фон'), () => showLook(context, text: true))
              else if (!paged)
                row(Icons.tune_rounded, tr('Ширина и скорость ленты'), () => showLook(context, text: false)),
              if (epub != null && epub!.chapters.length > 1)
                row(Icons.toc_rounded, tr('Содержание'), () => _contents(context)),
              row(
                Icons.nightlight_outlined,
                epub == null ? tr('Свет и контраст') : tr('Мягкий свет'),
                () => _light(context),
                sub: epub == null ? tr('Для ночи и бледных сканов') : tr('Темнее и теплее для ночи'),
              ),
              if (chapter != null && !room.inside)
                row(
                  Icons.group_outlined,
                  tr('Читать с другом'),
                  () => readTogether(context, ref),
                  sub: tr('У друга откроется эта же глава'),
                ),
              row(Icons.bookmark_border_rounded, tr('Закладки'), () => _marks(context)),
              if (!paged)
                row(
                  auto ? Icons.pause_rounded : Icons.keyboard_double_arrow_down_rounded,
                  auto ? tr('Не листать само') : tr('Листать само'),
                  () => _setAuto(!auto),
                ),
              if (images != null && chapter == null && !foreign && ref.read(settingsProvider).canTranslate)
                row(
                  Icons.translate_rounded,
                  tr('Перевести страницы'),
                  () => guard(context, () => _translate(true)),
                  sub: tr('Перевод появится прямо в облачках'),
                ),
              if (images != null)
                row(
                  Icons.document_scanner_outlined,
                  tr('Текст со страницы'),
                  () => _text(context),
                  sub: tr('Найти, исправить, перевести'),
                ),
              row(
                full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                full ? tr('Выйти из полного экрана') : tr('На весь экран'),
                _fullscreen,
              ),
            ],
          ),
        );
      },
    ),
  );

  static Widget _bar(bool visible, double side, Widget child) => IgnorePointer(
    ignoring: !visible,
    child: ExcludeFocus(
      excluding: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : Offset(0, side * 1.1),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    ),
  );

  Widget _block(Block b, TextLook look, [Sentence? now]) {
    if (b.image != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: CheckedImage(
            key: ValueKey(b.image),
            load: () async => epub!.images[b.image]!,
            image: () => Image.memory(
              epub!.images[b.image]!,
              cacheWidth: 1200,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: look.width),
        child: Padding(
          padding: EdgeInsets.fromLTRB(b.quote ? 40 : 20, b.heading > 0 ? 28 : 7, 20, b.heading > 0 ? 12 : 7),
          child: SizedBox(
            width: double.infinity,
            child: Text.rich(
              now != null
                  ? spokenSpan(
                      b.runs.map((r) => r.$1).join(),
                      now,
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.32),
                    )
                  : TextSpan(
                      children: [
                        for (final r in b.runs)
                          TextSpan(
                            text: r.$1,
                            style: TextStyle(
                              fontWeight: r.$2 ? FontWeight.w700 : null,
                              fontStyle: r.$3 ? FontStyle.italic : null,
                            ),
                          ),
                      ],
                    ),
              style: look.style(b.heading),
            ),
          ),
        ),
      ),
    );
  }

  /// Закладки этой главы или книги, с заметками.
  Future<void> _marks(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => StreamBuilder(
      stream: (db.select(
        db.bookmarks,
      )..where((t) => t.kind.equals('page') & t.target.like('$route?p=%'))).watch(),
      builder: (_, s) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          ListTile(
            leading: const Icon(Icons.bookmark_add_outlined),
            title: Text(tr('Отметить это место')),
            onTap: () async {
              final note = await askText(
                context,
                tr('Закладка'),
                hint: tr('Заметка, можно оставить пустой'),
                lines: 3,
              );
              if (note == null || !context.mounted) return;
              final text = Value(note.isEmpty ? null : note);
              await guard(
                context,
                () => db
                    .into(db.bookmarks)
                    .insert(
                      BookmarksCompanion.insert(
                        kind: 'page',
                        target: '$route?p=$page',
                        title: title,
                        note: text,
                      ),
                      // На странице одна закладка: новая заметка заменяет прежнюю.
                      onConflict: DoUpdate(
                        (_) => BookmarksCompanion(note: text),
                        target: [db.bookmarks.kind, db.bookmarks.target],
                      ),
                    ),
              );
            },
          ),
          for (final b in s.data ?? const <Bookmark>[])
            ListTile(
              leading: const Icon(Icons.bookmark_rounded),
              title: Text(b.note ?? tr('Без заметки')),
              subtitle: Text(_place(int.parse(b.target.split('?p=').last))),
              trailing: IconButton(
                tooltip: tr('Удалить закладку'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => (db.delete(db.bookmarks)..where((t) => t.id.equals(b.id))).go(),
              ),
              onTap: () {
                Navigator.pop(c);
                _go(int.parse(b.target.split('?p=').last));
              },
            ),
        ],
      ),
    ),
  );

  String _place(int i) => epub != null ? '${((i + 1) * 100 / count).round()}%' : tr('Страница {0}', [i + 1]);

  /// Вслух с текущего места. Текст книги читается сразу, картинки сначала распознаются.
  Future<void> _aloud() async {
    final s = ref.read(speechProvider);
    if (epub == null && chapter == null && doc == null) await _guess();
    final lang = guessed ?? ref.read(settingsProvider).ttsLanguage;
    if (!mounted ||
        !await ensureVoice(context, ref, (doc?.to ?? chapter?.language ?? lang) == 'en' ? 'en' : 'ru'))
      return;
    if (epub case final EpubBook b) {
      return s.open(
        title: title,
        key: route,
        language: lang,
        from: page,
        paragraphs: [for (final x in b.blocks) x.runs.map((r) => r.$1).join()],
      );
    }
    await _listenPage(page);
  }

  /// Озвучивает страницу-картинку, затем сама переходит к следующей.
  Future<void> _listenPage(int from) async {
    // С переводом вслух читается перевод.
    final by = doc, lang = by?.to ?? chapter?.language ?? guessed ?? ref.read(settingsProvider).ttsLanguage;
    for (var i = from; i < count; i++) {
      // Перевод выключили, пока ждали: дальше читать нечего.
      if (!mounted || doc != by) return;
      setState(() => scanning = i);
      final List<Bubble> found;
      try {
        found = by != null
            ? [
                for (final n in await by.page(i))
                  Bubble(n.box.left, n.box.top, n.box.width, n.box.height, n.text),
              ]
            : await ref
                  .read(pageTextProvider)
                  .read(await images!.page(i), lang == 'en' ? 'en' : 'ru', rtl: _rtl);
      } catch (e) {
        if (mounted) toast(context, errorText(e));
        break;
      } finally {
        if (mounted) setState(() => scanning = null);
      }
      if (doc != by) return;
      if (found.isEmpty) continue;
      if (!mounted) return;
      if (page != i) _go(i);
      setState(() {
        spoken = found;
        spokenPage = i;
      });
      await ref
          .read(speechProvider)
          .open(
            title: title,
            key: '$route#$i',
            language: lang,
            from: 0,
            paragraphs: [for (final b in found) b.text],
            onEnd: () async {
              if (!mounted || i + 1 >= count) return false;
              await _listenPage(i + 1);
              return true;
            },
          );
      return;
    }
    if (mounted) toast(context, tr('Дальше текста не нашлось.'));
  }

  int? scanning;

  /// Язык своего файла, определённый по странице.
  String? guessed;

  Future<void> _guess() async {
    if (guessed != null) return;
    setState(() => scanning = page);
    try {
      guessed = await ref
          .read(pageTextProvider)
          .languageOf(
            await images!.page(page),
            ref.read(settingsProvider).ttsLanguage == 'en' ? 'en' : 'ru',
            rtl: _rtl,
          );
    } catch (_) {
      // О причине скажет само чтение.
    }
    if (mounted) setState(() => scanning = null);
  }

  int spokenPage = -1;
  List<Bubble> spoken = const [];

  Future<void> _text(BuildContext context) => showPageText(
    context,
    image: () => images!.page(page),
    language: (chapter?.language ?? guessed ?? ref.read(settingsProvider).ttsLanguage) == 'en' ? 'en' : 'ru',
    rtl: _rtl,
    guess: chapter == null,
    title: '$title · ${_place(page)}',
  );

  /// Рамка вокруг фразы, которая сейчас звучит.
  Widget _framed(int i, Widget child) {
    final now = ref.watch(speechProvider).current;
    if (now == null || i != spokenPage || now.paragraph >= spoken.length) return child;
    final size = images!.sizes[i], b = spoken[now.paragraph];
    if (size == null) return child;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AspectRatio(
                aspectRatio: size.width / size.height,
                child: LayoutBuilder(
                  builder: (_, c) {
                    final k = c.maxWidth / size.width;
                    return Stack(
                      children: [
                        Positioned(
                          left: b.x * k - 8,
                          top: b.y * k - 8,
                          width: b.w * k + 16,
                          height: b.h * k + 16,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _contents(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        for (final x in epub!.chapters)
          ListTile(
            title: Text(x.$1, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () {
              Navigator.pop(c);
              _go(x.$2);
            },
          ),
      ],
    ),
  );
}
