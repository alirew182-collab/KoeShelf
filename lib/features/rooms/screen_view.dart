import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'call.dart';
import 'room_client.dart';

/// Показ экрана в комнате: у ведущего кнопка, у остальных — картинка.
class ScreenBar extends ConsumerWidget {
  const ScreenBar({super.key});

  static Future<void> _pick(BuildContext context, RoomCall c) async {
    final got = await showDialog<(String, ScreenQuality)>(
      context: context,
      builder: (_) => _Pick(quality: c.quality),
    );
    if (got != null && context.mounted) await guard(context, () => c.share(got.$1, got.$2));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(callProvider), r = ref.watch(roomProvider), t = Theme.of(context);
    if (c.sharing) {
      return Row(
        children: [
          Icon(Icons.screen_share_rounded, color: t.colorScheme.error),
          const SizedBox(width: 10),
          Expanded(child: Text(tr('Участники разговора видят ваш экран.'))),
          FilledButton(onPressed: () => guard(context, c.stopShare), child: Text(tr('Остановить показ'))),
        ],
      );
    }
    if (r.screen != null && r.screen != r.me) {
      if (!c.inside) return Text(tr('Ведущий показывает экран. Войдите в разговор, чтобы увидеть.'));
      final p = c.peers[r.screen];
      return p?.view == null
          ? Text(tr('Ведущий показывает экран, соединяемся…'))
          : Screen(p!, key: ValueKey((p.id, p.view!.id)));
    }
    if (!r.isHost || (r.mine?.watch ?? false)) return const SizedBox.shrink();
    if (!c.inside) {
      return Platform.isWindows
          ? Text(tr('Чтобы показать друзьям свой экран, войдите в разговор.'), style: t.textTheme.bodySmall)
          : const SizedBox.shrink();
    }
    // Android пускает к экрану только через отдельную службу записи, её пока нет.
    if (!Platform.isWindows) {
      return Text(tr('Показать свой экран можно с компьютера.'), style: t.textTheme.bodySmall);
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => _pick(context, c),
        icon: const Icon(Icons.screen_share_outlined),
        label: Text(tr('Показать экран')),
      ),
    );
  }
}

/// Подключает картинку участника. Поток собираем сами: дорожка приходит без него.
Future<void> showView(RTCVideoRenderer v, CallPeer p) async {
  p.stream ??= await createLocalMediaStream('screen-${p.id}')
    ..addTrack(p.view!).ignore();
  await v.setSrcObject(stream: p.stream, trackId: p.view!.id);
}

class Screen extends StatefulWidget {
  const Screen(this.peer, {super.key});
  final CallPeer peer;
  @override
  State<Screen> createState() => _ScreenState();
}

class _ScreenState extends State<Screen> {
  final view = RTCVideoRenderer();
  bool ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open().catchError((_) {}));
  }

  Future<void> _open() async {
    await view.initialize();
    await showView(view, widget.peer);
    if (mounted) setState(() => ready = true);
  }

  @override
  void dispose() {
    // Показ закончился: чёрный экран вместо картинки никому не нужен.
    if (_big case final r? when r.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => r.isActive ? r.navigator?.removeRoute(r) : null);
    }
    unawaited(view.dispose().catchError((_) {}));
    super.dispose();
  }

  Widget _picture() => RTCVideoView(view, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain);

  Route<void>? _big;
  void _full() => Navigator.of(context, rootNavigator: true).push(
    _big = MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (c) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: Text(tr('Экран ведущего'))),
        // Телефон: картинку компьютера можно приблизить пальцами.
        body: InteractiveViewer(maxScale: 6, child: SizedBox.expand(child: _picture())),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => !ready
      ? const LinearProgressIndicator()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(color: Colors.black, child: _picture()),
            ),
            TextButton.icon(
              onPressed: _full,
              icon: const Icon(Icons.fullscreen_rounded),
              label: Text(tr('Во весь экран')),
            ),
          ],
        );
}

class _Pick extends StatefulWidget {
  const _Pick({required this.quality});
  final ScreenQuality quality;
  @override
  State<_Pick> createState() => _PickState();
}

class _PickState extends State<_Pick> {
  List<DesktopCapturerSource>? list;
  late ScreenQuality quality = widget.quality;

  @override
  void initState() {
    super.initState();
    unawaited(
      desktopCapturer
          .getSources(types: [SourceType.Window, SourceType.Screen])
          .catchError((_) => <DesktopCapturerSource>[])
          .then((l) => mounted ? setState(() => list = l) : null),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Что показать?')),
    content: SizedBox(
      width: 480,
      height: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Участники увидят всё, что есть в выбранном окне, даже пароли и переписку. Лучше выбрать одно окно, а не весь экран. Звук не передаётся.',
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<ScreenQuality>(
            segments: [
              ButtonSegment(value: ScreenQuality.light, label: Text(tr('Экономно'))),
              ButtonSegment(value: ScreenQuality.normal, label: Text(tr('Обычное качество'))),
              ButtonSegment(value: ScreenQuality.sharp, label: Text(tr('Чётко'))),
            ],
            selected: {quality},
            onSelectionChanged: (v) => setState(() => quality = v.first),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list == null
                ? const Center(child: CircularProgressIndicator())
                : list!.isEmpty
                ? Center(child: Text(tr('Окна не найдены. Откройте нужное окно и попробуйте снова.')))
                : ListView(
                    children: [
                      for (final s in list!)
                        ListTile(
                          leading: SizedBox(
                            width: 72,
                            height: 44,
                            child: s.thumbnail == null || s.thumbnail!.isEmpty
                                ? Icon(
                                    s.type == SourceType.Screen
                                        ? Icons.desktop_windows_outlined
                                        : Icons.web_asset_rounded,
                                  )
                                : Image.memory(s.thumbnail!, fit: BoxFit.contain, gaplessPlayback: true),
                          ),
                          title: Text(
                            s.type == SourceType.Screen ? tr('Весь экран') : s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => Navigator.pop(context, (s.id, quality)),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена')))],
  );
}
