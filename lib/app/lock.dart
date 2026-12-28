import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart' show Hmac, Pbkdf2, SecretKey;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors.dart';
import '../core/i18n.dart';
import '../core/links.dart' show appChannel;
import '../features/rooms/call.dart';
import '../shared/widgets.dart';
import 'providers.dart';

/// Код на вход. Закрывает экран от того, кто взял устройство в руки. Файлы приложения он не шифрует.
class AppLock extends Notifier<bool> {
  /// Свернули ненадолго, чтобы ответить на сообщение, — код не нужен.
  static const grace = Duration(minutes: 1);
  DateTime? _left;

  @override
  bool build() => ref.read(settingsProvider).raw['pin'] != null;

  bool get on => ref.read(settingsProvider).raw['pin'] != null;

  static Future<String> _hash(String code, String salt) async {
    final k = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 60000,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(code)), nonce: base64Decode(salt));
    return base64Encode(await k.extractBytes());
  }

  Future<void> choose(String? code) async {
    final n = ref.read(settingsProvider.notifier);
    if (code == null) {
      await n.set('pin', null);
    } else {
      final r = Random.secure(), salt = base64Encode([for (var i = 0; i < 16; i++) r.nextInt(256)]);
      await n.set('pin', '$salt ${await _hash(code, salt)}');
    }
    await n.set('pin_miss', null);
    state = false;
  }

  /// Сколько ещё ждать после нескольких ошибок. Хранится в базе: перезапуск ожидание не отменяет.
  Duration wait() {
    final m = (ref.read(settingsProvider).raw['pin_miss'] ?? '').split(' ');
    final n = int.tryParse(m.first) ?? 0, at = int.tryParse(m.last) ?? 0;
    if (n < 5) return Duration.zero;
    final all = Duration(seconds: 30 * (1 << min(n - 5, 5)));
    final past = DateTime.now().millisecondsSinceEpoch - at;
    // Часы перевели назад: ждём не дольше одного срока.
    return past < 0 ? all : Duration(milliseconds: max(0, all.inMilliseconds - past));
  }

  Future<bool> check(String code) async {
    final s = ref.read(settingsProvider).raw, n = ref.read(settingsProvider.notifier);
    if (wait() > Duration.zero) return false;
    final parts = (s['pin'] ?? '').split(' ');
    if (s['pin'] == null) return true;
    // Испорченная запись не открывает вход: остаётся начать заново.
    if (parts.length != 2) return false;
    if (await _hash(code, parts.first) == parts.last) {
      await n.set('pin_miss', null);
      return true;
    }
    final miss = (int.tryParse((s['pin_miss'] ?? '').split(' ').first) ?? 0) + 1;
    await n.set('pin_miss', '$miss ${DateTime.now().millisecondsSinceEpoch}');
    return false;
  }

  Future<bool> open(String code) async {
    final ok = await check(code);
    if (ok) state = false;
    return ok;
  }

  void leave() => _left ??= DateTime.now();
  void back() {
    final l = _left;
    _left = null;
    if (l != null && on && DateTime.now().difference(l).abs() > grace) state = true;
  }
}

/// Пока вход закрыт, «Назад» закрывает вопрос на самом замке, а не экран за ним.
class LockBack extends RootBackButtonDispatcher {
  LockBack(this.shut);
  final bool Function() shut;
  @override
  Future<bool> didPopRoute() async =>
      shut() ? await lockNavigator.currentState?.maybePop() ?? false : await super.didPopRoute();
}

final lockNavigator = GlobalKey<NavigatorState>();
final lockBackProvider = Provider((ref) => LockBack(() => ref.read(lockProvider)));
final lockProvider = NotifierProvider<AppLock, bool>(AppLock.new);

/// Пока вход закрыт, приложение остаётся на месте, но его не видно, не нажать и не прочитать диктором.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child, this.wipe});
  final Widget child;
  final Future<void> Function()? wipe;
  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    final l = ref.read(lockProvider.notifier);
    _life = AppLifecycleListener(onHide: l.leave, onShow: l.back);
    // Android хранит снимок экрана для списка недавних приложений: с кодом его быть не должно.
    if (Platform.isAndroid) {
      ref.listenManual(settingsProvider.select((s) => s.raw['pin'] != null), (_, on) {
        unawaited(appChannel.invokeMethod<void>('private', on).catchError((Object _) {}));
      }, fireImmediately: true);
    }
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shut = ref.watch(lockProvider);
    return Stack(
      children: [
        ExcludeFocus(
          excluding: shut,
          child: Offstage(offstage: shut, child: widget.child),
        ),
        // Свой навигатор: вопрос о сбросе открывается поверх замка, а не под ним.
        if (shut)
          // Замок не сообщает системе своё «возвращаться некуда»: после входа «Назад» закрыла бы приложение.
          NotificationListener<NavigationNotification>(
            onNotification: (_) => true,
            child: Navigator(
              key: lockNavigator,
              onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _LockScreen(wipe: widget.wipe)),
            ),
          ),
      ],
    );
  }
}

class _LockScreen extends ConsumerStatefulWidget {
  const _LockScreen({this.wipe});
  final Future<void> Function()? wipe;
  @override
  ConsumerState<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<_LockScreen> {
  final code = TextEditingController(), focus = FocusNode();
  bool busy = false;
  String? problem;
  Timer? tick;

  @override
  void initState() {
    super.initState();
    _count();
  }

  @override
  void dispose() {
    tick?.cancel();
    code.dispose();
    focus.dispose();
    super.dispose();
  }

  void _count() {
    final w = ref.read(lockProvider.notifier).wait();
    tick?.cancel();
    if (w == Duration.zero) return;
    problem = tr('Слишком много ошибок. Подождите {0} с.', [w.inSeconds + 1]);
    tick = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        problem = null;
        _count();
      });
    });
  }

  Future<void> _open() async {
    if (code.text.length < 4) return setState(() => problem = tr('В коде от 4 до 8 цифр.'));
    if (busy || ref.read(lockProvider.notifier).wait() > Duration.zero) return;
    setState(() => busy = true);
    final ok = await ref.read(lockProvider.notifier).open(code.text);
    if (!mounted || ok) return;
    setState(() {
      busy = false;
      code.clear();
      problem = tr('Код не подошёл.');
      _count();
    });
    focus.requestFocus();
  }

  Future<void> _forgot() async {
    final word = tr('УДАЛИТЬ');
    final got = await askText(
      context,
      tr('Забыли код?'),
      help: tr(
        'Узнать код нельзя. Можно начать заново: введите {0}, и полка, история, загрузки и серверы исчезнут навсегда вместе с автоматическими копиями',
        [word],
      ),
    );
    if (got == null || !mounted) return;
    if (got.trim().toUpperCase() != word) {
      return setState(() => problem = tr('Слово не совпало, ничего не удалено.'));
    }
    // Стирание убирает замок с экрана: после него к ref обращаться уже нельзя.
    final l = ref.read(lockProvider.notifier), wipe = widget.wipe!;
    await guard(context, () async {
      try {
        await wipe();
      } on LeftFiles {
        // Личное уже стёрто, заняты только скачанные файлы. При любой другой ошибке замок остаётся.
        await l.choose(null);
        rethrow;
      }
      await l.choose(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final waiting = tick?.isActive ?? false;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 40),
                const SizedBox(height: 16),
                Text(tr('Введите код'), style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 20),
                PinField(code, focus: focus, enabled: !waiting, problem: problem, done: _open),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(onPressed: busy || waiting ? null : _open, child: Text(tr('Открыть'))),
                ),
                if (ref.watch(callProvider).inside)
                  TextButton.icon(
                    onPressed: () => ref.read(callProvider).leave(),
                    icon: const Icon(Icons.call_end_rounded),
                    label: Text(tr('Завершить разговор')),
                  ),
                if (widget.wipe != null) TextButton(onPressed: _forgot, child: Text(tr('Забыли код?'))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PinField extends StatelessWidget {
  const PinField(
    this.code, {
    super.key,
    this.focus,
    this.enabled = true,
    this.problem,
    this.label,
    this.done,
  });
  final TextEditingController code;
  final FocusNode? focus;
  final bool enabled;
  final String? problem, label;
  final VoidCallback? done;

  @override
  Widget build(BuildContext context) => TextField(
    controller: code,
    focusNode: focus,
    enabled: enabled,
    autofocus: true,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
    onSubmitted: (_) => done?.call(),
    decoration: InputDecoration(
      labelText: label ?? tr('От 4 до 8 цифр'),
      errorText: problem,
      errorMaxLines: 3,
    ),
  );
}

/// Поставить, сменить или убрать код.
class PinDialog extends ConsumerStatefulWidget {
  const PinDialog({super.key});
  @override
  ConsumerState<PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends ConsumerState<PinDialog> {
  final old = TextEditingController(), one = TextEditingController(), two = TextEditingController();
  late final has = ref.read(lockProvider.notifier).on;
  String? problem;
  bool busy = false;

  @override
  void dispose() {
    for (final c in [old, one, two]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool off = false}) async {
    final l = ref.read(lockProvider.notifier);
    if (!off && (one.text.length < 4 || one.text != two.text)) {
      return setState(
        () => problem = one.text.length < 4 ? tr('Нужно не меньше четырёх цифр.') : tr('Коды не совпали.'),
      );
    }
    setState(() => busy = true);
    if (has && !await l.check(old.text)) {
      if (!mounted) return;
      final w = l.wait();
      return setState(() {
        busy = false;
        problem = w > Duration.zero
            ? tr('Слишком много ошибок. Подождите {0} с.', [w.inSeconds + 1])
            : tr('Прежний код не подошёл.');
      });
    }
    await l.choose(off ? null : one.text);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Код на вход')),
    content: SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Код спросят при запуске и после минуты в свёрнутом виде. Он закрывает экран, но не шифрует файлы на диске. Запомните его: восстановить нельзя. В уведомлениях названия остаются видны.',
              ),
            ),
            if (has) ...[const SizedBox(height: 12), PinField(old, label: tr('Прежний код'))],
            const SizedBox(height: 12),
            PinField(one, label: tr('Новый код, от 4 до 8 цифр')),
            const SizedBox(height: 12),
            PinField(two, label: tr('Ещё раз'), problem: problem, done: _save),
          ],
        ),
      ),
    ),
    actions: [
      if (has)
        TextButton(onPressed: busy ? null : () => _save(off: true), child: Text(tr('Убрать код')))
      else
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: busy ? null : _save, child: Text(tr('Сохранить'))),
    ],
  );
}
