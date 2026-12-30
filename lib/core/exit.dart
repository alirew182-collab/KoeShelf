import 'package:flutter/widgets.dart';

/// Что сохранить перед выходом из программы: место в открытом видео, правки в студии.
final _pending = <Future<void> Function()>{};

Future<void> saveBeforeExit() => Future.wait([for (final f in _pending.toList()) f()]);

/// Экран, которому есть что сохранить при выходе, сворачивании и закрытии программы: видео, проект студии.
mixin KeepsPlace<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _life;

  Future<void> savePlace();

  @override
  void initState() {
    super.initState();
    _pending.add(savePlace);
    _life = AppLifecycleListener(onHide: savePlace, onPause: savePlace);
  }

  @override
  void dispose() {
    _pending.remove(savePlace);
    _life.dispose();
    super.dispose();
  }
}
