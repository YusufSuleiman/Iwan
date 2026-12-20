// اختبارات منتقي الخطوط: الافتراضي خط النظام، الحفظ والاسترجاع،
// وتطبيق الخط المختار على ثيم التطبيق كله.
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';

void main() {
  test('default font is system font', () {
    expect(const AppSettings().fontId, IwanFontId.system);
    expect(IwanFontId.system.fontFamily, isNull);
  });

  test('every bundled font option has a family name', () {
    for (final font in IwanFontId.values.skip(1)) {
      expect(font.fontFamily, isNotNull, reason: font.name);
      expect(font.fontFamily, isNotEmpty, reason: font.name);
    }
    // أسماء العائلات فريدة حتى لا يتصادم خطان في pubspec.
    final families = IwanFontId.values
        .map((f) => f.fontFamily)
        .whereType<String>()
        .toList();
    expect(families.toSet().length, families.length);
  });

  test('settings json round-trips the font', () {
    for (final font in IwanFontId.values) {
      final restored = AppSettings.fromJson(AppSettings(fontId: font).toJson());
      expect(restored.fontId, font);
    }
  });

  test('old settings json without font defaults to system', () {
    final json = const AppSettings().toJson()..remove('fontId');
    expect(AppSettings.fromJson(json).fontId, IwanFontId.system);
    json['fontId'] = 'unknown';
    expect(AppSettings.fromJson(json).fontId, IwanFontId.system);
  });

  test('copyWith changes only the font', () {
    final settings = const AppSettings(themeId: IwanThemeId.layli)
        .copyWith(fontId: IwanFontId.almarai);
    expect(settings.fontId, IwanFontId.almarai);
    expect(settings.themeId, IwanThemeId.layli);
  });

  test('theme applies the chosen font app-wide', () {
    final almarai = iwanLightTheme(IwanThemeId.emerald, IwanFontId.almarai);
    expect(almarai.textTheme.bodyMedium?.fontFamily, 'Almarai');
    expect(almarai.textTheme.headlineMedium?.fontFamily, 'Almarai');
    expect(almarai.primaryTextTheme.bodyMedium?.fontFamily, 'Almarai');

    final ruqaaDark = iwanDarkTheme(IwanThemeId.emerald, IwanFontId.arefRuqaa);
    expect(ruqaaDark.textTheme.bodyMedium?.fontFamily, 'ArefRuqaa');

    // خط النظام: لا عائلة مفروضة.
    final system = iwanLightTheme();
    expect(system.textTheme.bodyMedium?.fontFamily, isNot('Almarai'));
  });
}
