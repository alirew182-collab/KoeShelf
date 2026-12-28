import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/media_check.dart' show ownFiles;
import '../../core/app_dir.dart';
import '../../core/device.dart';
import '../../core/i18n.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../speech/speech.dart';
import '../speech/voice_engine.dart';
import 'voice_pack.dart';

/// Есть ли чем читать на этом языке. Если нет — сразу предлагает скачать, а после выбора возвращает true.
Future<bool> ensureVoice(BuildContext context, WidgetRef ref, String language) async {
  bool has(List<Voice> l) => l.any((v) => v.lang == language);
  if (has(await ref.read(voicesProvider.future))) return true;
  if (!context.mounted) return false;
  await context.push('/voices?pick=1&lang=$language');
  return has(await ref.read(voicesProvider.future));
}

class VoicesScreen extends ConsumerStatefulWidget {
  const VoicesScreen({super.key, this.pick = false, this.language});

  /// Открыт из книги: после выбора голоса возвращаемся и сразу читаем.
  final bool pick;
  final String? language;
  @override
  ConsumerState<VoicesScreen> createState() => _VoicesScreenState();
}

class _VoicesScreenState extends ConsumerState<VoicesScreen> {
  late String lang_ = widget.language ?? ref.read(settingsProvider).ttsLanguage;
  Player? player;
  StreamSubscription<bool>? _end;
  String? sounding, preparing;
  String find = '';
  int? free, memory;

  @override
  void initState() {
    super.initState();
    unawaited(_device());
  }

  Future<void> _device() async {
    final f = await freeSpace((await appDataDir()).path), m = await totalMemory();
    if (mounted) {
      setState(() {
        free = f;
        memory = m;
      });
    }
  }

  @override
  void dispose() {
    unawaited(_end?.cancel());
    unawaited(player?.dispose());
    super.dispose();
  }

  Future<void> _install() async {
    final pack = ref.read(voicePackProvider);
    final net = await Connectivity().checkConnectivity();
    if (!mounted) return;
    if (net.isEmpty || net.every((x) => x == ConnectivityResult.none)) {
      return toast(context, tr('Нет соединения с интернетом.'));
    }
    if (!net.contains(ConnectivityResult.wifi) && !net.contains(ConnectivityResult.ethernet)) {
      final left = formatBytes(pack.size - pack.got);
      final ok = await confirm(
        context,
        tr('Вы не в Wi-Fi'),
        tr('Скачать {0} через мобильную сеть? Оператор может взять за это деньги.', [left]),
        action: tr('Скачать'),
      );
      if (!ok) return;
    }
    await pack.install();
    if (mounted) unawaited(_device());
  }

  Future<void> _hear(Voice v) async {
    if (sounding == v.id) {
      await player?.stop();
      return setState(() => sounding = null);
    }
    setState(() => preparing = v.id);
    await guard(context, () async {
      final dir = await Directory(p.join((await appDataDir()).path, 'speech')).create(recursive: true);
      final f = p.join(dir.path, 'sample_${v.id.replaceAll(RegExp(r'\W'), '_')}.wav');
      await ref
          .read(voiceEngineProvider)
          .speak(
            v.lang == 'ru' ? 'Привет! Я буду читать вам вслух.' : 'Hello! I will read aloud for you.',
            voice: v,
            rate: ref.read(speechProvider).rate,
            path: f,
          );
      if (!mounted) return;
      await ref.read(speechProvider).pause();
      final x = player ??= Player(configuration: ownFiles);
      _end ??= x.stream.completed.listen((done) => done && mounted ? setState(() => sounding = null) : null);
      await x.open(Media(Uri.file(f).toString()));
      if (mounted) setState(() => sounding = v.id);
    });
    if (mounted) setState(() => preparing = null);
  }

  Future<void> _choose(Voice v) async {
    await ref.read(speechProvider).set('tts_voice_${v.lang}', v.id);
    if (widget.pick && mounted && context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final pack = ref.watch(voicePackProvider), t = Theme.of(context);
    final all = ref.watch(voicesProvider).value ?? const <Voice>[];
    final q = find.trim().toLowerCase();
    final list = [
      for (final v in all)
        if (v.lang == lang_ && (q.isEmpty || v.name.toLowerCase().contains(q))) v,
    ];
    final own = list.where((v) => v.own).toList(), system = list.where((v) => !v.own).toList();
    final chosen = ref.watch(settingsProvider).raw['tts_voice_$lang_'];
    final now = all.where((v) => v.id == chosen).firstOrNull ?? all.where((v) => v.lang == lang_).firstOrNull;
    final speech = ref.watch(speechProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Голос'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              if (!pack.ready) _card(pack, t),
              if (all.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(tr('Кто будет читать?'), style: t.textTheme.titleLarge),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'ru', label: Text(tr('Русские'))),
                    ButtonSegment(value: 'en', label: Text(tr('Английские'))),
                  ],
                  selected: {lang_},
                  onSelectionChanged: (v) => setState(() => lang_ = v.first),
                ),
                if (all.length > 24)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextField(
                      onChanged: (v) => setState(() => find = v),
                      decoration: InputDecoration(
                        hintText: tr('Найти голос'),
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                for (final v in own) _tile(v, now?.id == v.id),
                if (own.isEmpty && system.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(tr('Голосов на этом языке пока нет.')),
                  ),
                if (system.isNotEmpty)
                  ExpansionTile(
                    key: ValueKey('system${pack.ready}'),
                    initiallyExpanded: own.isEmpty || system.any((v) => v.id == now?.id),
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    title: Text(tr('Голоса устройства')),
                    subtitle: Text(tr('Уже стоят в системе, тоже работают без интернета')),
                    children: [for (final v in system) _tile(v, now?.id == v.id)],
                  ),
                const SizedBox(height: 14),
                Text(tr('Скорость'), style: t.textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<double>(
                  emptySelectionAllowed: true,
                  segments: [
                    ButtonSegment(value: 0.85, label: Text(tr('Медленно'))),
                    ButtonSegment(value: 1, label: Text(tr('Обычно'))),
                    ButtonSegment(value: 1.3, label: Text(tr('Быстро'))),
                  ],
                  selected: {
                    if ([0.85, 1.0, 1.3].contains(speech.rate)) speech.rate,
                  },
                  onSelectionChanged: (v) => v.isEmpty ? null : speech.set('tts_rate', v.first),
                ),
              ],
              const SizedBox(height: 14),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                title: Text(tr('Для опытных')),
                childrenPadding: const EdgeInsets.only(bottom: 12),
                children: [_expert(pack, speech, t)],
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Всё считается на вашем устройстве: тексты никуда не отправляются, облачных голосов нет. Это голоса программы, а не записи людей.',
                ),
                style: t.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(Voice v, bool on) => ListTile(
    contentPadding: EdgeInsets.zero,
    selected: on,
    leading: IconButton.filledTonal(
      tooltip: sounding == v.id ? tr('Остановить') : tr('Послушать: {0}', [v.name]),
      onPressed: preparing != null ? null : () => _hear(v),
      icon: preparing == v.id
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(sounding == v.id ? Icons.stop_rounded : Icons.play_arrow_rounded),
    ),
    title: Text(v.name),
    subtitle: v.female == null ? null : Text(v.female! ? tr('женский') : tr('мужской')),
    trailing: on ? Icon(Icons.check_circle_rounded, semanticLabel: tr('Выбран')) : null,
    onTap: () => _choose(v),
  );

  Widget _card(VoicePack pack, ThemeData t) {
    final size = formatBytes(pack.size), got = formatBytes(pack.got);
    // Модели нужно около 400 МБ памяти: на слабом телефоне она вытеснила бы само приложение.
    final weak = memory != null && memory! < 2500 * 1024 * 1024;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(switch (pack.state) {
              PackState.loading => tr('Скачиваем голоса'),
              PackState.checking => tr('Проверяем голоса'),
              PackState.stopped => tr('Голоса скачаны не до конца'),
              _ => tr('Приложение может читать вслух'),
            }, style: t.textTheme.titleLarge),
            const SizedBox(height: 8),
            if (pack.busy) ...[
              LinearProgressIndicator(value: pack.state == PackState.loading ? pack.got / pack.size : null),
              const SizedBox(height: 8),
              Text(
                pack.state == PackState.loading
                    ? tr('Скачано {0} из {1}', [got, size])
                    : tr('Сверяем файлы и произносим пробную фразу.'),
              ),
              const SizedBox(height: 10),
              if (pack.state == PackState.loading)
                OutlinedButton(onPressed: pack.cancel, child: Text(tr('Остановить'))),
            ] else ...[
              Text(
                pack.state == PackState.stopped
                    ? pack.error ?? tr('Скачано {0} из {1}. Продолжим с этого места.', [got, size])
                    : tr(
                        '10 голосов на русском и английском. Скачать один раз, {0}. Потом работает без интернета.',
                        [size],
                      ),
              ),
              if (free != null) ...[
                const SizedBox(height: 6),
                Text(tr('Свободно на устройстве: {0}', [formatBytes(free!)]), style: t.textTheme.bodySmall),
              ],
              if (weak) ...[
                const SizedBox(height: 6),
                Text(
                  tr(
                    'У этого устройства мало памяти: голоса могут работать медленно или не запуститься. Голос устройства надёжнее.',
                  ),
                  style: TextStyle(color: t.colorScheme.error),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _install,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      pack.state == PackState.stopped
                          ? (pack.error == null ? tr('Продолжить') : tr('Попробовать снова'))
                          : tr('Скачать голоса'),
                    ),
                  ),
                  if (widget.pick)
                    TextButton(onPressed: () => context.pop(), child: Text(tr('Не сейчас')))
                  else if (pack.got > 0)
                    TextButton(onPressed: pack.remove, child: Text(tr('Удалить скачанное'))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _expert(VoicePack pack, Speech s, ThemeData t) {
    final words = s.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(tr('Громкость')),
            Expanded(
              child: Slider(
                max: 100,
                value: s.volume.clamp(0, 100),
                onChanged: (v) => s.set('tts_volume', v.round()),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(child: Text(tr('Как читать имена'), style: t.textTheme.titleMedium)),
            TextButton.icon(
              onPressed: () async {
                final from = await askText(context, tr('Как написано'), action: tr('Дальше'));
                if (from == null || from.isEmpty || !mounted) return;
                final to = await askText(context, tr('Как читать «{0}»', [from]), action: tr('Добавить'));
                if (to != null) await s.set('tts_words', jsonEncode({...words, from: to}));
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(tr('Добавить')),
            ),
          ],
        ),
        if (words.isEmpty)
          Text(tr('Если имя читается неверно, добавьте замену: она применится во всех текстах.')),
        for (final w in words.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${w.key} → ${w.value}'),
            trailing: IconButton(
              tooltip: tr('Удалить'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () => s.set('tts_words', jsonEncode({...words}..remove(w.key))),
            ),
          ),
        if (pack.ready) ...[
          const SizedBox(height: 12),
          Text(tr('Скачанные голоса'), style: t.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            [
              tr('Supertonic 3, занимает {0}. Лицензии: MIT и OpenRAIL-M.', [formatBytes(pack.size)]),
              if (pack.pace case final double x)
                x < 1.2
                    ? tr('На этом устройстве звук готовится медленно, между фразами будут паузы.')
                    : tr('На этом устройстве звук готовится в {0} раза быстрее речи.', [
                        x.toStringAsFixed(1).replaceAll('.', isEn ? '.' : ','),
                      ]),
            ].join(' '),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final ok = await confirm(
                  context,
                  tr('Удалить скачанные голоса?'),
                  tr('Освободится {0}. Скачать их можно будет снова.', [formatBytes(pack.size)]),
                  action: tr('Удалить'),
                );
                if (ok) await pack.remove();
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(tr('Удалить скачанные голоса')),
            ),
          ),
        ],
      ],
    );
  }
}
