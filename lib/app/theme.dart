import 'package:material_ui/material_ui.dart';

import '../features/prayer_times/prayer_models.dart';

/// ألوان دلالية ثابتة لا تتبع الثيم: كهرماني الفوات وبياض القوس.
abstract final class IwanColors {
  static const amber = Color(0xFF9A5F12);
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

  /// لون مقطع «غير مسجلة» في الإحصائيات: درجة من muted
  /// بتباين واضح على البطاقة (كان line بتباين ١٫٢–١٫٦
  /// شبه مختفٍ)، من عائلة الثيم نفسها.
  Color get unrecorded => Color.alphaBlend(muted.withValues(alpha: 0.78), card);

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
              background: Color(0xFFEFF3EA),
              card: Color(0xFFFCFDF9),
              ink: Color(0xFF14231D),
              muted: Color(0xFF52665A),
              primary: Color(0xFF0C6B4F),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFF7D5712),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFD9B45F),
              archA: Color(0xFF0A5C43),
              archB: Color(0xFF12805F),
              soft: Color(0xFFDCE9DE),
              line: Color(0xFFCBD8CC),
              nav: Color(0xFFFCFDF9),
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
              background: Color(0xFFEAF1EC),
              card: Color(0xFFFCFDF8),
              ink: Color(0xFF16302C),
              muted: Color(0xFF4C645E),
              primary: Color(0xFF0E6B66),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFF9C4221),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFD98E63),
              archA: Color(0xFF0C5A5E),
              archB: Color(0xFF1B5E7A),
              soft: Color(0xFFD7E7DF),
              line: Color(0xFFC2D8CE),
              nav: Color(0xFFFCFDF8),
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
              background: Color(0xFFEEF0F6),
              card: Color(0xFFFCFCFE),
              ink: Color(0xFF1A2138),
              muted: Color(0xFF525D7C),
              primary: Color(0xFF2E3A6E),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFF7D5712),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFE3C078),
              archA: Color(0xFF1B2748),
              archB: Color(0xFF3A4E86),
              soft: Color(0xFFDEE3F0),
              line: Color(0xFFC9D0E2),
              nav: Color(0xFFFCFCFE),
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
              accent: Color(0xFFD06A52),
              onAccent: Color(0xFF2A0E08),
              accentSoft: Color(0xFFE3C07A),
              archA: Color(0xFF3A2415),
              archB: Color(0xFF5A3420),
              soft: Color(0xFF33220F),
              line: Color(0xFF3D2B18),
              nav: Color(0xFF221709),
            )
          : const IwanPalette(
              id: IwanThemeId.manuscript,
              background: Color(0xFFF6F0E2),
              card: Color(0xFFFFFBF1),
              ink: Color(0xFF33241A),
              muted: Color(0xFF6B5638),
              primary: Color(0xFF6B3327),
              onPrimary: Color(0xFFFDF6E3),
              accent: Color(0xFF7A5210),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFD9B96E),
              archA: Color(0xFF5E2B25),
              archB: Color(0xFF7A3B2E),
              soft: Color(0xFFEDE3CC),
              line: Color(0xFFDECDA6),
              nav: Color(0xFFFFFBF1),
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
              background: Color(0xFFF3F1F8),
              card: Color(0xFFFDFCFF),
              ink: Color(0xFF2A2140),
              muted: Color(0xFF5D4F75),
              primary: Color(0xFF4F2E82),
              onPrimary: Color(0xFFFFFFFF),
              accent: Color(0xFF8E2455),
              onAccent: Color(0xFFFFFFFF),
              accentSoft: Color(0xFFE0A6C6),
              archA: Color(0xFF4E2596),
              archB: Color(0xFF6A3EC9),
              soft: Color(0xFFE7E1F2),
              line: Color(0xFFD3C6E8),
              nav: Color(0xFFFDFCFF),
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
        primaryContainer: Color.alphaBlend(
          palette.primary.withValues(alpha: 0.15),
          palette.card,
        ),
        onPrimaryContainer: brightness == Brightness.dark
            ? Color.lerp(palette.primary, palette.ink, 0.35)!
            : palette.primary,
        secondary: palette.accent,
        onSecondary: palette.onAccent,
        // حاوية التونال من عائلة primary نفسها لا من accent،
        // فيبان الزر الثانوي درجة فاتحة من زر الثيم الأساسي.
        secondaryContainer: Color.alphaBlend(
          palette.primary.withValues(alpha: 0.15),
          palette.card,
        ),
        onSecondaryContainer: brightness == Brightness.dark
            ? Color.lerp(palette.primary, palette.ink, 0.35)!
            : palette.primary,
        // accentSoft لون إبراز على القوس الداكن، لا لون نص أو
        // مؤشر على سطح فاتح؛ tertiary الفاتح من primary نفسه.
        tertiary: brightness == Brightness.light
            ? palette.primary
            : palette.accentSoft,
        onTertiary: brightness == Brightness.light
            ? palette.onPrimary
            : palette.onAccent,
        tertiaryContainer: palette.soft,
        onTertiaryContainer: palette.ink,
        error: brightness == Brightness.light
            ? const Color(0xFFB3261E)
            : const Color(0xFFF2B8B5),
        onError: brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF601410),
        errorContainer: brightness == Brightness.light
            ? const Color(0xFFF9DEDC)
            : const Color(0xFF8C1D18),
        onErrorContainer: brightness == Brightness.light
            ? const Color(0xFF410E0B)
            : const Color(0xFFF9DEDC),
        surface: palette.background,
        onSurface: palette.ink,
        onSurfaceVariant: palette.muted,
        surfaceContainerLowest: palette.card,
        surfaceContainerLow: palette.card,
        surfaceContainer: palette.card,
        surfaceContainerHigh: palette.soft,
        surfaceContainerHighest: Color.alphaBlend(
          palette.ink.withValues(alpha: 0.07),
          palette.soft,
        ),
        outline: palette.muted,
        outlineVariant: palette.line,
        surfaceTint: Colors.transparent,
      );
  // تأثير ضغط صريح في كل الثيمات: طبقة لونية قوية بما يكفي
  // ليراها المستخدم فورًا، لا موجة خافتة تذوب في لون البطاقة.
  WidgetStateProperty<Color?> pressOverlay(Color color) =>
      WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return color.withValues(alpha: 0.26);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return color.withValues(alpha: 0.14);
        }
        return null;
      });
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
  const buttonMinimum = Size(48, 48);
  // خط الأزرار من خط التطبيق نفسه، عريض وواضح، بلا تباعد حروف
  // (الافتراضي labelLarge خفيف 14 بتباعد يكسر اتصال العربية).
  final buttonTextStyle = WidgetStatePropertyAll(
    TextStyle(
      fontFamily: font.fontFamily,
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 15,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      height: 1.25,
    ),
  );
  // المعطّل درجة باهتة من عائلة الثيم، لا نسخة من المفعّل.
  WidgetStateProperty<Color?> disabledOnly(Color color) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? color : null,
      );

  return ThemeData(
    useMaterial3: true,
    // خط واحد للتطبيق كله؛ null يعني خط النظام.
    fontFamily: font.fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    extensions: [palette],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkRipple.splashFactory,
    splashColor: palette.primary.withValues(alpha: 0.26),
    highlightColor: palette.primary.withValues(alpha: 0.16),
    hoverColor: palette.primary.withValues(alpha: 0.10),
    focusColor: palette.primary.withValues(alpha: 0.16),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.background,
      foregroundColor: palette.ink,
      elevation: 0,
      centerTitle: true,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: Color.alphaBlend(
        palette.primary.withValues(alpha: 0.16),
        palette.soft,
      ),
      overlayColor: pressOverlay(palette.primary),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? palette.primary
              : palette.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font.fontFamily,
          fontFamilyFallback: const ['NotoSansArabic'],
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
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.line),
      ),
    ),
    // بلا تعبئة/نص مفروضين هنا: الممتلئ يأخذ primary/onPrimary
    // والتونال يأخذ درجة فاتحة من العائلة نفسها من مخطط الألوان،
    // فلا يطابق الثانوي الأساسي ولا المعطّل المفعّل.
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: disabledOnly(palette.soft),
        foregroundColor: disabledOnly(palette.muted),
        overlayColor: pressOverlay(palette.onPrimary),
        textStyle: buttonTextStyle,
        shape: WidgetStatePropertyAll(buttonShape),
        padding: const WidgetStatePropertyAll(buttonPadding),
        minimumSize: const WidgetStatePropertyAll(buttonMinimum),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.soft
              : palette.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.muted
              : palette.primary,
        ),
        overlayColor: pressOverlay(palette.primary),
        textStyle: buttonTextStyle,
        shape: WidgetStatePropertyAll(buttonShape),
        padding: const WidgetStatePropertyAll(buttonPadding),
        minimumSize: const WidgetStatePropertyAll(buttonMinimum),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.soft
              : Color.alphaBlend(
                  palette.primary.withValues(alpha: 0.06),
                  palette.card,
                ),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.muted
              : palette.primary,
        ),
        overlayColor: pressOverlay(palette.primary),
        textStyle: buttonTextStyle,
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? palette.line
                : palette.primary.withValues(alpha: 0.55),
          ),
        ),
        shape: WidgetStatePropertyAll(buttonShape),
        padding: const WidgetStatePropertyAll(buttonPadding),
        minimumSize: const WidgetStatePropertyAll(buttonMinimum),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.muted
              : palette.primary,
        ),
        overlayColor: pressOverlay(palette.primary),
        textStyle: buttonTextStyle,
        shape: WidgetStatePropertyAll(buttonShape),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
        minimumSize: const WidgetStatePropertyAll(buttonMinimum),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.muted
              : palette.primary,
        ),
        overlayColor: pressOverlay(palette.primary),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        // المعطّل مميّز عن المفعّل مختارًا كان أو لا: تعبئة
        // باهتة من العائلة ونص أخفت، لا نسخة من المفعّل.
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          final disabled = states.contains(WidgetState.disabled);
          if (states.contains(WidgetState.selected)) {
            return disabled
                ? Color.alphaBlend(
                    palette.primary.withValues(alpha: 0.32),
                    palette.card,
                  )
                : palette.primary;
          }
          return disabled ? palette.soft : palette.card;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          final disabled = states.contains(WidgetState.disabled);
          if (states.contains(WidgetState.selected) && !disabled) {
            return palette.onPrimary;
          }
          return disabled
              ? palette.muted.withValues(alpha: 0.55)
              : palette.muted;
        }),
        overlayColor: pressOverlay(palette.onPrimary),
        textStyle: buttonTextStyle,
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? palette.line.withValues(alpha: 0.6)
                : palette.line,
          ),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: palette.muted,
      textColor: palette.ink,
      selectedColor: palette.primary,
      selectedTileColor: palette.soft,
      minTileHeight: 52,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (states.contains(WidgetState.selected)) {
          return disabled ? palette.soft : palette.onPrimary;
        }
        return disabled ? palette.muted.withValues(alpha: 0.45) : palette.muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (states.contains(WidgetState.selected)) {
          return disabled
              ? Color.alphaBlend(
                  palette.primary.withValues(alpha: 0.32),
                  palette.card,
                )
              : palette.primary;
        }
        return disabled ? palette.soft.withValues(alpha: 0.55) : palette.soft;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? palette.line.withValues(alpha: 0.6)
            : palette.line,
      ),
      overlayColor: pressOverlay(palette.primary),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (states.contains(WidgetState.selected)) {
          return disabled
              ? Color.alphaBlend(
                  palette.primary.withValues(alpha: 0.32),
                  palette.card,
                )
              : palette.primary;
        }
        return disabled ? palette.soft.withValues(alpha: 0.55) : null;
      }),
      checkColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? palette.muted
            : palette.onPrimary,
      ),
      side: BorderSide(color: palette.muted, width: 1.6),
      overlayColor: pressOverlay(palette.primary),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (states.contains(WidgetState.selected)) {
          return disabled
              ? Color.alphaBlend(
                  palette.primary.withValues(alpha: 0.4),
                  palette.card,
                )
              : palette.primary;
        }
        return disabled ? palette.muted.withValues(alpha: 0.45) : palette.muted;
      }),
      overlayColor: pressOverlay(palette.primary),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.primary,
      thumbColor: palette.primary,
      inactiveTrackColor: palette.soft,
      overlayColor: palette.primary.withValues(alpha: 0.22),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.primary,
      linearTrackColor: palette.soft,
    ),
    dividerTheme: DividerThemeData(color: palette.line),
    chipTheme: ChipThemeData(
      backgroundColor: palette.soft,
      selectedColor: palette.primary,
      checkmarkColor: palette.onPrimary,
      side: BorderSide(color: palette.line),
      labelStyle: TextStyle(
        fontFamily: font.fontFamily,
        fontFamilyFallback: const ['NotoSansArabic'],
        color: palette.ink,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: font.fontFamily,
        fontFamilyFallback: const ['NotoSansArabic'],
        color: palette.onPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary, width: 1.8),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.ink,
      contentTextStyle: TextStyle(
        fontFamily: font.fontFamily,
        fontFamilyFallback: const ['NotoSansArabic'],
        color: palette.background,
      ),
      actionTextColor: palette.background,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
