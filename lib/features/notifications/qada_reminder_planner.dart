// مخطط تذكير القضاء: اختياري، ثلاث مرات أسبوعيًا مساءً
// (الاثنين والأربعاء والجمعة)، صامت في يوم قضى فيه
// المستخدم، ويتوقف عند صفر المتبقي. حديث القضاء يظهر
// مرة أسبوعيًا على الأكثر (الاثنين)، وبقية المرات نص
// تقدم هادئ.
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../qada/qada_models.dart';
import '../records/prayer_record.dart' show dateKeyOf;
import 'hadith_data.dart';

class PlannedQadaReminder {
  const PlannedQadaReminder({
    required this.id,
    required this.dateKey,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.suggested,
  });

  final int id;
  final String dateKey;
  final DateTime fireAt;
  final String title;
  final String body;

  /// الصلاة المقترحة لقضائها، لزر «قضيت واحدة».
  final PrayerId suggested;

  String get payload => 'qada|$dateKey|${suggested.name}';
}

/// أيام تذكير القضاء: ثلاث مرات أسبوعيًا.
const qadaReminderWeekdays = {
  DateTime.monday,
  DateTime.wednesday,
  DateTime.friday,
};

int qadaReminderId(String dateKey) {
  final input = 'qada/$dateKey';
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

List<PlannedQadaReminder> planQadaReminders({
  required bool enabled,
  required int hour,
  required QadaBalances balances,
  required List<QadaMovement> movements,
  required DateTime now,
  NumeralSystem numerals = NumeralSystem.arabicIndic,
  int horizonDays = 7,
}) {
  final suggested = balances.suggestedNext;
  if (!enabled || suggested == null || balances.totalRemaining <= 0) {
    return const [];
  }
  final paidDays = {
    for (final m in movements)
      if (m.type == QadaMovementType.deduct && m.delta < 0)
        dateKeyOf(m.createdAt),
  };
  final qadaHadith = encouragementHadiths.firstWhere(
    (h) => h.category == HadithCategory.qada,
  );
  final planned = <PlannedQadaReminder>[];
  for (var i = 0; i < horizonDays; i++) {
    final date = DateTime(now.year, now.month, now.day + i);
    if (!qadaReminderWeekdays.contains(date.weekday)) continue;
    final dateKey = dateKeyOf(date);
    // صمت في يوم قضى فيه: التقدم يُكافأ بالصمت.
    if (paidDays.contains(dateKey)) continue;
    final fireAt = DateTime(date.year, date.month, date.day, hour);
    if (!fireAt.isAfter(now)) continue;
    final remaining = formatNumber(balances.totalRemaining, numerals);
    final withHadith = date.weekday == DateTime.monday;
    planned.add(
      PlannedQadaReminder(
        id: qadaReminderId(dateKey),
        dateKey: dateKey,
        fireAt: fireAt,
        title: 'تذكير بالقضاء',
        body:
            'المتبقي عليك $remaining. '
            'صلاة واحدة الآن تقربك خطوة، والمقترحة ${suggested.arabicName}.'
            '${withHadith ? '\n${qadaHadith.line}' : ''}',
        suggested: suggested,
      ),
    );
  }
  return planned;
}
