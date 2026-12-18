import 'package:material_ui/material_ui.dart';

/// ألوان إيوان: أخضر زمردي عميق مع لمسات رملية وذهبية هادئة.
abstract final class IwanColors {
  static const emerald = Color(0xFF0C5B47);
  static const deepTeal = Color(0xFF083F3A);
  static const gold = Color(0xFFC2A15C);
  static const sand = Color(0xFFE8DCC3);

  /// بطاقة القوس: زمردي عميق ثابت في الوضعين، حتى لا تظهر
  /// فاتحة جدًا في الوضع الداكن (لون primary الداكن نعناعي فاتح).
  static const heroBackground = emerald;
  static const heroBackgroundDark = Color(0xFF0A4A3A);
  static const heroForeground = Colors.white;
}

ThemeData iwanLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: IwanColors.emerald,
    brightness: Brightness.light,
  ).copyWith(secondary: IwanColors.gold, tertiary: IwanColors.sand);
  return _baseTheme(scheme);
}

ThemeData iwanDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: IwanColors.emerald,
    brightness: Brightness.dark,
  ).copyWith(secondary: IwanColors.gold, tertiary: IwanColors.sand);
  return _baseTheme(scheme);
}

ThemeData _baseTheme(ColorScheme scheme) {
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
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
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
