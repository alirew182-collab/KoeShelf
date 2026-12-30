import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart' hide Playlist;
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/media_check.dart';
import '../../core/app_dir.dart';
import '../../core/database/database.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../speech/speech.dart';
import 'subtitles.dart';
import 'wav.dart';

/// Имя файла внутри папки проекта. Чужой архив или копия не должны указать на файл за её пределами.
String? safeName(Object? v) =>
    v is String && v.length <= 120 && RegExp(r'^[\w-][\w.-]*$').hasMatch(v) && !v.contains('..') ? v : null;

/// Дольше ста часов книг не бывает; за этим пределом — повреждённые или вредные числа.
const _longest = 100 * 60 * 60 * 1000;
int _ms(Object? v, int or, [int least = 0]) => v is num && v.isFinite ? v.toInt().clamp(least, _longest) : or;

/// Персонаж: у каждого своя дорожка, цвет и, если нужно, системный голос.
class Role {
  Role(this.id, this.name, this.color, [this.voice]);
  final int id;
  String name;
  int color;
  String? voice;
  Map<String, Object?> toJson() => {'id': id, 'name': name, 'color': color, 'voice': voice};
  static Role fromJson(Map<String, dynamic> j) =>
      Role(j['id'] as int, j['name'] as String, j['color'] as int, j['voice'] as String?);
}

/// Место фразы на странице комикса, в долях её размера.
class Region {
  const Region(this.page, this.x, this.y, this.w, this.h);
  final int page;
  final double x, y, w, h;
  List<num> toJson() => [page, x, y, w, h];
  static Region? fromJson(Object? j) => j is List
      ? Region(
          j[0] as int,
          (j[1] as num).toDouble(),
          (j[2] as num).toDouble(),
          (j[3] as num).toDouble(),
          (j[4] as num).toDouble(),
        )
      : null;
}

/// Фраза: текст, место во времени и звук. Времена в миллисекундах.
class Line {
  Line({
    required this.id,
    this.role = 0,
    this.text = '',
    this.start = 0,
    this.length = 2000,
    this.file,
    this.kind = 'none',
    this.from = 0,
    this.full = 0,
    this.volume = 1,
    this.pause = 300,
    this.region,
  });
  final int id;
  int role, start, length, from, full, pause;
  String text;

  /// Имя WAV в папке проекта. [kind]: none, voice (запись), tts (синтез), import (музыка или чужой звук).
  String? file;
  String kind;
  double volume;
  Region? region;

  int get end => start + length;
  Map<String, Object?> toJson() => {
    'id': id,
    'role': role,
    'text': text,
    'start': start,
    'length': length,
    'file': file,
    'kind': kind, //
    'from': from,
    'full': full,
    'volume': volume,
    'pause': pause,
    'region': region?.toJson(),
  };
  static Line fromJson(Map<String, dynamic> j) => Line(
    id: j['id'] as int,
    role: j['role'] as int? ?? 0,
    text: j['text'] as String? ?? '',
    start: _ms(j['start'], 0),
    length: _ms(j['length'], 2000, 1),
    file: safeName(j['file']),
    kind: j['kind'] as String? ?? 'none',
    from: _ms(j['from'], 0),
    full: _ms(j['full'], 0),
    volume: ((j['volume'] as num?)?.toDouble() ?? 1).clamp(0, 4).toDouble(),
    pause: _ms(j['pause'], 300),
    region: Region.fromJson(j['region']),
  );
}

const roleColors = [
  0xFFE8A04C,
  0xFF6FA8DC,
  0xFF93C47D,
  0xFFE06666,
  0xFFB48EDE,
  0xFF5BC0BE,
  0xFFF2C14E,
  0xFFEE8FB4,
];

/// Содержимое проекта. Правила здесь, экран только показывает.
class Dub {
  Dub({List<Role>? roles, List<Line>? lines, List<String>? pages, this.video, this.folder})
    : roles = roles ?? [Role(0, tr('Рассказчик'), roleColors[0])],
      lines = lines ?? [],
      pages = pages ?? [];
  final List<Role> roles;
  final List<Line> lines;

  /// Картинки комикса в папке проекта.
  final List<String> pages;

  /// Полный путь к видео: файл не копируется, он бывает большим.
  String? video;

  /// Папка с записями. Своё имя, а не номер в базе: после восстановления копии номер другой.
  String? folder;

  bool get comic => pages.isNotEmpty;
  int get end => lines.fold(0, (n, l) => max(n, l.end));
  int get nextId => lines.fold(0, (n, l) => max(n, l.id)) + 1;
  Role roleOf(Line l) => roles.firstWhere((r) => r.id == l.role, orElse: () => roles.first);

  String toJson() => jsonEncode({
    'v': 1,
    'roles': [for (final r in roles) r.toJson()],
    'lines': [for (final l in lines) l.toJson()],
    'pages': pages,
    'video': video,
    'folder': ?folder,
  });
  static Dub parse(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    if (j.isEmpty) return Dub();
    return Dub(
      roles: [for (final r in j['roles'] as List) Role.fromJson(r as Map<String, dynamic>)],
      lines: [for (final l in j['lines'] as List) Line.fromJson(l as Map<String, dynamic>)],
      pages: [for (final x in j['pages'] as List? ?? const []) ?safeName(x)],
      video: j['video'] as String?,
      folder: safeName(j['folder']),
    );
  }

  /// Текст целиком — в фразы. «Имя: слова» назначает персонажа и заводит нового.
  void addText(String text) {
    var at = end + (lines.isEmpty ? 0 : 300);
    for (final raw in text.replaceAll('\r', '').split('\n')) {
      var s = raw.trim();
      if (s.isEmpty) continue;
      var role = roles.first.id;
      final m = RegExp(r'^([\p{L}][\p{L}\d .\-]{0,24}):\s+(\S.*)$', unicode: true).firstMatch(s);
      final name = m?[1]!.trim();
      // Со строчной буквы имя засчитывается, только если такой персонаж уже есть: иначе это просто двоеточие в речи.
      if (name != null &&
          (name[0] != name[0].toLowerCase() ||
              roles.any((r) => r.name.toLowerCase() == name.toLowerCase()))) {
        s = m![2]!;
        role = roleNamed(name).id;
      }
      final length = guess(s);
      lines.add(Line(id: nextId, role: role, text: s, start: at, length: length));
      at += length + 300;
    }
  }

  Role roleNamed(String name) {
    final known = roles.where((r) => r.name.toLowerCase() == name.toLowerCase()).firstOrNull;
    if (known != null) return known;
    final id = roles.fold(0, (n, r) => max(n, r.id)) + 1;
    final r = Role(id, name, roleColors[id % roleColors.length]);
    roles.add(r);
    return r;
  }

  /// Сколько займёт речь: около 14 знаков в секунду.
  static int guess(String s) => max(900, s.length * 1000 ~/ 14);

  /// Ставит фразы друг за другом с их паузами. Музыка и чужой звук остаются на месте.
  void arrange() {
    var at = 0;
    final row = lines.where((l) => l.kind != 'import').toList()
      ..sort((a, b) => a.start != b.start ? a.start - b.start : a.id - b.id);
    for (final l in row) {
      l.start = at;
      at = l.end + l.pause;
    }
  }

  /// Меняет фразу местами с соседней по времени: [by] −1 — раньше, 1 — позже.
  void move(Line l, int by) {
    final row = lines.where((x) => x.kind != 'import').toList()
      ..sort((a, b) => a.start != b.start ? a.start - b.start : a.id - b.id);
    final i = row.indexOf(l), k = i + by;
    if (i < 0 || k < 0 || k >= row.length) return;
    final (a, b) = by < 0 ? (row[k], l) : (l, row[k]);
    b.start = a.start;
    a.start = b.end + b.pause;
    sort();
  }

  void sort() => lines.sort((a, b) => a.start != b.start ? a.start - b.start : a.id - b.id);

  void shift(int ms) {
    for (final l in lines) {
      l.start = max(0, l.start + ms);
    }
  }

  /// Фразы, которые звучат одновременно с другой фразой того же персонажа.
  Set<int> get overlaps {
    final out = <int>{};
    for (final r in roles) {
      final l = lines.where((x) => x.role == r.id && x.kind != 'import').toList()
        ..sort((a, b) => a.start - b.start);
      for (var i = 1; i < l.length; i++) {
        if (l[i].start < l[i - 1].end) out.addAll([l[i].id, l[i - 1].id]);
      }
    }
    return out;
  }

  /// Делит фразу по месту [at] внутри текста; звук делится в том же отношении.
  void split(Line l, int at) {
    if (at <= 0 || at >= l.text.length) return;
    final part = l.length * at ~/ l.text.length;
    final b = Line.fromJson({...l.toJson(), 'id': nextId})
      ..text = l.text.substring(at).trim()
      ..start = l.start + part
      ..from = l.from + part
      ..length = l.length - part;
    l
      ..text = l.text.substring(0, at).trim()
      ..length = part;
    lines.insert(lines.indexOf(l) + 1, b);
  }

  List<Cue> get cues => [
    for (final l in [...lines]..sort((a, b) => a.start - b.start))
      if (l.text.trim().isNotEmpty) Cue(l.start, l.end, l.text, roles.length > 1 ? roleOf(l).name : null),
  ];

  void addCues(List<Cue> l) {
    for (final c in l) {
      lines.add(
        Line(
          id: nextId,
          role: c.who == null ? roles.first.id : roleNamed(c.who!).id,
          text: c.text,
          start: c.start,
          length: max(100, c.end - c.start),
        ),
      );
    }
    sort();
  }

  List<MixClip> clips(String dir) => [
    for (final l in lines)
      if (l.file != null)
        MixClip(p.join(dir, l.file), start: l.start, from: l.from, length: l.length, volume: l.volume),
  ];
}

final studioProvider = Provider(Studio.new);

/// Проекты студии: база хранит описание, папка — записи и картинки.
class Studio {
  Studio(this._ref);
  final Ref _ref;
  // Берётся один раз: проект закрывается и тогда, когда остальная программа уже выключена.
  late final AppDatabase _db = _ref.read(dbProvider);

  Stream<List<DubProject>> watch() => (_db.select(
    _db.dubProjects,
  )..orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)])).watch();

  Future<Directory> dir(int id) async {
    final x = await (_db.select(_db.dubProjects)..where((t) => t.id.equals(id))).getSingleOrNull();
    final name = x == null ? null : safeName((jsonDecode(x.data) as Map<String, dynamic>)['folder']);
    return Directory(p.join((await appDataDir()).path, 'studio', name ?? '$id')).create(recursive: true);
  }

  /// Проекты прежней версии лежат в папке с номером. Номер в восстановленной копии другой, и звук терялся:
  /// такая папка получает собственное имя, которое записано в самом проекте.
  static Future<void> adopt(AppDatabase db) async {
    for (final x in await db.select(db.dubProjects).get()) {
      try {
        final j = jsonDecode(x.data) as Map<String, dynamic>;
        if (safeName(j['folder']) != null) continue;
        final root = p.join((await appDataDir()).path, 'studio'), name = 'p${x.id}_${randomTail()}';
        final old = Directory(p.join(root, '${x.id}'));
        if (old.existsSync()) await old.rename(p.join(root, name));
        await (db.update(db.dubProjects)..where((t) => t.id.equals(x.id))).write(
          DubProjectsCompanion(data: Value(jsonEncode({...j, 'folder': name}))),
        );
      } catch (_) {
        // Папка занята другой программой: проект откроется по старому номеру, имя получит в следующий раз.
      }
    }
  }

  static String randomTail() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  /// Файлы, которые нужны другим проектам с той же папкой: восстановленная копия делит её с исходным.
  Future<Set<String>> shared(int id, String folder) async => {
    for (final x in await (_db.select(_db.dubProjects)..where((t) => t.id.equals(id).not())).get())
      if (Dub.parse(x.data) case final d when d.folder == folder) ...{
        ...d.pages,
        for (final l in d.lines) ?l.file,
      },
  };

  Future<int> create(String title, {Dub? dub, String? language, int? workId}) => _db
      .into(_db.dubProjects)
      .insert(
        DubProjectsCompanion.insert(
          title: title,
          language: language ?? lang,
          workId: Value(workId),
          data: Value(((dub ?? Dub())..folder = 'p${DateTime.now().microsecondsSinceEpoch}').toJson()),
        ),
      );

  Future<DubProject> get(int id) => (_db.select(_db.dubProjects)..where((t) => t.id.equals(id))).getSingle();

  Future<void> save(int id, Dub d) => (_db.update(_db.dubProjects)..where((t) => t.id.equals(id))).write(
    DubProjectsCompanion(data: Value(d.toJson()), updatedAt: Value(DateTime.now())),
  );

  Future<void> rename(int id, String title) => (_db.update(
    _db.dubProjects,
  )..where((t) => t.id.equals(id))).write(DubProjectsCompanion(title: Value(title)));

  Future<void> delete(int id) async {
    final d = await dir(id);
    await (_db.delete(_db.dubProjects)..where((t) => t.id.equals(id))).go();
    // Восстановленная копия может ссылаться на ту же папку: записи нужны и ей.
    final name = p.basename(d.path);
    final used = await (_db.select(_db.dubProjects)..where((t) => t.data.contains('"$name"'))).get();
    if (used.isEmpty && d.existsSync()) await d.delete(recursive: true);
  }

  /// Комикс: страницы копируются в проект, чтобы он не сломался, когда исходный файл уберут.
  Future<int> createComic(
    String title,
    int pages,
    Future<Uint8List> Function(int) page, {
    int? workId,
  }) async {
    final id = await create(title, workId: workId);
    try {
      final d = await dir(id), dub = Dub(folder: p.basename(d.path));
      for (var i = 0; i < pages; i++) {
        final name = 'page_${'${i + 1}'.padLeft(4, '0')}.img';
        await File(p.join(d.path, name)).writeAsBytes(await page(i));
        dub.pages.add(name);
      }
      await save(id, dub);
      return id;
    } catch (_) {
      await delete(id);
      rethrow;
    }
  }

  /// Достаёт звук из любого аудио или видео в WAV. Файл остаётся на устройстве.
  Future<WavInfo> toWav(String source, String out) async {
    await checkMedia(source);
    final player = Player(
      configuration: PlayerConfiguration(
        logLevel: MPVLogLevel.error,
        protocolWhitelist: ownFiles.protocolWhitelist,
      ),
    );
    try {
      final n = player.platform! as NativePlayer;
      for (final e in {
        'vid': 'no',
        'sid': 'no',
        'ao': 'pcm',
        'ao-pcm-file': out,
        'ao-pcm-waveheader': 'yes',
        'audio-format': 's16',
        'audio-samplerate': '$mixRate',
        'audio-channels': 'stereo',
      }.entries) {
        await n.setProperty(e.key, e.value);
      }
      final done = player.stream.completed.firstWhere((x) => x);
      final bad = player.stream.error.first.then<bool>(
        (e) => throw AppError(tr('Не удалось прочитать звук: {0}', [e])),
      );
      await player.open(Media(source));
      await Future.any([done, bad]).timeout(
        const Duration(minutes: 10),
        onTimeout: () => throw AppError(tr('Звук извлекается слишком долго. Возьмите файл покороче.')),
      );
    } finally {
      await player.dispose();
    }
    try {
      final w = WavInfo.read(out);
      if (w.frames == 0) throw const FormatException();
      return w;
    } catch (_) {
      throw AppError(tr('В этом файле не нашлось звука.'));
    }
  }

  Future<File> speak(Line l, Role r, String language, String dir) async {
    final s = _ref.read(speechProvider);
    final all = await _ref.read(voicesProvider.future);
    final voice = all.where((v) => v.id == r.voice).firstOrNull ?? await s.voiceFor(language);
    final f = File(p.join(dir, 'tts_${l.id}_${DateTime.now().millisecondsSinceEpoch}.wav'));
    await _ref
        .read(voiceEngineProvider)
        .speak(applyWords(l.text, s.words), voice: voice, rate: s.rate, path: f.path);
    return f;
  }

  static const _limit = 2 * 1024 * 1024 * 1024;

  /// Проект целиком: описание, записи, страницы. Видео не входит — вместо него остаётся имя файла.
  Future<File> pack(int id, String out) async {
    final x = await get(id), d = await dir(id), dub = Dub.parse(x.data);
    // Полный путь выдал бы имя пользователя компьютера.
    if (dub.video != null) dub.video = p.basename(dub.video!.replaceAll('\\', '/'));
    final names = {...dub.pages, for (final l in dub.lines) ?l.file};
    final j = jsonEncode({
      'koeshelf': 'dub',
      'title': x.title,
      'language': x.language,
      'data': jsonDecode((dub..folder = null).toJson()),
    });
    await Isolate.run(() {
      final z = ZipFileEncoder()..create(out);
      z.addArchiveFile(ArchiveFile.string('project.json', j));
      for (final n in names) {
        final f = File(p.join(d.path, n));
        if (f.existsSync()) z.addFileSync(f, n);
      }
      z.closeSync();
    });
    return File(out);
  }

  Future<int> unpack(String path) async {
    final wrong = AppError(tr('Это не проект KoeShelf.'));
    final tmp = await Directory.systemTemp.createTemp('koe_dub');
    try {
      final j = await Isolate.run(() {
        final input = InputFileStream(path);
        try {
          final z = ZipDecoder().decodeStream(input);
          final about = z.findFile('project.json');
          if (about == null || z.fold(0, (n, f) => n + f.size) > _limit) return null;
          for (final f in z) {
            // Имя из чужого архива не должно вывести файл за пределы папки проекта.
            if (!f.isFile || f.name != p.basename(f.name) || !RegExp(r'^[\w.-]+$').hasMatch(f.name)) continue;
            File(p.join(tmp.path, f.name)).writeAsBytesSync(f.readBytes()!);
          }
          return utf8.decode(about.readBytes()!);
        } finally {
          input.closeSync();
        }
      });
      final m = j == null ? null : jsonDecode(j);
      if (m is! Map<String, dynamic> || m['koeshelf'] != 'dub') throw wrong;
      final dub = Dub.parse(jsonEncode(m['data']));
      final names = {...dub.pages, for (final l in dub.lines) ?l.file};
      if (names.any((n) => n != p.basename(n))) throw wrong;
      // Видео в архиве нет, а чужой путь мог бы вести на чужой компьютер: проверять его нельзя даже на существование.
      dub.video = null;
      final id = await create(m['title'] as String, dub: dub, language: m['language'] as String?);
      final d = await dir(id);
      for (final f in tmp.listSync().whereType<File>()) {
        if (names.contains(p.basename(f.path))) await f.copy(p.join(d.path, p.basename(f.path)));
      }
      return id;
    } on AppError {
      rethrow;
    } catch (_) {
      throw wrong;
    } finally {
      await tmp.delete(recursive: true);
    }
  }
}

/// Открытый проект: правки, отмена, сохранение, предпрослушивание.
class DubEditor extends ChangeNotifier {
  DubEditor(
    this.studio,
    this.id,
    this.title,
    this.language,
    this.dub,
    this.dir, [
    Set<String> others = const {},
  ]) {
    _last = dub.toJson();
    final used = {for (final l in dub.lines) ?l.file, ...others};
    // Эти записи в проекте уже были: удалённая фраза — решение человека, а не потеря.
    _attached.addAll(used);
    lost = [
      for (final f in Directory(dir).listSync().whereType<File>())
        if (p.basename(f.path) case final n when n.startsWith('rec_') && !used.contains(n)) n,
    ]..sort();
  }

  /// Записи, которые не успели попасть в проект: программу закрыли посреди работы.
  late List<String> lost;
  final _attached = <String>{};
  final Studio studio;
  final int id;
  final String title, language, dir;
  Dub dub;
  final player = Player(configuration: ownFiles);
  final _undo = <String>[], _redo = <String>[];
  late String _last;
  String? _field;
  DateTime _edited = DateTime(0);
  Timer? _save;
  String? _mixed;
  bool closed = false;

  static Future<DubEditor> open(Studio s, int id) async {
    await Studio.adopt(s._db);
    final x = await s.get(id), dir = (await s.dir(id)).path;
    return DubEditor(s, id, x.title, x.language, Dub.parse(x.data), dir, await s.shared(id, p.basename(dir)));
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Любая правка: помнит прежнее состояние и сохраняет проект.
  /// [field] — что правят: буквы одной фразы и движение одного ползунка отменяются вместе.
  void edit(void Function() f, {String? field}) {
    f();
    final now = dub.toJson();
    if (now == _last) return;
    final t = DateTime.now();
    if (field == null || field != _field || t.difference(_edited).inSeconds >= 2) {
      _undo.add(_last);
      if (_undo.length > 60) _undo.removeAt(0);
    }
    _field = field;
    _edited = t;
    _redo.clear();
    _changed(now);
  }

  void _changed(String now) {
    _last = now;
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 500), flush);
    notifyListeners();
  }

  void _swap(List<String> a, List<String> b) {
    if (a.isEmpty) return;
    _field = null;
    b.add(_last);
    final s = a.removeLast();
    dub = Dub.parse(s);
    _changed(s);
  }

  void undo() => _swap(_undo, _redo);
  void redo() => _swap(_redo, _undo);
  Future<void> flush() {
    _save?.cancel();
    return studio.save(id, dub);
  }

  /// Ставит готовую запись на место фразы. Прежний файл остаётся: отмена должна вернуть и звук.
  Future<void> attach(Line l, String path, String kind, {bool trim = false}) async {
    final name = p.basename(path), id = l.id;
    final r = await _measure(path, trim);
    _attached.add(name);
    edit(() {
      // Пока звук готовился, отмена могла заменить весь проект: берём фразу заново.
      dub.lines.where((x) => x.id == id).firstOrNull
        ?..file = name
        ..kind = kind
        ..full = r.$1
        ..from = r.$2
        ..length = max(1, r.$3);
    });
  }

  /// Возвращает потерянные записи в конец проекта. Испорченные остаются файлами в папке.
  Future<int> restore() async {
    var n = 0;
    for (final name in [...lost]) {
      try {
        late Line l;
        edit(() => dub.lines.add(l = Line(id: dub.nextId, role: dub.roles.first.id, start: dub.end + 300)));
        await attach(l, p.join(dir, name), 'voice');
        lost.remove(name);
        n++;
      } catch (_) {
        edit(() => dub.lines.removeLast());
      }
    }
    lost = [];
    notifyListeners();
    return n;
  }

  /// Фразы, чей файл со звуком пропал.
  List<Line> get missing => [
    for (final l in dub.lines)
      if (l.file != null && !File(p.join(dir, l.file)).existsSync()) l,
  ];

  /// Одинаковая громкость у всех голосов: средний уровень речи около −20 дБ, без перегруза.
  Future<void> level() async {
    final gone = missing;
    final l = dub.lines.where((l) => l.file != null && l.kind != 'import' && !gone.contains(l)).toList();
    final paths = [for (final x in l) p.join(dir, x.file)];
    final m = await _levels(paths);
    edit(() {
      for (final (i, x) in l.indexed) {
        if (m[i].rms < 0.001) continue;
        x.volume = double.parse(min(4.0, min(0.1 / m[i].rms, 0.95 / m[i].peak)).toStringAsFixed(2));
      }
    });
  }

  /// Готовая дорожка в [out].
  Future<void> export(String out) async {
    final clips = _clips();
    await _mix(clips, out);
  }

  List<MixClip> _clips() {
    // Одна пустая или битая запись не должна ломать весь проект.
    final l = dub.clips(dir).where((c) {
      try {
        return WavInfo.read(c.path).frames > 0;
      } catch (_) {
        return false;
      }
    }).toList();
    if (l.isEmpty && missing.isNotEmpty) {
      throw AppError(tr('Файлы со звуком этого проекта пропали. Озвучьте фразы заново.'));
    }
    if (l.isEmpty) throw AppError(tr('В проекте ещё нет звука. Запишите фразу или озвучьте её голосом.'));
    return l;
  }

  /// Играет проект с места [from]. Дорожка сводится заново только после правок.
  Future<void> play({int? from}) async {
    final clips = _clips();
    final key = jsonEncode([
      for (final c in clips) [c.path, c.start, c.from, c.length, c.volume],
    ]);
    if (key != _mixed) {
      final path = p.join(dir, 'preview_${DateTime.now().millisecondsSinceEpoch}.wav');
      await _mix(clips, path);
      if (closed) return;
      await player.open(Media(path), play: false);
      await player.stream.duration
          .firstWhere((d) => d > Duration.zero)
          .timeout(const Duration(seconds: 5), onTimeout: () => Duration.zero);
      final old = _preview;
      if (old != null) await File(old).delete().catchError((_) => File(old));
      _preview = path;
      _mixed = key;
    }
    if (from != null) await player.seek(Duration(milliseconds: from));
    await player.play();
  }

  String? _preview;

  /// Одна фраза отдельно, с её обрезкой.
  Future<void> hear(Line l) async {
    final out = p.join(dir, 'preview_line.wav'), src = p.join(dir, l.file);
    await player.stop();
    final c = MixClip(src, start: 0, from: l.from, length: l.length, volume: l.volume);
    await _mix([c], out);
    if (closed) return;
    // Общая дорожка выгружена: следующее «играть» откроет её снова.
    _mixed = null;
    await player.open(Media(out));
  }

  /// Звучит вся дорожка, а не отдельная фраза: только тогда время совпадает со шкалой.
  bool get whole => _mixed != null;

  /// Убирает записи, на которые больше ничто не ссылается: ни проект, ни отмена.
  Future<void> close() async {
    closed = true;
    try {
      await flush();
    } finally {
      // Плеер освобождается, даже если сохранить не удалось.
      await player.dispose();
    }
    final keep = {
      ...dub.pages,
      for (final l in dub.lines) ?l.file,
      ...await studio.shared(id, p.basename(dir)),
    };
    for (final f in Directory(dir).listSync().whereType<File>()) {
      final name = p.basename(f.path);
      if (keep.contains(name)) continue;
      // Запись, которая так и не попала в проект, дорогая: её предложим вернуть при следующем открытии.
      if (name.startsWith('rec_') && !_attached.contains(name)) continue;
      // Удаляется только то, что студия создала сама.
      if (RegExp(r'^(tts|rec|imp|preview)_').hasMatch(p.basename(f.path))) {
        await f.delete().catchError((_) => f);
      }
    }
    dispose();
  }
}

// Отдельные функции, а не вложенные: вложенная потянула бы за собой весь проект с таймером, и изолят бы не запустился.
Future<(int, int, int)> _measure(String path, bool trim) => Isolate.run(() {
  final w = WavInfo.read(path), b = trim ? speechBounds(path) : (from: 0, length: w.ms);
  return (w.ms, b.from, b.length);
});
Future<void> _mix(List<MixClip> clips, String out) => Isolate.run(() => mixWav(clips, out));
Future<List<({double peak, double rms, List<double> wave})>> _levels(List<String> paths) =>
    Isolate.run(() => [for (final x in paths) measureWav(x, bars: 1)]);
