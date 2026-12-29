import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../shared/widgets.dart';
import '../rooms/room_client.dart';
import '../rooms/rooms_screen.dart';
import 'invite_sheet.dart';
import 'space.dart';
import 'spaces.dart';

/// «Вместе»: мои серверы и вход по приглашению.
class TogetherScreen extends ConsumerWidget {
  const TogetherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(spacesProvider), r = ref.watch(roomProvider);
    final p = pagePadding(context), t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Вместе'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(p, 4, p, 32),
        children: [
          Text(tr('Читайте, смотрите и слушайте с друзьями из любой страны.'), style: t.textTheme.bodyLarge),
          const SizedBox(height: 16),
          if (r.inside) ...[
            Card(
              color: t.colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.groups_rounded),
                title: Text(tr('Вы в комнате «{0}»', [r.title])),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/room'),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => createSpace(context, ref),
                icon: const Icon(Icons.add_rounded),
                label: Text(tr('Создать сервер')),
              ),
              OutlinedButton.icon(
                onPressed: () => joinByLink(context, ref),
                icon: const Icon(Icons.link_rounded),
                label: Text(tr('Войти по ссылке')),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(tr('Мои серверы'), style: t.textTheme.titleLarge),
          const SizedBox(height: 10),
          if (hub.spaces.isEmpty)
            Text(
              tr(
                'Пока пусто. Сервер — ваше место для друзей: в нём есть комнаты, и он не исчезает, когда вы уходите.',
              ),
              style: t.textTheme.bodyMedium,
            ),
          for (final s in hub.spaces)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: SpaceImage(s),
                  title: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(spaceLine(s)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/space/${s.id}'),
                ),
              ),
            ),
          const SizedBox(height: 22),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.home_outlined),
            title: Text(tr('Комната без интернета')),
            subtitle: Text(tr('Для тех, кто рядом, в одной сети Wi-Fi.')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/rooms/local'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.drive_file_move_outline),
            title: Text(tr('Перенести свой сервер сюда')),
            subtitle: Text(tr('Из файла, который вы сохранили на другом устройстве.')),
            onTap: () => _import(context, ref),
          ),
        ],
      ),
    );
  }
}

Future<void> _import(BuildContext context, WidgetRef ref) => guard(context, () async {
  final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
  if (f == null || !context.mounted) return;
  final text = utf8.decode(await f.xFile.readAsBytes(), allowMalformed: true);
  if (!context.mounted) return;
  final pass = await askText(
    context,
    tr('Пароль для файла'),
    help: tr('Его вы придумали, когда сохраняли сервер.'),
    action: tr('Перенести'),
  );
  if (pass == null) return;
  final s = await ref.read(spacesProvider).importServer(text, pass);
  if (context.mounted) unawaited(context.push('/space/${s.id}'));
});

/// Одна строка о сервере: что происходит прямо сейчас.
String spaceLine(Space s) {
  if (s.doc?.gone ?? false) return answerText('gone');
  if (s.status != 'ok') return answerText(s.status);
  if (s.doc == null) return tr('Загружаю…');
  final live = [for (final r in s.doc!.rooms) ?s.liveIn(r.id)].fold(0, (n, l) => n + l.people);
  final waiting = s.panel?.pending.length ?? 0;
  return [
    if (waiting > 0) tr('Ждут решения: {0}', [waiting]),
    if (live > 0) tr('Сейчас в комнатах: {0}', [live]),
    plural(s.doc!.members.length, 'участник', 'участника', 'участников'),
    if (!s.online) tr('нет связи'),
  ].join(' · ');
}

class SpaceImage extends StatelessWidget {
  const SpaceImage(this.space, {super.key, this.size = 44});
  final Space space;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme, i = space.doc?.image, n = space.name.characters;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: i != null
            ? Image.memory(i, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true)
            : Container(
                width: size,
                height: size,
                color: c.primaryContainer,
                alignment: Alignment.center,
                child: Text(
                  n.isEmpty ? '?' : n.first.toUpperCase(),
                  style: TextStyle(fontSize: size * 0.45, fontWeight: FontWeight.w700, color: c.primary),
                ),
              ),
      ),
    );
  }
}

/// Имя, которым человек представляется другим. Спрашивается один раз.
Future<String?> askMyName(BuildContext context, WidgetRef ref) async {
  final saved = ref.read(settingsProvider).raw['room_name'];
  if (saved != null) return saved;
  final n = await askText(
    context,
    tr('Как вас назвать?'),
    hint: tr('Имя или прозвище'),
    help: tr('Его увидят участники. Настоящее имя, адрес и школу лучше не писать.'),
    action: tr('Дальше'),
  );
  if (n == null || clip(n, 30).isEmpty) return null;
  await ref.read(settingsProvider.notifier).set('room_name', clip(n, 30));
  return clip(n, 30);
}

/// Создать сервер и сразу позвать друга: три нажатия от главного экрана.
/// [open] — показать сервер после создания. Возвращает его, если человек не передумал.
Future<Space?> createSpace(BuildContext context, WidgetRef ref, {bool open = true}) async {
  final me = TextEditingController(text: ref.read(settingsProvider).raw['room_name']);
  final name = TextEditingController(text: tr('Наш сервер'));
  final share = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr('Новый сервер')),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Ваше постоянное место для друзей. Бесплатно, войдут только те, кому вы дадите ссылку.'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: name,
                maxLength: 60,
                decoration: InputDecoration(labelText: tr('Название'), counterText: ''),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: me,
                maxLength: 30,
                decoration: InputDecoration(
                  labelText: tr('Как вас называть'),
                  helperText: tr('Увидят друзья. Фамилию и адрес лучше не писать.'),
                  helperMaxLines: 2,
                  counterText: '',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Отмена'))),
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Только создать'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Создать и позвать друга'))),
      ],
    ),
  );
  final title = clip(name.text, 60, tr('Наш сервер')), my = clip(me.text, 30, tr('Хозяин'));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    name.dispose();
    me.dispose();
  });
  if (share == null || !context.mounted) return null;
  return guard(context, () async {
    await ref.read(settingsProvider.notifier).set('room_name', my);
    final hub = ref.read(spacesProvider);
    final s = await hub.create(name: title, myName: my, lang: lang);
    if (share) {
      final l = await hub.invite(s, life: const Duration(days: 7), uses: 10);
      final system = await shareText(inviteMessage(s, l));
      if (!system && context.mounted) {
        toast(context, tr('Приглашение скопировано. Вставьте его в чат другу.'));
      }
    }
    if (open && context.mounted) unawaited(context.push('/space/${s.id}'));
    return s;
  });
}

/// «Читать вместе» с карточки: комната открывается в своём сервере, а если его ещё нет — сначала он.
Future<void> readTogether(BuildContext context, WidgetRef ref) async {
  final room = ref.read(roomProvider), hub = ref.read(spacesProvider);
  if (room.inside) {
    return toast(
      context,
      room.isHost
          ? tr('Вы уже в комнате. Откройте главу — друзья увидят её.')
          : tr('Вы уже в комнате, её ведёт другой участник.'),
    );
  }
  await hub.load();
  if (!context.mounted) return;
  final mine = [
    for (final s in hub.spaces)
      if (s.active && s.doc != null && s.doc!.rooms.isNotEmpty && canStart(s.role, s.doc!)) s,
  ];
  final s = mine.length > 1
      ? await showDialog<Space>(
          context: context,
          builder: (c) => SimpleDialog(
            title: Text(tr('С кем читаем?')),
            children: [
              for (final x in mine)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, x),
                  child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(x.name)),
                ),
            ],
          ),
        )
      : mine.firstOrNull ?? await createSpace(context, ref, open: false);
  if (s == null || !context.mounted) return;
  await guard(context, () async {
    await room.enter(s, s.doc!.rooms.first);
    if (!context.mounted) return;
    toast(
      context,
      room.isHost && room.target != null
          ? tr('Комната открыта. Друзья увидят эту главу и страницу.')
          : room.isHost
          ? tr('Комната открыта. Откройте главу — друзья увидят её.')
          : tr('Вы в комнате. Её ведёт другой участник: вы увидите то, что откроет он.'),
    );
  });
}

bool _isInvite(String s) => SpaceLink.parse(s) != null || parseInvite(s)?.server != null;

/// Вход по ссылке одним окном. Если ссылка уже скопирована, её не нужно вставлять руками.
Future<void> joinByLink(BuildContext context, WidgetRef ref, {String? text}) async {
  final hub = ref.read(spacesProvider);
  await hub.load();
  if (!context.mounted) return;
  final known = SpaceLink.parse(text ?? '');
  if (known != null && (hub.byId(known.space)?.active ?? false)) {
    return unawaited(context.push('/space/${known.space}'));
  }
  final copied = text != null
      ? ''
      : (await Clipboard.getData(Clipboard.kTextPlain).catchError((Object _) => null))?.text ?? '';
  if (!context.mounted) return;
  final link = TextEditingController(text: text ?? (_isInvite(copied) ? copied.trim() : ''));
  final me = TextEditingController(text: ref.read(settingsProvider).raw['room_name']);
  String? wrong, unnamed;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        void enter() {
          wrong = _isInvite(link.text)
              ? null
              : tr('Здесь нет приглашения. Скопируйте сообщение с ссылкой целиком и вставьте ещё раз.');
          unnamed = clip(me.text, 30).isEmpty ? tr('Напишите имя или прозвище.') : null;
          wrong == null && unnamed == null ? Navigator.pop(c, true) : set(() {});
        }

        return AlertDialog(
          title: Text(text == null ? tr('Войти по ссылке') : tr('Войти на сервер?')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (text == null) ...[
                    TextField(
                      controller: link,
                      autofocus: link.text.isEmpty,
                      maxLines: 3,
                      minLines: 1,
                      decoration: InputDecoration(
                        labelText: tr('Ссылка приглашения'),
                        hintText: tr('Вставьте ссылку или всё сообщение'),
                        errorText: wrong,
                        errorMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: me,
                    maxLength: 30,
                    onSubmitted: (_) => enter(),
                    decoration: InputDecoration(
                      labelText: tr('Как вас называть'),
                      helperText: tr('Увидят друзья. Фамилию и адрес лучше не писать.'),
                      helperMaxLines: 2,
                      errorText: unnamed,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'Участники увидят ваше имя и то, что вы открываете в общей комнате. Файлы, полку и историю они не увидят.',
                    ),
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Отмена'))),
            FilledButton(onPressed: enter, child: Text(tr('Войти'))),
          ],
        );
      },
    ),
  );
  final t = link.text, name = clip(me.text, 30);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    link.dispose();
    me.dispose();
  });
  if (ok != true || !context.mounted) return;
  await guard(context, () async {
    await ref.read(settingsProvider.notifier).set('room_name', name);
    final l = SpaceLink.parse(t);
    if (l == null) {
      // Приглашение в комнату домашней сети или своего сервера.
      await ref.read(roomProvider).join(t);
      if (context.mounted) await context.push('/room');
      return;
    }
    if (!(hub.byId(l.space)?.active ?? false)) await hub.join(l, name);
    if (context.mounted) await context.push('/space/${l.space}');
  });
}

/// Открытая комната на весь экран.
class RoomScreen extends ConsumerWidget {
  const RoomScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(roomProvider);
    return Scaffold(
      appBar: AppBar(title: Text(r.inside ? r.title : tr('Комната'))),
      body: r.inside
          ? const SingleChildScrollView(child: RoomPanel())
          : EmptyState(
              icon: Icons.meeting_room_outlined,
              title: tr('Комната закрыта'),
              action: tr('К моим серверам'),
              onAction: () => context.go('/rooms'),
            ),
    );
  }
}
