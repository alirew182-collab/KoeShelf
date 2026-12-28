import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/language.dart';
import '../../app/providers.dart';
import '../../shared/widgets.dart';
import '../../core/database/database.dart';
import '../../core/i18n.dart';

/// Самый первый экран: на каком языке показывать приложение.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context), wide = isWide(context);
    Widget card(String code, String name, String text) => Semantics(
      button: true,
      child: Material(
        color: t.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: code == lang ? t.colorScheme.primary : t.colorScheme.outlineVariant,
            width: code == lang ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          autofocus: code == lang,
          onTap: () => changeLanguage(ref, code),
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: t.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(text, style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
    final cards = [
      card('ru', 'Русский', 'Русские названия, переводы, озвучки и сайты'),
      card('en', 'English', 'English titles, translations, narrations and websites'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/icons/app.png', width: 56),
                  const SizedBox(height: 24),
                  Text('Выберите язык\nChoose your language', style: t.textTheme.headlineMedium),
                  const SizedBox(height: 28),
                  if (wide)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 16),
                          Expanded(child: cards[1]),
                        ],
                      ),
                    )
                  else
                    for (final c in cards)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: SizedBox(width: double.infinity, child: c),
                      ),
                  const SizedBox(height: 18),
                  Text(
                    'Язык можно поменять в настройках · You can change it in Settings',
                    style: t.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Второй и последний шаг: с чего начать. Каналы подключаются сами, список — в «Озвучке манги».
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key, required this.go});

  /// Открывает выбранный раздел: экран стоит выше маршрутов приложения.
  final void Function(String route) go;
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool busy = false;

  Future<void> _start(String route) async {
    if (busy) return;
    setState(() => busy = true);
    final c = ref.read(channelsProvider), settings = ref.read(settingsProvider.notifier);
    final db = ref.read(dbProvider);
    final list = await (db.select(
      db.channels,
    )..where((t) => t.state.equals('candidate') & t.language.equals(lang))).get();
    for (final x in list) {
      await c.setState(x.id, 'tracked');
      // Человек эти каналы не выбирал: они наполняют полки, но не присылают уведомления.
      await (db.update(
        db.channels,
      )..where((t) => t.id.equals(x.id))).write(const ChannelsCompanion(notify: Value(false)));
    }
    // Список ещё не загрузился — каналы подключатся при следующем запуске.
    if (list.isNotEmpty) await settings.set('auto_channels', 1);
    widget.go(route);
    await settings.set('onboarded', true);
    if (list.isNotEmpty) await c.refreshAll(force: true, lookups: 120);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/icons/app.png', width: 56),
                  const SizedBox(height: 20),
                  Text(tr('С чего начнём?'), style: t.textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(tr('Остальное всегда рядом, в меню.'), style: t.textTheme.bodyLarge),
                  const SizedBox(height: 22),
                  for (final (icon, name, text, route) in [
                    (Icons.auto_stories_rounded, tr('Читать'), tr('Манга, манхва и книги'), '/catalog'),
                    (Icons.live_tv_rounded, tr('Смотреть'), tr('Аниме и видео'), '/anime'),
                    (
                      Icons.headphones_rounded,
                      tr('Слушать озвучку'),
                      tr('Манга, которую читают вслух'),
                      '/dubs',
                    ),
                    (Icons.explore_outlined, tr('Просто посмотреть'), tr('Главный экран'), '/'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          leading: Icon(icon, size: 30, color: t.colorScheme.primary),
                          title: Text(name, style: t.textTheme.titleLarge),
                          subtitle: Text(text),
                          enabled: !busy,
                          onTap: () => _start(route),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
