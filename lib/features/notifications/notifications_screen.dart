import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import '../../core/i18n.dart';

final _listProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.notifications)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
        ..limit(300))
      .watch();
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(_listProvider).value, db = ref.read(dbProvider), t = Theme.of(context);
    Future<void> read([int? id]) {
      final q = db.update(db.notifications);
      if (id != null) q.where((x) => x.id.equals(id));
      return q.write(const NotificationsCompanion(read: Value(true)));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Уведомления')),
        actions: [
          IconButton(
            tooltip: tr('Отметить прочитанными'),
            icon: const Icon(Icons.done_all_rounded),
            onPressed: l?.any((n) => !n.read) ?? false ? read : null,
          ),
          IconButton(
            tooltip: tr('Очистить уведомления'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: l?.isEmpty ?? true
                ? null
                : () async {
                    final ids = [for (final n in l!) n.id];
                    await (db.delete(db.notifications)..where((t) => t.id.isIn(ids))).go();
                    if (context.mounted) {
                      toast(
                        context,
                        tr('Уведомления очищены.'),
                        undo: () => db.batch(
                          (b) => b.insertAll(db.notifications, l, mode: InsertMode.insertOrIgnore),
                        ),
                      );
                    }
                  },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: l == null
          ? const Loading()
          : l.isEmpty
          ? EmptyState(
              icon: Icons.notifications_none_rounded,
              title: tr('Новостей пока нет'),
              text: tr('Здесь появятся новые озвучки, готовые загрузки и ошибки обновления.'),
            )
          : ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: pagePadding(context) - 16, vertical: 8),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final n = l[i];
                return ListTile(
                  leading: Icon(switch (n.kind) {
                    'error' => Icons.error_outline_rounded,
                    'chapter' => Icons.menu_book_rounded,
                    'download' => Icons.download_done_rounded,
                    _ => Icons.graphic_eq_rounded,
                  }, color: n.read ? t.colorScheme.onSurfaceVariant : t.colorScheme.primary),
                  title: Text(
                    n.title,
                    style: TextStyle(fontWeight: n.read ? FontWeight.w400 : FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${n.body}\n${formatAgo(n.createdAt)}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  onTap: () async {
                    await read(n.id);
                    if (n.route != null && n.route != '/notifications' && context.mounted) {
                      n.route!.startsWith(RegExp('/(watch|anime)/'))
                          ? context.push(n.route!)
                          : context.go(n.route!);
                    }
                  },
                );
              },
            ),
    );
  }
}
