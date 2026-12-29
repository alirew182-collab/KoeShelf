import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import 'access.dart';
import 'config.dart';
import 'probe.dart';

/// Объём словами: «12,3 МБ».
String _size(int n) => n < 1024 * 1024 ? tr('{0} КБ', [(n / 1024).ceil()]) : formatBytes(n);

/// Вкладка «Доступ»: одна большая кнопка, ниже — чем подключаться.
class AccessScreen extends ConsumerWidget {
  const AccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(accessProvider);
    ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Доступ'))),
      body: ListenableBuilder(
        listenable: a,
        builder: (context, _) => LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 860, pad = pagePadding(context);
            final main = _Main(a), side = _Modes(a);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1080 : 560),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 4, child: Column(children: [main, _Log(a)])),
                            const SizedBox(width: 32),
                            Expanded(flex: 5, child: side),
                          ],
                        )
                      : Column(children: [main, const SizedBox(height: 20), side, _Log(a)]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Main extends StatelessWidget {
  const _Main(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme, muted = TextStyle(color: c.onSurfaceVariant, height: 1.4);
    final on = a.status == AccessStatus.on;
    final (title, text) = switch (a.status) {
      AccessStatus.off => (
        tr('Доступ выключен'),
        tr(
          'Запросы идут напрямую. Включите, если сайты не открываются или вы не хотите показывать им свой адрес.',
        ),
      ),
      AccessStatus.connecting => (
        a.step.isEmpty ? tr('Подключаемся') : a.step,
        tr('Пока режим не заработает, приложение ничего не отправляет.'),
      ),
      AccessStatus.on => (tr('Подключено'), a.working),
      AccessStatus.lost => (
        tr('Нет связи'),
        '${a.error ?? ''} ${tr('Запросы остановлены, чтобы не уйти напрямую. Попробуем ещё раз сами.')}'
            .trim(),
      ),
    };
    return Column(
      children: [
        const SizedBox(height: 12),
        _Dial(a),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          child: Text(title, style: t.textTheme.titleLarge, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: muted),
        if (a.status == AccessStatus.lost) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton(onPressed: a.connect, child: Text(tr('Повторить'))),
              TextButton(onPressed: a.disconnect, child: Text(tr('Выключить и идти напрямую'))),
            ],
          ),
        ],
        if (on) ...[
          const SizedBox(height: 18),
          Wrap(
            spacing: 26,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              _Fact(tr('Ответ'), tr('{0} мс', [a.last.ms])),
              _Fact(tr('Сейчас'), tr('{0}/с', [_size(a.down)])),
              _Fact(tr('Получено'), _size(a.totalDown)),
              if (a.last.country.isNotEmpty) _Fact(tr('Сайты видят страну'), a.last.country),
              if (a.speed != null) _Fact(tr('Скорость'), tr('{0} Мбит/с', [a.speed!.toStringAsFixed(1)])),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: a.measuring ? null : () => guard(context, a.measure),
            icon: a.measuring
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.speed_rounded),
            label: Text(a.measuring ? tr('Измеряем…') : tr('Измерить скорость')),
          ),
        ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.name, this.value);
  final String name, value;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: t.textTheme.titleMedium),
          Text(name, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Большая круглая кнопка, вокруг неё — ход подключения.
class _Dial extends StatelessWidget {
  const _Dial(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final on = a.status == AccessStatus.on, busy = a.status == AccessStatus.connecting;
    final color = a.status == AccessStatus.lost ? c.error : c.primary;
    final label = switch (a.status) {
      AccessStatus.off => tr('Подключить'),
      AccessStatus.connecting => tr('Отменить'),
      _ => tr('Отключить'),
    };
    return Semantics(
      button: true,
      label: label,
      value: busy ? '${(a.progress * 100).round()} %' : null,
      excludeSemantics: true,
      onTap: a.status == AccessStatus.off ? a.connect : a.disconnect,
      child: SizedBox.square(
        dimension: 208,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: a.status == AccessStatus.off ? 0 : max(a.progress, 0.02)),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) =>
              CustomPaint(painter: _Ring(v, color, c.surfaceContainerHighest), child: child),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Material(
              color: on ? c.primary : c.surfaceContainerHigh,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: a.status == AccessStatus.off ? a.connect : a.disconnect,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy)
                      Text('${(a.progress * 100).round()} %', style: t.textTheme.headlineMedium)
                    else
                      Icon(Icons.power_settings_new_rounded, size: 48, color: on ? c.onPrimary : color),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: FittedBox(
                        child: Text(
                          label,
                          style: t.textTheme.titleMedium?.copyWith(color: on ? c.onPrimary : c.onSurface),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.part, this.color, this.back);
  final double part;
  final Color color, back;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 5);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * pi, false, p..color = back);
    if (part > 0) canvas.drawArc(r, -pi / 2, 2 * pi * part.clamp(0, 1), false, p..color = color);
  }

  @override
  bool shouldRepaint(_Ring o) => o.part != part || o.color != color || o.back != back;
}

class _Modes extends StatelessWidget {
  const _Modes(this.a);
  final Access a;

  static String _about(AccessMode m) => switch (m) {
    AccessMode.auto => tr('Сам найдёт самый быстрый рабочий способ и сменит его, если связь оборвётся.'),
    AccessMode.bye => tr(
      'Для сайтов, которые замедляет или закрывает провайдер. Быстро. Ваш адрес сайты видят.',
    ),
    AccessMode.tor => tr('Скрывает ваш адрес через несколько серверов добровольцев. Медленнее остальных.'),
    AccessMode.vpn => tr('Свой бесплатный или платный VPN из файла WireGuard, только для этого приложения.'),
    AccessMode.proxy => tr('Ваш SOCKS5 или HTTP прокси.'),
  };

  static IconData _icon(AccessMode m) => switch (m) {
    AccessMode.auto => Icons.auto_awesome_rounded,
    AccessMode.bye => Icons.bolt_rounded,
    AccessMode.tor => Icons.layers_rounded,
    AccessMode.vpn => Icons.vpn_key_rounded,
    AccessMode.proxy => Icons.alt_route_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(tr('Как подключаться'), style: t.textTheme.titleMedium),
        ),
        for (final m in AccessMode.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: m == a.mode ? c.surfaceContainerHigh : c.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: m == a.mode ? c.primary : c.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    inMutuallyExclusiveGroup: true,
                    checked: m == a.mode,
                    child: ListTile(
                      leading: Icon(_icon(m), color: m == a.mode ? c.primary : null),
                      title: Text(m.title),
                      subtitle: Text(_about(m)),
                      trailing: m == a.mode ? Icon(Icons.check_rounded, color: c.primary) : null,
                      onTap: () => guard(context, () => a.set('access_mode', m.name)),
                    ),
                  ),
                  AnimatedSize(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    alignment: Alignment.topCenter,
                    child: m != a.mode
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: switch (m) {
                              AccessMode.auto => _Auto(a),
                              AccessMode.bye => _Bye(a),
                              AccessMode.tor => _Bridges(a),
                              AccessMode.vpn => _Vpn(a),
                              AccessMode.proxy => _Proxies(a),
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          tr(
            'Доступ действует только внутри KoeShelf: на сайты, расширения, картинки, загрузки и комнаты. Другие программы он не меняет. Голос в комнатах идёт напрямую, об этом приложение предупредит.',
          ),
          style: t.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant, height: 1.45),
        ),
      ],
    );
  }
}

class _Auto extends StatelessWidget {
  const _Auto(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: InputChip(
      avatar: const Icon(Icons.language_rounded, size: 18),
      label: Text(a.site.isEmpty ? tr('Какой сайт не открывается?') : Uri.parse(a.site).host),
      onDeleted: a.site.isEmpty ? null : () => guard(context, () => a.set('access_site', null)),
      onPressed: () async {
        final s = await askText(
          context,
          tr('Какой сайт не открывается?'),
          hint: 'example.com',
          initial: a.site,
          action: tr('Готово'),
        );
        if (s == null || !context.mounted) return;
        await guard(context, () async {
          if (s.trim().isEmpty) return a.set('access_site', null);
          final u = Uri.tryParse(s.contains('://') ? s.trim() : 'https://${s.trim()}');
          if (u == null || !u.host.contains('.')) throw AppError(tr('Не похоже на адрес сайта.'));
          await a.set('access_site', u.replace(scheme: 'https').toString());
        });
      },
    ),
  );
}

/// Ряд взаимоисключающих вариантов.
class _Choice extends StatelessWidget {
  const _Choice(this.items, this.value, this.onSelected);
  final Map<String, String> items;
  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final e in items.entries)
        ChoiceChip(
          label: Text(e.value),
          selected: e.key == value,
          showCheckmark: false,
          onSelected: (_) => onSelected(e.key),
        ),
    ],
  );
}

class _Bye extends StatelessWidget {
  const _Bye(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) => _Choice(
    {
      '': tr('Подобрать самому'),
      for (var i = 0; i < byeProfiles.length; i++) '$i': tr('Приём {0}', [i + 1]),
    },
    a.profile == null ? '' : '${a.profile}',
    (v) => guard(context, () => a.set('access_profile', v.isEmpty ? null : v)),
  );
}

class _Bridges extends StatelessWidget {
  const _Bridges(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Если не подключается, выберите мост: он прячет вход в сеть от провайдера.')),
        const SizedBox(height: 8),
        _Choice(
          {
            'none': tr('Без моста'),
            'obfs4': 'obfs4',
            'snowflake': 'Snowflake',
            'meek': 'meek',
            'own': tr('Свои'),
          },
          a.bridge,
          (v) async {
            if (v == 'own' && a.secrets.bridges.isEmpty && !await _edit(context)) return;
            if (context.mounted) await guard(context, () => a.set('access_bridge', v));
          },
        ),
        if (a.bridge == 'own')
          TextButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text(tr('Изменить свои мосты')),
          ),
        const SizedBox(height: 8),
        Text(
          tr('Работает на программе Tor. KoeShelf не связан с Tor Project и не проверен им.'),
          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<bool> _edit(BuildContext context) async {
    final s = await _askLong(
      context,
      title: tr('Свои мосты'),
      hint: 'obfs4 192.0.2.1:443 … cert=… iat-mode=0',
      text: a.secrets.bridges,
      help: tr(
        'По одному в строке. Новые мосты дают на bridges.torproject.org и в Telegram у @GetBridgesBot.',
      ),
      check: parseBridges,
    );
    if (s == null) return false;
    await a.saveSecrets(a.secrets.copy(bridges: s.trim()));
    if (a.bridge == 'own' && a.wanted) await a.connect();
    return s.trim().isNotEmpty;
  }
}

/// Строка списка: выбрать, проверить, удалить.
class _Entry extends StatefulWidget {
  const _Entry({
    super.key,
    required this.name,
    required this.note,
    required this.selected,
    required this.onSelect,
    required this.onDelete,
    required this.check,
  });
  final String name, note;
  final bool selected;
  final VoidCallback onSelect, onDelete;
  final Future<Probe> Function() check;
  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  String? _result;
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    String r;
    try {
      final p = await widget.check();
      r = p.ok ? tr('Работает, ответ за {0} мс', [p.ms]) : tr('Не отвечает');
    } catch (e) {
      r = errorText(e);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _result = r;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        widget.selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: widget.selected ? c.primary : null,
      ),
      title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(_result ?? widget.note),
      onTap: widget.onSelect,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: tr('Проверить'),
            onPressed: _busy ? null : _check,
            icon: _busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.network_check_rounded),
          ),
          IconButton(
            tooltip: tr('Удалить'),
            onPressed: widget.onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _Vpn extends StatelessWidget {
  const _Vpn(this.a);
  final Access a;

  Future<void> _add(BuildContext context, String text, String name) => guard(context, () async {
    final c = WgConfig.parse(text, name: name), s = a.secrets;
    // Тот же файл ещё раз заменяет прежний, а не добавляет второй такой же.
    final list = [
      for (final v in s.vpns)
        if (v.name != c.name) v,
      c,
    ];
    await a.saveSecrets(s.copy(vpns: list, vpn: list.length - 1));
    if (a.wanted) await a.connect();
  });

  @override
  Widget build(BuildContext context) {
    final s = a.secrets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, v) in s.vpns.indexed)
          _Entry(
            key: ValueKey(v.name),
            name: v.name,
            note: v.endpoint,
            selected: identical(v, s.currentVpn),
            onSelect: () => guard(context, () async {
              await a.saveSecrets(s.copy(vpn: i));
              if (a.wanted) await a.connect();
            }),
            check: () => a.check(vpn: v),
            onDelete: () async {
              if (!await confirm(
                context,
                tr('Удалить «{0}»?', [v.name]),
                tr('Файл настроек понадобится скачать заново.'),
                action: tr('Удалить'),
              )) {
                return;
              }
              await a.saveSecrets(s.copy(vpns: [...s.vpns]..removeAt(i), vpn: 0));
            },
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () async {
                final f = await guard(context, () => FilePicker.pickFile(type: FileType.any));
                if (f == null || !context.mounted) return;
                final text = await guard(context, () async {
                  final b = await f.xFile.readAsBytes();
                  if (b.length > 65536) {
                    throw AppError(
                      tr('Это не файл WireGuard. Нужен файл .conf с разделами [Interface] и [Peer].'),
                    );
                  }
                  return utf8.decode(b, allowMalformed: true);
                });
                if (text != null && context.mounted) {
                  await _add(context, text, f.name.replaceFirst(RegExp(r'\.conf$'), ''));
                }
              },
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(tr('Выбрать файл')),
            ),
            TextButton(
              onPressed: () async {
                final x = await _askLong(
                  context,
                  title: tr('Настройки WireGuard'),
                  hint: '[Interface]\nPrivateKey = …\n\n[Peer]\n…',
                  check: WgConfig.parse,
                );
                if (x != null && context.mounted) await _add(context, x, '');
              },
              child: Text(tr('Вставить текст')),
            ),
          ],
        ),
        _Help(tr('Бесплатно: Proton VPN'), [
          tr('Откройте account.protonvpn.com и войдите или заведите бесплатный аккаунт.'),
          tr('Слева выберите «Загрузки», затем «Конфигурация WireGuard».'),
          tr('Выберите бесплатный сервер, нажмите «Создать» и скачайте файл.'),
          tr('Вернитесь сюда и нажмите «Выбрать файл».'),
        ], 'https://account.protonvpn.com/downloads'),
        _Help(tr('Бесплатно: Cloudflare WARP'), [
          if (Platform.isWindows) ...[
            tr('Установите официальную программу с сайта 1.1.1.1.'),
            tr('В её настройках откройте «Дополнительно» и включите режим локального прокси, порт 40000.'),
            tr('Здесь выберите режим «Прокси» и добавьте адрес 127.0.0.1:40000.'),
          ] else ...[
            tr(
              'Официальное приложение 1.1.1.1 включает WARP сразу для всего телефона, «Доступ» тогда не нужен.',
            ),
            tr('Файла настроек WireGuard Cloudflare не выдаёт. Если он у вас уже есть, добавьте его сюда.'),
          ],
        ], 'https://one.one.one.one/'),
      ],
    );
  }
}

class _Help extends StatelessWidget {
  const _Help(this.title, this.steps, this.url);
  final String title, url;
  final List<String> steps;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    shape: const Border(),
    title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    expandedAlignment: Alignment.centerLeft,
    children: [
      for (final (i, s) in steps.indexed)
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${i + 1}. $s')),
      TextButton(onPressed: () => openUrl(context, url), child: Text(tr('Открыть сайт'))),
    ],
  );
}

class _Proxies extends StatelessWidget {
  const _Proxies(this.a);
  final Access a;

  Future<void> _add(BuildContext context, List<ProxyEntry> list) => guard(context, () async {
    final s = a.secrets;
    final all = [
      for (final p in s.proxies)
        if (!list.any((x) => x.label == p.label)) p,
      ...list,
    ];
    await a.saveSecrets(s.copy(proxies: all, proxy: all.length - list.length));
    if (a.wanted) await a.connect();
  });

  static List<ProxyEntry> _parse(String text) => [
    for (final l in text.split(RegExp(r'\r\n?|\n')))
      if (l.trim().isNotEmpty) ProxyEntry.parse(l),
  ];

  @override
  Widget build(BuildContext context) {
    final s = a.secrets, t = Theme.of(context);
    final local = [
      if (Platform.isWindows) ('Tor Browser', 9150),
      if (Platform.isAndroid) ('Orbot', 9050),
      if (Platform.isWindows) ('Cloudflare WARP', 40000),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, p) in s.proxies.indexed)
          _Entry(
            key: ValueKey(p.label),
            name: p.label,
            note: p.user.isEmpty ? tr('Без пароля') : tr('С паролем'),
            selected: identical(p, s.currentProxy),
            onSelect: () => guard(context, () async {
              await a.saveSecrets(s.copy(proxy: i));
              if (a.wanted) await a.connect();
            }),
            check: () => a.check(proxy: p),
            onDelete: () async {
              if (!await confirm(
                context,
                tr('Удалить «{0}»?', [p.label]),
                tr('Адрес и пароль понадобится ввести заново.'),
                action: tr('Удалить'),
              )) {
                return;
              }
              await a.saveSecrets(s.copy(proxies: [...s.proxies]..removeAt(i), proxy: 0));
            },
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: () async {
              final x = await _askLong(
                context,
                title: tr('Добавить прокси'),
                hint: tr('socks5://имя:пароль@адрес:порт'),
                help: tr('Можно вставить несколько, по одному в строке.'),
                check: _parse,
              );
              if (x != null && x.trim().isNotEmpty && context.mounted) await _add(context, _parse(x));
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Добавить прокси')),
          ),
        ),
        const SizedBox(height: 10),
        Text(tr('Уже запущено на этом устройстве:')),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final (name, port) in local)
              ActionChip(label: Text(name), onPressed: () => _add(context, [ProxyEntry('127.0.0.1', port)])),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          tr(
            'Не берите случайные прокси из открытых списков: их хозяин видит, куда вы заходите, и может украсть данные.',
          ),
          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Log extends StatelessWidget {
  const _Log(this.a);
  final Access a;

  @override
  Widget build(BuildContext context) {
    if (a.log.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context);
    String two(int n) => '$n'.padLeft(2, '0');
    String line((DateTime, String) e) => '${two(e.$1.hour)}:${two(e.$1.minute)}:${two(e.$1.second)}  ${e.$2}';
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        title: Text(tr('Журнал')),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        expandedAlignment: Alignment.centerLeft,
        children: [
          for (final e in a.log.reversed.take(60))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line(e), style: t.textTheme.bodySmall),
            ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: a.log.map(line).join('\n')));
              if (context.mounted) toast(context, tr('Журнал скопирован. Ключей и паролей в нём нет.'));
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(tr('Скопировать')),
          ),
        ],
      ),
    );
  }
}

/// Ввод нескольких строк с проверкой на месте.
Future<String?> _askLong(
  BuildContext context, {
  required String title,
  required String hint,
  required Object? Function(String) check,
  String text = '',
  String? help,
}) => showDialog<String>(context: context, builder: (_) => _LongText(title, hint, check, text, help));

class _LongText extends StatefulWidget {
  const _LongText(this.title, this.hint, this.check, this.text, this.help);
  final String title, hint, text;
  final String? help;
  final Object? Function(String) check;
  @override
  State<_LongText> createState() => _LongTextState();
}

class _LongTextState extends State<_LongText> {
  late final _c = TextEditingController(text: widget.text);
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _done() {
    try {
      if (_c.text.trim().isNotEmpty) widget.check(_c.text);
      Navigator.pop(context, _c.text);
    } catch (e) {
      setState(() => _error = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.help != null) ...[Text(widget.help!), const SizedBox(height: 12)],
            TextField(
              controller: _c,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              // Клавиатура не должна запоминать ключи и пароли.
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(hintText: widget.hint, errorText: _error, errorMaxLines: 3),
              onChanged: (_) => _error == null ? null : setState(() => _error = null),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: _done, child: Text(tr('Готово'))),
    ],
  );
}

/// Полоса над меню: «Доступ» включён, но связи через него нет.
class AccessBar extends ConsumerWidget {
  const AccessBar(this.path, {super.key});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(accessProvider);
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final lost = a.status == AccessStatus.lost;
        if (path == '/access' || !lost && a.status != AccessStatus.connecting) return const SizedBox.shrink();
        final c = Theme.of(context).colorScheme;
        return Material(
          color: lost ? c.errorContainer : c.secondaryContainer,
          child: InkWell(
            onTap: () => context.go('/access'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(lost ? Icons.gpp_bad_outlined : Icons.shield_outlined, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      lost
                          ? tr('Связь через «Доступ» оборвалась. Запросы остановлены.')
                          : tr('«Доступ» подключается, {0} %', [(a.progress * 100).round()]),
                      maxLines: 2,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
