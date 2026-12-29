import 'dart:io';

import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koeshelf/core/app_dir.dart';
import 'package:koeshelf/core/network/http.dart';
import 'package:koeshelf/features/rooms/room_client.dart';
import 'package:koeshelf/features/speech/speech.dart';
import 'package:koeshelf/features/speech/voice_engine.dart';
import 'package:koeshelf/features/studio/project.dart';
import 'package:koeshelf/features/studio/project_screen.dart' show castVoices;
import 'package:koeshelf/features/studio/wav.dart';
import 'package:koeshelf/features/voices/voice_pack.dart';

/// Набор голосов скачивается с сервера на этом компьютере: маленькие тестовые файлы вместо настоящей модели.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late HttpServer server;
  late List<PackFile> files;
  final data = {
    'a.onnx': [for (var i = 0; i < 300000; i++) i % 251],
    'b.bin': [1, 2, 3, 4, 5],
  };
  final asked = <String>[];
  Set<String> broken = {};
  int? cutAt;

  setUp(() async {
    HttpOverrides.global = null;
    dir = Directory.systemTemp.createTempSync('koe_voices');
    customDataDir = dir.path;
    asked.clear();
    broken = {};
    cutAt = null;
    files = [for (final e in data.entries) PackFile(e.key, e.value.length, '${sha256.convert(e.value)}')];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      final name = r.uri.pathSegments.last, range = r.headers.value('range');
      asked.add('$name ${range ?? 'всё'}');
      final from = range == null ? 0 : int.parse(RegExp(r'\d+').firstMatch(range)![0]!);
      final all = broken.contains(name) ? List.filled(data[name]!.length, 0) : data[name]!;
      r.response.statusCode = from > 0 ? 206 : 200;
      if (cutAt != null && from == 0 && name == 'a.onnx') {
        // Половина файла пришла, дальше сеть молчит.
        r.response.contentLength = all.length;
        r.response.add(all.sublist(0, cutAt));
        await r.response.flush();
        return;
      }
      r.response.add(all.sublist(from));
      await r.response.close();
    });
  });
  tearDown(() async {
    await server.close(force: true);
    customDataDir = null;
    dir.deleteSync(recursive: true);
  });

  VoicePack pack({int? free, Future<double> Function(String)? test}) => VoicePack(
    createDio(),
    files: files,
    url: 'http://127.0.0.1:${server.port}',
    free: (_) async => free,
    test: test,
  );

  test('скачивание, проверка, повторный запуск, удаление', () async {
    final p = pack(test: (_) async => 3.5);
    await p.load();
    expect(p.state, PackState.none);
    await p.install();
    expect((p.state, p.error, p.pace), (PackState.ready, null, 3.5));
    final again = pack();
    await again.load();
    expect((again.ready, again.pace), (true, 3.5), reason: 'после перезапуска набор на месте');
    await again.remove();
    expect((again.state, Directory('${dir.path}/voices/supertonic3').existsSync()), (PackState.none, false));
  });

  test('первое «Слушать» после запуска: голоса находятся, пока набор ещё загружается', () async {
    await pack().install();
    final c = ProviderContainer(
      overrides: [
        voicePackProvider.overrideWith((ref) => pack()..loaded.ignore()),
        voiceEngineProvider.overrideWith((ref) => AllVoices(ref.read(voicePackProvider), _SlowSystem())),
      ],
    );
    addTearDown(c.dispose);
    final v = await c.read(voicesProvider.future).timeout(const Duration(seconds: 3));
    expect(v.where((x) => x.lang == 'ru'), isNotEmpty);
  });

  test('остановка: продолжаем с того же места, а не сначала', () async {
    cutAt = 100000;
    final p = pack(), wait = p.install();
    for (var i = 0; i < 50 && p.got < 1; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    p.cancel();
    await wait;
    expect((p.state, p.error), (PackState.stopped, null), reason: 'остановил человек — это не ошибка');
    cutAt = null;
    final next = pack();
    await next.load();
    expect(next.state, PackState.stopped);
    expect(next.got, greaterThan(0));
    asked.clear();
    await next.install();
    expect(next.state, PackState.ready, reason: next.error);
    expect(asked.first, startsWith('a.onnx bytes='));
  });

  test('подменённый файл не устанавливается', () async {
    broken = {'b.bin'};
    final p = pack();
    await p.install();
    expect((p.state, p.ready), (PackState.stopped, false));
    expect(p.error, contains('повреждённым'));
    expect(asked.where((a) => a.startsWith('b.bin')).length, 2, reason: 'вторая попытка — и честный отказ');
  });

  test('не хватает места: ничего не качаем', () async {
    final p = pack(free: 1000);
    await p.install();
    expect(p.error, contains('Не хватает места'));
    expect(asked, isEmpty);
  });

  test('голос не прошёл пробу — набор не считается рабочим', () async {
    final p = pack(test: (_) async => throw StateError('нет памяти'));
    await p.install();
    expect(p.ready, isFalse);
    expect(p.error, isNotNull);
  });

  test('персонажам достаются разные голоса, пол — по имени', () {
    final voices = [...packVoices.where((v) => v.lang == 'ru'), const Voice('sys', 'Системный', 'ru-RU')];
    final roles = [
      for (final (i, n) in ['Рассказчик', 'Лина', 'Мира', 'Илья', '???'].indexed) Role(i, n, 0),
    ];
    castVoices(roles, voices);
    Voice of(int i) => voices.firstWhere((v) => v.id == roles[i].voice);
    expect({for (final r in roles) r.voice}.length, 5);
    expect([for (var i = 0; i < 4; i++) of(i).female], [false, true, true, false]);
    expect(roles.map((r) => r.voice), isNot(contains('sys')), reason: 'скачанные голоса лучше системных');
    castVoices(roles, const []);
  });

  test('без шифрования — только домашняя сеть', () {
    for (final (u, ok) in [
      ('https://rooms.example.org', true),
      ('http://rooms.example.org', false),
      ('http://8.8.8.8:8787', false),
      ('http://192.168.1.5:8787', true),
      ('http://10.0.0.2', true),
      ('http://172.20.1.1', true),
      ('http://172.32.1.1', false),
      ('http://127.0.0.1:80', true),
      ('http://localhost:80', true),
      ('http://192.168.1.5.example.org', false),
    ]) {
      expect(safeServer(Uri.parse(u)), ok, reason: u);
    }
  });

  test('звук голоса записывается обычным WAV', () {
    final f = '${dir.path}/голос.wav';
    writeSpeech(f, Float32List.fromList([for (var i = 0; i < 24000; i++) i.isEven ? 0.5 : -2]), 24000);
    expect(WavInfo.read(f).ms, 1000);
  });
}

/// Система отвечает не сразу: к этому времени набор уже загрузился.
class _SlowSystem implements VoiceEngine {
  @override
  Future<List<Voice>> voices() => Future.delayed(const Duration(milliseconds: 300), () => const []);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
