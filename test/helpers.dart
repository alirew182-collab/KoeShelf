import 'dart:convert';
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:ffi/ffi.dart';
import 'package:koeshelf/core/database/database.dart';
import 'package:koeshelf/features/catalog/remote_work.dart';
import 'package:media_kit/media_kit.dart' show MediaKit;

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Сеть для тестов: отвечает [handler], реальных запросов нет.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final ResponseBody Function(RequestOptions o, String body) handler;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(o);
    final b = body == null ? '' : utf8.decode([await for (final c in body) ...c]);
    return handler(o, b);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object o, {int status = 200, Map<String, List<String>> headers = const {}}) =>
    ResponseBody.fromString(
      jsonEncode(o),
      status,
      headers: {
        'content-type': ['application/json'],
        ...headers,
      },
    );

/// Приложение включает службу COM Windows при запуске, программа для тестов — нет. Без звукового устройства
/// Windows тогда выгружает звуковую библиотеку раньше, чем mpv с ней попрощается, и процесс падает (QA-224).
void _keepCom() {
  final cookie = calloc<IntPtr>();
  DynamicLibrary.open('ole32.dll')
      .lookupFunction<Int32 Function(Pointer<IntPtr>), int Function(Pointer<IntPtr>)>('CoIncrementMTAUsage')(
    cookie,
  );
  calloc.free(cookie);
}

/// В отладке media_kit хранит в TEMP адрес памяти по номеру процесса и не удаляет его. Windows выдаёт
/// номер повторно, и новый процесс падает на чужом адресе: в прогоне это выглядело зависанием.
void initPlayer() {
  final f = File('${Directory.systemTemp.path}/com.alexmercerind.media_kit.NativeReferenceHolder.$pid');
  if (f.existsSync()) f.deleteSync();
  if (Platform.isWindows) _keepCom();
  MediaKit.ensureInitialized(libmpv: Platform.environment['LIBMPV']);
}

Dio fakeDio(FakeAdapter a) => Dio()..httpClientAdapter = a;

/// Тестовые данные, не настоящий каталог.
RemoteWork fixtureWork(
  String id, {
  String title = 'Тест: Башня',
  String? en,
  String kind = 'manhwa',
  int? year,
  List<String> genres = const ['Экшен'],
  String? description,
  int? rank,
  List<String> synonyms = const [],
}) => RemoteWork(
  source: 'shikimori',
  externalId: id,
  title: title,
  titleRu: title,
  titleEn: en,
  kind: kind,
  year: year,
  description: description,
  popularityRank: rank,
  synonyms: synonyms,
  genres: [for (final g in genres) (name: g, kind: 'genre', shikimoriId: 's$g')],
);
