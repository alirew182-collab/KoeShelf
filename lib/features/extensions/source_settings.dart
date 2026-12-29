import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/errors.dart';
import '../../core/i18n.dart';
import '../../shared/widgets.dart';
import 'engine.dart';
import 'source_trouble.dart';

/// Вход и настройки одного сайта. Сами настройки придумал автор расширения, поэтому названия — его.
class SourceSettingsScreen extends ConsumerStatefulWidget {
  const SourceSettingsScreen(this.id, {super.key, this.login = false});

  /// Пришли сюда, потому что сайт просит войти.
  final bool login;
  final String id;
  @override
  ConsumerState<SourceSettingsScreen> createState() => _SourceSettingsScreenState();
}

class _SourceSettingsScreenState extends ConsumerState<SourceSettingsScreen> {
  final _name = TextEditingController(), _pass = TextEditingController();
  ExtSource? source;
  List<ExtPref>? prefs;
  String? error;
  bool busy = false, shown = false;

  ExtensionEngine get engine => ref.read(extensionEngineProvider);

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  @override
  void dispose() {
    _name.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    try {
      await ref.read(extensionsProvider).load();
      source = ref.read(extensionsProvider).source(widget.id);
      if (source == null) throw extError('missing', '');
      prefs = await engine.prefs(widget.id);
      error = null;
      if (first) {
        if (_login case final l?) _name.text = '${prefs![l].value ?? ''}';
        if (_secret case final s?) _pass.text = '${prefs![s].value ?? ''}';
      }
    } catch (e) {
      error = errorText(e);
    }
    if (mounted) setState(() {});
  }

  int? _find(bool Function(ExtPref p) f) {
    final i = prefs?.indexWhere(f) ?? -1;
    return i < 0 ? null : i;
  }

  int? get _secret => _find((p) => p.type == 'text' && p.secret);
  int? get _login => _secret == null
      ? null
      : _find(
          (p) =>
              p.type == 'text' &&
              !p.secret &&
              RegExp('логин|login|e-?mail|user.?name', caseSensitive: false).hasMatch('${p.title} ${p.key}'),
        );
  int? get _auto => _find(
    (p) =>
        p.type == 'check' &&
        RegExp('авториз|auth(?!or)|login', caseSensitive: false).hasMatch('${p.title} ${p.key}'),
  );

  Future<void> _set(int i, Object v) async {
    setState(() => busy = true);
    await guard(context, () => engine.setPref(widget.id, i, prefs![i].type, v));
    await _load();
    if (mounted) setState(() => busy = false);
  }

  Future<void> _enter() async {
    final l = _login, s = _secret, a = _auto;
    if (l == null || s == null || _name.text.trim().isEmpty || _pass.text.isEmpty) {
      return toast(context, tr('Введите логин и пароль от этого сайта.'));
    }
    setState(() => busy = true);
    final ok = await guard(context, () async {
      await engine.setPref(widget.id, l, 'text', _name.text.trim());
      await engine.setPref(widget.id, s, 'text', _pass.text);
      if (a != null) await engine.setPref(widget.id, a, 'check', true);
      await ref.read(extensionsProvider).list(widget.id, ExtList.popular);
      return true;
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok == null) {
      // Логин уже сохранён: показываем и «Выйти».
      await _load();
      return;
    }
    toast(context, tr('Логин сохранён. Откройте закрытую главу: не откроется — проверьте логин и пароль.'));
    if (context.canPop()) context.pop();
  }

  Future<void> _disconnect() async {
    final s = source!;
    if (!await confirm(
          context,
          tr('Отключить «{0}»?', [s.name]),
          tr('Скачанные главы и место чтения останутся. Новые главы оттуда не откроются.'),
          action: tr('Отключить'),
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final ok = await guard(context, () async {
      await ref.read(extensionsProvider).remove(s.pkg);
      return true;
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok != null) context.go('/manga');
  }

  Future<void> _leave() async {
    final a = _auto;
    setState(() => busy = true);
    await guard(context, () async {
      if (a != null) await engine.setPref(widget.id, a, 'check', false);
      if (_login case final l?) await engine.setPref(widget.id, l, 'text', '');
      if (_secret case final s?) await engine.setPref(widget.id, s, 'text', '');
      if (!await engine.signOut(widget.id) && mounted) {
        toast(context, tr('Логин и пароль стёрты. Сам сайт может ещё какое-то время помнить вход.'));
      }
    });
    _name.clear();
    _pass.clear();
    await _load();
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = pagePadding(context), t = Theme.of(context), s = source, l = prefs;
    final form = l != null && _login != null && _secret != null;
    return Scaffold(
      appBar: AppBar(title: Text(s == null ? tr('Настройки сайта') : tr('Настройки: {0}', [s.name]))),
      body: s == null || l == null
          ? error == null
                ? const Loading()
                : EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: tr('Настройки не открылись'),
                    text: error,
                    action: tr('Повторить'),
                    onAction: () => _load(first: true),
                    second: s == null || s.pkg.isEmpty ? null : tr('Отключить сайт'),
                    onSecond: _disconnect,
                  )
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (busy) const LinearProgressIndicator(minHeight: 2) else const SizedBox(height: 2),
                if (form) ...[
                  SectionHeader(tr('Вход на сайт')),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: p),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _name,
                              autofillHints: const [AutofillHints.username],
                              decoration: InputDecoration(labelText: tr('Логин или почта')),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _pass,
                              obscureText: !shown,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => busy ? null : _enter(),
                              decoration: InputDecoration(
                                labelText: tr('Пароль'),
                                suffixIcon: IconButton(
                                  tooltip: shown ? tr('Скрыть пароль') : tr('Показать пароль'),
                                  icon: Icon(
                                    shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  ),
                                  onPressed: () => setState(() => shown = !shown),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(
                                'Аккаунт заводится на самом сайте. Логин и пароль хранятся на этом устройстве без шифрования, они доступны и другим подключённым сайтам. Не берите пароль, который используете где-то ещё.',
                              ),
                              style: t.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 12,
                              children: [
                                FilledButton(
                                  onPressed: busy ? null : _enter,
                                  child: Text(tr('Войти в аккаунт')),
                                ),
                                if ('${l[_secret!].value ?? ''}'.isNotEmpty)
                                  TextButton(
                                    onPressed: busy ? null : _leave,
                                    child: Text(tr('Выйти из аккаунта')),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                if (widget.login && !form)
                  Padding(
                    padding: EdgeInsets.fromLTRB(p, 12, p, 4),
                    child: Text(
                      Platform.isAndroid
                          ? tr('Откройте сайт, войдите в свой аккаунт и вернитесь: главы откроются здесь.')
                          : tr(
                              'На компьютере войти на этот сайт из приложения нельзя. Читайте на самом сайте или выберите другой.',
                            ),
                    ),
                  ),
                if (s.home != null)
                  ListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: p),
                    leading: const Icon(Icons.public_rounded),
                    title: Text(tr('Открыть этот сайт')),
                    subtitle: Text(
                      Platform.isAndroid
                          ? tr('Войдите там в свой аккаунт или пройдите проверку, потом вернитесь сюда.')
                          : tr('Читать прямо на сайте. Вход в браузере на список манги не влияет.'),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => visitSite(context, s),
                  ),
                if (l.isEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                    child: Text(tr('Других настроек у этого сайта нет.')),
                  )
                else
                  ExpansionTile(
                    tilePadding: EdgeInsets.symmetric(horizontal: p),
                    initiallyExpanded: !form,
                    title: Text(tr('Дополнительно')),
                    children: [for (final (i, x) in l.indexed) _row(i, x, p)],
                  ),
                if (s.pkg.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(p, 16, p, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : _disconnect,
                        icon: const Icon(Icons.link_off_rounded),
                        label: Text(tr('Отключить сайт')),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _row(int i, ExtPref x, double p) {
    final pad = EdgeInsets.symmetric(horizontal: p);
    String named(Object? v) {
      final n = x.values.indexOf('$v');
      return n >= 0 && n < x.names.length ? x.names[n] : '$v';
    }

    final now = switch (x.type) {
      'list' => named(x.value),
      'multi' => (x.value! as List).map(named).join(', '),
      'text' => x.secret && '${x.value}'.isNotEmpty ? '••••••' : '${x.value}',
      _ => '',
    };
    var about = x.summary.replaceAll('%s', now).trim();
    if (x.secret && '${x.value}'.isNotEmpty) about = about.replaceAll('${x.value}', '••••••');
    final note = [if (now.isNotEmpty && !about.contains(now)) now, if (about.isNotEmpty) about].join('\n');
    if (x.type == 'check') {
      return SwitchListTile(
        contentPadding: pad,
        title: Text(x.title),
        subtitle: note.isEmpty ? null : Text(note),
        value: x.value == true,
        onChanged: busy ? null : (v) => _set(i, v),
      );
    }
    return ListTile(
      contentPadding: pad,
      title: Text(x.title),
      subtitle: note.isEmpty ? null : Text(note, maxLines: 6, overflow: TextOverflow.ellipsis),
      onTap: busy
          ? null
          : () async {
              final v = await showDialog<Object>(
                context: context,
                builder: (_) => x.type == 'text' ? _TextDialog(x) : _PickDialog(x),
              );
              if (v != null && mounted) await _set(i, v);
            },
    );
  }
}

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.pref);
  final ExtPref pref;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final text = TextEditingController(text: '${widget.pref.value ?? ''}');
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.pref.title),
    content: TextField(controller: text, autofocus: true, obscureText: widget.pref.secret),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
      FilledButton(onPressed: () => Navigator.pop(context, text.text), child: Text(tr('Сохранить'))),
    ],
  );
}

class _PickDialog extends StatefulWidget {
  const _PickDialog(this.pref);
  final ExtPref pref;
  @override
  State<_PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<_PickDialog> {
  late final many = widget.pref.type == 'multi';
  late final picked = many ? {for (final v in widget.pref.value! as List) '$v'} : {'${widget.pref.value}'};

  @override
  Widget build(BuildContext context) {
    final x = widget.pref;
    return AlertDialog(
      title: Text(x.title),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (i, v) in x.values.indexed)
              if (many)
                CheckboxListTile(
                  title: Text(i < x.names.length ? x.names[i] : v),
                  value: picked.contains(v),
                  onChanged: (on) => setState(() => on ?? false ? picked.add(v) : picked.remove(v)),
                )
              else
                ListTile(
                  leading: Icon(
                    picked.contains(v) ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  ),
                  title: Text(i < x.names.length ? x.names[i] : v),
                  onTap: () => Navigator.pop(context, v),
                ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Отмена'))),
        if (many)
          FilledButton(
            onPressed: () => Navigator.pop(context, picked.toList()),
            child: Text(tr('Сохранить')),
          ),
      ],
    );
  }
}
