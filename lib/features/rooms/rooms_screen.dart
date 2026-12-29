import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koeshelf_rooms/rooms.dart' show maxMembers;
import 'package:material_ui/material_ui.dart';

import '../extensions/extensions_repository.dart' show extensionsPossible;
import '../extensions/same_sites.dart';
import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../shared/widgets.dart';
import '../player/local_player.dart';
import '../spaces/invite_sheet.dart';
import '../spaces/space.dart' show can;
import '../spaces/spaces.dart';
import '../spaces/together_screen.dart' show joinByLink;
import '../sources/web_player.dart' show WebPlayerState;
import 'call_bar.dart';
import 'screen_view.dart';
import 'room_client.dart';

Map<String, String> get roomKinds => {
  'read': tr('Чтение'),
  'watch': tr('Просмотр'),
  'listen': tr('Прослушивание'),
  'talk': tr('Обсуждение'),
};

/// Открывает у себя то, что открыл ведущий. Файл должен быть у каждого свой.
Future<void> openShared(BuildContext context, WidgetRef ref, Map<String, dynamic> c) =>
    guard(context, () async {
      final id = '${c['id']}';
      String route;
      switch (c['type']) {
        case 'chapter':
          // Глава с сайта, которого здесь нет: сначала предлагаем подключить его, потом открываем.
          final site = Uri.tryParse(id), r = ref.read(roomProvider), own = ref.read(extensionsProvider);
          if (site?.scheme == 'ext') {
            await own.load();
            if (missingSites(r, own).any((s) => s.id == site!.host) && context.mounted) {
              await offerSameSites(context, ref);
            }
          }
          route = '/chapter/${Uri.encodeComponent(await ref.read(chaptersProvider).adoptShared(id))}';
        case 'youtube':
          // Адреса приходят от другого человека: открываем только то, что точно им является.
          if (!RegExp(r'^[\w-]{11}$').hasMatch(id)) return;
          await ref.read(channelsProvider).ensureVideo(id);
          route = '/watch/$id';
        case 'web':
          final u = Uri.tryParse(id);
          if (u == null || u.host.isEmpty || !{'http', 'https'}.contains(u.scheme)) return;
          // Про каждый сайт спрашиваем один раз за комнату, а не на каждой странице.
          final room = ref.read(roomProvider);
          if (!room.sites.contains(u.host)) {
            final ok = await confirm(
              context,
              tr('Открыть сайт {0}?', [u.host]),
              tr('Его открыл ведущий комнаты: {0}', [id]),
              action: tr('Открыть'),
            );
            if (!ok) return;
            room.sites.add(u.host);
          }
          if (room.target case final WebPlayerState here) return here.follow(id);
          route = Uri(path: '/web', queryParameters: {'q': '', 'source': 'web', 'url': id}).toString();
        case 'file':
          final db = ref.read(dbProvider);
          final m = await (db.select(
            db.localMedia,
          )..where((t) => t.sizeBytes.equals(int.tryParse(id) ?? -1))).get();
          if (m.isEmpty) {
            throw AppError(
              tr(
                'У вас нет файла «{0}». Комната не передаёт файлы: добавьте свой такой же и нажмите «Догнать всех».',
                [c['title']],
              ),
            );
          }
          final playable = {'video', 'audio'}.contains(m.first.kind);
          if (playable) {
            await ref.read(localPlayerProvider).open([m.first], 0);
            route = '/play';
          } else {
            route = '/read/${m.first.id}';
          }
        default:
          return;
      }
      if (!context.mounted) return;
      // Прошлый материал комнаты закрывается, чтобы экраны не копились.
      final r = GoRouter.of(context), at = r.state.uri.path;
      final over = RegExp(r'^/(chapter|watch|web|read|play)').hasMatch(at);
      unawaited(over ? r.pushReplacement(route) : r.push(route));
    });

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});
  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  // Создаются в initState: поле сервера бывает не показано, а читать ref при закрытии уже нельзя.
  late final TextEditingController name, server;
  final invite = TextEditingController(), title = TextEditingController();
  static const kind = 'read';
  double limit = 8;
  bool chat = false, own = true, busy = false;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: ref.read(roomProvider).myName);
    server = TextEditingController(text: ref.read(settingsProvider).raw['room_server']);
  }

  @override
  void dispose() {
    for (final c in [name, invite, title, server]) {
      c.dispose();
    }
    super.dispose();
  }

  Uri? _server() {
    final s = server.text.trim();
    if (s.isEmpty) return null;
    final u = Uri.tryParse(s.contains('://') ? s : 'https://$s');
    return u == null || u.host.isEmpty ? null : u;
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    final n = ref.read(settingsProvider.notifier);
    await n.set('room_name', name.text.trim().isEmpty ? null : name.text.trim());
    await n.set('room_server', server.text.trim().isEmpty ? null : server.text.trim());
    if (!mounted) return;
    await guard(context, f);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(roomProvider), p = pagePadding(context), t = Theme.of(context);
    if (r.inside) {
      return Scaffold(
        appBar: AppBar(title: Text(r.title)),
        body: const SingleChildScrollView(child: RoomPanel()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr('Комната без интернета'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(p, 8, p, 32),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Text(
              tr(
                'Читайте и смотрите вместе. Комната передаёт только место и команды: материал каждый открывает у себя.',
              ),
              style: t.textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr(
              'Все должны быть в одной сети Wi-Fi. Друзей из интернета зовите через «Вместе» → «Создать сервер».',
            ),
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          Text(tr('Ваше имя в комнате'), style: t.textTheme.titleLarge),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 320,
              child: TextField(
                controller: name,
                maxLength: 30,
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(tr('Войти по приглашению'), style: t.textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: invite,
                  autocorrect: false,
                  decoration: InputDecoration(hintText: tr('Ссылка приглашения')),
                  onSubmitted: (_) => _run(() => r.join(invite.text, on: _server())),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: busy ? null : () => _run(() => r.join(invite.text, on: _server())),
                child: Text(tr('Войти')),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Text(tr('Создать комнату'), style: t.textTheme.titleLarge),
          const SizedBox(height: 10),
          TextField(
            controller: title,
            maxLength: 80,
            decoration: InputDecoration(labelText: tr('Название'), counterText: ''),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(tr('Мест: {0}', [limit.round()])),
              Expanded(
                child: Slider(
                  min: 2,
                  max: maxMembers.toDouble(),
                  divisions: maxMembers - 2,
                  value: limit,
                  onChanged: (v) => setState(() => limit = v),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Чат')),
            subtitle: Text(tr('Сообщения не сохраняются.')),
            value: chat,
            onChanged: (v) => setState(() => chat = v),
          ),
          // Свой отдельный сервер видит только тот, кто уже им пользуется: друзьям из интернета служит «Создать сервер».
          if (server.text.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text(tr('Для опытных')),
              subtitle: Text(own ? tr('На этом устройстве') : tr('На своём сервере')),
              children: [
                RadioGroup<bool>(
                  groupValue: own,
                  onChanged: (v) => setState(() => own = v!),
                  child: Column(
                    children: [
                      RadioListTile(
                        contentPadding: EdgeInsets.zero,
                        value: true,
                        title: Text(tr('На этом устройстве')),
                        subtitle: Text(
                          tr(
                            'Для тех, кто в одной сети с вами, например дома. Приложение должно оставаться открытым.',
                          ),
                        ),
                      ),
                      RadioListTile(
                        contentPadding: EdgeInsets.zero,
                        value: false,
                        title: Text(tr('На своём сервере')),
                        subtitle: Text(
                          tr(
                            'Для друзей из интернета. Как запустить сервер бесплатно, написано в разделе «Помощь».',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!own)
                  TextField(
                    controller: server,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: tr('Адрес сервера'),
                      hintText: 'https://rooms.example.org',
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => _run(() {
                      final at = own ? null : _server();
                      if (!own && at == null) throw AppError(tr('Введите адрес своего сервера.'));
                      return r.create(
                        on: at,
                        title: title.text.trim().isEmpty
                            ? tr('Комната: {0}', [name.text.trim()])
                            : title.text.trim(),
                        kind: kind,
                        limit: limit.round(),
                        chat: chat,
                      );
                    }),
              icon: const Icon(Icons.group_add_rounded),
              label: Text(tr('Создать')),
            ),
          ),
        ],
      ),
    );
  }
}

/// Управление комнатой: одно и то же на экране «Комнаты» и поверх читалки или плеера.
class RoomPanel extends ConsumerStatefulWidget {
  const RoomPanel({super.key});
  @override
  ConsumerState<RoomPanel> createState() => _RoomPanelState();
}

/// Панели комнаты, которые сейчас видны: пока есть хоть одна, плавающая кнопка не нужна и закрывала бы «Отправить».
final _shown = ValueNotifier<Set<Object>>(const {});

class _RoomPanelState extends ConsumerState<RoomPanel> {
  final text = TextEditingController();

  /// Экран под другим экраном или на другой вкладке остаётся жив, но тикеры в нём выключены.
  void _mark(bool on) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_shown.value.contains(this) == on) return;
    _shown.value = on ? {..._shown.value, this} : _shown.value.difference({this});
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mark(TickerMode.valuesOf(context).enabled);
  }

  @override
  void dispose() {
    _mark(false);
    text.dispose();
    super.dispose();
  }

  /// Разогнать всех одним случайным касанием нельзя.
  Future<void> _close(RoomClient r) async {
    final ok =
        r.members.length < 2 ||
        await confirm(
          context,
          tr('Закрыть комнату для всех?'),
          tr('Участники выйдут. Их страницы и видео останутся открытыми.'),
          action: tr('Закрыть комнату'),
        );
    if (ok) r.send({'t': 'close'});
  }

  Future<void> _member(RoomClient r, String what, RoomMember m) async {
    final ok =
        what != 'kick' ||
        await confirm(
          context,
          tr('Убрать {0} из комнаты?', [m.name]),
          tr('Вернуться в эту комнату участник не сможет.'),
          action: tr('Убрать'),
        );
    if (ok) r.send({'t': what, 'id': m.id});
  }

  void _say() {
    if (text.text.trim().isEmpty) return;
    if (!ref.read(roomProvider).online) return toast(context, tr('Нет связи. Сообщение осталось в поле.'));
    ref.read(roomProvider).send({'t': 'chat', 'v': text.text.trim()});
    text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(roomProvider), t = Theme.of(context);
    if (!r.inside) return Padding(padding: const EdgeInsets.all(24), child: Text(tr('Вы не в комнате.')));
    final mine = r.members.where((m) => m.id == r.me).firstOrNull, left = r.left;
    final own = ref.watch(extensionsProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!r.online)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                tr('Связь пропала, возвращаюсь в комнату…'),
                style: TextStyle(color: t.colorScheme.error),
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (r.space == null || can(r.space!.role, 'invite') || r.space!.doc?.link != null)
                OutlinedButton.icon(
                  onPressed: () {
                    if (r.space != null) {
                      return unawaited(showInvite(context, r.space!, room: r.spaceRoom!.id));
                    }
                    Clipboard.setData(ClipboardData(text: r.invite));
                    toast(context, tr('Ссылка приглашения скопирована.'));
                  },
                  icon: const Icon(Icons.link_rounded),
                  label: Text(tr('Позвать друга')),
                ),
              if (r.isHost || r.isMaker)
                PopupMenuButton<String>(
                  tooltip: tr('Настройки комнаты'),
                  onSelected: (v) => switch (v) {
                    'lock' => r.send({'t': 'lock', 'v': !r.locked}),
                    'chat' => r.send({'t': 'set', 'chat': !r.chat}),
                    'code' => r.send({'t': 'newcode'}),
                    _ => _close(r),
                  },
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(
                      value: 'lock',
                      checked: r.locked,
                      child: Text(tr('Никого больше не пускать')),
                    ),
                    CheckedPopupMenuItem(value: 'chat', checked: r.chat, child: Text(tr('Чат'))),
                    if (r.space == null) PopupMenuItem(value: 'code', child: Text(tr('Новое приглашение'))),
                    PopupMenuItem(value: 'close', child: Text(tr('Закрыть комнату для всех'))),
                  ],
                ),
            ],
          ),
          if (r.hosting)
            Text(
              r.space == null
                  ? tr(
                      'Комната работает на вашем устройстве и видна только в вашей сети Wi-Fi. Не закрывайте приложение: комната закроется у всех.',
                    )
                  : tr('Комната открыта на вашем устройстве. Если закрыть приложение, она закроется у всех.'),
              style: t.textTheme.bodySmall,
            ),
          const SizedBox(height: 14),
          const CallBar(),
          const SizedBox(height: 10),
          const ScreenBar(),
          const SizedBox(height: 14),
          if (!r.isHost)
            Text(
              tr('Управляет {0}', [r.members.where((m) => m.id == r.host).firstOrNull?.name ?? '—']),
              style: t.textTheme.titleSmall,
            )
          else
            Text(tr('Управляете вы'), style: t.textTheme.titleSmall),
          Text(
            r.content == null
                ? (r.isHost
                      ? tr(
                          'Откройте главу или видео — участники увидят то же. На сайте нажмите «Показать комнате».',
                        )
                      : tr('Ведущий пока ничего не открыл.'))
                : tr('Сейчас: {0}', [r.content!['title']]),
          ),
          if (r.isHost && r.sources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                tr('Друзья видят названия ваших сайтов, чтобы подключить такие же. Сайты 18+ не показываем.'),
                style: t.textTheme.bodySmall,
              ),
            ),
          ListenableBuilder(
            listenable: own,
            builder: (context, _) {
              final absent = missingSites(r, own).length;
              return absent == 0
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: FilledButton.tonalIcon(
                        onPressed: () => offerSameSites(context, ref, again: true),
                        icon: const Icon(Icons.extension_outlined),
                        label: Text(tr('Подключить те же сайты: {0}', [absent])),
                      ),
                    );
            },
          ),
          const SizedBox(height: 10),
          if (!r.isHost)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<RoomMode>(
                  segments: [
                    ButtonSegment(value: RoomMode.follow, label: Text(tr('Вместе со всеми'))),
                    ButtonSegment(value: RoomMode.free, label: Text(tr('Сам по себе'))),
                  ],
                  selected: {r.mode},
                  onSelectionChanged: (v) => r.setMode(v.first),
                ),
                if (r.content != null)
                  OutlinedButton.icon(
                    onPressed: r.resync,
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(tr('Догнать всех')),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: Text(tr('Я готов')),
                selected: mine?.ready ?? false,
                onSelected: (v) => r.send({'t': 'ready', 'v': v}),
              ),
              if (r.isHost) ...[
                ActionChip(
                  avatar: const Icon(Icons.how_to_reg_rounded, size: 18),
                  label: Text(tr('Все готовы?')),
                  onPressed: () => r.send({'t': 'check'}),
                ),
                PopupMenuButton<int>(
                  tooltip: tr('Общий отсчёт'),
                  onSelected: (v) => r.send({'t': 'timer', 'v': v}),
                  itemBuilder: (_) => [
                    for (final s in const [5, 10, 60, 300, 900])
                      PopupMenuItem(
                        value: s,
                        child: Text(
                          s < 60
                              ? plural(s, 'секунда', 'секунды', 'секунд')
                              : plural(s ~/ 60, 'минута', 'минуты', 'минут'),
                        ),
                      ),
                    PopupMenuItem(value: 0, child: Text(tr('Остановить отсчёт'))),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.timer_outlined, size: 18),
                    label: Text(tr('Общий отсчёт')),
                  ),
                ),
              ],
              for (final e
                  in (mine?.watch ?? false) ? const <String>[] : const ['👍', '😂', '😮', '😢', '🔥', '❤️'])
                InkWell(
                  onTap: () => r.send({'t': 'react', 'v': e}),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(e, style: const TextStyle(fontSize: 20)),
                  ),
                ),
            ],
          ),
          if (left != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}',
                style: t.textTheme.displaySmall,
              ),
            ),
          const SizedBox(height: 12),
          Text(tr('Участники: {0} из {1}', [r.members.length, r.limit]), style: t.textTheme.titleMedium),
          for (final m in r.members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                m.id == r.host ? Icons.star_rounded : Icons.person_outline_rounded,
                color: m.id == r.host ? t.colorScheme.primary : null,
                semanticLabel: m.id == r.host ? tr('Ведущий') : null,
              ),
              title: Text(m.id == r.me ? tr('{0} (вы)', [m.name]) : m.name),
              subtitle: Text(
                [
                  if (m.maker) tr('создатель'),
                  if (m.watch) tr('наблюдатель'),
                  if (!m.online) tr('нет связи'),
                  if (m.ready) tr('готов'),
                  if (m.at.isNotEmpty) m.at,
                ].join(' · '),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CallMember(m),
                  // Создатель может вернуть себе управление одним касанием.
                  if (m.id == r.me && r.isMaker && !r.isHost)
                    TextButton(onPressed: () => _member(r, 'role', m), child: Text(tr('Вернуть управление'))),
                  if ((r.isHost || r.isMaker) && m.id != r.me)
                    PopupMenuButton<String>(
                      onSelected: (v) =>
                          v == 'quiet' ? r.send({'t': 'quiet', 'id': m.id, 'v': !m.watch}) : _member(r, v, m),
                      itemBuilder: (_) => [
                        if (m.id != r.host) PopupMenuItem(value: 'role', child: Text(tr('Сделать ведущим'))),
                        if (!m.maker && m.id != r.host)
                          CheckedPopupMenuItem(
                            value: 'quiet',
                            checked: m.watch,
                            child: Text(tr('Только наблюдает')),
                          ),
                        if (!m.maker) PopupMenuItem(value: 'kick', child: Text(tr('Убрать из комнаты'))),
                      ],
                    ),
                ],
              ),
            ),
          if (r.chat) ...[
            const SizedBox(height: 10),
            for (final m in r.messages.reversed.take(30).toList().reversed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${m.name}: ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: m.text),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            if (!(mine?.watch ?? false))
              TextField(
                controller: text,
                maxLength: 500,
                onSubmitted: (_) => _say(),
                decoration: InputDecoration(
                  hintText: tr('Сообщение'),
                  counterText: '',
                  suffixIcon: IconButton(
                    tooltip: tr('Отправить'),
                    icon: const Icon(Icons.send_rounded),
                    onPressed: _say,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              if (r.hosting && r.members.length > 1) {
                final ok = await confirm(
                  context,
                  tr('Закрыть комнату для всех?'),
                  tr('Она работает на вашем устройстве, поэтому без вас закроется.'),
                  action: tr('Закрыть и выйти'),
                );
                if (!ok) return;
              }
              await r.leave();
            },
            icon: const Icon(Icons.logout_rounded),
            label: Text(r.hosting ? tr('Закрыть и выйти') : tr('Выйти из комнаты')),
          ),
        ],
      ),
    );
  }
}

/// Кнопка комнаты поверх всех экранов: состав, связь, отсчёт. Раскрывает [RoomPanel].
class RoomOverlay extends ConsumerStatefulWidget {
  const RoomOverlay({super.key, required this.child, required this.navigator});
  final Widget child;
  final GlobalKey<NavigatorState> navigator;
  @override
  ConsumerState<RoomOverlay> createState() => _RoomOverlayState();
}

class _RoomOverlayState extends ConsumerState<RoomOverlay> {
  final _subs = <StreamSubscription<Object?>>[];
  String? note;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    final r = ref.read(roomProvider);
    if (takeFirstLink() case final l?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _link(l));
    }
    _subs
      ..add(appLinks.stream.listen(_link))
      ..add(ref.read(spacesProvider).notes.stream.listen(r.notes.add))
      ..add(
        r.notes.stream.listen((n) {
          _hide?.cancel();
          setState(() => note = n);
          _hide = Timer(const Duration(seconds: 4), () => mounted ? setState(() => note = null) : null);
        }),
      )
      ..add(
        r.offered.stream.listen((_) {
          final x = widget.navigator.currentContext;
          if (x != null && x.mounted) unawaited(offerSameSites(x, ref));
        }),
      )
      ..add(
        r.opened.stream.listen((c) {
          _want = c;
          _pace ??= Timer(Duration.zero, _show);
        }),
      );
  }

  @override
  void dispose() {
    _hide?.cancel();
    _pace?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Map<String, dynamic>? _want;
  Timer? _pace;

  /// Ведущий может переключать страницы хоть сто раз в секунду: открываем последнюю и не чаще раза в три секунды.
  Future<void> _show() async {
    final c = _want, x = widget.navigator.currentContext;
    _want = null;
    if (c != null && x != null && x.mounted) await openShared(x, ref, c);
    if (!mounted) return;
    _pace = Timer(const Duration(seconds: 3), () {
      _pace = null;
      if (_want != null) _pace = Timer(Duration.zero, _show);
    });
  }

  void _link(String l) {
    final x = widget.navigator.currentContext;
    if (x == null || !x.mounted) return;
    if ((l.startsWith('tachiyomi:') || l.startsWith('mihon:')) && extensionsPossible) {
      return x.go(Uri(path: '/sources', queryParameters: {'add': l}).toString());
    }
    unawaited(joinByLink(x, ref, text: l));
  }

  void _panel() {
    final x = widget.navigator.currentContext;
    if (x == null) return;
    showModalBottomSheet<void>(
      context: x,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.85),
          child: const SingleChildScrollView(child: RoomPanel()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(roomProvider), c = Theme.of(context).colorScheme, left = r.left;
    return ValueListenableBuilder(
      valueListenable: _shown,
      child: widget.child,
      builder: (context, shown, child) => Stack(
        children: [
          child!,
          if (r.inside && shown.isEmpty || note != null)
            Positioned(
              right: 14,
              top: shown.isEmpty ? null : 14,
              bottom: shown.isEmpty ? 92 : null,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (note != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        constraints: const BoxConstraints(maxWidth: 300),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: c.inverseSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          note!,
                          style: TextStyle(
                            color: c.onInverseSurface,
                            fontSize: 14,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    if (r.inside && shown.isEmpty)
                      Material(
                        color: r.online ? c.primaryContainer : c.errorContainer,
                        elevation: 3,
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: _panel,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  r.online ? Icons.groups_rounded : Icons.cloud_off_rounded,
                                  size: 20,
                                  semanticLabel: tr('Комната'),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  left != null
                                      ? '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}'
                                      : '${r.members.where((m) => m.online).length}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
