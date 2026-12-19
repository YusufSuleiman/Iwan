// أداة لقطات شاشة لمراجعة التصميم: تصوّر تبويبات التطبيق الخمسة
// في الوضعين الفاتح والداكن وتكتب PNGs إلى مجلد الإخراج أدناه.
//
// التشغيل: flutter test test/screenshots_test.dart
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
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

import 'package:iwan/app/theme.dart';
import 'package:material_ui/material_ui.dart';

const _outputDir = '/home/hatch/workspace/your_files/iwan-timing-screens';
const _fontFamily = 'NotoSansArabic';

const _tabs = <(String slug, String label)>[
  ('today', 'اليوم'),
  ('qada', 'القضاء'),
  ('worship', 'عبادات'),
  ('stats', 'إحصائيات'),
  ('settings', 'الإعدادات'),
];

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

  // خط لاتيني احتياطي حتى لا تظهر كلمات مثل API كمربعات في اللقطات.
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

Widget _harness(ThemeMode mode, GlobalKey boundaryKey, AppState state) {
  return MaterialApp(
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
  );
}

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
    testWidgets('screenshots $suffix', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final boundaryKey = GlobalKey();
      // مواقيت ثابتة (قيم القاهرة الفعلية) حتى لا تعتمد اللقطات على الشبكة.
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(_sampleRecords()),
        qadaRepository: InMemoryQadaRepository(_sampleQadaMovements()),
        worshipRepository: InMemoryWorshipRepository(_sampleWorshipCheckIns()),
      );
      await state.refresh();
      await tester.pumpWidget(_harness(mode, boundaryKey, state));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      for (final (slug, label) in _tabs) {
        final destination = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        );
        await tester.tap(destination);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        await _capture(tester, boundaryKey, '$slug-$suffix.png');
        if (slug == 'stats') {
          // شاشة الإحصائيات طويلة: بطاقات تصنيف التوقيت ثم
          // الاتجاه والتفصيل ثم القضاء والعبادات وسجل الأيام.
          await tester.drag(find.byType(ListView), const Offset(0, -560));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));
          await _capture(tester, boundaryKey, 'stats-categories-$suffix.png');
          await tester.drag(find.byType(ListView), const Offset(0, -700));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));
          await _capture(tester, boundaryKey, 'stats-trend-$suffix.png');
          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));
          await _capture(tester, boundaryKey, 'stats-lower-$suffix.png');
        }
        if (slug == 'settings') {
          // قسم تصنيف وقت الصلاة أسفل الإعدادات.
          await tester.scrollUntilVisible(
            find.text('تصنيف وقت الصلاة'),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));
          await _capture(
            tester,
            boundaryKey,
            'settings-classification-$suffix.png',
          );
        }
      }
    });
  }
}

/// سجلات عيّنة للقطات فقط (لا تدخل بيانات التطبيق الحقيقية):
/// أسبوعان بنمط واقعي، واليوم فيه فجر وظهر مؤدّيان.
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
      // نمط: تفويت متفرق حتى تبدو الإحصائيات واقعية.
      if ((offset + prayer.index) % 9 == 4) continue;
      final (hour, minute) = times[prayer]!;
      final scheduled = DateTime(day.year, day.month, day.day, hour, minute);
      // نمط توقيت متنوع لتظهر الفئات الثلاث في اللقطات:
      // فجر بعد الشروق أحيانًا (فائتة)، وظهر/عصر بعد حدّ
      // ٤٠ دقيقة أحيانًا (متأخرة)، وعشاء بعد ثلث الليل
      // أحيانًا وبعد فجر الغد مرة (فائتة)، ومسجد أحيانًا.
      final delay = switch (prayer) {
        PrayerId.fajr => offset % 5 == 0 && offset != 0 ? 100 : 25,
        PrayerId.dhuhr => offset == 0 || offset % 4 == 0 ? 55 : 10,
        PrayerId.asr => offset % 3 == 0 ? 55 : 10,
        PrayerId.maghrib => 8,
        PrayerId.isha => offset == 6 ? 700 : (offset % 4 == 0 ? 200 : 15),
        PrayerId.sunrise => 0,
      };
      records.add(
        PrayerRecord(
          dateKey: dateKeyOf(day),
          prayer: prayer,
          prayed: true,
          scheduledAt: scheduled,
          prayedAt: scheduled.add(Duration(minutes: delay)),
          mosque:
              (prayer == PrayerId.fajr && offset % 5 != 0) ||
              prayer == PrayerId.maghrib,
        ),
      );
    }
  }
  return records;
}

/// حركات قضاء عيّنة للقطات فقط: إضافة شهرين ثم قضاء متفرق.
List<QadaMovement> _sampleQadaMovements() {
  final now = DateTime.now();
  final movements = <QadaMovement>[];
  for (final prayer in PrayerId.obligatory) {
    movements.add(
      QadaMovement(
        type: QadaMovementType.add,
        prayer: prayer,
        delta: 60,
        createdAt: now.subtract(const Duration(days: 20)),
        note: 'تقدير شهرين',
      ),
    );
  }
  final paid = <PrayerId, int>{
    PrayerId.fajr: 12,
    PrayerId.dhuhr: 9,
    PrayerId.asr: 9,
    PrayerId.maghrib: 7,
    PrayerId.isha: 5,
  };
  paid.forEach((prayer, count) {
    for (var i = 0; i < count; i++) {
      movements.add(
        QadaMovement(
          type: QadaMovementType.deduct,
          prayer: prayer,
          delta: -1,
          createdAt: now.subtract(Duration(days: 18 - i, hours: 2)),
        ),
      );
    }
  });
  return movements;
}

/// تسجيلات عبادات عيّنة للقطات فقط: صدقة أسابيع متفرقة وصيام
/// اثنين/خميس قريب، حتى تظهر بطاقتا العبادات بحالة واقعية.
List<WorshipCheckIn> _sampleWorshipCheckIns() {
  final now = DateTime.now();
  const settings = AppSettings();
  final checkIns = <WorshipCheckIn>[];
  // صدقة: هذا الأسبوع والأسبوعان قبل الماضي.
  for (final weeksAgo in [0, 1, 3, 4, 6]) {
    final day = now.subtract(Duration(days: weeksAgo * 7));
    checkIns.add(
      WorshipCheckIn(
        type: WorshipType.charity,
        periodKey: charityPeriodKey(day, settings),
        dateKey: dateKeyOf(day),
        done: true,
        recordedAt: day,
      ),
    );
  }
  // صيام: آخر أيام اثنين/خميس/بيض خلال ٣ أسابيع.
  for (var offset = 21; offset >= 1; offset--) {
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: offset));
    if (!isFastingDay(day, settings)) continue;
    if (offset % 5 == 2) continue; // تفويت متفرق واقعي
    checkIns.add(
      WorshipCheckIn(
        type: WorshipType.fasting,
        periodKey: fastingDayKey(day),
        dateKey: dateKeyOf(day),
        done: true,
        recordedAt: day.add(const Duration(hours: 19)),
      ),
    );
  }
  return checkIns;
}
