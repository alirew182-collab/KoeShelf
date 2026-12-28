import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';

Map<int, String> get accents => {
  0xFFE8A04C: tr('Янтарь'),
  0xFFE5675F: tr('Киноварь'),
  0xFF5FB59A: tr('Нефрит'),
  0xFF6C9BE0: tr('Лазурь'),
  0xFFB88BE0: tr('Глициния'),
  0xFFD9C36A: tr('Бамбук'),
};

ThemeData buildTheme({required Brightness brightness, required Color accent, bool amoled = false}) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.neutral,
  );
  final onAccent = accent.computeLuminance() > 0.35 ? const Color(0xFF17130E) : Colors.white;
  final bg = amoled
      ? Colors.black
      : dark
      ? const Color(0xFF0E0F13)
      : const Color(0xFFF7F7F9);
  final surface = amoled
      ? const Color(0xFF0C0D10)
      : dark
      ? const Color(0xFF16181E)
      : Colors.white;
  final high = dark ? const Color(0xFF22252D) : const Color(0xFFECEDF1);
  // На светлом фоне сам акцент слишком бледен для текста.
  final accentText = dark ? accent : Color.lerp(accent, Colors.black, 0.42)!;
  final scheme = base.copyWith(
    primary: accentText,
    onPrimary: dark ? onAccent : Colors.white,
    primaryContainer: Color.alphaBlend(accent.withValues(alpha: dark ? 0.18 : 0.25), surface),
    onPrimaryContainer: accentText,
    secondaryContainer: Color.alphaBlend(accent.withValues(alpha: dark ? 0.16 : 0.22), surface),
    onSecondaryContainer: accentText,
    surface: bg,
    surfaceContainerLowest: bg,
    surfaceContainerLow: surface,
    surfaceContainer: surface,
    surfaceContainerHigh: high,
    surfaceContainerHighest: high,
    onSurface: dark ? const Color(0xFFEDEEF2) : const Color(0xFF1B1D23),
    onSurfaceVariant: dark ? const Color(0xFFA3A9B8) : const Color(0xFF5A6070),
    outlineVariant: dark ? const Color(0xFF272A33) : const Color(0xFFDCDEE5),
  );
  final t = ThemeData(colorScheme: scheme, fontFamily: 'Onest', scaffoldBackgroundColor: bg);
  final text = t.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return t.copyWith(
    textTheme: text.copyWith(
      displaySmall: text.displaySmall!.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 42,
        height: 1.1,
        letterSpacing: -1,
      ),
      headlineMedium: text.headlineMedium!.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 32,
        height: 1.15,
        letterSpacing: -0.6,
      ),
      headlineSmall: text.headlineSmall!.copyWith(fontWeight: FontWeight.w700, height: 1.2),
      titleLarge: text.titleLarge!.copyWith(fontWeight: FontWeight.w700, fontSize: 21, letterSpacing: -0.3),
      titleMedium: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall!.copyWith(fontWeight: FontWeight.w600, height: 1.25),
      bodySmall: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant, height: 1.3),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Onest',
        fontSize: 24,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: scheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: surface,
      selectedColor: scheme.primaryContainer,
      labelStyle: TextStyle(fontFamily: 'Onest', fontSize: 13, color: scheme.onSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: 'Onest', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 46),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: high,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    listTileTheme: ListTileThemeData(shape: shape, iconColor: scheme.onSurfaceVariant),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      constraints: const BoxConstraints(maxWidth: 640),
    ),
  );
}
