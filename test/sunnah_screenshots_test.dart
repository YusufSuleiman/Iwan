// لقطات السنن اليومية مفعّلة لمراجعة التصميم: بطاقة سنن اليوم
// أسفل الفرائض، قسم الإعدادات (المفتاح واختيار قبل الظهر ٤/٢)،
// وملخص الإحصائيات المنفصل — في الوضعين الفاتح والداكن.
//
// التشغيل: flutter test test/sunnah_screenshots_test.dart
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
import 'package:iwan/app/home_shell.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/sunnah/sunnah_models.dart';
import 'package:iwan/features/sunnah/sunnah_repository.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _outputDir = '/home/hatch/workspace/your_files/iwan-sunnah-screens';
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

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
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
    testWidgets('sunnah screenshots $suffix', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final boundaryKey = GlobalKey();
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(_sampleRecords()),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
        sunnahRepository: InMemorySunnahRepository(_sampleSunnah()),
        initialSettings: const AppSettings(sunnahEnabled: true),
      );
      await state.refresh();
      await tester.pumpWidget(
        MaterialApp(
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
          home: RepaintBoundary(
            key: boundaryKey,
            child: HomeShell(state: state),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      // اليوم: التمرير لبطاقة سنن اليوم أسفل الفرائض.
      await tester.scrollUntilVisible(
        find.text('سنن اليوم'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await _capture(tester, boundaryKey, 'today-sunnah-$suffix.png');

      Future<void> goTab(String label) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
      }

      // الإحصائيات: ملخص السنن المنفصل.
      await goTab('إحصائيات');
      await tester.scrollUntilVisible(
        find.text('السنن والنوافل'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await _capture(tester, boundaryKey, 'stats-sunnah-$suffix.png');

      // الإعدادات: مفتاح التتبع واختيار راتبة الظهر القبلية.
      await goTab('الإعدادات');
      await tester.scrollUntilVisible(
        find.text('تتبع السنن اليومية'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await _capture(tester, boundaryKey, 'settings-sunnah-$suffix.png');
    });
  }
}

/// فرائض عيّنة: أسبوعان، واليوم فجر وظهر مؤدّيان.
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
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: offset));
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
          prayedAt: scheduled.add(const Duration(minutes: 15)),
        ),
      );
    }
  }
  return records;
}

/// سنن عيّنة: أسبوعان بنمط واقعي، واليوم قبل الفجر والضحى
/// وقبل الظهر مُتمّة حتى تظهر البطاقة بحالة حية.
List<SunnahCheckIn> _sampleSunnah() {
  final now = DateTime.now();
  final checkIns = <SunnahCheckIn>[];
  for (var offset = 13; offset >= 0; offset--) {
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: offset));
    for (final item in SunnahItem.values) {
      final done = offset == 0
          ? item == SunnahItem.fajrBefore ||
                item == SunnahItem.duha ||
                item == SunnahItem.dhuhrBefore
          : (offset + item.index) % 5 != 3;
      if (!done) continue;
      checkIns.add(
        SunnahCheckIn(
          dateKey: dateKeyOf(day),
          item: item,
          done: true,
          recordedAt: day.add(const Duration(hours: 21)),
        ),
      );
    }
  }
  return checkIns;
}
