import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import 'engine.dart';
import 'filter_names.dart';
import 'proven.dart';

/// Копия фильтров: «Отмена» не должна менять то, что уже применено. [clean] — без выбора человека.
ExtFilter copyFilter(ExtFilter f, {bool clean = false}) =>
    ExtFilter(
        f.type,
        f.name,
        value: f.base,
        up: f.baseUp,
        values: f.values,
        items: [for (final x in f.items) copyFilter(x, clean: clean)],
      )
      ..value = clean ? f.base : f.value
      ..up = clean ? f.baseUp : f.up;

/// Фильтры самого источника. Возвращает новый список или null, если человек передумал.
Future<List<ExtFilter>?> showSourceFilters(
  BuildContext context,
  List<ExtFilter> filters, {
  required Future<List<ExtFilter>?> Function({bool quiet}) reload,
}) => showModalBottomSheet<List<ExtFilter>>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  showDragHandle: true,
  builder: (_) => _Sheet([for (final f in filters) copyFilter(f)], reload),
);

/// Вид списка без выбранных значений: по нему видно, что сайт дослал жанры.
String filterShape(List<ExtFilter> l) =>
    [for (final f in l) '${f.type}:${f.name}:${f.values.length}(${filterShape(f.items)})'].join('|');

/// Сайт просит нажать «Сбросить», чтобы получить жанры. Делаем это за человека, а саму просьбу не показываем.
bool asksReset(ExtFilter f) =>
    f.type == 'header' &&
    RegExp(
      r'\breset|сброс|restablecer|reiniciar|redefinir|réinitialiser|zurücksetzen|sıfırla|đặt lại|重置|リセット|초기화|إعادة',
      caseSensitive: false,
    ).hasMatch(f.name);

/// Переносит выбор на свежий список сайта по названиям: номера пунктов меняются, когда приходят жанры.
/// [lost] — что из выбранного человеком на сайте не нашлось.
({List<ExtFilter> list, int lost}) carryFilters(List<ExtFilter> from, List<ExtFilter> to) {
  String key(ExtFilter f) => '${f.type}:${f.name}';
  final old = <String, List<ExtFilter>>{};
  for (final f in from) {
    (old[key(f)] ??= []).add(f);
  }
  final out = <ExtFilter>[];
  var lost = 0;
  for (final t in to) {
    final f = copyFilter(t, clean: true), same = old[key(t)];
    out.add(f);
    if (same == null || same.isEmpty) continue;
    final was = same.removeAt(0);
    if (!was.changed) continue;
    switch (t.type) {
      case 'group':
        final r = carryFilters(was.items, t.items);
        lost += r.lost;
        out.last = ExtFilter(t.type, t.name, items: r.list);
      case 'select' || 'sort':
        final i = was.value;
        if (i is! int || i < 0 || i >= was.values.length) break;
        final k = i < t.values.length && t.values[i] == was.values[i] ? i : t.values.indexOf(was.values[i]);
        if (k < 0) {
          lost++;
        } else {
          f
            ..value = k
            ..up = was.up;
        }
      default:
        f.value = was.value;
    }
  }
  return (list: out, lost: lost + old.values.expand((l) => l).where((f) => f.changed).length);
}

/// Сколько фильтров выбрал человек.
int changedFilters(List<ExtFilter> l) {
  var n = 0;
  for (final f in l) {
    n += f.type == 'group' ? changedFilters(f.items) : (f.changed ? 1 : 0);
  }
  return n;
}

class _Sheet extends StatefulWidget {
  const _Sheet(this.filters, this.reload);

  final Future<List<ExtFilter>?> Function({bool quiet}) reload;
  final List<ExtFilter> filters;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late var filters = widget.filters;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  /// Жанры приходят с сайта отдельно. Ждём их сами и сохраняем то, что человек уже успел выбрать.
  Future<void> _wait() async {
    for (var i = 0; i < 6 && mounted; i++) {
      final need = filters.any(asksReset);
      if (!need && i > 1) break;
      if (need != loading) setState(() => loading = need);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      final l = await widget.reload(quiet: true);
      if (!mounted) return;
      if (l == null || filterShape(l) == filterShape(filters)) continue;
      setState(() => filters = carryFilters(filters, l).list);
    }
    if (mounted && loading) setState(() => loading = false);
  }

  /// Выбор стирается сразу, а свежий список сайта вливается, когда придёт.
  Future<void> _reset() async {
    setState(() {
      loading = true;
      filters = [for (final f in filters) copyFilter(f, clean: true)];
      find.clear();
      round++;
    });
    final l = await widget.reload();
    if (!mounted) return;
    setState(() {
      loading = false;
      if (l != null) filters = carryFilters(filters, l).list;
    });
    if (filters.any(asksReset)) await _wait();
  }

  /// Больше стольких кнопок сразу не показываем: у некоторых сайтов тысячи меток.
  static const _few = 60;
  final find = <String, String>{};

  /// Номер сброса: поля ввода создаются заново со старыми значениями.
  int round = 0;

  /// Поле остаётся собой, когда сайт дослал жанры: прокрутка и раскрытые группы не сбиваются.
  Iterable<(String, ExtFilter)> _keyed() sync* {
    final n = <String, int>{};
    for (final f in filters) {
      final k = '$round ${f.type} ${f.name} ${f.values.length}';
      yield ('$k ${n[k] = (n[k] ?? 0) + 1}', f);
    }
  }

  /// Жанры и метки кнопками: видно сразу много. Первое нажатие — обязательно, второе — без этого.
  Widget _chip(ExtFilter f, String name) {
    final c = Theme.of(context).colorScheme, no = f.type == 'tri' && f.value == 2;
    return FilterChip(
      label: Text(
        name,
        style: no ? TextStyle(color: c.error, decoration: TextDecoration.lineThrough) : null,
      ),
      tooltip: no ? tr('без этого') : null,
      selected: f.value == true || f.value == 1,
      onSelected: (_) =>
          setState(() => f.value = f.type == 'check' ? f.value != true : (((f.value as int?) ?? 0) + 1) % 3),
    );
  }

  Widget _group(ExtFilter f) {
    final used = changedFilters(f.items), names = filterLabels([for (final x in f.items) x.name]);
    final label = {for (final (i, x) in f.items.indexed) x: names[i]};
    final small = f.items.every((x) => x.type == 'check' || x.type == 'tri');
    final q = normalize(find[f.name] ?? '');
    bool on(ExtFilter x) => x.value == true || x.value == 1 || x.value == 2;
    // Выбранное всегда на виду, даже если список длинный.
    final can = f.items.where((x) => !neverTag(x.name)).toList();
    final shown = f.items.length <= _few
        ? can
        : [...can.where(on), ...can.where((x) => !on(x) && normalize('${x.name} ${label[x]}').contains(q))];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(used == 0 ? filterLabel(f.name) : '${filterLabel(f.name)}: $used'),
      children: small
          ? [
              if (f.items.any((x) => x.type == 'tri'))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    tr('Нажмите один раз — обязательно, второй — исключить.'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (f.items.length > _few) ...[
                TextFormField(
                  key: ValueKey('find $round ${f.name}'),
                  initialValue: find[f.name],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Найти в списке'),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => find[f.name] = v),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final x in shown.take(_few)) _chip(x, label[x]!)],
              ),
              if (shown.isEmpty) Text(tr('Ничего не нашлось')),
              if (shown.length > _few)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    tr('Ещё {0}: найдите по названию.', [shown.length - _few]),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ]
          : [for (final x in can) _one(x)],
    );
  }

  Widget _one(ExtFilter f) {
    final t = Theme.of(context);
    return switch (f.type) {
      'line' => const Divider(),
      'select' => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DropdownButtonFormField<int>(
          initialValue: f.values.isEmpty ? null : ((f.value as int?) ?? 0).clamp(0, f.values.length - 1),
          isExpanded: true,
          decoration: InputDecoration(labelText: filterLabel(f.name)),
          items: [
            for (final (i, v) in filterLabels(f.values, options: true).indexed)
              if (i == f.value || !neverTag(f.values[i]))
                DropdownMenuItem(
                  value: i,
                  child: Text(v, overflow: TextOverflow.ellipsis),
                ),
          ],
          onChanged: (v) => setState(() => f.value = v),
        ),
      ),
      'text' => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextFormField(
          initialValue: '${f.value ?? ''}',
          decoration: InputDecoration(labelText: filterLabel(f.name)),
          onChanged: (v) => f.value = v,
        ),
      ),
      'check' => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(filterLabel(f.name)),
        value: f.value == true,
        onChanged: (v) => setState(() => f.value = v ?? false),
      ),
      // Три состояния: всё равно, обязательно, без этого.
      'tri' => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(filterLabel(f.name)),
        trailing: Text(
          [tr('всё равно'), tr('обязательно'), tr('без этого')][(f.value as int?) ?? 0],
          style: t.textTheme.labelLarge!.copyWith(
            color: f.value == 1
                ? t.colorScheme.primary
                : f.value == 2
                ? t.colorScheme.error
                : t.colorScheme.onSurfaceVariant,
          ),
        ),
        onTap: () => setState(() => f.value = (((f.value as int?) ?? 0) + 1) % 3),
      ),
      'sort' => Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: switch (f.value) {
                final int i when i >= 0 && i < f.values.length => i,
                _ => null,
              },
              isExpanded: true,
              decoration: InputDecoration(labelText: filterLabel(f.name)),
              items: [
                for (final (i, v) in filterLabels(f.values, options: true).indexed)
                  if (i == f.value || !neverTag(f.values[i]))
                    DropdownMenuItem(
                      value: i,
                      child: Text(v, overflow: TextOverflow.ellipsis),
                    ),
              ],
              onChanged: (v) => setState(() => f.value = v),
            ),
          ),
          IconButton(
            tooltip: f.up ? tr('По возрастанию') : tr('По убыванию'),
            icon: Icon(f.up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
            onPressed: () => setState(() => f.up = !f.up),
          ),
        ],
      ),
      'group' => _group(f),
      _ => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(f.name, style: t.textTheme.bodySmall),
      ),
    };
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    builder: (_, scroll) => Column(
      children: [
        if (loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [
              for (final (key, f) in _keyed())
                if (!asksReset(f) && !neverTag(f.name)) KeyedSubtree(key: ValueKey(key), child: _one(f)),
              if (filters.any(asksReset))
                loading
                    ? Text(tr('Жанры загружаются с сайта…'))
                    : Row(
                        children: [
                          Expanded(child: Text(tr('Сайт пока не прислал жанры.'))),
                          TextButton(onPressed: _wait, child: Text(tr('Спросить ещё раз'))),
                        ],
                      ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: Row(
            children: [
              TextButton(onPressed: loading ? null : _reset, child: Text(tr('Сбросить'))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, filters),
                  child: Text(tr('Показать')),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
