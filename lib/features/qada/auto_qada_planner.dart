// تخطيط الإضافة التلقائية لقضاء الفوائت: دالة نقية بلا جدولة
// ولا قاعدة بيانات، حتى تُختبر حدود الوقت والازدواج بصدق.
//
// القاعدة: صلاة خرج وقتها (بحدود prayerWindowEnd: الفجر
// بالشروق، والعشاء بفجر الغد، والباقي بالصلاة التالية) ولم
// تُسجَّل مؤدّاة تُضاف إلى القضاء بتاريخها الأصلي. الإضافة
// السابقة بمفتاح المصدر نفسه — ولو تُراجع عنها — تمنع الإعادة،
// فلا ازدواج عند إعادة فتح التطبيق أو إعادة الجدولة، ولا
// عودة لما ألغاه المستخدم لأنه صلّاها ونسي أو كان معذورًا.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import 'qada_models.dart';

/// مفتاح مصدر الإضافة التلقائية الأولى لصلاة في يوم.
String autoQadaSourceKey(String originDateKey, PrayerId prayer) =>
    'auto:$originDateKey:${prayer.name}';

/// مرشح إضافة تلقائية واحدة.
class AutoQadaCandidate {
  const AutoQadaCandidate({
    required this.originDateKey,
    required this.prayer,
    required this.windowEnd,
  });

  final String originDateKey;
  final PrayerId prayer;

  /// لحظة خروج وقت الصلاة التي استحقت بها الإضافة.
  final DateTime windowEnd;
}

/// الصلوات المستحقة للإضافة التلقائية الآن.
///
/// [since] حدّ تفعيل الميزة: لا تُضاف صلاة خرج وقتها قبله،
/// حتى لا يُفاجأ مستخدم قائم بفوائت قديمة لم يتتبعها، ولا
/// مستخدم جديد بصلوات يوم تثبيته قبل إعداده.
List<AutoQadaCandidate> planAutoQada({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required List<QadaMovement> movements,
  required DateTime now,
  required DateTime since,
}) {
  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
  final prayedKeys = {
    for (final r in records)
      if (r.prayed) '${r.dateKey}/${r.prayer.name}',
  };
  final existingSources = {
    for (final m in movements)
      if (m.sourceKey != null) m.sourceKey!,
  };
  final candidates = <AutoQadaCandidate>[];
  for (var i = 0; i < sorted.length; i++) {
    final day = sorted[i];
    final nextDay =
        i + 1 < sorted.length &&
            sorted[i + 1].date.difference(day.date).inDays == 1
        ? sorted[i + 1]
        : null;
    final originDateKey = dateKeyOf(day.date);
    for (final prayer in PrayerId.obligatory) {
      final windowEnd = prayerWindowEnd(day, nextDay, prayer);
      if (windowEnd.isAfter(now) || !windowEnd.isAfter(since)) continue;
      if (prayedKeys.contains('$originDateKey/${prayer.name}')) continue;
      // أي إضافة سابقة لهذه الصلاة بعينها تمنع التكرار،
      // بما فيها إضافة تُراجع عنها لاحقًا.
      final already = existingSources.any(
        (key) =>
            key == autoQadaSourceKey(originDateKey, prayer) ||
            key.startsWith('${autoQadaSourceKey(originDateKey, prayer)}:'),
      );
      if (already) continue;
      candidates.add(
        AutoQadaCandidate(
          originDateKey: originDateKey,
          prayer: prayer,
          windowEnd: windowEnd,
        ),
      );
    }
  }
  return candidates;
}

/// أقرب نهاية وقت صلاة قادمة، لضبط مؤقّت الإضافة أثناء بقاء
/// التطبيق مفتوحًا. null إن لم تُعرف نهاية قادمة من الأيام المحمّلة.
DateTime? nextPrayerWindowEnd(List<DayPrayerTimes> days, DateTime now) {
  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
  DateTime? best;
  for (var i = 0; i < sorted.length; i++) {
    final day = sorted[i];
    final nextDay =
        i + 1 < sorted.length &&
            sorted[i + 1].date.difference(day.date).inDays == 1
        ? sorted[i + 1]
        : null;
    for (final prayer in PrayerId.obligatory) {
      final end = prayerWindowEnd(day, nextDay, prayer);
      if (end.isAfter(now) && (best == null || end.isBefore(best))) {
        best = end;
      }
    }
  }
  return best;
}
