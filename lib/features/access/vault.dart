import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import '../../core/app_dir.dart';
import '../../core/links.dart';

/// Файл, который открывается только на этом устройстве и только этому человеку:
/// в Windows его шифрует учётная запись (DPAPI), в Android — ключ из Keystore.
class Vault {
  Vault(this.name, {this.dir});
  final String name;
  final Future<Directory> Function()? dir;

  Future<File> get _file async => File(p.join((await (dir ?? appDataDir)()).path, '$name.sealed'));

  /// null — ничего нет или файл с другого устройства.
  Future<String?> read() async {
    final f = await _file;
    if (!f.existsSync()) return null;
    try {
      final b = await f.readAsBytes();
      return utf8.decode(Platform.isWindows ? _dpapi(b, seal: false) : await _android('unseal', b));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String text) async {
    final f = await _file, b = Uint8List.fromList(utf8.encode(text));
    final sealed = Platform.isWindows ? _dpapi(b, seal: true) : await _android('seal', b);
    // Сначала рядом: оборванная запись не испортит прежний файл.
    final t = File('${f.path}.part');
    await t.writeAsBytes(sealed, flush: true);
    await t.rename(f.path);
  }

  Future<void> clear() async {
    final f = await _file;
    if (f.existsSync()) await f.delete();
  }

  static Future<Uint8List> _android(String method, Uint8List b) async =>
      (await appChannel.invokeMethod<Uint8List>(method, b))!;

  static Uint8List _dpapi(Uint8List data, {required bool seal}) => using((a) {
    final from = a<_Blob>(), to = a<_Blob>(), buf = a<Uint8>(data.length + 1);
    buf.asTypedList(data.length).setAll(0, data);
    from.ref
      ..size = data.length
      ..data = buf;
    final f = DynamicLibrary.open('crypt32.dll')
        .lookupFunction<
          Int32 Function(Pointer<_Blob>, Pointer, Pointer, Pointer, Pointer, Uint32, Pointer<_Blob>),
          int Function(Pointer<_Blob>, Pointer, Pointer, Pointer, Pointer, int, Pointer<_Blob>)
        >(seal ? 'CryptProtectData' : 'CryptUnprotectData');
    // 1 — без окон системы.
    if (f(from, nullptr, nullptr, nullptr, nullptr, 1, to) == 0) {
      throw const FileSystemException('DPAPI');
    }
    final out = Uint8List.fromList(to.ref.data.asTypedList(to.ref.size));
    DynamicLibrary.open('kernel32.dll')
        .lookupFunction<Pointer Function(Pointer), Pointer Function(Pointer)>('LocalFree')(to.ref.data);
    return out;
  });
}

final class _Blob extends Struct {
  @Uint32()
  external int size;
  external Pointer<Uint8> data;
}
