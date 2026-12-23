// مخطط تذكيرات العبادات المتكررة: دالة نقية تخطط إشعارات لطيفة
// صباح يوم الصيام (٧:٠٠) وفي يوم استحقاق الصدقة (١٠:٠٠)،
// فقط إن فعّلها المستخدم (مغلقة افتراضيًا)، وتتوقف للفترة
// المسجّلة. أفق ١٤ يومًا حتى تشمل دورة أيام بيض قادمة.
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart' show dateKeyOf, addCalendarDays;
import '../worship/wird_models.dart';
import '../worship/worship_models.dart';
import 'notification_ids.dart';

class PlannedWorshipReminder {
  const PlannedWorshipReminder({
    required this.id,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime fireAt;
  final String title;
  final String body;

  String get payload => 'worship|$id';
}

/// معرّف بنيوي في نطاق مستقل عن تذكيرات الصلاة والقضاء.
int worshipReminderId(WorshipReminderKind kind, String dateOrMonthKey) =>
    worshipReminderIdFor(kind, dateOrMonthKey);

List<PlannedWorshipReminder> planWorshipReminders({
  required AppSettings settings,
  required List<WorshipCheckIn> checkIns,
  required DateTime now,
  int horizonDays = 14,
  List<WirdDayEntry> wirdEntries = const [],
}) {
  if (!settings.worshipRemindersEnabled && !settings.wirdReminderEnabled) {
    return const [];
  }
  final numerals = settings.numerals;
  final planned = <PlannedWorshipReminder>[];
  final today = DateTime(now.year, now.month, now.day);

  // صيام: صباح كل يوم صيام مجدول غير مسجّل.
  for (var i = 0; settings.worshipRemindersEnabled && i < horizonDays; i++) {
    final date = addCalendarDays(today, i);
    final reasons = fastingReasons(date, settings);
    if (reasons.isEmpty) continue;
    if (isDone(checkIns, WorshipType.fasting, fastingDayKey(date))) {
      continue;
    }
    final fireAt = DateTime(date.year, date.month, date.day, 7);
    if (!fireAt.isAfter(now)) continue;
    planned.add(
      PlannedWorshipReminder(
        id: worshipReminderId(WorshipReminderKind.fasting, dateKeyOf(date)),
        fireAt: fireAt,
        title: 'اليوم يوم صيام',
        body:
            '${formatDayLabel(date, numerals)} — ${reasons.join(' و')}. '
            'تقبّل الله منك.',
      ),
    );
  }

  // صدقة: يوم الاستحقاق في الفترة الحالية والتالية داخل الأفق،
  // ما دامت الفترة غير مسجّلة.
  var periodCursor = today;
  for (var i = 0; settings.worshipRemindersEnabled && i < 3; i++) {
    final periodKey = charityPeriodKey(periodCursor, settings);
    final due = charityDueDate(periodCursor, settings);
    final fireAt = DateTime(due.year, due.month, due.day, 10);
    if (fireAt.isAfter(now) &&
        !fireAt.isAfter(addCalendarDays(now, horizonDays)) &&
        !isDone(checkIns, WorshipType.charity, periodKey)) {
      planned.add(
        PlannedWorshipReminder(
          id: worshipReminderId(
            periodKey.startsWith('charity:month:')
                ? WorshipReminderKind.charityMonth
                : WorshipReminderKind.charityWeek,
            periodKey.split(':').last,
          ),
          fireAt: fireAt,
          title:
              'صدقة ${settings.charityCadence == CharityCadence.weekly ? 'الأسبوع' : 'الشهر'}',
          body:
              'اليوم موعد صدقتك ${settings.charityCadence.arabicName}. '
              'القليل الدائم خير.',
        ),
      );
    }
    periodCursor = charityNextPeriodStart(periodCursor, settings);
  }

  // ورد القرآن: تذكير مسائي في الساعة المختارة ما دام هدف
  // اليوم لم يكتمل؛ أيام قادمة تُذكَّر دائمًا لأن سجلها فارغ.
  if (settings.wirdReminderEnabled) {
    for (var i = 0; i < horizonDays; i++) {
      final date = addCalendarDays(today, i);
      if (wirdPagesOn(wirdEntries, date) >= settings.wirdDailyGoalPages) {
        continue;
      }
      final fireAt = DateTime(
        date.year,
        date.month,
        date.day,
        settings.wirdReminderHour,
      );
      if (!fireAt.isAfter(now)) continue;
      planned.add(
        PlannedWorshipReminder(
          id: worshipReminderId(WorshipReminderKind.wird, dateKeyOf(date)),
          fireAt: fireAt,
          title: 'وردك اليوم',
          body:
              'هدفك ${formatNumber(settings.wirdDailyGoalPages, numerals)} '
              'صفحات. قليلٌ دائم خيرٌ من كثيرٍ منقطع.',
        ),
      );
    }
  }

  planned.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return planned;
}
