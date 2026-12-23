import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/app/reminder_coordinator.dart';
import 'package:iwan/app/reschedule_lock.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/notifications/hadith_selector.dart';
import 'package:iwan/features/notifications/notification_service.dart';
import 'package:iwan/features/notifications/qada_reminder_planner.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/notifications/worship_reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة إشعارات تتحكم في إتمام كل جدولة، لتثبيت ترتيب وصول
/// اللقطات إلى الجدولة فعليًا لا ترتيب استدعائها فقط.
class _ControlledNotificationService extends NotificationService {
  final List<Completer<void>> _gates = [];
  final List<int> startedQadaCounts = [];
  final List<int> completedQadaCounts = [];
  final List<Set<String>> dismissedRecordedKeys = [];
  bool failNext = false;

  @override
  Future<void> dismissDisplayedForRecordedPrayers(
    Set<String> recordedKeys,
  ) async {
    dismissedRecordedKeys.add(recordedKeys);
  }

  @override
  Future<void> scheduleAll(
    List<PlannedReminder> planned, {
    List<PlannedWorshipReminder> worshipReminders = const [],
    List<PlannedQadaReminder> qadaReminders = const [],
  }) async {
    startedQadaCounts.add(qadaReminders.length);
    if (failNext) {
      failNext = false;
      throw StateError('فشل جدولة مقصود في الاختبار');
    }
    final gate = Completer<void>();
    _gates.add(gate);
    await gate.future;
    completedQadaCounts.add(qadaReminders.length);
  }

  void releaseNext() => _gates.removeAt(0).complete();
}

class _CountingPreferencesStore extends PreferencesStore {
  int saveHadithRotationCalls = 0;

  @override
  Future<bool> saveHadithRotation(HadithRotationState rotation) async {
    saveHadithRotationCalls++;
    return true;
  }
}

ReminderSnapshot _snapshot({
  required int qadaRemaining,
  List<PrayerRecord> records = const [],
}) => (
  days: const [],
  records: records,
  settings: const AppSettings(qadaReminderEnabled: true),
  hadithRotation: HadithRotationState(),
  qadaBalances: QadaBalances.fromMovements([
    if (qadaRemaining > 0)
      QadaMovement(
        type: QadaMovementType.add,
        prayer: PrayerId.fajr,
        delta: qadaRemaining,
        createdAt: DateTime(2026, 12, 1),
      ),
  ]),
  qadaMovements: const [],
  worshipCheckIns: const [],
  wirdEntries: const [],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('لقطة قديمة بطيئة لا تصل أخيرًا بعد لقطة أحدث', () async {
    final notifications = _ControlledNotificationService();
    final preferences = _CountingPreferencesStore();
    final coordinator = ReminderCoordinator(
      notifications: notifications,
      preferences: preferences,
    );

    // الأولى (رصيد قضاء قائم) تبدأ وتعلق في الجدولة، والثانية
    // (الرصيد صار صفرًا) تُستدعى أثناء تعليقها.
    final first = coordinator.reschedule(_snapshot(qadaRemaining: 1));
    final second = coordinator.reschedule(_snapshot(qadaRemaining: 0));
    await Future<void>.delayed(Duration.zero);

    // الثانية لم تبدأ أصلًا: لا تخطيط ولا حفظ ولا جدولة قبل
    // اكتمال الأولى، فلا سبيل لوصول القديمة بعدها.
    expect(notifications.startedQadaCounts.length, 1);
    expect(notifications.startedQadaCounts.single, greaterThan(0));
    expect(preferences.saveHadithRotationCalls, 1);

    notifications.releaseNext();
    await first;
    await Future<void>.delayed(Duration.zero);
    expect(notifications.startedQadaCounts.length, 2);
    expect(notifications.startedQadaCounts.last, 0);

    notifications.releaseNext();
    await second;
    // آخر ما اكتمل هو اللقطة الأحدث.
    expect(notifications.completedQadaCounts.last, 0);
    expect(preferences.saveHadithRotationCalls, 2);
  });

  test('فشل لقطة لا يوقف اللقطة التالية', () async {
    final notifications = _ControlledNotificationService()..failNext = true;
    final coordinator = ReminderCoordinator(
      notifications: notifications,
      preferences: _CountingPreferencesStore(),
    );

    await expectLater(
      coordinator.reschedule(_snapshot(qadaRemaining: 1)),
      throwsStateError,
    );
    final second = coordinator.reschedule(_snapshot(qadaRemaining: 0));
    await Future<void>.delayed(Duration.zero);
    expect(notifications.startedQadaCounts.length, 2);
    notifications.releaseNext();
    await second;
    expect(notifications.completedQadaCounts, [0]);
  });

  test('بعد الجدولة تُخفى إشعارات الصلوات المسجلة المعروضة', () async {
    final notifications = _ControlledNotificationService();
    final coordinator = ReminderCoordinator(
      notifications: notifications,
      preferences: _CountingPreferencesStore(),
    );
    final done = coordinator.reschedule(
      _snapshot(
        qadaRemaining: 0,
        records: [
          PrayerRecord(
            dateKey: '2026-12-23',
            prayer: PrayerId.fajr,
            prayed: true,
            scheduledAt: DateTime(2026, 12, 23, 5, 12),
          ),
          PrayerRecord(
            dateKey: '2026-12-23',
            prayer: PrayerId.dhuhr,
            prayed: false,
            scheduledAt: DateTime(2026, 12, 23, 11, 52),
          ),
        ],
      ),
    );
    await Future<void>.delayed(Duration.zero);
    // الإخفاء بعد اكتمال الجدولة لا قبلها، فلا يسبق إلغاء
    // المعلّق ويترك معروضًا أُعيدت جدولته للتو.
    expect(notifications.dismissedRecordedKeys, isEmpty);
    notifications.releaseNext();
    await done;
    expect(notifications.dismissedRecordedKeys, [
      {'2026-12-23/fajr', '2026-12-23/dhuhr'},
    ]);
  });

  test('منسّقان على قفل واحد يتسلسلان كـisolateين', () async {
    final tempDir = await Directory.systemTemp.createTemp('iwan_coord_lock');
    addTearDown(() => tempDir.delete(recursive: true));
    final lockFile = File('${tempDir.path}/reminder_reschedule.lock');
    RescheduleLock sharedLock() => RescheduleLock(
      fileProvider: () async => lockFile,
      retryInterval: const Duration(milliseconds: 20),
    );
    final firstNotifications = _ControlledNotificationService();
    final secondNotifications = _ControlledNotificationService();
    final first = ReminderCoordinator(
      notifications: firstNotifications,
      preferences: _CountingPreferencesStore(),
      lock: sharedLock(),
    );
    final second = ReminderCoordinator(
      notifications: secondNotifications,
      preferences: _CountingPreferencesStore(),
      lock: sharedLock(),
    );

    Future<void> waitUntil(bool Function() condition) async {
      for (var i = 0; i < 200 && !condition(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    }

    final firstDone = first.reschedule(_snapshot(qadaRemaining: 1));
    await waitUntil(() => firstNotifications.startedQadaCounts.isNotEmpty);
    final secondDone = second.reschedule(_snapshot(qadaRemaining: 0));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // الثانية (محرك خلفية مثلًا) لم تبدأ جدولتها رغم أن
    // سلسلتها الداخلية فارغة: القفل المشترك يمسكها.
    expect(firstNotifications.startedQadaCounts.length, 1);
    expect(secondNotifications.startedQadaCounts, isEmpty);

    firstNotifications.releaseNext();
    await firstDone;
    await waitUntil(() => secondNotifications.startedQadaCounts.isNotEmpty);
    expect(secondNotifications.startedQadaCounts.length, 1);
    secondNotifications.releaseNext();
    await secondDone;
  });
}
