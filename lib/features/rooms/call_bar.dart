import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'call.dart';
import '../../core/network/route.dart';
import 'room_client.dart';

/// Разговор в комнате: одна большая кнопка, остальное появляется уже внутри разговора.
class CallBar extends ConsumerWidget {
  const CallBar({super.key});

  static Future<void> _join(BuildContext context, WidgetRef ref, bool speak) async {
    final s = ref.read(settingsProvider), first = s.raw['call_ok'] != '1';
    if (first) {
      final ok = await confirm(
        context,
        tr('Поговорить голосом?'),
        [
          tr(
            'KoeShelf разговор не записывает. Звук идёт между устройствами, поэтому участники, а также Cloudflare и Google, которые помогают соединиться, увидят ваш сетевой адрес (IP). Говорите с теми, кого знаете.',
          ),
          if (Platform.isAndroid)
            tr('Можно свернуть приложение: разговор продолжится, пока вы из него не выйдете.'),
        ].join('\n\n'),
        action: tr('Понятно, войти'),
      );
      if (!ok || !context.mounted) return;
      await ref.read(settingsProvider.notifier).set('call_ok', 1);
    }
    if (!context.mounted) return;
    // Звук разговора — это прямые соединения, ни один режим «Доступа» их не ведёт. Молча обходить его нельзя.
    if (NetRoute.port != null) {
      final ok = await confirm(
        context,
        tr('Голос пойдёт мимо «Доступа»'),
        tr(
          'Разговор соединяет устройства напрямую, поэтому участники увидят ваш настоящий адрес (IP). Переписка и чтение вместе останутся под защитой.',
        ),
        action: tr('Войти напрямую'),
      );
      if (!ok || !context.mounted) return;
    }
    await guard(context, () => ref.read(callProvider).join(speak: speak));
    // Уведомление с кнопкой «Выйти» показывает, что разговор идёт и в свёрнутом приложении.
    if (first && Platform.isAndroid && context.mounted && ref.read(callProvider).inside) {
      await ref.read(notifierProvider).requestPermission();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(callProvider), r = ref.watch(roomProvider), t = Theme.of(context);
    final n = r.members.where((m) => m.mic != null).length;
    if (r.mine?.watch ?? false) {
      return Text(
        tr('Вы наблюдатель: можно смотреть, но не писать и не говорить.'),
        style: t.textTheme.bodySmall,
      );
    }
    if (!c.inside) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.tonalIcon(
            onPressed: c.joining || !r.online ? null : () => _join(context, ref, true),
            icon: const Icon(Icons.mic_rounded),
            label: Text(n == 0 ? tr('Говорить голосом') : tr('Войти в разговор ({0})', [n])),
          ),
          if (n > 0)
            TextButton(
              onPressed: c.joining || !r.online ? null : () => _join(context, ref, false),
              child: Text(tr('Только слушать')),
            ),
        ],
      );
    }
    final failed = c.peers.values.where((p) => p.state == PeerState.failed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => guard(context, () => c.speak(!c.talking)),
              icon: Icon(c.talking ? Icons.mic_rounded : Icons.mic_off_rounded),
              label: Text(c.talking ? tr('Выключить микрофон') : tr('Включить микрофон')),
            ),
            IconButton(
              tooltip: tr('Звук и микрофон'),
              icon: const Icon(Icons.headset_mic_outlined),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                isScrollControlled: true,
                builder: (_) => const _Devices(),
              ),
            ),
            TextButton.icon(
              onPressed: c.leave,
              icon: const Icon(Icons.call_end_rounded),
              label: Text(tr('Выйти из разговора')),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          n < 2
              ? tr('Пока вы один. Другие увидят, что можно войти в разговор.')
              : failed > 0
              ? tr(
                  'С кем-то не получается соединиться напрямую: так бывает в мобильных и рабочих сетях. Попробуйте оба перейти на Wi-Fi.',
                )
              : [
                  tr('В разговоре: {0}', [n]),
                  if (!c.talking)
                    tr('вас не слышно: микрофон выключен')
                  else if (c.speaking)
                    tr('микрофон ловит ваш голос'),
                ].join(' · '),
          style: t.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Что слышно от участника: значок, качество связи и громкость.
class CallMember extends ConsumerWidget {
  const CallMember(this.member, {super.key});
  final RoomMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(callProvider), s = Theme.of(context).colorScheme;
    if (member.mic == null) return const SizedBox.shrink();
    final me = member.id == ref.read(roomProvider).me, p = c.peers[member.id];
    final loud = me ? c.speaking : p?.speaking ?? false;
    final icon = Icon(
      !member.mic!
          ? Icons.mic_off_rounded
          : loud
          ? Icons.graphic_eq_rounded
          : Icons.mic_rounded,
      color: loud ? s.primary : s.onSurfaceVariant,
      semanticLabel: loud
          ? tr('говорит')
          : member.mic!
          ? tr('микрофон включён')
          : tr('микрофон выключен'),
    );
    if (me || !c.inside) return Padding(padding: const EdgeInsets.all(12), child: icon);
    return PopupMenuButton<double>(
      tooltip: tr('Громкость участника'),
      onSelected: (v) => c.volume(member.id, v),
      itemBuilder: (_) => [
        PopupMenuItem(enabled: false, child: Text(callQuality(p))),
        for (final (v, name) in [
          (0.0, tr('Не слышать')),
          (0.5, tr('Тише')),
          (1.0, tr('Обычная громкость')),
          (2.0, tr('Громче')),
        ])
          CheckedPopupMenuItem(value: v, checked: (p?.volume ?? 1) == v, child: Text(name)),
      ],
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: p?.volume == 0
            ? Icon(Icons.volume_off_rounded, color: s.error, semanticLabel: tr('вы его не слышите'))
            : icon,
      ),
    );
  }
}

String callQuality(CallPeer? p) => switch (p?.state) {
  null || PeerState.connecting => tr('Соединяемся…'),
  PeerState.failed => tr('Нет прямой связи'),
  PeerState.live =>
    p!.loss > 0.08 || (p.delay ?? 0) > 400
        ? tr('Связь плохая')
        : p.loss > 0.02 || (p.delay ?? 0) > 200
        ? tr('Связь средняя')
        : tr('Связь хорошая'),
};

/// Android называет свои устройства по-английски. Наушники и колонки с собственным именем не трогаем.
String deviceName(String id, String name) => switch ((id, name)) {
  ('speaker', _) => tr('Громкая связь'),
  ('earpiece', _) => tr('Динамик у уха'),
  ('wired-headset', _) => tr('Наушники с проводом'),
  (_, '') => tr('Устройство без названия'),
  _ when name.startsWith('Built-in Microphone') => tr('Микрофон устройства'),
  _ => name,
};

class _Devices extends ConsumerStatefulWidget {
  const _Devices();
  @override
  ConsumerState<_Devices> createState() => _DevicesState();
}

class _DevicesState extends ConsumerState<_Devices> {
  var ins = <(String, String)>[], outs = <(String, String)>[];

  @override
  void initState() {
    super.initState();
    unawaited(_load().catchError((_) {}));
  }

  Future<void> _load() async {
    final c = ref.read(callProvider);
    final i = await c.devices('audioinput'), o = await c.devices('audiooutput');
    if (mounted) {
      setState(() {
        ins = [for (final d in i) (d.deviceId, d.label)];
        outs = [for (final d in o) (d.deviceId, d.label)];
      });
    }
  }

  Widget _pick(String title, List<(String, String)> l, String? now, void Function(String) f) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      if (l.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(tr('Устройства не найдены.')),
        ),
      for (final (id, name) in l)
        ListTile(
          leading: Icon(
            id == (now ?? l.first.$1) ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
          ),
          title: Text(deviceName(id, name)),
          onTap: () => f(id),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(callProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _pick(tr('Микрофон'), ins, c.input, (id) => guard(context, () => c.useInput(id))),
            _pick(tr('Динамики или наушники'), outs, c.output, (id) => guard(context, () => c.useOutput(id))),
          ],
        ),
      ),
    );
  }
}
