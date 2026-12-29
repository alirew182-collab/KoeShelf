import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'links.dart';

/// Программа самой Windows. Полный путь обязателен: иначе запустится одноимённый файл из папки, где лежит чужая книга.
String systemExe(String name) {
  final root = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  return name == 'explorer' ? '$root\\explorer.exe' : '$root\\System32\\$name.exe';
}

/// Свободное место там, где лежит [path], в байтах. null — система не ответила.
Future<int?> freeSpace(String path) async {
  try {
    if (Platform.isAndroid) return await appChannel.invokeMethod<int>('free');
    if (!Platform.isWindows) return null;
    final int? n = using((a) {
      final out = a<Uint64>();
      final ok = DynamicLibrary.open('kernel32.dll')
          .lookupFunction<
            Int32 Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>),
            int Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>)
          >('GetDiskFreeSpaceExW')(path.toNativeUtf16(allocator: a), out, nullptr, nullptr);
      return ok == 0 ? null : out.value;
    });
    return n;
  } catch (_) {
    return null;
  }
}

/// Оперативная память устройства, в байтах. null — неизвестно.
Future<int?> totalMemory() async {
  try {
    if (Platform.isAndroid) return await appChannel.invokeMethod<int>('memory');
    if (!Platform.isWindows) return null;
    final int? n = using((a) {
      final kb = a<Uint64>();
      final ok = DynamicLibrary.open('kernel32.dll')
          .lookupFunction<Int32 Function(Pointer<Uint64>), int Function(Pointer<Uint64>)>(
            'GetPhysicallyInstalledSystemMemory',
          )(kb);
      return ok == 0 ? null : kb.value * 1024;
    });
    return n;
  } catch (_) {
    return null;
  }
}
