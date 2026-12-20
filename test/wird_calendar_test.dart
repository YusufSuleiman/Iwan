// اختبارات ورد القرآن (حدود السور/الأجزاء، التسجيل والتراجع،
// التفاف الختمة، الإيقاع والإتمام، النسخ الاحتياطي، التذكير)
// والتقويم الشهري (الشبكة والتنقل ونقاط الحالة).
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/calendar/calendar_models.dart';
import 'package:iwan/features/calendar/calendar_screen.dart';
import 'package:iwan/features/notifications/worship_reminder_planner.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/wird_models.dart';
import 'package:iwan/features/worship/wird_repository.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:iwan/features/worship/worship_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

WirdDayEntry _entry(DateTime date, int pages) =>
    WirdDayEntry(dateKey: dateKeyOf(date), pages: pages, recordedAt: date);

void main() {
  group('surah/juz mapping boundaries', () {
    test('first and last pages', () {
      expect(surahForPage(1).name, 'الفاتحة');
      expect(juzForPage(1), 1);
      expect(surahForPage(604).name, 'الناس');
      expect(juzForPage(604), 30);
    });

    test('surah starts belong to the new surah', () {
      expect(surahForPage(49).name, 'البقرة');
      expect(surahForPage(50).name, 'آل عمران');
      expect(surahForPage(292).name, 'الإسراء');
      expect(surahForPage(293).name, 'الكهف');
      // سورتان تبدآن في الصفحة نفسها: الأخيرة هي الحالية.
      expect(surahForPage(587).name, 'المطففين');
      expect(surahForPage(591).name, 'الأعلى');
      expect(surahs, hasLength(114));
    });

    test('juz boundaries', () {
      expect(juzForPage(21), 1);
      expect(juzForPage(22), 2);
      expect(juzForPage(581), 29);
      expect(juzForPage(582), 30);
      expect(juzStartPage(30), 582);
      expect(juzStartPages, hasLength(30));
    });
  });

  group('advance and khatma rollover', () {
    test('reading past 604 completes a khatma and wraps', () {
      final state = advanceWird(
        const WirdState(nextPage: 600, completedKhatmas: 2),
        10,
      );
      expect(state.completedKhatmas, 3);
      expect(state.nextPage, 6);
      expect(state.pagesDoneInKhatma, 5);
    });

    test('exactly finishing page 604 starts a new khatma', () {
      final state = advanceWird(const WirdState(nextPage: 604), 1);
      expect(state.completedKhatmas, 1);
      expect(state.nextPage, 1);
      expect(state.khatmaProgress, 0);
    });

    test('undo across khatma start un-wraps, never below zero', () {
      final state = advanceWird(
        const WirdState(nextPage: 3, completedKhatmas: 1),
        -5,
      );
      expect(state.completedKhatmas, 0);
      expect(state.nextPage, 602);
      final floored = advanceWird(const WirdState(nextPage: 2), -10);
      expect(floored.completedKhatmas, 0);
      expect(floored.nextPage, 1);
    });
  });

  group('repository logging and undo', () {
    test('in-memory: log, edit today, undo moves position', () async {
      final repo = InMemoryWirdRepository(
        state: const WirdState(nextPage: 100),
      );
      final today = DateTime(2026, 12, 20);
      await repo.setDayPages(today, 5);
      expect((await repo.state()).nextPage, 105);
      await repo.setDayPages(today, 8); // تعديل اليوم
      expect((await repo.state()).nextPage, 108);
      await repo.setDayPages(today, 0); // تراجع كامل
      expect((await repo.state()).nextPage, 100);
      expect((await repo.entries()).single.pages, 0);
    });

    test('drift: log rolls over khatma atomically', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftWirdRepository(db);
      await repo.setPosition(nextPage: 603, completedKhatmas: 1);
      await repo.setDayPages(DateTime(2026, 12, 20), 5);
      final state = await repo.state();
      expect(state.completedKhatmas, 2);
      expect(state.nextPage, 4);
      expect((await repo.entries()).single.pages, 5);
    });
  });

  group('pace, streak, expected finish', () {
    final today = DateTime(2026, 12, 20);

    test('pace divides by days since first entry in window', () {
      final entries = [
        _entry(today.subtract(const Duration(days: 3)), 10),
        _entry(today.subtract(const Duration(days: 1)), 10),
        _entry(today, 10),
      ];
      // ٣٠ صفحة في ٤ أيام منذ أول سجل.
      expect(wirdPacePerDay(entries, today), closeTo(7.5, 0.001));
      expect(wirdPacePerDay(const [], today), isNull);
    });

    test('finish estimate uses pace, falls back to goal', () {
      const state = WirdState(nextPage: 590); // باقي ١٥ صفحة
      final entries = [
        _entry(today, 5),
        _entry(today.subtract(const Duration(days: 1)), 5),
      ];
      // إيقاع ٥/يوم: ٣ أيام.
      expect(
        wirdExpectedFinish(state, entries, today, dailyGoalPages: 5),
        today.add(const Duration(days: 3)),
      );
      // بلا سجل: الهدف ٥/يوم.
      expect(
        wirdExpectedFinish(state, const [], today, dailyGoalPages: 5),
        today.add(const Duration(days: 3)),
      );
      expect(
        wirdExpectedFinish(state, const [], today, dailyGoalPages: 0),
        isNull,
      );
    });

    test('streak survives an unread today, breaks on a gap', () {
      final entries = [
        _entry(today.subtract(const Duration(days: 1)), 5),
        _entry(today.subtract(const Duration(days: 2)), 5),
        _entry(today.subtract(const Duration(days: 4)), 5),
      ];
      expect(wirdStreak(entries, today), 2);
      expect(wirdStreak([...entries, _entry(today, 1)], today), 3);
    });

    test('history fills 30 days oldest first', () {
      final history = wirdHistory([_entry(today, 7)], today);
      expect(history, hasLength(30));
      expect(history.last.pages, 7);
      expect(history.first.pages, 0);
    });
  });

  group('wird backup', () {
    IwanBackup backupWithWird() => IwanBackup(
      exportedAt: DateTime.utc(2026, 12, 20),
      settings: const AppSettings(
        wirdDailyGoalPages: 20,
        wirdGoalUnit: WirdGoalUnit.ajza,
        wirdReminderEnabled: true,
        wirdReminderHour: 21,
      ),
      records: const [],
      qadaMovements: const [],
      worshipCheckIns: const [],
      wirdState: WirdState(
        nextPage: 293,
        completedKhatmas: 2,
        khatmaStartedAt: DateTime(2026, 11, 1, 8),
      ),
      wirdEntries: [
        _entry(DateTime(2026, 12, 19), 20),
        _entry(DateTime(2026, 12, 20), 5),
      ],
    );

    test('round-trip preserves wird state, entries, settings', () {
      final restored = IwanBackup.decode(backupWithWird().encode());
      expect(restored.wirdState.nextPage, 293);
      expect(restored.wirdState.completedKhatmas, 2);
      expect(restored.wirdEntries, hasLength(2));
      expect(restored.settings.wirdDailyGoalPages, 20);
      expect(restored.settings.wirdGoalUnit, WirdGoalUnit.ajza);
      expect(restored.settings.wirdReminderEnabled, isTrue);
      expect(restored.settings.wirdReminderHour, 21);
    });

    test('old backup without wird defaults to fresh khatma', () {
      final json =
          jsonDecode(backupWithWird().encode()) as Map<String, dynamic>;
      json.remove('wird');
      (json['settings'] as Map).remove('wirdDailyGoalPages');
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.wirdState.nextPage, 1);
      expect(restored.wirdEntries, isEmpty);
      expect(restored.settings.wirdDailyGoalPages, 5);
    });

    test('corrupt wird section is rejected', () {
      final json =
          jsonDecode(backupWithWird().encode()) as Map<String, dynamic>;
      (json['wird'] as Map)['nextPage'] = 9999;
      expect(
        () => IwanBackup.decode(jsonEncode(json)),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('wird reminder planner', () {
    final now = DateTime(2026, 12, 20, 8);

    test('evening reminder until goal met', () {
      const settings = AppSettings(wirdReminderEnabled: true);
      final planned = planWorshipReminders(
        settings: settings,
        checkIns: const [],
        now: now,
        wirdEntries: [_entry(now, 5)], // هدف اليوم اكتمل
      );
      final wird = planned.where((r) => r.title.contains('ورد'));
      expect(wird.first.fireAt, DateTime(2026, 12, 21, 20));
    });

    test('off by default', () {
      final planned = planWorshipReminders(
        settings: const AppSettings(),
        checkIns: const [],
        now: now,
      );
      expect(planned, isEmpty);
    });
  });

  group('calendar grid and dots', () {
    test('grid starts Monday with leading blanks', () {
      // ديسمبر ٢٠٢٦ يبدأ الثلاثاء: فراغ واحد ثم ٣١ يومًا.
      final cells = calendarGridCells(2026, 12);
      expect(cells.first, isNull);
      expect(cells[1], DateTime(2026, 12, 1));
      expect(cells.whereType<DateTime>(), hasLength(31));
      // فبراير ٢٠٢٧ يبدأ الاثنين: بلا فراغات.
      expect(calendarGridCells(2027, 2).first, DateTime(2027, 2, 1));
    });

    test('month shifting wraps the year', () {
      expect(shiftMonth(2026, 12, 1), (year: 2027, month: 1));
      expect(shiftMonth(2026, 1, -1), (year: 2025, month: 12));
    });

    test('day dots reflect records', () {
      final date = DateTime(2026, 12, 19);
      final records = [
        PrayerRecord(
          dateKey: '2026-12-19',
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: date,
          mosque: true,
        ),
        PrayerRecord(
          dateKey: '2026-12-19',
          prayer: PrayerId.dhuhr,
          prayed: true,
          scheduledAt: date,
        ),
        PrayerRecord(
          dateKey: '2026-12-19',
          prayer: PrayerId.asr,
          prayed: false,
          scheduledAt: date,
        ),
      ];
      expect(dayPrayerDots(records, date), [
        DayPrayerDot.mosque,
        DayPrayerDot.prayed,
        DayPrayerDot.notPrayed,
        DayPrayerDot.unrecorded,
        DayPrayerDot.unrecorded,
      ]);
    });
  });

  group('wird and calendar numerals follow the setting', () {
    AppState stateWith(NumeralSystem numerals) => AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
      worshipRepository: InMemoryWorshipRepository(),
      wirdRepository: InMemoryWirdRepository(),
      initialSettings: AppSettings(numerals: numerals),
    );

    Future<List<String>> pumpScreen(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          home: Scaffold(body: screen),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      return tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data ?? '')
          .toList();
    }

    testWidgets('eastern by default: no western digits on either screen', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final state = stateWith(NumeralSystem.arabicIndic);
      await state.refresh();

      final wirdTexts = await pumpScreen(tester, WorshipScreen(state: state));
      // هدف الورد الافتراضي ٥ صفحات، والتسميتان مختصرتان.
      expect(wirdTexts, contains('٥'));
      expect(wirdTexts, contains('هدف الورد اليومي'));
      expect(wirdTexts, containsAll(['بالصفحات', 'بالأجزاء']));
      expect(
        wirdTexts.where((text) => RegExp(r'[0-9]').hasMatch(text)),
        isEmpty,
      );

      final calendarTexts = await pumpScreen(
        tester,
        CalendarScreen(state: state),
      );
      final now = DateTime.now();
      expect(
        calendarTexts,
        contains(formatNumber(now.day, NumeralSystem.arabicIndic)),
      );
      expect(
        calendarTexts.any(
          (text) => text.contains(
            formatGregorianLabel(now, NumeralSystem.arabicIndic),
          ),
        ),
        isTrue,
      );
      expect(calendarTexts, containsAll(['صيام مجدول', 'صيام مسجل']));
      expect(
        calendarTexts.where((text) => RegExp(r'[0-9]').hasMatch(text)),
        isEmpty,
      );
    });

    testWidgets('western setting: no eastern digits on either screen', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final state = stateWith(NumeralSystem.western);
      await state.refresh();

      final wirdTexts = await pumpScreen(tester, WorshipScreen(state: state));
      expect(wirdTexts, contains('5'));
      expect(wirdTexts, contains('13 و14 و15 من كل شهر هجري'));
      expect(
        wirdTexts.where((text) => RegExp(r'[٠-٩]').hasMatch(text)),
        isEmpty,
      );

      final calendarTexts = await pumpScreen(
        tester,
        CalendarScreen(state: state),
      );
      final now = DateTime.now();
      expect(calendarTexts, contains('${now.day}'));
      expect(
        calendarTexts.where((text) => RegExp(r'[٠-٩]').hasMatch(text)),
        isEmpty,
      );
    });
  });
}
