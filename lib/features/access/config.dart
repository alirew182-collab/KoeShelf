import 'dart:convert';
import 'dart:io';

import '../../core/errors.dart';
import '../../core/i18n.dart';

/// Режимы «Доступа» в том порядке, в каком их видит человек.
enum AccessMode {
  auto,
  bye,
  tor,
  vpn,
  proxy;

  static AccessMode of(String? s) => values.asNameMap()[s] ?? auto;

  String get title => switch (this) {
    auto => tr('Авто'),
    bye => 'ByeDPI',
    tor => 'Tor',
    vpn => 'VPN',
    proxy => tr('Прокси'),
  };
}

/// Готовые приёмы ByeDPI от мягкого к сильному. Какой сработает, зависит от провайдера.
const byeProfiles = [
  ['--split', '1+s'],
  ['--disorder', '1+s'],
  ['--disorder', '1', '--tlsrec', '1+s'],
  ['--oob', '1', '--auto=torst', '--disorder', '1+s', '--tlsrec', '1+s'],
  ['--fake', '-1', '--ttl', '8', '--tlsrec', '1+s'],
  ['--disoob', '1+s', '--disorder', '3+s', '--split', '6+s', '--tlsrec', '1+s'],
];

Never _bad(String m) => throw AppError(m);

/// Файл настроек WireGuard. Берём только известные поля: команды и пути из чужого файла не выполняются.
class WgConfig {
  const WgConfig(this.name, this.fields);
  final String name;
  final Map<String, String> fields;

  Map<String, Object?> toJson() => {'name': name, 'fields': fields};
  static WgConfig fromJson(Map<String, dynamic> j) =>
      WgConfig('${j['name']}', (j['fields'] as Map).map((k, v) => MapEntry('$k', '$v')));

  String get endpoint => fields['Endpoint']!;

  static bool _key(String? k) {
    try {
      return k != null && base64Decode(k).length == 32;
    } on FormatException {
      return false;
    }
  }

  static WgConfig parse(String text, {String name = ''}) {
    String? section;
    final f = <String, String>{};
    for (final raw in text.split(RegExp(r'\r\n?|\n'))) {
      final line = raw.split('#').first.trim();
      if (line.startsWith('[')) {
        // Второй сервер в том же файле не нужен: работаем с первым.
        if (section == '[peer]') break;
        section = line.toLowerCase();
        continue;
      }
      final i = line.indexOf('=');
      if (i < 1 || section == null) continue;
      final k = line.substring(0, i).trim().toLowerCase(), v = line.substring(i + 1).trim();
      final known = switch ((section, k)) {
        ('[interface]', 'privatekey') => 'PrivateKey',
        ('[interface]', 'address') => 'Address',
        ('[interface]', 'dns') => 'DNS',
        ('[interface]', 'mtu') => 'MTU',
        ('[peer]', 'publickey') => 'PublicKey',
        ('[peer]', 'presharedkey') => 'PresharedKey',
        ('[peer]', 'endpoint') => 'Endpoint',
        ('[peer]', 'persistentkeepalive') => 'PersistentKeepalive',
        _ => null,
      };
      if (known != null && v.isNotEmpty) f[known] = f[known] == null ? v : '${f[known]}, $v';
    }
    if (section == null)
      _bad(tr('Это не файл WireGuard. Нужен файл .conf с разделами [Interface] и [Peer].'));
    if (!_key(f['PrivateKey']) ||
        !_key(f['PublicKey']) ||
        (f['PresharedKey'] != null && !_key(f['PresharedKey']))) {
      _bad(tr('В файле нет ключа или он повреждён. Скачайте файл заново.'));
    }
    List<String> list(String? s) => [
      for (final x in (s ?? '').split(','))
        if (x.trim().isNotEmpty) x.trim(),
    ];
    final address = [
      for (final a in list(f['Address']))
        if (InternetAddress.tryParse(a.split('/').first) case final ip?)
          '${ip.address}/${ip.type == InternetAddressType.IPv4 ? 32 : 128}',
    ];
    final e = Uri.tryParse('x://${f['Endpoint'] ?? ''}');
    if (address.isEmpty || e == null || e.host.isEmpty || !e.hasPort) {
      _bad(tr('В файле нет адреса сервера. Скачайте файл заново.'));
    }
    final dns = [
      for (final d in list(f['DNS']))
        if (InternetAddress.tryParse(d) != null) d,
    ];
    final mtu = int.tryParse(f['MTU'] ?? ''), alive = int.tryParse(f['PersistentKeepalive'] ?? '');
    return WgConfig(name.trim().isEmpty ? e.host : name.trim(), {
      'PrivateKey': f['PrivateKey']!,
      'Address': address.join(', '),
      // Без своего DNS имена сайтов спрашивала бы система, мимо туннеля.
      'DNS': dns.isEmpty ? '1.1.1.1' : dns.join(', '),
      if (mtu != null && mtu >= 1000 && mtu <= 1500) 'MTU': '$mtu',
      'PublicKey': f['PublicKey']!,
      'PresharedKey': ?f['PresharedKey'],
      'Endpoint': '${e.host.contains(':') ? '[${e.host}]' : e.host}:${e.port}',
      'PersistentKeepalive': '${alive != null && alive > 0 && alive < 3600 ? alive : 25}',
    });
  }

  /// Настройки для koewg: локальный SOCKS5 на [port] с паролем [pass].
  String script(String endpoint, int port) {
    String some(List<String> keys) => [
      for (final k in keys)
        if (fields[k] != null) '$k = ${fields[k]}',
    ].join('\n');
    return '[Interface]\n${some(['PrivateKey', 'Address', 'DNS', 'MTU'])}\n\n'
        '[Peer]\n${some(['PublicKey', 'PresharedKey', 'PersistentKeepalive'])}\n'
        'Endpoint = $endpoint\nAllowedIPs = 0.0.0.0/0, ::/0\n\n'
        '[Socks5]\nBindAddress = 127.0.0.1:$port\n#end\n';
  }
}

/// Прокси, который человек ввёл сам.
class ProxyEntry {
  const ProxyEntry(this.host, this.port, {this.http = false, this.user = '', this.pass = ''});
  final String host, user, pass;
  final int port;
  final bool http;

  /// Без имени и пароля: это видно на экране.
  String get label => '${http ? 'HTTP' : 'SOCKS5'} · ${host.contains(':') ? '[$host]' : host}:$port';

  Map<String, Object?> toJson() => {'host': host, 'port': port, 'http': http, 'user': user, 'pass': pass};
  static ProxyEntry fromJson(Map<String, dynamic> j) => ProxyEntry(
    '${j['host']}',
    j['port'] as int,
    http: j['http'] == true,
    user: '${j['user'] ?? ''}',
    pass: '${j['pass'] ?? ''}',
  );

  /// socks5://имя:пароль@адрес:порт, адрес:порт, адрес:порт:имя:пароль и ссылка t.me/socks.
  static ProxyEntry parse(String text) {
    final s = text.trim();
    final Uri? u;
    final four = RegExp(r'^([^\s:/@]+):(\d{1,5}):([^\s:]+):(\S+)$').firstMatch(s);
    if (four != null) {
      return _of(four[1]!, int.parse(four[2]!), false, four[3]!, four[4]!);
    }
    u = Uri.tryParse(s.contains('://') ? s : 'socks5://$s');
    if (u == null) _bad(_help);
    if ((u.host == 't.me' && u.path == '/socks') || (u.scheme == 'tg' && u.host == 'socks')) {
      final q = u.queryParameters;
      return _of(
        q['server'] ?? '',
        int.tryParse(q['port'] ?? '') ?? 0,
        false,
        q['user'] ?? '',
        q['pass'] ?? '',
      );
    }
    if (!const {'socks5', 'socks5h', 'socks', 'http'}.contains(u.scheme)) _bad(_help);
    final i = u.userInfo.indexOf(':');
    String part(String x) {
      try {
        return Uri.decodeComponent(x);
      } catch (_) {
        return x;
      }
    }

    return _of(
      u.host,
      u.hasPort ? u.port : 0,
      u.scheme == 'http',
      part(i < 0 ? u.userInfo : u.userInfo.substring(0, i)),
      i < 0 ? '' : part(u.userInfo.substring(i + 1)),
    );
  }

  static String get _help => tr('Не похоже на адрес прокси. Пример: socks5://имя:пароль@адрес:порт');

  static ProxyEntry _of(String host, int port, bool http, String user, String pass) {
    if (host.isEmpty || RegExp(r'[\s/@]').hasMatch(host) || port < 1 || port > 65535) _bad(_help);
    if (utf8.encode(user).length > 255 || utf8.encode(pass).length > 255) _bad(_help);
    return ProxyEntry(host, port, http: http, user: user, pass: pass);
  }
}

/// Свои мосты: по одному в строке, как их присылает бот или сайт.
List<String> parseBridges(String text) {
  final out = <String>[];
  for (final raw in text.split(RegExp(r'\r\n?|\n'))) {
    final l = raw.trim().replaceFirst(RegExp(r'^bridge\s+', caseSensitive: false), '');
    if (l.isEmpty || l.startsWith('#')) continue;
    if (!RegExp(
      r'^((obfs4|meek_lite|snowflake|webtunnel)\s+)?(\d{1,3}(\.\d{1,3}){3}|\[[0-9a-fA-F:]+\]):\d{1,5}(\s+[\x21-\x7e]+)*$',
    ).hasMatch(l)) {
      _bad(tr('Строка не похожа на мост: {0}', [l.length > 40 ? '${l.substring(0, 40)}…' : l]));
    }
    out.add(l);
  }
  return out;
}

/// То, что нельзя хранить открыто: ключи, пароли, свои мосты.
class AccessSecrets {
  const AccessSecrets({
    this.vpns = const [],
    this.vpn = 0,
    this.proxies = const [],
    this.proxy = 0,
    this.bridges = '',
  });
  final List<WgConfig> vpns;
  final List<ProxyEntry> proxies;
  final int vpn, proxy;
  final String bridges;

  WgConfig? get currentVpn => vpns.elementAtOrNull(vpn) ?? vpns.firstOrNull;
  ProxyEntry? get currentProxy => proxies.elementAtOrNull(proxy) ?? proxies.firstOrNull;

  AccessSecrets copy({
    List<WgConfig>? vpns,
    int? vpn,
    List<ProxyEntry>? proxies,
    int? proxy,
    String? bridges,
  }) => AccessSecrets(
    vpns: vpns ?? this.vpns,
    vpn: vpn ?? this.vpn,
    proxies: proxies ?? this.proxies,
    proxy: proxy ?? this.proxy,
    bridges: bridges ?? this.bridges,
  );

  String encode() => jsonEncode({
    'vpns': [for (final v in vpns) v.toJson()],
    'vpn': vpn,
    'proxies': [for (final p in proxies) p.toJson()],
    'proxy': proxy,
    'bridges': bridges,
  });

  static AccessSecrets decode(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    return AccessSecrets(
      vpns: [for (final v in j['vpns'] as List) WgConfig.fromJson(v as Map<String, dynamic>)],
      vpn: j['vpn'] as int,
      proxies: [for (final p in j['proxies'] as List) ProxyEntry.fromJson(p as Map<String, dynamic>)],
      proxy: j['proxy'] as int,
      bridges: '${j['bridges']}',
    );
  }
}
