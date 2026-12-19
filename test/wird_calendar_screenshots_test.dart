// لقطات ورد القرآن والتقويم الشهري فاتح/داكن ببيانات عيّنة.
// التشغيل: flutter test test/wird_calendar_screenshots_test.dart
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
import 'package:iwan/features/calendar/calendar_screen.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/wird_models.dart';
import 'package:iwan/features/worship/wird_repository.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:iwan/features/worship/worship_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _outputDir =
    '/home/hatch/workspace/your_files/iwan-wird-calendar-screens';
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
  textTheme: theme.textTheme.apply(fontFamily: _fontFamily),
  primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: _fontFamily),
);

AppState _seededState() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  // سجلات صلوات آخر ٢٠ يومًا بنمط متنوع لنقاط التقويم.
  final records = <PrayerRecord>[];
  for (var offset = 20; offset >= 0; offset--) {
    final day = today.subtract(Duration(days: offset));
    for (final prayer in PrayerId.obligatory) {
      if ((offset + prayer.index) % 11 == 5) continue;
      records.add(
        PrayerRecord(
          dateKey: dateKeyOf(day),
          prayer: prayer,
          prayed: (offset + prayer.index) % 13 != 6,
          scheduledAt: DateTime(day.year, day.month, day.day, 12),
          prayedAt: DateTime(day.year, day.month, day.day, 12, 10),
          mosque: prayer == PrayerId.fajr || prayer == PrayerId.maghrib,
        ),
      );
    }
  }
  // ورد: موضع عند الكهف، ختمة متمة، قراءة شبه يومية آخر شهر.
  final entries = <WirdDayEntry>[];
  for (var offset = 29; offset >= 0; offset--) {
    if (offset % 7 == 3) continue;
    final day = today.subtract(Duration(days: offset));
    entries.add(
      WirdDayEntry(
        dateKey: dateKeyOf(day),
        pages: offset == 0 ? 5 : 4 + (offset % 4),
        recordedAt: day,
      ),
    );
  }
  final checkIns = <WorshipCheckIn>[
    for (var offset = 14; offset >= 0; offset--)
      if (isFastingDay(
        today.subtract(Duration(days: offset)),
        const AppSettings(),
      ))
        WorshipCheckIn(
          type: WorshipType.fasting,
          periodKey: fastingDayKey(today.subtract(Duration(days: offset))),
          dateKey: dateKeyOf(today.subtract(Duration(days: offset))),
          done: true,
          recordedAt: today.subtract(Duration(days: offset)),
        ),
  ];
  return AppState(
    repository: PrayerRepository(apiSource: FakePrayerSource()),
    recordsRepository: InMemoryRecordsRepository(records),
    worshipRepository: InMemoryWorshipRepository(checkIns),
    wirdRepository: InMemoryWirdRepository(
      state: WirdState(
        nextPage: 293,
        completedKhatmas: 1,
        khatmaStartedAt: today.subtract(const Duration(days: 58)),
      ),
      entries: entries,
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

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(_loadFonts);

  for (final (mode, suffix) in [
    (ThemeMode.light, 'light'),
    (ThemeMode.dark, 'dark'),
  ]) {
    testWidgets('wird and calendar screenshots $suffix', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final state = _seededState();
      await state.refresh();

      for (final (slug, screen) in [
        ('wird', WorshipScreen(state: state)),
        ('calendar', CalendarScreen(state: state)),
      ]) {
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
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
            home: RepaintBoundary(
              key: boundaryKey,
              child: Scaffold(body: screen),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await _capture(tester, boundaryKey, '$slug-$suffix.png');
        if (slug == 'calendar') {
          await tester.drag(find.byType(ListView), const Offset(0, -520));
          await tester.pump();
          await _capture(tester, boundaryKey, 'calendar-day-$suffix.png');
        }
      }
    });
  }
}
