import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'nostr.dart';

/// Правила сервера: роли, права, приглашения. Без сети и экранов, поэтому проверяются тестами целиком.

enum Role { guest, member, mod, admin, owner }

enum Access { public, invite, approve, closed }

/// Больше не проверялось нагрузкой.
const maxSpaceMembers = 20, maxSpaceRooms = 20, maxInvites = 30;

T _pick<T extends Enum>(List<T> all, Object? name, T other) =>
    all.where((v) => v.name == name).firstOrNull ?? other;

String clip(Object? v, int max, [String other = '']) {
  if (v is! String) return other;
  // Управляющие и меняющие направление знаки позволяют подделать чужое имя.
  final s = v
      .replaceAll(RegExp('[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return s.isEmpty ? other : String.fromCharCodes(s.runes.take(max));
}

int _int(Object? v, int min_, int max_, int other) => v is int ? v.clamp(min_, max_) : other;

class SpaceMember {
  const SpaceMember(this.pub, this.name, this.role);
  final String pub, name;
  final Role role;
  Map<String, Object?> toJson() => {'p': pub, 'n': name, 'r': role.name};
  static SpaceMember? parse(Object? j) => j is Map && isHex(j['p'], 32)
      ? SpaceMember(j['p'] as String, clip(j['n'], 30), _pick(Role.values, j['r'], Role.guest))
      : null;
}

class SpaceRoom {
  const SpaceRoom(this.id, this.title, this.kind, this.limit, this.chat);
  final String id, title, kind;
  final int limit;
  final bool chat;
  static const kinds = ['read', 'watch', 'listen', 'talk'];
  Map<String, Object?> toJson() => {'id': id, 't': title, 'k': kind, 'l': limit, 'c': chat};
  static SpaceRoom? parse(Object? j) => j is Map && isHex(j['id'], 8)
      ? SpaceRoom(
          j['id'] as String,
          clip(j['t'], 60, '—'),
          kinds.contains(j['k']) ? j['k'] as String : 'talk',
          _int(j['l'], 2, 20, 8),
          j['c'] == true,
        )
      : null;
}

class SpaceInvite {
  SpaceInvite(this.secret, {this.until, this.uses, this.used = 0, this.role = Role.member, this.by = ''});
  final String secret, by;
  final int? until, uses;
  final Role role;
  int used;
  Map<String, Object?> toJson() => {'s': secret, 'u': until, 'm': uses, 'n': used, 'r': role.name, 'b': by};
  static SpaceInvite? parse(Object? j) => j is Map && isHex(j['s'], 16)
      ? SpaceInvite(
          j['s'] as String,
          until: j['u'] is int ? j['u'] as int : null,
          uses: j['m'] is int ? _int(j['m'], 1, 1000, 1) : null,
          used: _int(j['n'], 0, 100000, 0),
          // Управлять сервером по ссылке нельзя: только гость или участник.
          role: j['r'] == 'guest' ? Role.guest : Role.member,
          by: clip(j['b'], 30),
        )
      : null;
}

/// То, что видят все участники.
class SpaceDoc {
  const SpaceDoc({
    this.rev = 0,
    required this.name,
    this.about = '',
    this.lang = 'ru',
    this.image,
    this.access = Access.invite,
    this.limit = 20,
    this.chat = true,
    this.showMembers = true,
    this.membersOpen = true,
    this.gone = false,
    this.link,
    this.members = const [],
    this.rooms = const [],
  });
  final int rev, limit;
  final String name, about, lang;
  final Uint8List? image;
  final Access access;

  /// [membersOpen] — комнату может открыть любой участник, а не только модераторы.
  final bool chat, showMembers, membersOpen, gone;

  /// Секрет постоянной ссылки: есть только у публичного сервера.
  final String? link;
  final List<SpaceMember> members;
  final List<SpaceRoom> rooms;

  SpaceMember? member(String pub) => members.where((m) => m.pub == pub).firstOrNull;

  Map<String, Object?> toJson({bool names = true}) => {
    'rev': rev,
    'name': name,
    'about': about,
    'lang': lang,
    'image': image == null ? null : base64Encode(image!),
    'access': access.name,
    'limit': limit,
    'chat': chat,
    'show': showMembers,
    'open': membersOpen,
    'gone': gone,
    'link': link,
    'members': [
      for (final m in members) {...m.toJson(), if (!names && m.role.index < Role.mod.index) 'n': ''}, //
    ],
    'rooms': [for (final r in rooms) r.toJson()],
  };

  static SpaceDoc? parse(Object? j) {
    if (j is! Map || j['rev'] is! int) return null;
    return SpaceDoc(
      rev: j['rev'] as int,
      name: clip(j['name'], 60, '—'),
      about: clip(j['about'], 500),
      lang: clip(j['lang'], 10, 'ru'),
      image: safeImage(j['image']),
      access: _pick(Access.values, j['access'], Access.closed),
      limit: _int(j['limit'], 2, maxSpaceMembers, 20),
      chat: j['chat'] == true,
      showMembers: j['show'] == true,
      membersOpen: j['open'] == true,
      gone: j['gone'] == true,
      link: isHex(j['link'], 16) ? j['link'] as String : null,
      members: [
        if (j['members'] case final List<Object?> l)
          for (final m in l.take(maxSpaceMembers + 1)) ?SpaceMember.parse(m),
      ],
      rooms: [
        if (j['rooms'] case final List<Object?> l)
          for (final r in l.take(maxSpaceRooms)) ?SpaceRoom.parse(r),
      ],
    );
  }

  SpaceDoc copy(Map<String, Object?> change) => parse({...toJson(), ...change})!;
}

/// Картинка сервера приходит от чужого человека: только маленький PNG с честными размерами.
Uint8List? safeImage(Object? v) {
  if (v is! String || v.length > 60000) return null;
  try {
    final b = base64Decode(v), d = ByteData.sublistView(b);
    if (b.length < 33 || d.getUint32(0) != 0x89504e47 || d.getUint32(12) != 0x49484452) return null;
    return d.getUint32(16) <= 128 && d.getUint32(20) <= 128 ? b : null;
  } catch (_) {
    return null;
  }
}

/// Единственное место, где решается, кому что можно. Чего здесь нет — запрещено.
bool can(Role who, String action, {Role? target, Role? grant}) {
  final above = target == null || who.index > target.index;
  return switch (action) {
    'delete' => who == Role.owner,
    'edit' || 'unban' => who.index >= Role.admin.index,
    'role' =>
      who.index >= Role.admin.index &&
          above &&
          grant != null &&
          grant.index < who.index &&
          grant != Role.owner,
    'room' || 'roomdel' || 'invite' || 'uninvite' || 'approve' => who.index >= Role.mod.index,
    'kick' || 'ban' => who.index >= Role.mod.index && above && target != null,
    'chat' => who.index >= Role.member.index,
    'join' || 'name' || 'leave' || 'hello' => true,
    _ => false,
  };
}

bool canStart(Role who, SpaceDoc d) => who.index >= (d.membersOpen ? Role.member : Role.mod).index;

class SpaceWaiting {
  const SpaceWaiting(this.pub, this.name, this.role);
  final String pub, name;
  final Role role;
}

/// Стол владельца: его устройство одно решает, кто участник и что изменилось.
class OwnerDesk {
  OwnerDesk(this.owner, this.doc, {List<int>? key, this.epoch = 1}) : key = key ?? randomBytes(32);
  final String owner;
  SpaceDoc doc;
  List<int> key;
  int epoch;
  final invites = <SpaceInvite>[];
  final pending = <SpaceWaiting>[];
  final banned = <String, String>{};

  /// Кто по какому приглашению пришёл: вместе с человеком отключается и его ссылка.
  final came = <String, String>{};
  final log = <({int at, String who, String what, String whom})>[];

  /// Ключ сменился: каждому участнику нужен новый.
  bool rekeyed = false;

  static OwnerDesk create(String owner, String ownerName, SpaceDoc d) {
    final desk = OwnerDesk(
      owner,
      d.copy({
        'rev': 1,
        'members': [SpaceMember(owner, clip(ownerName, 30, '—'), Role.owner).toJson()],
        'link': d.access == Access.public ? randomHex(16) : null,
      }),
    );
    return desk;
  }

  void _set(Map<String, Object?> change) => doc = doc.copy({...change, 'rev': doc.rev + 1});
  void _members(Iterable<SpaceMember> l) => _set({
    'members': [for (final m in l) m.toJson()],
  });

  void _note(String who, String what, [String whom = '']) {
    log.add((at: DateTime.now().millisecondsSinceEpoch, who: who, what: what, whom: whom));
    if (log.length > 100) log.removeAt(0);
  }

  /// Исключённый не должен вернуться по той же ссылке. Модератор видел все ссылки, поэтому меняются все.
  void _cutLinks(SpaceMember m) {
    final s = came[m.pub];
    // Неизвестно, по какой ссылке пришёл, — отключаются тоже все.
    if (m.role.index >= Role.mod.index || s == null) {
      invites.clear();
    } else {
      invites.removeWhere((x) => x.secret == s);
    }
    if (doc.link != null) _set({'link': randomHex(16)});
  }

  /// Второй «Хозяин» выдал бы себя за настоящего.
  String _name(String pub, Object? v) {
    final n = clip(v, 30, '—');
    bool taken(String x) => doc.members.any((m) => m.pub != pub && m.name.toLowerCase() == x.toLowerCase());
    if (!taken(n)) return n;
    for (var i = 2; ; i++) {
      final x = '${clip(n, 26)} $i';
      if (!taken(x)) return x;
    }
  }

  void _remove(String pub) {
    came.remove(pub);
    _members(doc.members.where((m) => m.pub != pub));
    // Ушедший помнит старый ключ. С новым он ничего больше не прочитает.
    key = randomBytes(32);
    epoch++;
    rekeyed = true;
  }

  /// Команда участника или самого владельца. Ответ: `ok`, `wait` или причина отказа.
  String command(String pub, Map<String, dynamic> m, {DateTime? now}) {
    final t = m['t'];
    if (t is! String) return 'format';
    if (doc.gone) return 'gone';
    final me = doc.member(pub);
    if (t == 'join') return _join(pub, m, now ?? DateTime.now());
    if (t == 'leave' && pending.any((x) => x.pub == pub)) {
      pending.removeWhere((x) => x.pub == pub);
      came.remove(pub);
      return 'ok';
    }
    if (me == null) return 'denied';
    final target = isHex(m['pub'], 32) ? doc.member(m['pub'] as String) : null;
    final grant = m['role'] is String ? Role.values.where((r) => r.name == m['role']).firstOrNull : null;
    if (!can(me.role, t, target: target?.role, grant: grant)) return 'denied';
    switch (t) {
      case 'hello':
        break;
      case 'name':
        final n = clip(m['name'], 30);
        if (n.isEmpty) return 'format';
        _members([for (final x in doc.members) x.pub == pub ? SpaceMember(pub, _name(pub, n), x.role) : x]);
      case 'leave':
        if (me.role == Role.owner) return 'denied';
        _remove(pub);
        _note(me.name, 'leave');
      case 'edit':
        final c = <String, Object?>{
          for (final k in const ['name', 'about', 'lang', 'image', 'access', 'limit', 'chat', 'show', 'open'])
            if (m.containsKey(k)) k: m[k],
        };
        if (m.containsKey('name') && clip(m['name'], 60).isEmpty) return 'format';
        if (m['access'] != null && !Access.values.any((a) => a.name == m['access'])) return 'format';
        // Мест не меньше, чем уже участников: никто не выпадает сам собой.
        if (c['limit'] case final int l) c['limit'] = max(l, doc.members.length);
        final open = (m['access'] ?? doc.access.name) == 'public';
        c['link'] = open ? doc.link ?? randomHex(16) : null;
        _set(c);
        _note(me.name, 'edit');
      case 'room':
        final old = doc.rooms.where((r) => r.id == m['id']).firstOrNull;
        if (old == null && doc.rooms.length >= maxSpaceRooms) return 'full';
        // В команде `t` — её вид, поэтому название комнаты приходит отдельным полем.
        final r = SpaceRoom.parse({
          ...?old?.toJson(),
          ...m,
          't': m['title'] ?? old?.title,
          'id': old?.id ?? randomHex(8),
        })!;
        _set({
          'rooms': [for (final x in doc.rooms) (x.id == r.id ? r : x).toJson(), if (old == null) r.toJson()],
        });
        _note(me.name, 'room', r.title);
      case 'roomdel':
        final old = doc.rooms.where((r) => r.id == m['id']).firstOrNull;
        if (old == null) return 'format';
        _set({
          'rooms': [
            for (final r in doc.rooms)
              if (r != old) r.toJson(),
          ],
        });
        _note(me.name, 'roomdel', old.title);
      case 'invite':
        final i = SpaceInvite.parse({'s': m['s'], 'u': m['u'], 'm': m['m'], 'r': m['r'], 'b': me.name});
        if (i == null || invites.any((x) => x.secret == i.secret)) return 'format';
        invites.removeWhere((x) => _why(x, now ?? DateTime.now()) != null);
        if (invites.length >= maxInvites) return 'full';
        invites.add(i);
        _note(me.name, 'invite');
      case 'uninvite':
        if (m['s'] == doc.link) {
          _set({'link': randomHex(16)});
        } else {
          invites.removeWhere((x) => x.secret == m['s']);
        }
        _note(me.name, 'uninvite');
      case 'approve':
        final w = pending.where((x) => x.pub == m['pub']).firstOrNull;
        if (w == null) return 'format';
        if (m['ok'] == true && doc.members.length >= doc.limit) return 'full';
        pending.remove(w);
        if (m['ok'] == true) _members([...doc.members, SpaceMember(w.pub, w.name, w.role)]);
        _note(me.name, m['ok'] == true ? 'approve' : 'refuse', w.name);
      case 'kick' || 'ban':
        if (t == 'ban') banned[target!.pub] = target.name;
        _cutLinks(target!);
        _remove(target.pub);
        _note(me.name, t, target.name);
      case 'unban':
        final n = banned.remove(m['pub']);
        if (n == null) return 'format';
        _note(me.name, 'unban', n);
      case 'role':
        if (target == null) return 'format';
        // Бывший модератор помнит все ссылки.
        if (target.role.index >= Role.mod.index && grant!.index < Role.mod.index) _cutLinks(target);
        _members([for (final x in doc.members) x.pub == target.pub ? SpaceMember(x.pub, x.name, grant!) : x]);
        _note(me.name, 'role:${grant!.name}', target.name);
      case 'delete':
        _set({'gone': true, 'rooms': const <Object?>[], 'link': null});
        invites.clear();
        pending.clear();
    }
    return 'ok';
  }

  static String? _why(SpaceInvite i, DateTime now) => i.until != null && now.millisecondsSinceEpoch > i.until!
      ? 'expired'
      : i.uses != null && i.used >= i.uses!
      ? 'used'
      : null;

  String _join(String pub, Map<String, dynamic> m, DateTime now) {
    if (doc.member(pub) != null) return 'ok';
    if (banned.containsKey(pub)) return 'banned';
    if (doc.access == Access.closed) return 'closed';
    final s = m['s'];
    if (!isHex(s, 16)) return 'revoked';
    final forAll = doc.access == Access.public && s == doc.link;
    final i = invites.where((x) => x.secret == s).firstOrNull;
    if (!forAll && i == null) return 'revoked';
    if (i != null) {
      final why = _why(i, now);
      if (why != null) return why;
    }
    final name = _name(pub, m['name']), role = i?.role ?? Role.member;
    if (pending.any((x) => x.pub == pub)) return 'wait';
    if (doc.members.length >= doc.limit) return 'full';
    if (doc.access == Access.approve) {
      if (pending.length >= 50) return 'full';
      i?.used++;
      if (i?.secret ?? doc.link case final from?) came[pub] = from;
      pending.add(SpaceWaiting(pub, name, role));
      return 'wait';
    }
    i?.used++;
    if (i?.secret ?? doc.link case final from?) came[pub] = from;
    _members([...doc.members, SpaceMember(pub, name, role)]);
    _note(name, 'join');
    return 'ok';
  }

  /// Для владельца и модераторов: то, чего не видят остальные.
  Map<String, Object?> staffJson() => {
    'names': {for (final m in doc.members) m.pub: m.name},
    'invites': [for (final i in invites) i.toJson()],
    'pending': [
      for (final w in pending) {'p': w.pub, 'n': w.name, 'r': w.role.name},
    ],
    'banned': banned,
    'came': came,
    'log': [
      for (final l in log.skip(max(0, log.length - 40))) [l.at, l.who, l.what, l.whom],
    ],
  };

  void readStaff(Map<String, dynamic> j) {
    invites
      ..clear()
      ..addAll([for (final i in j['invites'] as List? ?? const []) ?SpaceInvite.parse(i)]);
    pending
      ..clear()
      ..addAll([
        for (final w in j['pending'] as List? ?? const [])
          if (SpaceMember.parse(w) case final m?) SpaceWaiting(m.pub, m.name, m.role),
      ]);
    banned
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in (j['banned'] as Map? ?? const {}).entries)
          if (isHex(key, 32)) key as String: clip(value, 30),
      });
    came
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in (j['came'] as Map? ?? const {}).entries)
          if (isHex(key, 32) && isHex(value, 16)) key as String: value as String,
      });
    log
      ..clear()
      ..addAll([
        for (final l in j['log'] as List? ?? const [])
          if (l case [final int at, final String who, final String what, final String whom])
            (at: at, who: clip(who, 30), what: clip(what, 20), whom: clip(whom, 60)),
      ]);
  }

  /// После смены имён в общем документе модераторам нужны настоящие.
  static SpaceDoc withNames(SpaceDoc d, Object? names) => names is! Map
      ? d
      : d.copy({
          'members': [
            for (final m in d.members) {...m.toJson(), if (names[m.pub] is String) 'n': names[m.pub]},
          ],
        });
}

/// Ссылка-приглашение: ретрансляторы, открытый ключ сервера и случайный секрет.
/// Ключа к переписке в ней нет: его присылает владелец после приёма.
class SpaceLink {
  const SpaceLink(this.space, this.secret, this.relays, {this.room});
  final String space, secret;
  final List<String> relays;
  final String? room;

  static const scheme = 'koeshelf://join#';

  @override
  String toString() {
    final b = BytesBuilder()
      ..addByte(1)
      ..add(fromHex(space))
      ..add(fromHex(secret))
      ..add(room == null ? Uint8List(8) : fromHex(room!))
      ..add(utf8.encode([for (final r in relays) r.replaceFirst('wss://', '')].join(' ')));
    return '$scheme${base64Url.encode(b.takeBytes()).replaceAll('=', '')}';
  }

  /// Понимает ссылку среди другого текста: люди пересылают её вместе с сообщением.
  static SpaceLink? parse(String text) {
    final m = RegExp(r'join/?#([A-Za-z0-9_-]{76,700})').firstMatch(text);
    if (m == null) return null;
    try {
      final b = base64Url.decode(base64Url.normalize(m[1]!));
      if (b[0] != 1 || b.length < 58) return null;
      final relays = [
        for (final r in utf8.decode(b.sublist(57)).split(' ').take(6)) r.contains('://') ? r : 'wss://$r',
      ].where(RelayPool.allowed).toList();
      final room = toHex(b.sublist(49, 57));
      return relays.isEmpty
          ? null
          : SpaceLink(
              toHex(b.sublist(1, 33)),
              toHex(b.sublist(33, 49)),
              relays,
              room: room == '0' * 16 ? null : room,
            );
    } catch (_) {
      return null;
    }
  }
}
