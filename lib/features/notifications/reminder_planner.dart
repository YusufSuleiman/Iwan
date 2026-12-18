// محرك تخطيط التذكيرات: دالة نقية قابلة للاختبار تحوّل مواقيت أيام
// قادمة + سجلات الأداء + النمط المختار إلى قائمة إشعارات مخططة.
//
// قواعد محسومة (انظر docs/PLAN.md):
// - المتوازن: عند الأذان، +٣٠ دقيقة، وقبل نهاية الوقت بـ٣٠ و١٥ دقيقة.
// - الهادئ: عند الأذان، وقبل نهاية الوقت بـ٣٠ دقيقة.
// - المكثّف: عند الأذان، ثم كل ٣٠ دقيقة حتى نهاية الوقت.
// - تتوقف تذكيرات الصلاة فور تسجيلها، وتُتخطّى خارج وقتها.
// - نهاية وقت الفجر الشروق، ونهاية وقت العشاء للتذكيرات «منتصف الليل
//   الشرعي» (منتصف المسافة بين المغرب وفجر اليوم التالي) حتى لا تأتي
//   تذكيرات العشاء قبل الفجر فتوقظ المستخدم؛ أما نص الوقت المتبقي
//   فيشير إلى الصلاة التالية نفسها.
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';

/// إشعار واحد مخطط، جاهز للجدولة كما هو.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.dateKey,
    required this.prayer,
    required this.slot,
    required this.fireAt,
    required this.scheduledAt,
    required this.title,
    required this.body,
  });

  /// معرّف ثابت مشتق من (اليوم، الصلاة، الخانة) حتى تلغي إعادة
  /// الجدولة النسخ القديمة نفسها دون تتبّع خارجي.
  final int id;
  final String dateKey;
  final PrayerId prayer;

  /// ترتيب التذكير داخل صلاته (٠ = الأذان).
  final int slot;
  final DateTime fireAt;

  /// وقت أذان الصلاة نفسها (يُحفظ في السجل عند التسجيل من الإشعار).
  final DateTime scheduledAt;
  final String title;
  final String body;

  bool get isAdhan => slot == 0;

  /// حمولة الإشعار: كل ما يحتاجه معالج الإجراء لتسجيل الصلاة.
  String get payload =>
      '$dateKey|${prayer.name}|${scheduledAt.millisecondsSinceEpoch}';

  @override
  String toString() => 'PlannedReminder($dateKey ${prayer.name}#$slot $fireAt)';
}

/// معرّف إشعار ثابت (FNV-1a مقصوص إلى ٣١ بت موجب).
int reminderId(String dateKey, PrayerId prayer, int slot) {
  final input = '$dateKey/${prayer.name}/$slot';
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// أقصى خانات ممكنة لصلاة واحدة (لإلغاء تذكيراتها من الخلفية).
const maxReminderSlots = 24;

/// نهاية نافذة تذكيرات صلاة في يومها.
///
/// [nextDay] لازم للعشاء (فجر الغد)؛ بدونه تُقدَّر النهاية بمنتصف
/// الليل المحلي احتياطًا.
DateTime reminderWindowEnd(
  DayPrayerTimes day,
  DayPrayerTimes? nextDay,
  PrayerId prayer,
) {
  switch (prayer) {
    case PrayerId.fajr:
      return day[PrayerId.sunrise];
    case PrayerId.dhuhr:
      return day[PrayerId.asr];
    case PrayerId.asr:
      return day[PrayerId.maghrib];
    case PrayerId.maghrib:
      return day[PrayerId.isha];
    case PrayerId.isha:
      final maghrib = day[PrayerId.maghrib];
      final nextFajr = nextDay?[PrayerId.fajr];
      if (nextFajr == null) {
        return DateTime(day.date.year, day.date.month, day.date.day + 1);
      }
      // منتصف الليل الشرعي: منتصف المسافة مغرب ← فجر.
      return maghrib.add(
        Duration(
          milliseconds: nextFajr.difference(maghrib).inMilliseconds ~/ 2,
        ),
      );
    case PrayerId.sunrise:
      return day[PrayerId.sunrise];
  }
}

/// اسم ما يُحسب إليه الوقت المتبقي في نص التذكير ووقته.
(String, DateTime) _remainingTarget(
  DayPrayerTimes day,
  DayPrayerTimes? nextDay,
  PrayerId prayer,
) {
  switch (prayer) {
    case PrayerId.fajr:
      return ('الشروق', day[PrayerId.sunrise]);
    case PrayerId.dhuhr:
      return ('العصر', day[PrayerId.asr]);
    case PrayerId.asr:
      return ('المغرب', day[PrayerId.maghrib]);
    case PrayerId.maghrib:
      return ('العشاء', day[PrayerId.isha]);
    case PrayerId.isha:
      return (
        'الفجر',
        nextDay?[PrayerId.fajr] ??
            DateTime(day.date.year, day.date.month, day.date.day + 1, 5),
      );
    case PrayerId.sunrise:
      return ('الظهر', day[PrayerId.dhuhr]);
  }
}

/// وصف هادئ لمدة: «ساعتين و٥ دقائق» / «٤٥ دقيقة» / «دقيقة».
String formatRemaining(Duration remaining, NumeralSystem numerals) {
  final minutes = remaining.inMinutes;
  if (minutes <= 1) return 'دقيقة واحدة';
  if (minutes < 60) {
    return '${formatNumber(minutes, numerals)} ${_minutesLabel(minutes)}';
  }
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  final hourLabel = hours == 1
      ? 'ساعة'
      : hours == 2
      ? 'ساعتين'
      : '${formatNumber(hours, numerals)} ساعات';
  if (rest == 0) return hourLabel;
  return '$hourLabel و${formatNumber(rest, numerals)} ${_minutesLabel(rest)}';
}

String _minutesLabel(int minutes) =>
    minutes >= 3 && minutes <= 10 ? 'دقائق' : 'دقيقة';

List<DateTime> _offsetsFor(
  ReminderPattern pattern,
  DateTime adhan,
  DateTime windowEnd,
) {
  final times = <DateTime>{adhan};
  switch (pattern) {
    case ReminderPattern.balanced:
      times
        ..add(adhan.add(const Duration(minutes: 30)))
        ..add(windowEnd.subtract(const Duration(minutes: 30)))
        ..add(windowEnd.subtract(const Duration(minutes: 15)));
    case ReminderPattern.gentle:
      times.add(windowEnd.subtract(const Duration(minutes: 30)));
    case ReminderPattern.intensive:
      var t = adhan.add(const Duration(minutes: 30));
      while (t.isBefore(windowEnd)) {
        times.add(t);
        t = t.add(const Duration(minutes: 30));
      }
  }
  // لا تذكير عند نهاية الوقت أو بعدها، ولا قبل الأذان.
  return times
      .where((t) => !t.isBefore(adhan) && t.isBefore(windowEnd))
      .toList()
    ..sort();
}

/// يخطط تذكيرات الأيام المعطاة (مرتبة زمنيًا، ويُفضَّل أن تشمل يومًا
/// إضافيًا بعد الأفق لحساب نهاية عشاء آخر يوم).
///
/// [records] سجلات الأداء المعروفة؛ الصلاة المسجّلة لا تذكيرات لها.
/// تُستبعد التذكيرات الماضية وبعيدة الأفق ([horizonDays] من [now]).
List<PlannedReminder> planReminders({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required ReminderPattern pattern,
  required bool enabled,
  required DateTime now,
  NumeralSystem numerals = NumeralSystem.arabicIndic,
  int horizonDays = 7,
}) {
  if (!enabled || days.isEmpty) return const [];
  final prayedKeys = {
    for (final r in records)
      if (r.prayed) '${r.dateKey}/${r.prayer.name}',
  };
  final horizon = now.add(Duration(days: horizonDays));
  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
  final planned = <PlannedReminder>[];

  for (var i = 0; i < sorted.length; i++) {
    final day = sorted[i];
    final nextDay = i + 1 < sorted.length ? sorted[i + 1] : null;
    final dateKey = dateKeyOf(day.date);
    for (final prayer in PrayerId.obligatory) {
      if (prayedKeys.contains('$dateKey/${prayer.name}')) continue;
      final adhan = day[prayer];
      final windowEnd = reminderWindowEnd(day, nextDay, prayer);
      if (!windowEnd.isAfter(adhan)) continue;
      final (targetName, targetTime) = _remainingTarget(day, nextDay, prayer);
      final offsets = _offsetsFor(pattern, adhan, windowEnd);
      for (var slot = 0; slot < offsets.length; slot++) {
        final fireAt = offsets[slot];
        if (!fireAt.isAfter(now) || fireAt.isAfter(horizon)) continue;
        final remaining = formatRemaining(
          targetTime.difference(fireAt),
          numerals,
        );
        planned.add(
          PlannedReminder(
            id: reminderId(dateKey, prayer, slot),
            dateKey: dateKey,
            prayer: prayer,
            slot: slot,
            fireAt: fireAt,
            scheduledAt: adhan,
            title: slot == 0
                ? 'حان وقت صلاة ${prayer.arabicName}'
                : 'تذكير بصلاة ${prayer.arabicName}',
            body: slot == 0
                ? 'أذان ${prayer.arabicName} ${formatTime(adhan, numerals)}'
                      '، ومتبقٍّ $remaining على $targetName.'
                : 'متبقٍّ $remaining على $targetName. '
                      'سجّلها متى صلّيت، وتتوقف التذكيرات.',
          ),
        );
      }
    }
  }
  planned.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return planned;
}
