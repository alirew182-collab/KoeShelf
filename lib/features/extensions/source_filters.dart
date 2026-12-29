import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/text/normalize.dart';
import 'engine.dart';
import 'filter_names.dart';
import 'proven.dart';

/// Копия фильтров: «Отмена» не должна менять то, что уже применено.
ExtFilter copyFilter(ExtFilter f) => ExtFilter(
  f.type,
  f.name,
  value: f.value,
  up: f.up,
  values: f.values,
  items: [for (final x in f.items) copyFilter(x)],
);

/// Фильтры самого источника. Возвращает новый список или null, если человек передумал.
/// [clean] — как было на сайте до выбора: для «Сбросить».
Future<List<ExtFilter>?> showSourceFilters(
  BuildContext context,
  List<ExtFilter> filters,
  List<ExtFilter> clean, {
  required Future<List<ExtFilter>?> Function({bool quiet}) reload,
}) => showModalBottomSheet<List<ExtFilter>>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  showDragHandle: true,
  builder: (_) => _Sheet([for (final f in filters) copyFilter(f)], clean, reload),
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
/// [lost] — что из выбранного на сайте не нашлось.
({List<ExtFilter> list, int lost}) carryFilters(List<ExtFilter> from, List<ExtFilter> to) {
  final used = <ExtFilter>{}, out = <ExtFilter>[];
  var lost = 0;
  for (final t in to) {
    final f = copyFilter(t);
    out.add(f);
    final old = from.where((x) => x.type == t.type && x.name == t.name && !used.contains(x)).firstOrNull;
    if (old == null) continue;
    used.add(old);
    switch (t.type) {
      case 'group':
        final r = carryFilters(old.items, t.items);
        lost += r.lost;
        out.last = ExtFilter(t.type, t.name, items: r.list);
      case 'select' || 'sort':
        f.up = old.up;
        final i = old.value;
        if (i is! int || i < 0 || i >= old.values.length) break;
        final k = i < t.values.length && t.values[i] == old.values[i] ? i : t.values.indexOf(old.values[i]);
        k < 0 ? lost++ : f.value = k;
      default:
        f.value = old.value;
    }
  }
  bool chosen(ExtFilter f) => f.type == 'group'
      ? f.items.any(chosen)
      : f.type == 'check' && f.value == true || f.type == 'tri' && f.value != 0 && f.value != null;
  return (list: out, lost: lost + from.where((f) => !used.contains(f) && chosen(f)).length);
}

/// Сколько фильтров отличается от исходных.
int changedFilters(List<ExtFilter> a, List<ExtFilter> clean) {
  var n = 0;
  for (var i = 0; i < a.length && i < clean.length; i++) {
    n += a[i].type == 'group'
        ? changedFilters(a[i].items, clean[i].items)
        : a[i].value != clean[i].value || a[i].up != clean[i].up
        ? 1
        : 0;
  }
  return n;
}

class _Sheet extends StatefulWidget {
  const _Sheet(this.filters, this.clean, this.reload);

  final Future<List<ExtFilter>?> Function({bool quiet}) reload;
  final List<ExtFilter> filters, clean;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late var filters = widget.filters, clean = widget.clean;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  /// Жанры приходят с сайта отдельно. Ждём их сами и сохраняем то, что человек уже успел выбрать.
  Future<void> _wait() async {
    for (var i = 0; i < 6 && mounted; i++) {
      final need = clean.any(asksReset);
      if (!need && i > 1) break;
      if (need != loading) setState(() => loading = need);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      final l = await widget.reload(quiet: true);
      if (!mounted) return;
      if (l == null || filterShape(l) == filterShape(clean)) continue;
      setState(() {
        filters = carryFilters(filters, l).list;
        clean = l;
        round++;
      });
    }
    if (mounted && loading) setState(() => loading = false);
  }

  Future<void> _reset() async {
    setState(() => loading = true);
    final l = await widget.reload();
    if (!mounted) return;
    setState(() {
      loading = false;
      clean = l ?? clean;
      filters = [for (final f in clean) copyFilter(f)];
      round++;
    });
    if (clean.any(asksReset)) await _wait();
  }

  /// Больше стольких кнопок сразу не показываем: у некоторых сайтов тысячи меток.
  static const _few = 60;
  final find = <String, String>{};

  /// Номер сброса: поля ввода создаются заново со старыми значениями.
  int round = 0;

  /// Жанры и метки кнопками: видно сразу много. Первое нажатие — обязательно, второе — без этого.
  Widget _chip(ExtFilter f) {
    final c = Theme.of(context).colorScheme, no = f.type == 'tri' && f.value == 2;
    return FilterChip(
      label: Text(
        filterLabel(f.name),
        style: no ? TextStyle(color: c.error, decoration: TextDecoration.lineThrough) : null,
      ),
      tooltip: no ? tr('без этого') : null,
      selected: f.value == true || f.value == 1,
      onSelected: (_) =>
          setState(() => f.value = f.type == 'check' ? f.value != true : (((f.value as int?) ?? 0) + 1) % 3),
    );
  }

  Widget _group(ExtFilter f) {
    final i = filters.indexOf(f), used = changedFilters(f.items, clean[i].items);
    final small = f.items.every((x) => x.type == 'check' || x.type == 'tri');
    final q = normalize(find[f.name] ?? '');
    bool on(ExtFilter x) => x.value == true || x.value == 1 || x.value == 2;
    // Выбранное всегда на виду, даже если список длинный.
    final can = f.items.where((x) => !neverTag(x.name)).toList();
    final shown = f.items.length <= _few
        ? can
        : [
            ...can.where(on),
            ...can.where((x) => !on(x) && normalize('${x.name} ${filterLabel(x.name)}').contains(q)),
          ];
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
                TextField(
                  key: ValueKey('find ${f.name}'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Найти в списке'),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => find[f.name] = v),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(spacing: 8, runSpacing: 8, children: [for (final x in shown.take(_few)) _chip(x)]),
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
          : [for (final x in f.items) _one(x)],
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
            for (final (i, v) in f.values.indexed)
              DropdownMenuItem(
                value: i,
                child: Text(filterLabel(v), overflow: TextOverflow.ellipsis),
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
                for (final (i, v) in f.values.indexed)
                  DropdownMenuItem(
                    value: i,
                    child: Text(filterLabel(v), overflow: TextOverflow.ellipsis),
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
            key: ValueKey(round),
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [
              for (final f in filters)
                if (!asksReset(f)) _one(f),
              if (clean.any(asksReset))
                Text(
                  loading
                      ? tr('Жанры загружаются с сайта…')
                      : tr('Сайт пока не прислал жанры. Нажмите «Сбросить», чтобы спросить ещё раз.'),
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
