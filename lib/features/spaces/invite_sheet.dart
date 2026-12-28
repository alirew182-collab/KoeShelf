import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../core/i18n.dart';
import '../../core/links.dart';
import '../../shared/widgets.dart';
import 'space.dart';
import 'spaces.dart';

/// Страница, которая открывает приложение по ссылке из любого мессенджера. Пусто — страницы нет.
const _page = String.fromEnvironment('JOIN_PAGE');

String inviteUrl(SpaceLink l) => _page.isEmpty ? '$l' : '$l'.replaceFirst(SpaceLink.scheme, '$_page#');

String inviteMessage(Space s, SpaceLink l) => _page.isEmpty
    ? tr(
        'Заходи ко мне в KoeShelf, сервер «{0}». Скопируй это сообщение и нажми в приложении «Вместе» → «Войти по ссылке». Нет приложения? Попроси файл у меня.\n\n{1}',
        [s.name, inviteUrl(l)],
      )
    : tr('Заходи ко мне в KoeShelf, сервер «{0}»: {1}', [s.name, inviteUrl(l)]);

/// Пригласить: ссылка готова сразу, срок и число людей меняются тут же.
Future<void> showInvite(BuildContext context, Space s, {String? room}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) => InviteSheet(s, room: room),
);

class InviteSheet extends ConsumerStatefulWidget {
  const InviteSheet(this.space, {super.key, this.room});
  final Space space;
  final String? room;
  @override
  ConsumerState<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<InviteSheet> {
  int days = 7, people = 10;
  bool guest = false, busy = false;
  SpaceLink? link;

  /// Ссылка уже у друга: смена условий делает новую, а прежнюю не трогает.
  bool sent = false;

  @override
  void initState() {
    super.initState();
    final open = widget.space.doc?.link;
    if (open != null) {
      link = ref.read(spacesProvider).link(widget.space, open, room: widget.room);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _make());
    }
  }

  Future<void> _make() async {
    if (!mounted) return;
    setState(() => busy = true);
    final hub = ref.read(spacesProvider), old = link;
    final l = await guard(context, () async {
      final n = await hub.invite(
        widget.space,
        life: days == 0 ? null : Duration(days: days),
        uses: people == 0 ? null : people,
        role: guest ? Role.guest : Role.member,
        room: widget.room,
      );
      if (old != null && !sent) await hub.act(widget.space, {'t': 'uninvite', 's': old.secret});
      return n;
    });
    if (mounted) {
      setState(() {
        if (l != null) {
          link = l;
          sent = false;
        }
        busy = false;
      });
    }
  }

  Future<void> _share() async {
    sent = true;
    final shared = await guard(context, () => shareText(inviteMessage(widget.space, link!)));
    if (shared == false && mounted) toast(context, tr('Приглашение скопировано. Вставьте его в чат другу.'));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), l = link, open = widget.space.doc?.link != null;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(22, 18, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Позвать друга'), style: t.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            open
                ? tr('Это постоянная ссылка: войдёт любой, у кого она есть.')
                : tr('Отправьте ссылку другу. Она подойдёт в любой стране.'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: l == null || busy ? null : _share,
              icon: const Icon(Icons.send_rounded),
              label: Text(busy || l == null ? tr('Готовлю ссылку…') : tr('Отправить приглашение')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: l == null || busy
                  ? null
                  : () {
                      sent = true;
                      Clipboard.setData(ClipboardData(text: inviteUrl(l)));
                      toast(context, tr('Ссылка скопирована.'));
                    },
              icon: const Icon(Icons.copy_rounded),
              label: Text(tr('Скопировать ссылку')),
            ),
          ),
          if (l != null) ...[
            const SizedBox(height: 18),
            Center(
              child: Semantics(
                label: tr('QR-код приглашения'),
                image: true,
                child: CustomPaint(size: const Size.square(190), painter: _Qr('$l')),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                tr(
                  'Друг рядом? Пусть наведёт камеру телефона. Не открылось — отправьте приглашение сообщением.',
                ),
                style: t.textTheme.bodySmall,
              ),
            ),
          ],
          if (!open) ...[
            const SizedBox(height: 18),
            Text(tr('Сколько действует'), style: t.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (d, n) in [
                  (1, tr('день')),
                  (7, tr('неделю')),
                  (30, tr('месяц')),
                  (0, tr('всегда')),
                ])
                  ChoiceChip(
                    label: Text(n),
                    selected: days == d,
                    onSelected: busy
                        ? null
                        : (_) {
                            days = d;
                            _make();
                          },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(tr('Сколько человек войдёт'), style: t.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final n in const [1, 10, 0])
                  ChoiceChip(
                    label: Text(n == 0 ? tr('без предела') : '$n'),
                    selected: people == n,
                    onSelected: busy
                        ? null
                        : (_) {
                            people = n;
                            _make();
                          },
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Только смотреть')),
              subtitle: Text(tr('Гость заходит в комнаты, но не пишет и не открывает свои.')),
              value: guest,
              onChanged: busy
                  ? null
                  : (v) {
                      guest = v;
                      _make();
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class _Qr extends CustomPainter {
  _Qr(this.text);
  final String text;
  @override
  void paint(Canvas canvas, Size size) {
    final q = QrImage(
      QrCode(payload: QrPayload.fromString(text), errorCorrectLevel: QrErrorCorrectLevel.low),
    );
    final k = size.width / (q.moduleCount + 4), dark = Paint()..color = Colors.black;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      Paint()..color = Colors.white,
    );
    for (var y = 0; y < q.moduleCount; y++) {
      for (var x = 0; x < q.moduleCount; x++) {
        if (q.isDark(y, x)) canvas.drawRect(Rect.fromLTWH((x + 2) * k, (y + 2) * k, k + 0.3, k + 0.3), dark);
      }
    }
  }

  @override
  bool shouldRepaint(_Qr old) => old.text != text;
}
