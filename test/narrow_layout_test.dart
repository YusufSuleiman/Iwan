// اختبار انحدار: لا فيض تخطيط على شاشة ضيقة (320dp)
// مع خط نظام كبير، في كل التبويبات والإعداد وتفاصيل اليوم.
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/home_shell.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:iwan/features/onboarding/onboarding_screen.dart';
import 'package:iwan/features/records/day_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _tabs = ['اليوم', 'التقويم', 'القضاء', 'عبادات', 'إحصائيات', 'الإعدادات'];

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(() async {
    final loader = FontLoader('NotoSansArabic');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        File('/usr/share/fonts/truetype/noto/NotoSansArabic-$w.ttf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)),
      );
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      File(
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
    await icons.load();
  });
  for (final scaler in [1.3, 2.0]) {
    testWidgets('no layout overflow at 320dp, text scaler $scaler', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 1920); // 320x640 @3
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final errors = <String>[];
      final failures = <String>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        final lines = details.toString().split('\n');
        final where = lines
            .where(
              (l) =>
                  l.contains('iwan-uiux/lib/') ||
                  l.contains('constraints:') ||
                  l.contains('error-causing'),
            )
            .map((l) => l.trim().split('lib/').last)
            .take(3)
            .join(' | ');
        errors.add(
          '${details.exceptionAsString().split('\n').first} :: $where',
        );
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      final now = DateTime.now();
      final records = <PrayerRecord>[];
      for (var offset = 13; offset >= 0; offset--) {
        final day = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: offset));
        for (final prayer in PrayerId.obligatory) {
          if ((offset + prayer.index) % 7 == 3) continue;
          final scheduled = DateTime(day.year, day.month, day.day, 12);
          records.add(
            PrayerRecord(
              dateKey: dateKeyOf(day),
              prayer: prayer,
              prayed: true,
              scheduledAt: scheduled,
              prayedAt: scheduled.add(const Duration(minutes: 20)),
              mosque: prayer == PrayerId.fajr,
            ),
          );
        }
      }
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(records),
        qadaRepository: InMemoryQadaRepository([
          for (final p in PrayerId.obligatory)
            QadaMovement(
              type: QadaMovementType.add,
              prayer: p,
              delta: 12,
              createdAt: now.subtract(const Duration(days: 30)),
            ),
        ]),
        worshipRepository: InMemoryWorshipRepository([
          WorshipCheckIn(
            type: WorshipType.charity,
            periodKey: 'w1',
            dateKey: dateKeyOf(now),
            done: true,
            recordedAt: now,
          ),
        ]),
      );
      await state.refresh();
      final probeTheme = iwanLightTheme().copyWith(
        textTheme: iwanLightTheme().textTheme.apply(
          fontFamily: 'NotoSansArabic',
        ),
        primaryTextTheme: iwanLightTheme().primaryTextTheme.apply(
          fontFamily: 'NotoSansArabic',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: probeTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scaler)),
            child: child!,
          ),
          home: HomeShell(state: state),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      for (final (name, screen) in [
        ('onboarding', OnboardingScreen(state: state)),
        ('day-detail', DayDetailScreen(state: state, date: now)),
      ]) {
        errors.clear();
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: probeTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scaler)),
              child: child!,
            ),
            home: screen,
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));
        for (var i = 0; i < 4; i++) {
          final lists = find.byType(ListView);
          if (lists.evaluate().isEmpty) break;
          await tester.drag(
            lists.first,
            const Offset(0, -500),
            warnIfMissed: false,
          );
          await tester.pump(const Duration(milliseconds: 120));
        }
        if (errors.isNotEmpty) failures.add('$name: ${errors.join(' | ')}');
      }
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: probeTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scaler)),
            child: child!,
          ),
          home: HomeShell(state: state),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      for (final label in _tabs) {
        errors.clear();
        final dest = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        );
        if (dest.evaluate().isNotEmpty) {
          await tester.tap(dest.first);
          await tester.pump(const Duration(milliseconds: 150));
        }
        // مرّر القوائم للأسفل عدة مرات لالتقاط فيض البطاقات السفلية.
        for (var i = 0; i < 6; i++) {
          final lists = find.byType(ListView);
          if (lists.evaluate().isEmpty) break;
          await tester.drag(
            lists.first,
            const Offset(0, -500),
            warnIfMissed: false,
          );
          await tester.pump(const Duration(milliseconds: 120));
        }
        if (errors.isNotEmpty) failures.add('$label: ${errors.join(' | ')}');
      }
      FlutterError.onError = oldHandler;
      expect(failures, isEmpty);
    });
  }
}
