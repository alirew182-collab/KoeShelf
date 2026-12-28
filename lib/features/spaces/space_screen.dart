import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../rooms/room_client.dart';
import '../rooms/rooms_screen.dart' show roomKinds;
import 'invite_sheet.dart';
import 'space.dart';
import 'spaces.dart';
import 'together_screen.dart';

String roleName(Role r) => switch (r) {
  Role.owner => tr('Владелец'),
  Role.admin => tr('Администратор'),
  Role.mod => tr('Модератор'),
  Role.member => tr('Участник'),
  Role.guest => tr('Гость'),
};

String roleHelp(Role r) => switch (r) {
  Role.owner => tr('Может всё.'),
  Role.admin => tr('Меняет сервер, назначает модераторов, делает всё, что они.'),
  Role.mod => tr('Приглашает, создаёт комнаты, исключает участников.'),
  Role.member => tr('Открывает комнаты и пишет в чат.'),
  Role.guest => tr('Заходит в комнаты, но не пишет.'),
};

(String, String) accessText(Access a) => switch (a) {
  Access.public => (tr('По постоянной ссылке'), tr('Войдёт любой, у кого есть ссылка сервера.')),
  Access.invite => (tr('По приглашениям'), tr('Войдут те, кому дали ссылку, пока она действует.')),
  Access.approve => (tr('С вашего разрешения'), tr('Каждого нового участника одобряете вы или модератор.')),
  Access.closed => (tr('Никого нового'), tr('Ссылки не действуют, участники остаются.')),
};

class SpaceScreen extends ConsumerWidget {
  const SpaceScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(spacesProvider), s = hub.byId(id), t = Theme.of(context), p = pagePadding(context);
    if (s == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.group_off_outlined,
          title: tr('Такого сервера здесь нет'),
          action: tr('К моим серверам'),
          onAction: () => context.go('/rooms'),
        ),
      );
    }
    if (!s.active) return _Waiting(s);
    final d = s.doc!, panel = s.panel, me = s.role;
    Future<bool> act(Map<String, Object?> m) async =>
        await guard(context, () async {
          await hub.act(s, m);
          if (!s.mine && context.mounted) toast(context, tr('Просьба отправлена владельцу.'));
          return true;
        }) ??
        false;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.name),
        actions: [
          if (can(me, 'edit'))
            IconButton(
              tooltip: tr('Настройки сервера'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push('/space/$id/settings'),
            ),
          if (!s.mine)
            PopupMenuButton<String>(
              tooltip: tr('Ещё'),
              onSelected: (_) => _leave(context, hub, s),
              itemBuilder: (_) => [PopupMenuItem(value: 'leave', child: Text(tr('Выйти с сервера')))],
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(p, 4, p, 40),
        children: [
          Row(
            children: [
              SpaceImage(s, size: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (d.about.isNotEmpty) Text(d.about, style: t.textTheme.bodyMedium),
                    Text(
                      s.online ? spaceLine(s) : tr('Нет связи. Приложение подключится само.'),
                      style: t.textTheme.bodySmall!.copyWith(color: s.online ? null : t.colorScheme.error),
                    ),
                    if (s.dirty) Text(tr('Изменения отправляются…'), style: t.textTheme.bodySmall),
                    if (s.waiting.isNotEmpty)
                      Text(
                        tr('Ждём устройство владельца: оно применит изменения, когда будет в сети.'),
                        style: t.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (s.mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                tr('Чтобы друзья вошли впервые, ваше приложение должно быть открыто.'),
                style: t.textTheme.bodySmall,
              ),
            ),
          if (can(me, 'invite') || d.link != null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: d.access == Access.closed
                    ? () => toast(
                        context,
                        tr('Сервер закрыт для новых участников. Это меняется в настройках сервера.'),
                      )
                    : () => showInvite(context, s),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(tr('Позвать друга')),
              ),
            ),
          if (panel != null && panel.pending.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(tr('Просятся на сервер'), style: t.textTheme.titleLarge),
            for (final w in panel.pending)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(w.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => act({'t': 'approve', 'pub': w.pub, 'ok': false}),
                      child: Text(tr('Отказать')),
                    ),
                    FilledButton(
                      onPressed: () => act({'t': 'approve', 'pub': w.pub, 'ok': true}),
                      child: Text(tr('Впустить')),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Text(tr('Комнаты'), style: t.textTheme.titleLarge)),
              if (can(me, 'room'))
                TextButton.icon(
                  onPressed: () => _editRoom(context, act, null),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tr('Добавить')),
                ),
            ],
          ),
          if (d.rooms.isEmpty) Text(tr('Комнат пока нет.')),
          for (final r in d.rooms) _RoomTile(s, r, act),
          const SizedBox(height: 24),
          Text(tr('Участники: {0} из {1}', [d.members.length, d.limit]), style: t.textTheme.titleLarge),
          if (!d.showMembers && !s.staff)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(tr('Владелец скрыл список участников.')),
            ),
          for (final m in d.members)
            if (d.showMembers || s.staff || m.pub == s.me) _MemberTile(s, m, act),
          if (panel != null) _Staff(s, panel, act),
        ],
      ),
    );
  }

  static Future<void> _leave(BuildContext context, SpacesHub hub, Space s) async {
    final ok = await confirm(
      context,
      tr('Выйти с сервера «{0}»?', [s.name]),
      tr('Чтобы вернуться, понадобится новое приглашение.'),
      action: tr('Выйти'),
    );
    if (!ok || !context.mounted) return;
    context.pop();
    await hub.forget(s);
  }
}

class _Waiting extends ConsumerWidget {
  const _Waiting(this.s);
  final Space s;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.read(spacesProvider), hold = {'asked', 'wait', 'ok'}.contains(s.status);
    final gone = s.doc?.gone ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              if (hold && !gone)
                const SizedBox(width: 38, height: 38, child: CircularProgressIndicator())
              else
                Icon(Icons.block_rounded, size: 44, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Text(
                      statusText(s).$1,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(statusText(s).$2, textAlign: TextAlign.center),
                  ],
                ),
              ),
              if (!s.online && !gone) ...[
                const SizedBox(height: 10),
                Text(tr('Нет связи. Приложение подключится само.')),
              ],
              const SizedBox(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if ({'expired', 'used', 'revoked'}.contains(s.status) && !gone)
                    FilledButton(
                      onPressed: () async {
                        final shared = await shareText(
                          tr('Пришли, пожалуйста, новую ссылку на сервер в KoeShelf.'),
                        );
                        if (!shared && context.mounted) {
                          toast(context, tr('Просьба скопирована. Отправьте её другу.'));
                        }
                      },
                      child: Text(tr('Попросить новую')),
                    ),
                  if (!hold && !gone)
                    OutlinedButton(
                      onPressed: () => joinByLink(context, ref),
                      child: Text(tr('Вставить новое приглашение')),
                    ),
                  OutlinedButton(
                    onPressed: () async {
                      context.pop();
                      await hub.forget(s);
                    },
                    child: Text(hold && !gone ? tr('Отозвать заявку') : tr('Убрать из списка')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

(String, String) statusText(Space s) => (s.doc?.gone ?? false)
    ? (tr('Сервера больше нет'), tr('Владелец удалил его.'))
    : switch (s.status) {
        'ok' => (tr('Вас приняли'), tr('Загружаю сервер…')),
        'asked' when !s.online => (
          tr('Нет связи с интернетом'),
          tr('Заявка отправится сама, когда связь появится. Приложение можно закрыть и открыть потом.'),
        ),
        'asked' => (
          tr('Заявка отправлена'),
          tr(
            'Владелец увидит её, когда откроет приложение. Ждать здесь не нужно: сервер появится в списке сам.',
          ),
        ),
        'wait' => (tr('Ждём решения'), tr('Владелец уже получил заявку.')),
        'refused' => (tr('Вас не приняли'), tr('Можно спросить владельца.')),
        'removed' => (tr('Вас нет среди участников'), tr('Чтобы вернуться, попросите новую ссылку.')),
        'banned' => (tr('Сюда больше нельзя'), tr('Владелец закрыл вам доступ.')),
        'expired' => (tr('Ссылка больше не работает'), tr('Её срок вышел. Попросите новую.')),
        'revoked' => (tr('Ссылка больше не работает'), tr('Её отменили. Попросите новую.')),
        'used' => (tr('По этой ссылке уже вошли все'), tr('Попросите новую.')),
        'full' => (tr('На сервере нет мест'), tr('Владелец может их добавить.')),
        'closed' => (tr('Сервер закрыт'), tr('Новых участников сейчас не принимают.')),
        _ => (tr('Не получилось войти'), answerText(s.status)),
      };

typedef _Act = Future<bool> Function(Map<String, Object?> m);

class _RoomTile extends ConsumerWidget {
  const _RoomTile(this.s, this.r, this.act);
  final Space s;
  final SpaceRoom r;
  final _Act act;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider), live = s.liveIn(r.id), t = Theme.of(context);
    final here = room.space == s && room.spaceRoom?.id == r.id && room.inside;
    final start = canStart(s.role, s.doc!);
    // При крупном тексте кнопки уходят под название: рядом им тесно.
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    final state = Text(
      live == null
          ? '${roomKinds[r.kind]} · ${tr('сейчас никого')}'
          : [
              tr('сейчас: {0}', [live.people]),
              if (live.title.isNotEmpty) live.title,
            ].join(' · '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: live == null ? null : t.colorScheme.primary),
    );
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton.tonal(
          onPressed: room.connecting || live == null && !start && !here
              ? null
              : () => here
                    ? context.push('/room')
                    : guard(context, () async {
                        await room.enter(s, r);
                        if (context.mounted) await context.push('/room');
                      }),
          child: Text(
            here
                ? tr('Вернуться')
                : live == null
                ? tr('Открыть')
                : tr('Зайти'),
          ),
        ),
        if (can(s.role, 'room'))
          PopupMenuButton<String>(
            tooltip: tr('Комната'),
            onSelected: (v) async {
              if (v == 'invite') return showInvite(context, s, room: r.id);
              if (v == 'edit') return _editRoom(context, act, r);
              final ok = await confirm(
                context,
                tr('Удалить комнату «{0}»?', [r.title]),
                tr('Сервер и участники останутся.'),
                action: tr('Удалить'),
              );
              if (ok) await act({'t': 'roomdel', 'id': r.id});
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'invite', child: Text(tr('Пригласить в эту комнату'))),
              PopupMenuItem(value: 'edit', child: Text(tr('Изменить'))),
              PopupMenuItem(value: 'delete', child: Text(tr('Удалить'))),
            ],
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          leading: Icon(switch (r.kind) {
            'read' => Icons.menu_book_rounded,
            'watch' => Icons.live_tv_rounded,
            'listen' => Icons.headphones_rounded,
            _ => Icons.forum_outlined,
          }),
          title: Text(r.title),
          subtitle: big
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [state, const SizedBox(height: 6), buttons],
                )
              : state,
          trailing: big ? null : buttons,
        ),
      ),
    );
  }
}

Future<void> _editRoom(BuildContext context, _Act act, SpaceRoom? r) async {
  final title = TextEditingController(text: r?.title);
  var kind = r?.kind ?? 'read', limit = (r?.limit ?? 8).toDouble(), chat = r?.chat ?? true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(r == null ? tr('Новая комната') : tr('Комната')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  autofocus: r == null,
                  maxLength: 60,
                  decoration: InputDecoration(labelText: tr('Название'), counterText: ''),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in roomKinds.entries)
                      ChoiceChip(
                        label: Text(k.value),
                        selected: kind == k.key,
                        onSelected: (_) => set(() => kind = k.key),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(tr('Мест: {0}', [limit.round()])),
                Slider(
                  min: 2,
                  max: 20,
                  divisions: 18,
                  value: limit,
                  label: '${limit.round()}',
                  onChanged: (v) => set(() => limit = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Чат')),
                  value: chat,
                  onChanged: (v) => set(() => chat = v),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Отмена'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Сохранить'))),
        ],
      ),
    ),
  );
  final name = clip(title.text, 60, roomKinds[kind]!);
  WidgetsBinding.instance.addPostFrameCallback((_) => title.dispose());
  if (ok == true) {
    await act({'t': 'room', 'id': ?r?.id, 'title': name, 'k': kind, 'l': limit.round(), 'c': chat});
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile(this.s, this.m, this.act);
  final Space s;
  final SpaceMember m;
  final _Act act;

  Future<void> _do(BuildContext context, String v) async {
    if (v == 'role') {
      final r = await showDialog<Role>(
        context: context,
        builder: (c) => SimpleDialog(
          title: Text(m.name),
          children: [
            for (final r in Role.values.reversed)
              if (can(s.role, 'role', target: m.role, grant: r))
                ListTile(
                  title: Text(roleName(r)),
                  subtitle: Text(roleHelp(r)),
                  trailing: r == m.role ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop(c, r),
                ),
          ],
        ),
      );
      if (r != null && r != m.role) await act({'t': 'role', 'pub': m.pub, 'role': r.name});
      return;
    }
    final ban = v == 'ban';
    final ok = await confirm(
      context,
      ban ? tr('Заблокировать {0}?', [m.name]) : tr('Исключить {0}?', [m.name]),
      ban
          ? tr(
              'Участник не войдёт даже по новой ссылке. Но человек может прийти с другого устройства: для надёжности включите вход с вашего разрешения.',
            )
          : tr(
              'Участник выйдет сразу, а ссылка, по которой он пришёл, перестанет работать. По новой он сможет вернуться.',
            ),
      action: ban ? tr('Заблокировать') : tr('Исключить'),
    );
    if (ok) await act({'t': v, 'pub': m.pub});
  }

  @override
  Widget build(BuildContext context) {
    final roles = Role.values.any((r) => can(s.role, 'role', target: m.role, grant: r));
    final kick = can(s.role, 'kick', target: m.role);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(switch (m.role) {
        Role.owner => Icons.star_rounded,
        Role.admin || Role.mod => Icons.shield_outlined,
        _ => Icons.person_outline_rounded,
      }),
      title: Text(m.pub == s.me ? tr('{0} (вы)', [m.name]) : m.name),
      subtitle: Text(roleName(m.role)),
      trailing: m.pub == s.me || !roles && !kick
          ? null
          : PopupMenuButton<String>(
              tooltip: tr('Действия с участником'),
              onSelected: (v) => _do(context, v),
              itemBuilder: (_) => [
                if (roles) PopupMenuItem(value: 'role', child: Text(tr('Изменить роль'))),
                if (kick) PopupMenuItem(value: 'kick', child: Text(tr('Исключить'))),
                if (kick) PopupMenuItem(value: 'ban', child: Text(tr('Заблокировать'))),
              ],
            ),
    );
  }
}

/// Для владельца и модераторов: ссылки, запреты, журнал.
class _Staff extends StatelessWidget {
  const _Staff(this.s, this.d, this.act);
  final Space s;
  final OwnerDesk d;
  final _Act act;

  static String what(String w, String whom) => switch (w) {
    'join' => tr('вошёл по ссылке'),
    'leave' => tr('вышел'),
    'edit' => tr('изменил настройки'),
    'room' => tr('сохранил комнату «{0}»', [whom]),
    'roomdel' => tr('удалил комнату «{0}»', [whom]),
    'invite' => tr('создал приглашение'),
    'uninvite' => tr('отозвал приглашение'),
    'approve' => tr('впустил: {0}', [whom]),
    'refuse' => tr('отказал: {0}', [whom]),
    'kick' => tr('исключил: {0}', [whom]),
    'ban' => tr('заблокировал: {0}', [whom]),
    'unban' => tr('разблокировал: {0}', [whom]),
    _ when w.startsWith('role:') => tr('роль «{1}»: {0}', [
      whom,
      roleName(Role.values.where((r) => r.name == w.substring(5)).firstOrNull ?? Role.guest),
    ]),
    _ => w,
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Column(
        children: [
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Приглашения: {0}', [d.invites.length])),
            children: [
              if (d.invites.isEmpty) ListTile(title: Text(tr('Действующих ссылок нет.'))),
              for (final i in d.invites)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    i.uses == null ? tr('Вошли: {0}', [i.used]) : tr('Вошли: {0} из {1}', [i.used, i.uses]),
                  ),
                  subtitle: Text(
                    [
                      i.until == null
                          ? tr('без срока')
                          : tr('до {0}', [formatDate(DateTime.fromMillisecondsSinceEpoch(i.until!))]),
                      if (i.role == Role.guest) tr('гость'),
                      if (i.by.isNotEmpty) i.by,
                    ].join(' · '),
                  ),
                  trailing: TextButton(
                    onPressed: () => act({'t': 'uninvite', 's': i.secret}),
                    child: Text(tr('Отозвать')),
                  ),
                ),
            ],
          ),
          if (d.banned.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr('Заблокированы: {0}', [d.banned.length])),
              children: [
                for (final b in d.banned.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(b.value),
                    trailing: can(s.role, 'unban')
                        ? TextButton(
                            onPressed: () => act({'t': 'unban', 'pub': b.key}),
                            child: Text(tr('Разблокировать')),
                          )
                        : null,
                  ),
              ],
            ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Что происходило')),
            children: [
              for (final l in d.log.reversed.take(40))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text('${l.who}: ${what(l.what, l.whom)}'),
                  subtitle: Text(formatDate(DateTime.fromMillisecondsSinceEpoch(l.at))),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Уменьшает картинку до 96 точек: она едет в каждом обновлении сервера.
Future<Uint8List> smallPng(Uint8List bytes) async {
  // Середина картинки без искажений: короткая сторона — 96 точек, лишнее обрезается.
  final c = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (w, h) =>
        w > h ? const ui.TargetImageSize(height: 96) : const ui.TargetImageSize(width: 96),
  );
  final f = await c.getNextFrame();
  final to = const Rect.fromLTWH(0, 0, 96, 96), r = ui.PictureRecorder();
  final from = Rect.fromCenter(center: Offset(f.image.width / 2, f.image.height / 2), width: 96, height: 96);
  Canvas(r).drawImageRect(f.image, from, to, Paint());
  final cut = await r.endRecording().toImage(96, 96);
  final d = await cut.toByteData(format: ui.ImageByteFormat.png);
  cut.dispose();
  f.image.dispose();
  c.dispose();
  return d!.buffer.asUint8List();
}

class SpaceSettingsScreen extends ConsumerStatefulWidget {
  const SpaceSettingsScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<SpaceSettingsScreen> createState() => _SpaceSettingsState();
}

class _SpaceSettingsState extends ConsumerState<SpaceSettingsScreen> {
  late final Space? s = ref.read(spacesProvider).byId(widget.id);
  late final TextEditingController name, about;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: s?.doc?.name);
    about = TextEditingController(text: s?.doc?.about);
  }

  @override
  void dispose() {
    name.dispose();
    about.dispose();
    super.dispose();
  }

  Future<void> _set(Map<String, Object?> m, {String? done}) => guard(context, () async {
    await ref.read(spacesProvider).act(s!, {'t': 'edit', ...m});
    if (mounted && (done != null || !s!.mine)) toast(context, done ?? tr('Просьба отправлена владельцу.'));
  });

  Future<void> _export() async {
    final pass = await askText(
      context,
      tr('Пароль для файла'),
      hint: tr('Не короче 8 знаков'),
      help: tr('Без пароля файл не открыть. Запомните его: восстановить нельзя.'),
      action: tr('Дальше'),
    );
    if (pass == null || !mounted) return;
    await guard(context, () async {
      if (pass.length < 8) throw AppError(tr('Пароль слишком короткий.'));
      final text = await ref.read(spacesProvider).exportServer(s!, pass);
      final path = await FilePicker.saveFile(
        fileName: 'KoeShelf server.json',
        bytes: Uint8List.fromList(text.codeUnits),
        mimeType: 'application/json',
      );
      if (path == null) return;
      if (Platform.isWindows) await File(path.toFilePath()).writeAsString(text);
      if (mounted) {
        toast(
          context,
          tr('Сохранено. Пользуйтесь сервером только на одном устройстве сразу, иначе изменения потеряются.'),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(spacesProvider);
    final d = s?.doc, t = Theme.of(context), p = pagePadding(context);
    if (s == null || d == null || !can(s!.role, 'edit')) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(answerText('denied'))),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr('Настройки сервера'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(p, 8, p, 40),
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SpaceImage(s!, size: 64),
              OutlinedButton(
                onPressed: () => guard(context, () async {
                  final f = await FilePicker.pickFile(type: FileType.image);
                  if (f == null) return;
                  final b = await smallPng(await f.xFile.readAsBytes());
                  await _set({'image': base64Encode(b)});
                }),
                child: Text(tr('Выбрать картинку')),
              ),
              if (d.image != null)
                TextButton(onPressed: () => _set({'image': null}), child: Text(tr('Убрать'))),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            maxLength: 60,
            decoration: InputDecoration(labelText: tr('Название'), counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: about,
            maxLength: 500,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: tr('О чём этот сервер'), counterText: ''),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () => _set({
                'name': clip(name.text, 60, d.name),
                'about': clip(about.text, 500),
              }, done: tr('Сохранено')),
              child: Text(tr('Сохранить')),
            ),
          ),
          const SizedBox(height: 26),
          Text(tr('Кто может войти'), style: t.textTheme.titleLarge),
          RadioGroup<Access>(
            groupValue: d.access,
            onChanged: (v) => _set({'access': v!.name}),
            child: Column(
              children: [
                for (final a in Access.values)
                  RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    value: a,
                    title: Text(accessText(a).$1),
                    subtitle: Text(accessText(a).$2),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(tr('Сколько участников: {0}', [d.limit])),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [5, 10, maxSpaceMembers])
                ChoiceChip(
                  label: Text('$n'),
                  selected: d.limit == n,
                  onSelected: n < d.members.length ? null : (_) => _set({'limit': n}),
                ),
            ],
          ),
          for (final (k, v, title, sub) in [
            ('chat', d.chat, tr('Чат в комнатах'), tr('Сообщения не сохраняются.')),
            (
              'show',
              d.showMembers,
              tr('Показывать всем список участников'),
              tr('Владелец и модераторы видят его всегда.'),
            ),
            ('open', d.membersOpen, tr('Комнаты открывает любой участник'), tr('Иначе — только модераторы.')),
          ])
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(title),
              subtitle: Text(sub),
              value: v,
              onChanged: (x) => _set({k: x}),
            ),
          const SizedBox(height: 20),
          Text(tr('Как это устроено'), style: t.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            tr(
              'Сервер живёт на вашем устройстве и ничего не стоит. Сообщения идут через открытые бесплатные узлы интернета: они видят адреса подключений и время, но не названия, имена и чат. Узлы работают без гарантий, поэтому приложение подключается сразу к нескольким. Новых участников и изменения принимает ваше устройство, когда приложение открыто.',
            ),
          ),
          Text(
            tr('Подключено узлов: {0} из {1}', [s!.pool?.connected ?? 0, s!.relays.length]),
            style: t.textTheme.bodySmall,
          ),
          if (s!.mine) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _export,
              icon: const Icon(Icons.phonelink_rounded),
              label: Text(tr('Перенести на другое устройство')),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: t.colorScheme.error),
              onPressed: () async {
                final ok = await confirm(
                  context,
                  tr('Удалить сервер «{0}» для всех?', [d.name]),
                  tr('Участники, комнаты и приглашения исчезнут. Вернуть их нельзя.'),
                  action: tr('Удалить сервер'),
                );
                if (!ok || !context.mounted) return;
                final hub = ref.read(spacesProvider), go = GoRouter.of(context);
                await guard(context, () => hub.act(s!, {'t': 'delete'}));
                go.go('/rooms');
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(tr('Удалить сервер')),
            ),
          ],
        ],
      ),
    );
  }
}
