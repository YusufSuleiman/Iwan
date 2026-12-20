import 'package:material_ui/material_ui.dart';

import '../features/prayer_times/prayer_models.dart';

/// ألوان دلالية ثابتة لا تتبع الثيم: كهرماني الفوات وبياض القوس.
abstract final class IwanColors {
  static const amber = Color(0xFFC07A1E);
  static const amberDark = Color(0xFFE0A458);
  static const heroForeground = Colors.white;
}

/// لوحة ثيم كاملة لوضع واحد، من التصور المعتمد، في امتداد الثيم.
@immutable
class IwanPalette extends ThemeExtension<IwanPalette> {
  const IwanPalette({
    required this.id,
    required this.background,
    required this.card,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.archA,
    required this.archB,
    required this.soft,
    required this.line,
    required this.nav,
  });

  final IwanThemeId id;
  final Color background;
  final Color card;
  final Color ink;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color archA;
  final Color archB;
  final Color soft;
  final Color line;
  final Color nav;

  /// تدرّج القوس في البطاقات غير المرتبطة بسماء الصلاة.
  LinearGradient get archGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [archB, archA],
  );

  static IwanPalette of(BuildContext context) =>
      Theme.of(context).extension<IwanPalette>() ??
      iwanPalette(IwanThemeId.emerald, Brightness.light);

  @override
  IwanPalette copyWith({
    IwanThemeId? id,
    Color? background,
    Color? card,
    Color? ink,
    Color? muted,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? archA,
    Color? archB,
    Color? soft,
    Color? line,
    Color? nav,
  }) => IwanPalette(
    id: id ?? this.id,
    background: background ?? this.background,
    card: card ?? this.card,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentSoft: accentSoft ?? this.accentSoft,
    archA: archA ?? this.archA,
    archB: archB ?? this.archB,
    soft: soft ?? this.soft,
    line: line ?? this.line,
    nav: nav ?? this.nav,
  );

  @override
  IwanPalette lerp(ThemeExtension<IwanPalette>? other, double t) {
    if (other is! IwanPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return IwanPalette(
      id: t < 0.5 ? id : other.id,
      background: c(background, other.background),
      card: c(card, other.card),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      accentSoft: c(accentSoft, other.accentSoft),
      archA: c(archA, other.archA),
      archB: c(archB, other.archB),
      soft: c(soft, other.soft),
      line: c(line, other.line),
      nav: c(nav, other.nav),
    );
  }
}

/// لوحات الثيمات الخمسة كما في التصور المعتمد، فاتحًا وداكنًا.
IwanPalette iwanPalette(IwanThemeId id, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (id) {
    IwanThemeId.emerald =>
      dark
          ? const IwanPalette(
              id: IwanThemeId.emerald,
              background: Color(0xFF0A1512),
              card: Color(0xFF14261F),
              ink: Color(0xFFEDF3EE),
              muted: Color(0xFF9DB0A5),
              primary: Color(0xFF1E9E74),
              onPrimary: Color(0xFF06231A),
              accent: Color(0xFFC9A24B),
              onAccent: Color(0xFF231A05),
              accentSoft: Color(0xFFE8C877),
              archA: Color(0xFF0E4D3A),
              archB: Color(0xFF17795A),
              soft: Color(0xFF1A2F26),
              line: Color(0xFF22382E),
              nav: Color(0xFF101E19),
            )
          : const IwanPalette(
              id: IwanThemeId.emerald,
              background: Color(0xFFF4F1E8),
              card: Color(0xFFFFFFFF),
              ink: Color(0xFF14231D),
              muted: Color(0xFF68766E),
              primary: Color(0xFF0C6B4F),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFFB98A2F),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFE8C877),
              archA: Color(0xFF0A5C43),
              archB: Color(0xFF12805F),
              soft: Color(0xFFE3EFE8),
              line: Color(0xFFE4DFD0),
              nav: Color(0xFFFFFFFF),
            ),
    IwanThemeId.andalusi =>
      dark
          ? const IwanPalette(
              id: IwanThemeId.andalusi,
              background: Color(0xFF0B1B1E),
              card: Color(0xFF12262A),
              ink: Color(0xFFEEF4F0),
              muted: Color(0xFF9DB4B5),
              primary: Color(0xFF2AA198),
              onPrimary: Color(0xFF04201D),
              accent: Color(0xFFE07A4A),
              onAccent: Color(0xFF2A1206),
              accentSoft: Color(0xFFF0A37E),
              archA: Color(0xFF0D4F52),
              archB: Color(0xFF1B3A6B),
              soft: Color(0xFF17333A),
              line: Color(0xFF1E3A40),
              nav: Color(0xFF0F2126),
            )
          : const IwanPalette(
              id: IwanThemeId.andalusi,
              background: Color(0xFFF7F2E7),
              card: Color(0xFFFFFDF7),
              ink: Color(0xFF1D2A2E),
              muted: Color(0xFF68787C),
              primary: Color(0xFF0F6E6B),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFFC65D33),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFF0A37E),
              archA: Color(0xFF0D5F63),
              archB: Color(0xFF2456A6),
              soft: Color(0xFFE0EFEA),
              line: Color(0xFFE6DDCB),
              nav: Color(0xFFFFFDF7),
            ),
    IwanThemeId.layli =>
      dark
          ? const IwanPalette(
              id: IwanThemeId.layli,
              background: Color(0xFF070B18),
              card: Color(0xFF0E1528),
              ink: Color(0xFFE8ECFA),
              muted: Color(0xFF93A0C4),
              primary: Color(0xFF7C93E8),
              onPrimary: Color(0xFF0A1130),
              accent: Color(0xFFD9B36A),
              onAccent: Color(0xFF241A04),
              accentSoft: Color(0xFFF2D492),
              archA: Color(0xFF0B1226),
              archB: Color(0xFF22315E),
              soft: Color(0xFF182242),
              line: Color(0xFF1D2947),
              nav: Color(0xFF0B1224),
            )
          : const IwanPalette(
              id: IwanThemeId.layli,
              background: Color(0xFFE9EDF5),
              card: Color(0xFFFFFFFF),
              ink: Color(0xFF17203A),
              muted: Color(0xFF66708C),
              primary: Color(0xFF2B3A67),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFFB98A2F),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFF2D492),
              archA: Color(0xFF1B2748),
              archB: Color(0xFF3A4E86),
              soft: Color(0xFFE2E8F5),
              line: Color(0xFFD8DEEC),
              nav: Color(0xFFFFFFFF),
            ),
    IwanThemeId.manuscript =>
      dark
          ? const IwanPalette(
              id: IwanThemeId.manuscript,
              background: Color(0xFF1C140D),
              card: Color(0xFF281B11),
              ink: Color(0xFFF0E2C4),
              muted: Color(0xFFB39D77),
              primary: Color(0xFFC49A5C),
              onPrimary: Color(0xFF241605),
              accent: Color(0xFFB5523F),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFE3C07A),
              archA: Color(0xFF3A2415),
              archB: Color(0xFF5A3420),
              soft: Color(0xFF33220F),
              line: Color(0xFF3D2B18),
              nav: Color(0xFF221709),
            )
          : const IwanPalette(
              id: IwanThemeId.manuscript,
              background: Color(0xFFF1E6CC),
              card: Color(0xFFF8F0DA),
              ink: Color(0xFF3A2A18),
              muted: Color(0xFF7D6A4D),
              primary: Color(0xFF7A2E2E),
              onPrimary: Color(0xFFFDF6E3),
              accent: Color(0xFFA67C2E),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFE3C07A),
              archA: Color(0xFF5C3A21),
              archB: Color(0xFF7A4A28),
              soft: Color(0xFFEEE0BD),
              line: Color(0xFFDDCDA3),
              nav: Color(0xFFF8F0DA),
            ),
    IwanThemeId.violet =>
      dark
          ? const IwanPalette(
              id: IwanThemeId.violet,
              background: Color(0xFF150E24),
              card: Color(0xFF201736),
              ink: Color(0xFFF1EAFB),
              muted: Color(0xFFA99AC4),
              primary: Color(0xFFA78BFA),
              onPrimary: Color(0xFF1D0F3D),
              accent: Color(0xFFE8A2C8),
              onAccent: Color(0xFF33081F),
              accentSoft: Color(0xFFF3B8D4),
              archA: Color(0xFF3B1D6E),
              archB: Color(0xFF6D3FC0),
              soft: Color(0xFF2A1F47),
              line: Color(0xFF322457),
              nav: Color(0xFF1A1230),
            )
          : const IwanPalette(
              id: IwanThemeId.violet,
              background: Color(0xFFF3EFFA),
              card: Color(0xFFFFFFFF),
              ink: Color(0xFF2A1E3F),
              muted: Color(0xFF776A8F),
              primary: Color(0xFF6D3FC0),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFFC2457E),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFF3B8D4),
              archA: Color(0xFF5B2EA6),
              archB: Color(0xFF8B5CF6),
              soft: Color(0xFFECE2FA),
              line: Color(0xFFE0D4F2),
              nav: Color(0xFFFFFFFF),
            ),
  };
}

ThemeData iwanLightTheme([
  IwanThemeId id = IwanThemeId.emerald,
  IwanFontId font = IwanFontId.system,
]) => _themeFor(iwanPalette(id, Brightness.light), Brightness.light, font);

ThemeData iwanDarkTheme([
  IwanThemeId id = IwanThemeId.emerald,
  IwanFontId font = IwanFontId.system,
]) => _themeFor(iwanPalette(id, Brightness.dark), Brightness.dark, font);

ThemeData _themeFor(
  IwanPalette palette,
  Brightness brightness,
  IwanFontId font,
) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: brightness,
      ).copyWith(
        primary: palette.primary,
        onPrimary: palette.onPrimary,
        primaryContainer: palette.soft,
        onPrimaryContainer: palette.ink,
        secondary: palette.accent,
        onSecondary: palette.onAccent,
        secondaryContainer: palette.soft,
        onSecondaryContainer: palette.ink,
        tertiary: palette.accentSoft,
        surface: palette.background,
        onSurface: palette.ink,
        onSurfaceVariant: palette.muted,
        surfaceContainerLowest: palette.card,
        surfaceContainerLow: palette.card,
        surfaceContainer: palette.card,
        surfaceContainerHigh: palette.soft,
        surfaceContainerHighest: palette.soft,
        outline: palette.muted,
        outlineVariant: palette.line,
      );
  return ThemeData(
    useMaterial3: true,
    // خط واحد للتطبيق كله؛ null يعني خط النظام.
    fontFamily: font.fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    extensions: [palette],
    appBarTheme: AppBarTheme(
      backgroundColor: palette.background,
      foregroundColor: palette.ink,
      elevation: 0,
      centerTitle: true,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: palette.soft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? palette.primary
              : palette.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? palette.primary
              : palette.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: palette.soft,
        selectedForegroundColor: palette.primary,
        foregroundColor: palette.muted,
        side: BorderSide(color: palette.line),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.onPrimary
            : palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.primary
            : palette.soft,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.primary,
      thumbColor: palette.primary,
      inactiveTrackColor: palette.soft,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.primary,
      linearTrackColor: palette.soft,
    ),
    dividerTheme: DividerThemeData(color: palette.line),
    chipTheme: ChipThemeData(
      backgroundColor: palette.soft,
      side: BorderSide(color: palette.line),
      labelStyle: TextStyle(color: palette.ink),
    ),
  );
}
