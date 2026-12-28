import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import 'engine.dart';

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
Future<List<ExtFilter>?> showSourceFilters(BuildContext context, List<ExtFilter> filters) =>
    showModalBottomSheet<List<ExtFilter>>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => _Sheet([for (final f in filters) copyFilter(f)]),
    );

class _Sheet extends StatefulWidget {
  const _Sheet(this.filters);
  final List<ExtFilter> filters;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  Widget _one(ExtFilter f) {
    final t = Theme.of(context);
    return switch (f.type) {
      'line' => const Divider(),
      'select' => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DropdownButtonFormField<int>(
          initialValue: f.values.isEmpty ? null : ((f.value as int?) ?? 0).clamp(0, f.values.length - 1),
          isExpanded: true,
          decoration: InputDecoration(labelText: f.name),
          items: [
            for (final (i, v) in f.values.indexed)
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
          decoration: InputDecoration(labelText: f.name),
          onChanged: (v) => f.value = v,
        ),
      ),
      'check' => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(f.name),
        value: f.value == true,
        onChanged: (v) => setState(() => f.value = v ?? false),
      ),
      // Три состояния: всё равно, обязательно, без этого.
      'tri' => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(f.name),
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
              decoration: InputDecoration(labelText: f.name),
              items: [
                for (final (i, v) in f.values.indexed)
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
      'group' => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(f.name),
        children: [for (final x in f.items) _one(x)],
      ),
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
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [for (final f in widget.filters) _one(f)],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, widget.filters),
              child: Text(tr('Показать')),
            ),
          ),
        ),
      ],
    ),
  );
}
