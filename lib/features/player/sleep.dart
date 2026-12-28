import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../shared/widgets.dart';

/// Таймер сна для видео YouTube. Он один на все экраны: следующая глава его не сбрасывает.
class VideoSleep extends ChangeNotifier {
  Timer? _timer;
  bool atEnd = false;
  bool get on => _timer != null || atEnd;

  /// Что остановить, когда время вышло: видео, которое сейчас на экране.
  VoidCallback? stop;

  void set(Duration? d, {bool atEnd = false}) {
    _timer?.cancel();
    this.atEnd = atEnd;
    _timer = d == null
        ? null
        : Timer(d, () {
            stop?.call();
            set(null);
          });
    notifyListeners();
  }

  /// Экран закрыт, и на смену ему ничего не открылось: останавливать больше нечего.
  void leave(VoidCallback mine) {
    if (stop != mine) return;
    stop = null;
    _timer?.cancel();
    _timer = null;
    atEnd = false;
  }
}

final videoSleep = VideoSleep();

/// Луна в плеере. [set] получает срок; null и true — «до конца», null и false — «выключить».
class SleepMenu extends StatelessWidget {
  const SleepMenu({super.key, required this.on, required this.set, required this.file});
  final bool on, file;
  final void Function(Duration? d, bool atEnd) set;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: tr('Таймер сна'),
    icon: Icon(Icons.bedtime_outlined, color: on ? Theme.of(context).colorScheme.primary : null),
    onSelected: (v) {
      set(v > 0 ? Duration(minutes: v) : null, v < 0);
      toast(
        context,
        v == 0
            ? tr('Таймер сна выключен.')
            : v < 0
            ? (file ? tr('Остановлю в конце файла.') : tr('Остановлю в конце видео.'))
            : tr('Остановлю через {0}.', [plural(v, 'минуту', 'минуты', 'минут')]),
      );
    },
    itemBuilder: (_) => [
      for (final m in const [15, 30, 45, 60, 90])
        PopupMenuItem(value: m, child: Text(plural(m, 'минута', 'минуты', 'минут'))),
      PopupMenuItem(value: -1, child: Text(file ? tr('До конца файла') : tr('До конца видео'))),
      if (on) PopupMenuItem(value: 0, child: Text(tr('Выключить'))),
    ],
  );
}
