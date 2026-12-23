import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/app/reminder_coordinator.dart';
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
  bool failNext = false;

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

ReminderSnapshot _snapshot({required int qadaRemaining}) => (
  days: const [],
  records: const [],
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
}
