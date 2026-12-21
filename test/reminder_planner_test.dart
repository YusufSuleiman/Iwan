import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/notifications/notification_actions.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

// مواقيت قاهرة تقريبية لشتاء ٢٠٢٦ (نفس قيم المقارنة الحية سابقًا).
DayPrayerTimes cairoDay(DateTime date, {int shiftMinutes = 0}) {
  DateTime at(int h, int m) => DateTime(
    date.year,
    date.month,
    date.day,
    h,
    m,
  ).add(Duration(minutes: shiftMinutes));
  return DayPrayerTimes(
    date: DateTime(date.year, date.month, date.day),
    times: {
      PrayerId.fajr: at(5, 12),
      PrayerId.sunrise: at(6, 45),
      PrayerId.dhuhr: at(11, 52),
      PrayerId.asr: at(14, 40),
      PrayerId.maghrib: at(16, 58),
      PrayerId.isha: at(18, 21),
    },
  );
}

void main() {
  final day1 = cairoDay(DateTime(2026, 12, 18));
  final day2 = cairoDay(DateTime(2026, 12, 19), shiftMinutes: 1);
  final days = [day1, day2];

  List<PlannedReminder> plan({
    ReminderPattern pattern = ReminderPattern.balanced,
    bool enabled = true,
    List<PrayerRecord> records = const [],
    DateTime? now,
  }) => planReminders(
    days: days,
    records: records,
    pattern: pattern,
    enabled: enabled,
    now: now ?? DateTime(2026, 12, 18, 4),
  );

  List<PlannedReminder> forPrayer(
    List<PlannedReminder> planned,
    PrayerId prayer, {
    String dateKey = '2026-12-18',
  }) =>
      planned.where((r) => r.prayer == prayer && r.dateKey == dateKey).toList();

  group('النمط المتوازن', () {
    test('العصر: أذان و+٥ و+٣٠ وقبل المغرب بـ٣٠ و١٥', () {
      final asr = forPrayer(plan(), PrayerId.asr);
      expect(asr.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 14, 40),
        DateTime(2026, 12, 18, 14, 45),
        DateTime(2026, 12, 18, 15, 10),
        DateTime(2026, 12, 18, 16, 28),
        DateTime(2026, 12, 18, 16, 43),
      ]);
      expect(asr.first.title, contains('حان وقت صلاة العصر'));
      expect(asr.first.body, contains('على المغرب'));
      expect(asr.last.body, contains('١٥ دقيقة'));
    });

    test('الفجر محدود بالشروق ولا يتجاوزه', () {
      final fajr = forPrayer(plan(), PrayerId.fajr);
      expect(fajr.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 5, 12),
        DateTime(2026, 12, 18, 5, 17),
        DateTime(2026, 12, 18, 5, 42),
        DateTime(2026, 12, 18, 6, 15),
        DateTime(2026, 12, 18, 6, 30),
      ]);
      expect(
        fajr.every((r) => r.fireAt.isBefore(day1[PrayerId.sunrise])),
        true,
      );
      expect(fajr.last.body, contains('على الشروق'));
    });

    test('المغرب قصير الوقت: تُتخطّى التذكيرات خارج وقته', () {
      // مغرب ١٦:٥٨ وعشاء ١٨:٢١: كل الخانات داخل الوقت هنا.
      final maghrib = forPrayer(plan(), PrayerId.maghrib);
      expect(maghrib.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 16, 58),
        DateTime(2026, 12, 18, 17, 3),
        DateTime(2026, 12, 18, 17, 28),
        DateTime(2026, 12, 18, 17, 51),
        DateTime(2026, 12, 18, 18, 6),
      ]);
      // وقت مغرب شديد القصر (٤٠ دقيقة): +٣٠ وقبل النهاية بـ٣٠/١٥
      // تتداخل وتُدمج، ولا شيء عند العشاء أو بعده.
      final short = DayPrayerTimes(
        date: DateTime(2026, 12, 18),
        times: {
          ...day1.times,
          PrayerId.maghrib: DateTime(2026, 12, 18, 17, 40),
          PrayerId.isha: DateTime(2026, 12, 18, 18, 20),
        },
      );
      final planned = planReminders(
        days: [short, day2],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 18, 4),
      );
      final shortMaghrib = forPrayer(planned, PrayerId.maghrib);
      expect(shortMaghrib.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 17, 40),
        DateTime(2026, 12, 18, 17, 45),
        DateTime(2026, 12, 18, 18, 5),
      ]);
      expect(
        shortMaghrib.every(
          (r) => r.fireAt.isBefore(DateTime(2026, 12, 18, 18, 20)),
        ),
        true,
      );
    });

    test('العشاء محدود بمنتصف الليل الشرعي لا قبل الفجر', () {
      final isha = forPrayer(plan(), PrayerId.isha);
      final windowEnd = reminderWindowEnd(day1, day2, PrayerId.isha);
      // منتصف ١٦:٥٨ ← ٠٥:١٣ من الغد ≈ ٢٣:٠٥.
      expect(windowEnd.hour, 23);
      expect(isha.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 18, 21),
        DateTime(2026, 12, 18, 18, 26),
        DateTime(2026, 12, 18, 18, 51),
        windowEnd.subtract(const Duration(minutes: 30)),
        windowEnd.subtract(const Duration(minutes: 15)),
      ]);
      expect(isha.every((r) => r.fireAt.day == 18), true);
      expect(isha.first.body, contains('على الفجر'));
    });
  });

  group('الأنماط الأخرى', () {
    test('الهادئ: أذان و+٥ وقبل نهاية الوقت بـ٣٠', () {
      final asr = forPrayer(
        plan(pattern: ReminderPattern.gentle),
        PrayerId.asr,
      );
      expect(asr.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 14, 40),
        DateTime(2026, 12, 18, 14, 45),
        DateTime(2026, 12, 18, 16, 28),
      ]);
    });

    test('المكثّف: +٥ ثم كل ٣٠ دقيقة حتى نهاية الوقت', () {
      final dhuhr = forPrayer(
        plan(pattern: ReminderPattern.intensive),
        PrayerId.dhuhr,
      );
      expect(dhuhr.map((r) => r.fireAt), [
        DateTime(2026, 12, 18, 11, 52),
        DateTime(2026, 12, 18, 11, 57),
        DateTime(2026, 12, 18, 12, 22),
        DateTime(2026, 12, 18, 12, 52),
        DateTime(2026, 12, 18, 13, 22),
        DateTime(2026, 12, 18, 13, 52),
        DateTime(2026, 12, 18, 14, 22),
      ]);
      expect(dhuhr.every((r) => r.fireAt.isBefore(day1[PrayerId.asr])), true);
    });

    test('المفتاح العام مغلق: لا تذكيرات', () {
      expect(plan(enabled: false), isEmpty);
    });
  });

  group('القواعد العامة', () {
    test('الصلاة المسجّلة لا تذكيرات لها، وغيرها يبقى', () {
      final planned = plan(
        records: [
          PrayerRecord(
            dateKey: '2026-12-18',
            prayer: PrayerId.asr,
            prayed: true,
            scheduledAt: day1[PrayerId.asr],
            prayedAt: DateTime(2026, 12, 18, 14, 45),
          ),
        ],
        now: DateTime(2026, 12, 18, 13),
      );
      expect(forPrayer(planned, PrayerId.asr), isEmpty);
      expect(forPrayer(planned, PrayerId.maghrib), isNotEmpty);
    });

    test('لا تذكيرات في الماضي ولا بعد الأفق', () {
      final planned = plan(now: DateTime(2026, 12, 18, 15));
      expect(
        planned.every((r) => r.fireAt.isAfter(DateTime(2026, 12, 18, 15))),
        true,
      );
      expect(forPrayer(planned, PrayerId.fajr), isEmpty);
      expect(forPrayer(planned, PrayerId.asr).length, 3);
    });

    test('المعرّفات ثابتة ومميزة', () {
      final a = plan();
      final b = plan();
      expect(a.map((r) => r.id), b.map((r) => r.id));
      expect(a.map((r) => r.id).toSet().length, a.length);
      expect(a.every((r) => r.id > 0), true);
    });

    test('نص الوقت المتبقي بالأرقام المختارة', () {
      expect(
        formatRemaining(
          const Duration(hours: 2, minutes: 5),
          NumeralSystem.arabicIndic,
        ),
        'ساعتين و٥ دقائق',
      );
      expect(
        formatRemaining(const Duration(minutes: 45), NumeralSystem.western),
        '45 دقيقة',
      );
      final western = planReminders(
        days: days,
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 18, 4),
        numerals: NumeralSystem.western,
      );
      expect(forPrayer(western, PrayerId.asr).first.body, contains('14:40'));
    });
  });

  group('إجراءات الإشعار', () {
    test('فكّ الحمولة وتطبيق التسجيل مع علامة المسجد', () async {
      final planned = forPrayer(plan(), PrayerId.asr).first;
      final action = NotificationPrayerAction.fromResponse(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: prayedMosqueActionId,
          payload: planned.payload,
        ),
        at: DateTime(2026, 12, 18, 15),
      );
      expect(action, isNotNull);
      expect(action!.mosque, true);
      expect(action.scheduledAt, day1[PrayerId.asr]);

      final repository = InMemoryRecordsRepository();
      await applyPrayerAction(repository, action);
      final records = await repository.recordsBetween(
        '2026-12-18',
        '2026-12-18',
      );
      expect(records.single.prayed, true);
      expect(records.single.mosque, true);
      expect(records.single.prayedAt, DateTime(2026, 12, 18, 15));
    });

    test('قائمة الانتظار تُطبَّق عند التشغيل', () async {
      SharedPreferences.setMockInitialValues({});
      final action = NotificationPrayerAction(
        dateKey: '2026-12-18',
        prayer: PrayerId.fajr,
        scheduledAt: day1[PrayerId.fajr],
        mosque: false,
        at: DateTime(2026, 12, 18, 5, 30),
      );
      await queuePrayerAction(action);
      final repository = InMemoryRecordsRepository();
      expect(await drainPendingPrayerActions(repository), 1);
      expect(await drainPendingPrayerActions(repository), 0);
      final records = await repository.recordsBetween(
        '2026-12-18',
        '2026-12-18',
      );
      expect(records.single.prayer, PrayerId.fajr);
    });

    test('تكرار إجراء «صلّيت» لا يحرّك وقت الأداء الأصلي', () async {
      final repository = InMemoryRecordsRepository();
      NotificationPrayerAction action(DateTime at, {bool mosque = false}) =>
          NotificationPrayerAction(
            dateKey: '2026-12-18',
            prayer: PrayerId.asr,
            scheduledAt: day1[PrayerId.asr],
            mosque: mosque,
            at: at,
          );
      await applyPrayerAction(repository, action(DateTime(2026, 12, 18, 15)));
      // لمسة ثانية متأخرة من إشعار قديم، مع علامة مسجد هذه المرة.
      await applyPrayerAction(
        repository,
        action(DateTime(2026, 12, 18, 16, 30), mosque: true),
      );
      final records = await repository.recordsBetween(
        '2026-12-18',
        '2026-12-18',
      );
      expect(records.single.prayedAt, DateTime(2026, 12, 18, 15));
      expect(records.single.mosque, true);
    });

    test('العودة من الخلفية تطبّق إجراءات الانتظار وتحدّث السجلات', () async {
      SharedPreferences.setMockInitialValues({});
      final today = DateTime.now();
      final dateKey = dateKeyOf(today);
      await queuePrayerAction(
        NotificationPrayerAction(
          dateKey: dateKey,
          prayer: PrayerId.dhuhr,
          scheduledAt: DateTime(today.year, today.month, today.day, 12),
          mosque: false,
          at: today,
        ),
      );
      final state = AppState(recordsRepository: InMemoryRecordsRepository());
      await state.onResumed();
      expect(state.recordFor(today, PrayerId.dhuhr)?.prayed, true);
    });

    test('افتراضيات الإعدادات: تذكيرات مفعّلة ومتوازنة', () {
      const settings = AppSettings();
      expect(settings.remindersEnabled, true);
      expect(settings.reminderPattern, ReminderPattern.balanced);
      final restored = AppSettings.fromJson(
        settings
            .copyWith(
              remindersEnabled: false,
              reminderPattern: ReminderPattern.gentle,
            )
            .toJson(),
      );
      expect(restored.remindersEnabled, false);
      expect(restored.reminderPattern, ReminderPattern.gentle);
    });
  });
}
