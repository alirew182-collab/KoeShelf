import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import '../../core/network/gate.dart';

final class _IeProxy extends Struct {
  @Int32()
  external int auto;
  external Pointer<Utf16> pac, proxy, bypass;
}

/// Прокси из настроек Windows. Встроенный браузер всегда ходит через шлюз, поэтому без «Доступа»
/// шлюз сам учитывает то, что человек настроил в системе.
Hop systemHop() {
  if (!Platform.isWindows) return Hop.direct;
  try {
    final h = DynamicLibrary.open('winhttp.dll');
    return using((a) {
      final c = a<_IeProxy>();
      final ok = h.lookupFunction<Int32 Function(Pointer<_IeProxy>), int Function(Pointer<_IeProxy>)>(
        'WinHttpGetIEProxyConfigForCurrentUser',
      )(c);
      if (ok == 0 || c.ref.proxy == nullptr) return Hop.direct;
      return parseSystemProxy(c.ref.proxy.toDartString());
    });
  } catch (_) {
    return Hop.direct;
  }
}

/// «адрес:порт» или «http=адрес:порт;https=адрес:порт;socks=адрес:порт».
Hop parseSystemProxy(String s) {
  final parts = {
    for (final x in s.split(RegExp(r'[;\s]+')))
      if (x.isNotEmpty) x.contains('=') ? x.split('=').first.toLowerCase() : '': x.split('=').last,
  };
  final way = parts['https'] ?? parts[''] ?? parts['http'], v = way ?? parts['socks'];
  if (v == null) return Hop.direct;
  final u = Uri.tryParse(v.contains('://') ? v : 'x://$v');
  if (u == null || u.host.isEmpty || !u.hasPort) return Hop.direct;
  return Hop(way == null || u.scheme.startsWith('socks') ? Way.socks : Way.http, host: u.host, port: u.port);
}
