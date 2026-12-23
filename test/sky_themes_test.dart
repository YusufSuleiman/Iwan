// اختبارات سماء القوس والثيمات: استيفاء الحدود، معاينات ما قبل
// الصلاة، حفظ الثيم، وتصيير كل ثيم فاتحًا وداكنًا.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/iwan_app.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/today/arch_sky.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:iwan/features/widget/home_widget_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

DayPrayerTimes _day(int day) => DayPrayerTimes(
  date: DateTime(2026, 12, day),
  hijriLabel: '٩ رجب ١٤٤٨ هـ',
  times: {
    PrayerId.fajr: DateTime(2026, 12, day, 5, 12),
    PrayerId.sunrise: DateTime(2026, 12, day, 6, 45),
    PrayerId.dhuhr: DateTime(2026, 12, day, 11, 52),
    PrayerId.asr: DateTime(2026, 12, day, 14, 40),
    PrayerId.maghrib: DateTime(2026, 12, day, 16, 58),
    PrayerId.isha: DateTime(2026, 12, day, 18, 21),
  },
);

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final high = la > lb ? la : lb;
  final low = la > lb ? lb : la;
  return (high + 0.05) / (low + 0.05);
}

void main() {
  group('arch sky interpolation', () {
    test('fajr dawn thread grows and stars fade across the window', () {
      final start = archSkyFor(PrayerId.fajr, 0);
      final mid = archSkyFor(PrayerId.fajr, 0.5);
      final end = archSkyFor(PrayerId.fajr, 1);
      expect(start.threadHeight, lessThan(mid.threadHeight));
      expect(mid.threadHeight, lessThan(end.threadHeight));
      expect(start.stars, greaterThan(mid.stars));
      expect(mid.stars, greaterThan(end.stars));
      expect(start.sunOpacity, 0);
      expect(end.sunOpacity, 1);
      expect(start.phaseLabel, 'خيط الفجر الأول');
      expect(end.phaseLabel, 'الإسفار');
    });

    test('dhuhr sun is high, asr lowers, maghrib sets, isha is night', () {
      expect(archSkyFor(PrayerId.dhuhr, 0).sunY, lessThan(0.25));
      expect(
        archSkyFor(PrayerId.asr, 1).sunY,
        greaterThan(archSkyFor(PrayerId.asr, 0).sunY),
      );
      expect(archSkyFor(PrayerId.maghrib, 1).sunOpacity, lessThan(0.2));
      final isha = archSkyFor(PrayerId.isha, 0.9);
      expect(isha.stars, greaterThan(0.9));
      expect(isha.moonOpacity, greaterThan(0.9));
      expect(isha.sunOpacity, 0);
    });

    test('progress clamps outside the window', () {
      expect(archSkyFor(PrayerId.asr, -1).progress, 0);
      expect(archSkyFor(PrayerId.asr, 2).progress, 1);
    });

    test('resolve uses actual window progress', () {
      final sky = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 15, 49), // منتصف العصر تقريبًا
      );
      expect(sky.prayer, PrayerId.asr);
      expect(sky.isPreview, isFalse);
      expect(sky.progress, closeTo(0.5, 0.02));
    });

    test('before fajr previews the dawn thread approaching', () {
      final far = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 2, 0),
      );
      final near = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 5, 0),
      );
      expect(far.prayer, PrayerId.fajr);
      expect(far.isPreview, isTrue);
      expect(near.progress, greaterThan(far.progress));
      expect(near.threadHeight, greaterThan(far.threadHeight));
    });

    test('between sunrise and dhuhr previews daytime', () {
      final sky = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 9, 0),
      );
      expect(sky.prayer, PrayerId.dhuhr);
      expect(sky.isPreview, isTrue);
      expect(sky.stars, 0);
      expect(sky.sunOpacity, 1);
    });

    test('after isha the night deepens until next fajr', () {
      final early = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 19, 0),
      );
      final late = resolveArchSky(
        today: _day(20),
        tomorrow: _day(21),
        now: DateTime(2026, 12, 20, 23, 30),
      );
      expect(early.prayer, PrayerId.isha);
      expect(late.prayer, PrayerId.isha);
      expect(late.progress, greaterThan(early.progress));
      expect(late.stars, greaterThanOrEqualTo(early.stars));
    });
  });

  group('themes', () {
    test('settings JSON round-trips theme, old JSON defaults emerald', () {
      const settings = AppSettings(themeId: IwanThemeId.violet);
      expect(
        AppSettings.fromJson(settings.toJson()).themeId,
        IwanThemeId.violet,
      );
      final old = settings.toJson()..remove('themeId');
      expect(AppSettings.fromJson(old).themeId, IwanThemeId.emerald);
    });

    test('every theme has distinct light and dark palettes', () {
      for (final id in IwanThemeId.values) {
        final light = iwanPalette(id, Brightness.light);
        final dark = iwanPalette(id, Brightness.dark);
        expect(light.id, id);
        expect(dark.id, id);
        expect(light.background, isNot(dark.background));
        expect(iwanLightTheme(id).brightness, Brightness.light);
        expect(iwanDarkTheme(id).brightness, Brightness.dark);
        expect(
          iwanLightTheme(id).extension<IwanPalette>()!.primary,
          light.primary,
        );
      }
    });

    test('text contrast and press feedback are clear in every theme', () {
      for (final id in IwanThemeId.values) {
        for (final brightness in Brightness.values) {
          final palette = iwanPalette(id, brightness);
          final theme = brightness == Brightness.light
              ? iwanLightTheme(id)
              : iwanDarkTheme(id);
          expect(
            _contrast(palette.muted, palette.background),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness muted/background',
          );
          expect(
            _contrast(palette.muted, palette.card),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness muted/card',
          );
          expect(
            _contrast(palette.accent, palette.card),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness accent/card',
          );
          // الأسطح الفاتحة المشتقة (soft والخلفية) تحمل نصًا
          // وأيقونات أيضًا، لا البطاقة وحدها.
          for (final (fg, bg, label) in [
            if (brightness == Brightness.light) ...[
              (palette.muted, palette.soft, 'muted/soft'),
              (palette.accent, palette.background, 'accent/background'),
              (palette.accent, palette.soft, 'accent/soft'),
              (palette.primary, palette.background, 'primary/background'),
              (palette.primary, palette.soft, 'primary/soft'),
              (palette.ink, palette.soft, 'ink/soft'),
            ],
            (theme.colorScheme.error, palette.card, 'error/card'),
          ]) {
            expect(
              _contrast(fg, bg),
              greaterThanOrEqualTo(4.5),
              reason: '$id $brightness $label',
            );
          }
          expect(
            _contrast(theme.colorScheme.tertiary, palette.card),
            greaterThanOrEqualTo(3),
            reason: '$id $brightness tertiary/card',
          );
          expect(
            _contrast(palette.onPrimary, palette.primary),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness onPrimary/primary',
          );
          expect(theme.splashColor.a, greaterThanOrEqualTo(0.25));
          expect(theme.highlightColor.a, greaterThanOrEqualTo(0.15));
          final filledOverlay = theme.filledButtonTheme.style!.overlayColor!
              .resolve({WidgetState.pressed})!;
          expect(filledOverlay.a, greaterThanOrEqualTo(0.25));
          final textOverlay = theme.textButtonTheme.style!.overlayColor!
              .resolve({WidgetState.pressed})!;
          expect(textOverlay.a, greaterThanOrEqualTo(0.25));
          expect(theme.chipTheme.selectedColor, palette.primary);
          expect(theme.chipTheme.secondaryLabelStyle!.color, palette.onPrimary);
          // الأزرار من عائلة الثيم: التونال درجة فاتحة من
          // primary بنص primary، لا نسخة مشبعة من الممتلئ،
          // والمعطّل باهت لا مطابق للمفعّل، والخط عريض واضح
          // بلا تباعد حروف يكسر اتصال العربية.
          expect(theme.colorScheme.secondaryContainer, isNot(palette.primary));
          if (brightness == Brightness.light) {
            expect(theme.colorScheme.onSecondaryContainer, palette.primary);
          }
          expect(
            _contrast(
              theme.colorScheme.onSecondaryContainer,
              theme.colorScheme.secondaryContainer,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness tonal text/container',
          );
          final filledStyle = theme.filledButtonTheme.style!;
          expect(
            filledStyle.backgroundColor!.resolve({WidgetState.disabled}),
            palette.soft,
          );
          expect(
            filledStyle.foregroundColor!.resolve({WidgetState.disabled}),
            palette.muted,
          );
          // المعطّل باهت في كل أنواع الأزرار، لا الممتلئ وحده،
          // والمجزّأ المختار وزر البطل وإجراء SnackBar مقروءة.
          for (final style in [
            theme.textButtonTheme.style!,
            theme.outlinedButtonTheme.style!,
            theme.iconButtonTheme.style!,
            theme.elevatedButtonTheme.style!,
          ]) {
            expect(
              style.foregroundColor!.resolve({WidgetState.disabled}),
              palette.muted,
            );
            expect(style.foregroundColor!.resolve({}), isNot(palette.muted));
          }
          final segmented = theme.segmentedButtonTheme.style!;
          expect(
            _contrast(
              segmented.foregroundColor!.resolve({WidgetState.selected})!,
              segmented.backgroundColor!.resolve({WidgetState.selected})!,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness segmented selected',
          );
          expect(
            _contrast(
              brightness == Brightness.light ? palette.ink : palette.archA,
              palette.accentSoft,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness hero ink/accentSoft',
          );
          expect(
            _contrast(
              theme.snackBarTheme.actionTextColor!,
              theme.snackBarTheme.backgroundColor!,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '$id $brightness snackbar action',
          );
          for (final style in [
            filledStyle,
            theme.textButtonTheme.style!,
            theme.outlinedButtonTheme.style!,
            theme.segmentedButtonTheme.style!,
          ]) {
            final textStyle = style.textStyle!.resolve({})!;
            expect(textStyle.fontWeight, FontWeight.w700);
            expect(textStyle.fontSize, greaterThanOrEqualTo(15));
            expect(textStyle.letterSpacing, 0);
          }
        }
      }
    });

    test('widget data carries the theme id', () {
      final data = buildHomeWidgetData(
        days: [_day(20)],
        records: const [],
        numerals: NumeralSystem.arabicIndic,
        themeId: IwanThemeId.layli,
        now: DateTime(2026, 12, 20, 12),
      );
      expect(data['themeId'], 'layli');
    });

    testWidgets('choosing a theme persists and rethemes the app', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
        initialSettings: const AppSettings(themeId: IwanThemeId.emerald),
      );
      await state.refresh();
      await tester.pumpWidget(IwanApp(state: state));
      await tester.pump();
      Color scaffoldColor() =>
          Theme.of(tester.element(find.byType(Scaffold).first))
              .scaffoldBackgroundColor;
      final emeraldBg = scaffoldColor();

      // لا ننتظر إعادة جدولة الإشعارات في بيئة الاختبار؛
      // الحفظ والتبديل يحدثان قبلها.
      state.updateSettings(
        state.settings.copyWith(themeId: IwanThemeId.violet),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(scaffoldColor(), isNot(emeraldBg));

      final prefs = await SharedPreferences.getInstance();
      final saved = AppSettings.fromJson(
        jsonDecode(prefs.getString('app_settings_v1')!) as Map<String, dynamic>,
      );
      expect(saved.themeId, IwanThemeId.violet);
    });

    testWidgets('renders every theme light and dark', (tester) async {
      for (final id in IwanThemeId.values) {
        for (final brightness in Brightness.values) {
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('ar'),
              theme: brightness == Brightness.light
                  ? iwanLightTheme(id)
                  : iwanDarkTheme(id),
              home: Builder(
                builder: (context) {
                  final palette = IwanPalette.of(context);
                  return Scaffold(
                    body: Center(
                      child: Text(
                        '${id.arabicName} ${palette.primary}',
                        style: TextStyle(color: palette.ink),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pump();
          expect(find.textContaining(id.arabicName), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}
