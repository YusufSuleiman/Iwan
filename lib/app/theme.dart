import 'package:material_ui/material_ui.dart';

/// ألوان إيوان: أخضر زمردي عميق مع لمسات رملية وذهبية هادئة.
abstract final class IwanColors {
  static const emerald = Color(0xFF0C5B47);
  static const emeraldBright = Color(0xFF12805F);
  static const deepTeal = Color(0xFF083F3A);
  static const gold = Color(0xFFC2A15C);
  static const goldDark = Color(0xFFD3AC63);
  static const sand = Color(0xFFE8DCC3);
  static const mint = Color(0xFFDCE8D8);
  static const amber = Color(0xFFC07A1E);
  static const amberDark = Color(0xFFE0A458);

  /// تدرّج بطاقة القوس: زمردي حيّ إلى أخضر عميق، ثابت في الوضعين.
  static const heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [emeraldBright, deepTeal],
  );
  static const heroForeground = Colors.white;
}

ThemeData iwanLightTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: IwanColors.emerald,
        brightness: Brightness.light,
      ).copyWith(
        secondary: IwanColors.gold,
        tertiary: IwanColors.sand,
        surface: const Color(0xFFFAF5E9),
      );
  return _baseTheme(scheme);
}

ThemeData iwanDarkTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: IwanColors.emerald,
        brightness: Brightness.dark,
      ).copyWith(
        secondary: IwanColors.goldDark,
        tertiary: IwanColors.sand,
        surface: const Color(0xFF0B120F),
        surfaceContainerLow: const Color(0xFF141D18),
        surfaceContainer: const Color(0xFF141D18),
        surfaceContainerHigh: const Color(0xFF1A251E),
      );
  return _baseTheme(scheme);
}

ThemeData _baseTheme(ColorScheme scheme) {
  final isDark = scheme.brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: true,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: isDark
          ? IwanColors.emerald.withValues(alpha: 0.55)
          : IwanColors.mint,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, color: scheme.onSurface),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
