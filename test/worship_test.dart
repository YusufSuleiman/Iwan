import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/notifications/worship_reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/hijri.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:iwan/features/worship/worship_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

void main() {
  SharedPreferences.setMockInitialValues({});

  group('Hijri tabular conversion', () {
    test('known dates match the arithmetic calendar', () {
      // ١ رمضان ١٤٤٦ جدوليًا = ١ مارس ٢٠٢٥.
      expect(
        hijriFromGregorian(DateTime(2025, 3, 1)),
        const HijriDate(1446, 9, 1),
      );
      // ١٨ ديسمبر ٢٠٢٦ جدوليًا ٨ رجب ١٤٤٨ (أم القرى: ٩ رجب).
      expect(
        hijriFromGregorian(DateTime(2026, 12, 18)),
        const HijriDate(1448, 7, 8),
      );
      expect(
        hijriFromGregorian(DateTime(2026, 12, 18), adjustment: 1),
        const HijriDate(1448, 7, 9),
      );
      expect(
        hijriFromGregorian(DateTime(2026, 12, 18), adjustment: -1),
        const HijriDate(1448, 7, 7),
      );
    });

    test('white days are 13-15 of the Hijri month', () {
      // رجب ١٤٤٨ جدوليًا: ١٣ = ٢٣ ديسمبر ٢٠٢٦.
      for (final day in [23, 24, 25]) {
        expect(
          hijriFromGregorian(DateTime(2026, 12, day)).isWhiteDay,
          isTrue,
          reason: '$day Dec',
        );
      }
      expect(hijriFromGregorian(DateTime(2026, 12, 22)).isWhiteDay, isFalse);
      expect(hijriFromGregorian(DateTime(2026, 12, 26)).isWhiteDay, isFalse);
    });
  });

  group('charity period keys and due dates', () {
    // الجمعة ١٨ ديسمبر ٢٠٢٦؛ اثنين أسبوعها ١٤ ديسمبر.
    final friday = DateTime(2026, 12, 18);

    test('weekly key uses Monday of the week, due on chosen weekday', () {
      const settings = AppSettings();
      expect(friday.weekday, DateTime.friday);
      expect(charityWeekKey(friday), 'charity:week:2026-12-14');
      expect(
        charityWeekKey(DateTime(2026, 12, 20)),
        'charity:week:2026-12-14',
      ); // الأحد من الأسبوع نفسه
      expect(charityWeekKey(DateTime(2026, 12, 21)), 'charity:week:2026-12-21');
      expect(charityDueDate(friday, settings), DateTime(2026, 12, 18));
      expect(charityNextPeriodStart(friday, settings), DateTime(2026, 12, 21));
    });

    test('monthly key, due day clamps to month length', () {
      const settings = AppSettings(
        charityCadence: CharityCadence.monthly,
        charityMonthDay: 31,
      );
      expect(charityMonthKey(friday), 'charity:month:2026-12');
      expect(charityDueDate(friday, settings), DateTime(2026, 12, 31));
      // فبراير ٢٠٢٦: ٢٨ يومًا.
      expect(
        charityDueDate(DateTime(2026, 2, 10), settings),
        DateTime(2026, 2, 28),
      );
      expect(charityNextPeriodStart(friday, settings), DateTime(2027, 1, 1));
    });

    test('continuity counts done periods in last 8', () {
      const settings = AppSettings();
      WorshipCheckIn done(String key) => WorshipCheckIn(
        type: WorshipType.charity,
        periodKey: key,
        dateKey: '2026-12-18',
        done: true,
        recordedAt: friday,
      );
      final checkIns = [
        done('charity:week:2026-12-14'),
        done('charity:week:2026-12-07'),
        done('charity:week:2026-11-23'),
      ];
      expect(charityDoneInLastPeriods(checkIns, friday, settings), 3);
    });
  });

  group('fasting patterns', () {
    final friday = DateTime(2026, 12, 18);

    test('Mon/Thu upcoming list over 14 days', () {
      const settings = AppSettings(fastingWhiteDays: false);
      final upcoming = upcomingFastingDays(friday, settings);
      expect(
        upcoming.map((f) => f.date.day).toList(),
        [21, 24, 28, 31], // اثنين/خميس
      );
      expect(upcoming.first.reasons, ['الاثنين']);
    });

    test('white days join and merge with Thursday', () {
      const settings = AppSettings();
      final upcoming = upcomingFastingDays(friday, settings);
      expect(upcoming.map((f) => f.date.day).toList(), [
        21,
        23,
        24,
        25,
        28,
        31,
      ]);
      final thursday = upcoming.firstWhere((f) => f.date.day == 24);
      expect(thursday.reasons, ['الخميس', 'الأيام البيض']);
      expect(thursday.hijri, const HijriDate(1448, 7, 14));
    });

    test('hijri adjustment shifts white days by a day', () {
      const settings = AppSettings(fastingMonThu: false, hijriAdjustment: 1);
      final upcoming = upcomingFastingDays(friday, settings);
      expect(upcoming.map((f) => f.date.day).toList(), [22, 23, 24]);
    });

    test('weekly chosen day and monthly target counting', () {
      const settings = AppSettings(
        fastingMonThu: false,
        fastingWhiteDays: false,
        fastingWeekly: true,
        fastingWeekday: DateTime.wednesday,
        fastingMonthly: true,
        fastingMonthlyTarget: 3,
      );
      final upcoming = upcomingFastingDays(friday, settings);
      expect(upcoming.map((f) => f.date.day).toList(), [23, 30]);
      final checkIns = [
        for (final day in [2, 9, 16])
          WorshipCheckIn(
            type: WorshipType.fasting,
            periodKey: fastingDayKey(DateTime(2026, 12, day)),
            dateKey: '2026-12-$day',
            done: true,
            recordedAt: friday,
          ),
        WorshipCheckIn(
          type: WorshipType.fasting,
          periodKey: fastingDayKey(DateTime(2026, 11, 30)),
          dateKey: '2026-11-30',
          done: true,
          recordedAt: friday,
        ),
      ];
      expect(fastingDoneInMonth(checkIns, 2026, 12), 3);
      expect(fastingDoneInLastWeeks(checkIns, friday), 4);
    });
  });

  group('worship repository', () {
    test('drift CRUD, undo keeps row, one row per period', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftWorshipRepository(db);
      final friday = DateTime(2026, 12, 18);

      await repo.setDone(
        WorshipType.charity,
        charityWeekKey(friday),
        friday,
        true,
      );
      await repo.setDone(
        WorshipType.fasting,
        fastingDayKey(DateTime(2026, 12, 21)),
        DateTime(2026, 12, 21),
        true,
      );
      var all = await repo.checkIns();
      expect(all, hasLength(2));
      expect(isDone(all, WorshipType.charity, charityWeekKey(friday)), isTrue);

      // تراجع: الصف يبقى done=false ولا يتكرر عند إعادة التسجيل.
      await repo.setDone(
        WorshipType.charity,
        charityWeekKey(friday),
        friday,
        false,
      );
      await repo.setDone(
        WorshipType.charity,
        charityWeekKey(friday),
        friday,
        true,
      );
      all = await repo.checkIns();
      expect(all, hasLength(2));
      expect(isDone(all, WorshipType.charity, charityWeekKey(friday)), isTrue);
    });

    test('migration v2 -> v3 keeps qada and creates worship table', () async {
      final dir = await Directory.systemTemp.createTemp('iwan_migration3');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/iwan.sqlite');

      final rawDb = RecordsDatabase(NativeDatabase(file));
      await rawDb.customStatement('DROP TABLE IF EXISTS worship_check_in_rows');
      await rawDb.customStatement(
        "INSERT INTO qada_movement_rows "
        "(type, prayer, delta, created_at_ms, note) "
        "VALUES ('add', 'fajr', 30, 1000, NULL)",
      );
      await rawDb.customStatement('PRAGMA user_version = 2');
      await rawDb.close();

      final migrated = RecordsDatabase(NativeDatabase(file));
      addTearDown(migrated.close);
      expect(migrated.schemaVersion, 5);
      final qadaRows = await migrated.select(migrated.qadaMovementRows).get();
      expect(qadaRows, hasLength(1));
      final repo = DriftWorshipRepository(migrated);
      expect(await repo.checkIns(), isEmpty);
      await repo.setDone(
        WorshipType.charity,
        'charity:week:2026-12-14',
        DateTime(2026, 12, 18),
        true,
      );
      expect(await repo.checkIns(), hasLength(1));
    });
  });

  group('worship reminder planner', () {
    final now = DateTime(2026, 12, 18, 8); // جمعة صباحًا

    test('off by default: nothing planned', () {
      expect(
        planWorshipReminders(
          settings: const AppSettings(),
          checkIns: const [],
          now: now,
        ),
        isEmpty,
      );
    });

    test('charity due today 10:00 and fasting morning 07:00', () {
      const settings = AppSettings(worshipRemindersEnabled: true);
      final planned = planWorshipReminders(
        settings: settings,
        checkIns: const [],
        now: now,
      );
      // صدقة الجمعة اليوم، وصيام الاثنين ٢١ والأيام البيض ٢٣-٢٥...
      expect(planned.first.fireAt, DateTime(2026, 12, 18, 10));
      expect(planned.first.title, contains('صدقة'));
      final fasting = planned.where((r) => r.title.contains('صيام'));
      expect(fasting.first.fireAt, DateTime(2026, 12, 21, 7));
      // صدقة الأسبوع التالي داخل الأفق أيضًا.
      expect(planned.where((r) => r.title.contains('صدقة')).length, 2);
    });

    test('done periods are suppressed', () {
      const settings = AppSettings(worshipRemindersEnabled: true);
      final planned = planWorshipReminders(
        settings: settings,
        checkIns: [
          WorshipCheckIn(
            type: WorshipType.charity,
            periodKey: charityWeekKey(now),
            dateKey: '2026-12-18',
            done: true,
            recordedAt: now,
          ),
          WorshipCheckIn(
            type: WorshipType.fasting,
            periodKey: fastingDayKey(DateTime(2026, 12, 21)),
            dateKey: '2026-12-21',
            done: true,
            recordedAt: now,
          ),
        ],
        now: now,
      );
      expect(
        planned.any((r) => r.fireAt == DateTime(2026, 12, 18, 10)),
        isFalse,
      );
      expect(
        planned.any((r) => r.fireAt == DateTime(2026, 12, 21, 7)),
        isFalse,
      );
    });
  });

  group('settings defaults and round-trip', () {
    test('worship defaults: charity weekly Friday, reminders off', () {
      const settings = AppSettings();
      expect(settings.charityCadence, CharityCadence.weekly);
      expect(settings.charityWeekday, DateTime.friday);
      expect(settings.fastingMonThu, isTrue);
      expect(settings.fastingWhiteDays, isTrue);
      expect(settings.worshipRemindersEnabled, isFalse);
      expect(settings.hijriAdjustment, 0);
    });

    test('json round-trip and old json without worship keys', () {
      const settings = AppSettings(
        charityCadence: CharityCadence.monthly,
        charityMonthDay: 15,
        fastingWeekly: true,
        hijriAdjustment: 1,
        worshipRemindersEnabled: true,
      );
      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored.charityCadence, CharityCadence.monthly);
      expect(restored.charityMonthDay, 15);
      expect(restored.fastingWeekly, isTrue);
      expect(restored.hijriAdjustment, 1);
      expect(restored.worshipRemindersEnabled, isTrue);

      final old = AppSettings.fromJson(const {'source': 'local'});
      expect(old.charityCadence, CharityCadence.weekly);
      expect(old.worshipRemindersEnabled, isFalse);
    });
  });

  group('Worship tab widget', () {
    testWidgets('seeded charity done shows, fasting mark works', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final worship = InMemoryWorshipRepository([
        WorshipCheckIn(
          type: WorshipType.charity,
          periodKey: charityPeriodKey(now, const AppSettings()),
          dateKey: '2026-12-18',
          done: true,
          recordedAt: now,
        ),
      ]);
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        worshipRepository: worship,
      );
      await state.refresh();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: WorshipScreen(state: state)),
        ),
      );
      await tester.pump();
      // بطاقة الورد أولًا؛ الصدقة أسفلها في التمرير.
      expect(find.text('ورد القرآن'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('الصدقة'), 200);
      await tester.pump();
      expect(find.text('الصدقة'), findsOneWidget);
      expect(find.text('تمّت'), findsWidgets);
      await tester.scrollUntilVisible(find.text('الصيام'), 200);
      await tester.pump();
      expect(find.text('الصيام'), findsOneWidget);

      final markButton = find.text('سجّل صيام اليوم');
      await tester.ensureVisible(markButton);
      await tester.pump();
      await tester.tap(markButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.fastingDoneFor(now), isTrue);
      expect(find.text('صمتَ اليوم'), findsWidgets);
    });
  });
}
