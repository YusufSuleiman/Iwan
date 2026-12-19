// لقطات الميزات الخمس (إعداد أول، ملخص أسبوعي، تعديل سجل،
// بحث مدينة، قبلة) فاتحًا وداكنًا لمراجعة التصميم.
//
// التشغيل: flutter test test/features_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/location/city_search.dart';
import 'package:iwan/features/onboarding/onboarding_screen.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/qibla/qibla.dart';
import 'package:iwan/features/records/day_detail_screen.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/stats/stats_screen.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _outputDir = '/home/hatch/workspace/your_files/iwan-features-screens';
const _fontFamily = 'NotoSansArabic';

Future<void> _loadFonts() async {
  final arabic = FontLoader(_fontFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final file = File(
      '/usr/share/fonts/truetype/noto/NotoSansArabic-$weight.ttf',
    );
    arabic.addFont(
      file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  }
  await arabic.load();
  final latin = FontLoader('NotoSansLatin');
  for (final name in ['NotoSans-Regular', 'NotoSans-Bold']) {
    final file = File('/usr/share/fonts/truetype/noto/$name.ttf');
    if (file.existsSync()) {
      latin.addFont(
        file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
  }
  await latin.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    File(
      '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
  );
  await icons.load();
}

ThemeData _withFont(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(
    fontFamily: _fontFamily,
    fontFamilyFallback: const ['NotoSansLatin'],
  ),
  primaryTextTheme: theme.primaryTextTheme.apply(
    fontFamily: _fontFamily,
    fontFamilyFallback: const ['NotoSansLatin'],
  ),
);

Widget _harness(ThemeMode mode, GlobalKey boundaryKey, Widget home) {
  return RepaintBoundary(
    key: boundaryKey,
    child: MaterialApp(
      title: 'إيوان',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _withFont(iwanLightTheme()),
      darkTheme: _withFont(iwanDarkTheme()),
      themeMode: mode,
      home: home,
    ),
  );
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_outputDir);
    await dir.create(recursive: true);
    await File('${dir.path}/$fileName')
        .writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

List<PrayerRecord> _sampleRecords() {
  final now = DateTime.now();
  final times = <PrayerId, (int, int)>{
    PrayerId.fajr: (5, 12),
    PrayerId.dhuhr: (11, 52),
    PrayerId.asr: (14, 40),
    PrayerId.maghrib: (16, 58),
    PrayerId.isha: (18, 21),
  };
  final records = <PrayerRecord>[];
  for (var offset = 13; offset >= 0; offset--) {
    final day = DateTime(now.year, now.month, now.day - offset);
    for (final prayer in PrayerId.obligatory) {
      if (offset == 0 && prayer != PrayerId.fajr && prayer != PrayerId.dhuhr) {
        continue;
      }
      if ((offset + prayer.index) % 9 == 4) continue;
      final (hour, minute) = times[prayer]!;
      final scheduled = DateTime(day.year, day.month, day.day, hour, minute);
      records.add(
        PrayerRecord(
          dateKey: dateKeyOf(day),
          prayer: prayer,
          prayed: true,
          scheduledAt: scheduled,
          prayedAt: scheduled.add(
            Duration(minutes: prayer == PrayerId.fajr ? 35 : 10),
          ),
          mosque: prayer == PrayerId.fajr || prayer == PrayerId.maghrib,
        ),
      );
    }
  }
  return records;
}

Future<AppState> _seededState({bool onboardingCompleted = true}) async {
  final state = AppState(
    repository: PrayerRepository(apiSource: FakePrayerSource()),
    recordsRepository: InMemoryRecordsRepository(_sampleRecords()),
    qadaRepository: InMemoryQadaRepository(),
    worshipRepository: InMemoryWorshipRepository(),
    onboardingCompleted: onboardingCompleted,
  );
  await state.refresh();
  return state;
}

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(_loadFonts);

  for (final (mode, suffix) in [
    (ThemeMode.light, 'light'),
    (ThemeMode.dark, 'dark'),
  ]) {
    testWidgets('features screenshots $suffix', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final boundaryKey = GlobalKey();

      // ١) إعداد أول تشغيل.
      var state = await _seededState(onboardingCompleted: false);
      await tester.pumpWidget(
        _harness(mode, boundaryKey, OnboardingScreen(state: state)),
      );
      await _capture(tester, boundaryKey, 'onboarding-$suffix.png');

      // ٢) الملخص الأسبوعي داخل الإحصائيات (بعد البطاقة الرئيسية).
      state = await _seededState();
      await tester.pumpWidget(
        _harness(mode, boundaryKey, Scaffold(body: StatsScreen(state: state))),
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await _capture(tester, boundaryKey, 'weekly-summary-$suffix.png');

      // ٣) تعديل سجل يوم سابق: فتح ورقة تعديل الفجر.
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(
        _harness(
          mode,
          boundaryKey,
          DayDetailScreen(state: state, date: yesterday),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('الفجر').first);
      await tester.pump(const Duration(milliseconds: 350));
      await _capture(tester, boundaryKey, 'edit-record-$suffix.png');
      await tester.tapAt(const Offset(195, 60));
      await tester.pump(const Duration(milliseconds: 300));

      // ٤) بحث مدينة بالعربية.
      await tester.pumpWidget(
        _harness(
          mode,
          boundaryKey,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () =>
                      showCitySearch(context, current: state.settings),
                  child: const Text('اختيار مدينة'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('اختيار مدينة'));
      await tester.pump(const Duration(milliseconds: 350));
      await _capture(tester, boundaryKey, 'city-search-$suffix.png');
      await tester.tapAt(const Offset(195, 40));
      await tester.pump(const Duration(milliseconds: 300));

      // ٥) القبلة بقراءة بوصلة تجريبية قريبة من الاتجاه.
      await tester.pumpWidget(
        _harness(
          mode,
          boundaryKey,
          QiblaScreen(
            state: state,
            headingStream: Stream.value(
              const CompassReading(heading: 118, accuracy: 3),
            ),
          ),
        ),
      );
      await _capture(tester, boundaryKey, 'qibla-$suffix.png');
    });
  }
}
