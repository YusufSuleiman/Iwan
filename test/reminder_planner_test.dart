import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/notifications/notification_actions.dart';
import 'package:iwan/features/notifications/notification_service.dart';
import 'package:iwan/features/notifications/qada_reminder_planner.dart';
import 'package:iwan/features/notifications/worship_reminder_planner.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مستودع يفشل في الكتابة حتى يُسمح له، لمحاكاة قاعدة مقفلة.
class _FlakyRecordsRepository extends InMemoryRecordsRepository {
  bool failWrites = true;

  @override
  Future<void> upsert(PrayerRecord record) {
    if (failWrites) return Future.error(StateError('قاعدة مقفلة'));
    return super.upsert(record);
  }
}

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

/// خدمة إشعارات عدّادة: تثبت أن إعادة الجدولة وصلت فعلًا
/// وما حملته آخر مرة، دون قنوات منصة.
class _CountingNotificationService extends NotificationService {
  int scheduleAllCalls = 0;
  List<PlannedQadaReminder> lastQadaReminders = const [];

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> launchNotificationPayload() async => null;

  @override
  Future<void> scheduleAll(
    List<PlannedReminder> planned, {
    List<PlannedWorshipReminder> worshipReminders = const [],
    List<PlannedQadaReminder> qadaReminders = const [],
  }) async {
    scheduleAllCalls++;
    lastQadaReminders = qadaReminders;
  }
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
      expect(asr.every((r) => r.title == 'تنبيه صلاة العصر'), true);
      expect(asr.every((r) => r.body.isEmpty), true);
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
      expect(fajr.every((r) => r.title == 'تنبيه صلاة الفجر'), true);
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
      expect(isha.every((r) => r.title == 'تنبيه صلاة العشاء'), true);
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

    test('المكثّف في نافذة شديدة الطول يُقطع عند سقف الخانات', () {
      // ظهر ٣:٠٠ وعصر ٢٣:٠٠: كل ٣٠ دقيقة تولّد أكثر من السقف،
      // وما زاده لا يستطيع إلغاء الخلفية الوصول إليه.
      final longDay = DayPrayerTimes(
        date: DateTime(2026, 12, 18),
        times: {
          PrayerId.fajr: DateTime(2026, 12, 18, 1),
          PrayerId.sunrise: DateTime(2026, 12, 18, 2),
          PrayerId.dhuhr: DateTime(2026, 12, 18, 3),
          PrayerId.asr: DateTime(2026, 12, 18, 23),
          PrayerId.maghrib: DateTime(2026, 12, 18, 23, 30),
          PrayerId.isha: DateTime(2026, 12, 18, 23, 45),
        },
      );
      final planned = planReminders(
        days: [longDay, day2],
        records: const [],
        pattern: ReminderPattern.intensive,
        enabled: true,
        now: DateTime(2026, 12, 18),
      );
      final dhuhr = forPrayer(planned, PrayerId.dhuhr);
      expect(dhuhr.length, maxReminderSlots);
      expect(dhuhr.map((r) => r.slot), [
        for (var slot = 0; slot < maxReminderSlots; slot++) slot,
      ]);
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

    test('سجل صريح غير مؤدّاة يوقف تذكيرات صلاته في يومها', () {
      final planned = plan(
        records: [
          PrayerRecord(
            dateKey: '2026-12-18',
            prayer: PrayerId.asr,
            prayed: false,
            scheduledAt: day1[PrayerId.asr],
          ),
        ],
        now: DateTime(2026, 12, 18, 13),
      );
      expect(forPrayer(planned, PrayerId.asr), isEmpty);
      // بقية صلوات اليوم لا تتأثر بحسم العصر وحده.
      expect(forPrayer(planned, PrayerId.maghrib), isNotEmpty);
      expect(forPrayer(planned, PrayerId.isha), isNotEmpty);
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

    test('نص الإشعار: العنوان فقط بلا حديث أو وقت متبقٍّ', () {
      final planned = plan();
      expect(
        planned.every((r) => r.title == 'تنبيه صلاة ${r.prayer.arabicName}'),
        true,
      );
      expect(planned.every((r) => r.body.isEmpty), true);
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

    test('إجراء فشل تطبيقه يبقى في الانتظار ولا يضيع', () async {
      SharedPreferences.setMockInitialValues({});
      await queuePrayerAction(
        NotificationPrayerAction(
          dateKey: '2026-12-18',
          prayer: PrayerId.fajr,
          scheduledAt: day1[PrayerId.fajr],
          mosque: false,
          at: DateTime(2026, 12, 18, 5, 30),
        ),
      );
      final repository = _FlakyRecordsRepository();
      expect(await drainPendingPrayerActions(repository), 0);
      // ما زال منتظرًا: المحاولة التالية بعد زوال الفشل تطبّقه.
      repository.failWrites = false;
      expect(await drainPendingPrayerActions(repository), 1);
      expect(await drainPendingPrayerActions(repository), 0);
      final records = await repository.recordsBetween(
        '2026-12-18',
        '2026-12-18',
      );
      expect(records.single.prayed, true);
    });

    test('إجراء تالف في الانتظار لا يعلّق بقية القائمة', () async {
      SharedPreferences.setMockInitialValues({
        'pending_notification_actions_v1': ['ليس-json', '{"prayer":"x"}'],
      });
      await queuePrayerAction(
        NotificationPrayerAction(
          dateKey: '2026-12-18',
          prayer: PrayerId.dhuhr,
          scheduledAt: day1[PrayerId.dhuhr],
          mosque: true,
          at: DateTime(2026, 12, 18, 12, 30),
        ),
      );
      final repository = InMemoryRecordsRepository();
      expect(await drainPendingPrayerActions(repository), 1);
      expect(await drainPendingPrayerActions(repository), 0);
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

    test('العودة من الخلفية تعيد الجدولة دائمًا ولو بلا إجراء منتظر', () async {
      // خصم القضاء من إشعار في الخلفية يكتب في المستودع مباشرة،
      // ومنح إذن الجدولة الدقيقة من النظام لا يغيّر بيانات؛
      // كلاهما كان يفوته شرط «تغيّر مرئي» القديم.
      SharedPreferences.setMockInitialValues({});
      final qada = InMemoryQadaRepository();
      await qada.addBalances({PrayerId.fajr: 1});
      final notifications = _CountingNotificationService();
      final state = AppState(
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: qada,
        notificationService: notifications,
        initialSettings: const AppSettings(
          source: PrayerTimesSourceKind.local,
          qadaReminderEnabled: true,
        ),
      );
      addTearDown(state.dispose);
      // أول عودة تحمّل المواقيت وتجدول تذكير القضاء القائم.
      await state.onResumed();
      expect(notifications.scheduleAllCalls, 1);
      expect(notifications.lastQadaReminders, isNotEmpty);
      // خصم خلفي بلا إجراء صلاة منتظر وبلا إضافة تلقائية.
      await qada.deduct(PrayerId.fajr);
      await state.onResumed();
      expect(notifications.scheduleAllCalls, 2);
      expect(notifications.lastQadaReminders, isEmpty);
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
