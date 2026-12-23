// نماذج العبادات المتكررة (صدقة وصيام) ومنطق فتراتها النقي.
//
// مفاتيح الفترات (periodKey) — مفتاح تسجيل واحد لكل فترة:
// - صدقة أسبوعية: «charity:week:2026-12-14» حيث التاريخ اثنين
//   الأسبوع (الأسبوع يبدأ الاثنين)، ويوم الاستحقاق يوم مختار داخله.
// - صدقة شهرية: «charity:month:2026-12».
// - صيام: «fasting:day:2026-12-21» لكل يوم صيام بعينه، مهما كان
//   النمط الذي جاء به (اثنين/خميس، أيام بيض، أسبوعي، أو تطوع حر)؛
//   والهدف الشهري يُشتق بعدّ أيام الصيام المسجلة في الشهر.
// لا مبالغ صدقة إطلاقًا: تم / لم يتم فقط.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart'
    show dateKeyOf, tryDateFromKey, addCalendarDays;
import 'hijri.dart';

enum WorshipType {
  charity('الصدقة'),
  fasting('الصيام');

  const WorshipType(this.arabicName);
  final String arabicName;
}

/// تسجيل واحد: عبادة في فترة واحدة.
class WorshipCheckIn {
  const WorshipCheckIn({
    required this.type,
    required this.periodKey,
    required this.dateKey,
    required this.done,
    required this.recordedAt,
  });

  final WorshipType type;

  /// مفتاح الفترة (انظر أعلى الملف).
  final String periodKey;

  /// اليوم الفعلي الذي سُجّلت فيه (للتاريخ والعرض).
  final String dateKey;
  final bool done;
  final DateTime recordedAt;

  WorshipCheckIn copyWith({bool? done, String? dateKey, DateTime? recordedAt}) {
    return WorshipCheckIn(
      type: type,
      periodKey: periodKey,
      dateKey: dateKey ?? this.dateKey,
      done: done ?? this.done,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WorshipCheckIn &&
      other.type == type &&
      other.periodKey == periodKey &&
      other.dateKey == dateKey &&
      other.done == done &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(type, periodKey, dateKey, done, recordedAt);
}

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// اثنين الأسبوع الذي يقع فيه [date] (الأسبوع يبدأ الاثنين).
DateTime weekStartOf(DateTime date) {
  final day = _dayOnly(date);
  return addCalendarDays(day, -(day.weekday - DateTime.monday));
}

String charityWeekKey(DateTime date) =>
    'charity:week:${dateKeyOf(weekStartOf(date))}';

String charityMonthKey(DateTime date) =>
    'charity:month:${date.year}-${date.month.toString().padLeft(2, '0')}';

String fastingDayKey(DateTime date) => 'fasting:day:${dateKeyOf(date)}';

/// مفتاح فترة الصدقة الحالية حسب الإيقاع المختار.
String charityPeriodKey(DateTime date, AppSettings settings) =>
    settings.charityCadence == CharityCadence.weekly
    ? charityWeekKey(date)
    : charityMonthKey(date);

/// يوم استحقاق الصدقة داخل فترة [periodDate] (أي يوم داخل الفترة).
DateTime charityDueDate(DateTime periodDate, AppSettings settings) {
  if (settings.charityCadence == CharityCadence.weekly) {
    return addCalendarDays(
      weekStartOf(periodDate),
      settings.charityWeekday - DateTime.monday,
    );
  }
  final lastDay = DateTime(periodDate.year, periodDate.month + 1, 0).day;
  final day = settings.charityMonthDay.clamp(1, lastDay);
  return DateTime(periodDate.year, periodDate.month, day);
}

/// بداية الفترة التالية لفترة [periodDate].
DateTime charityNextPeriodStart(DateTime periodDate, AppSettings settings) {
  if (settings.charityCadence == CharityCadence.weekly) {
    return addCalendarDays(weekStartOf(periodDate), 7);
  }
  return DateTime(periodDate.year, periodDate.month + 1, 1);
}

/// أسباب كون [date] يوم صيام حسب الأنماط المفعّلة (فارغة = ليس
/// يوم صيام مجدولًا؛ ما زال يمكن تسجيل صيام تطوعي فيه).
List<String> fastingReasons(DateTime date, AppSettings settings) {
  final reasons = <String>[];
  if (settings.fastingMonThu &&
      (date.weekday == DateTime.monday || date.weekday == DateTime.thursday)) {
    reasons.add(date.weekday == DateTime.monday ? 'الاثنين' : 'الخميس');
  }
  if (settings.fastingWhiteDays &&
      hijriFromGregorian(
        date,
        adjustment: settings.hijriAdjustment,
      ).isWhiteDay) {
    reasons.add('الأيام البيض');
  }
  if (settings.fastingWeekly && date.weekday == settings.fastingWeekday) {
    reasons.add('صيامك الأسبوعي');
  }
  return reasons;
}

bool isFastingDay(DateTime date, AppSettings settings) =>
    fastingReasons(date, settings).isNotEmpty;

/// يوم صيام قادم مع أسبابه وتاريخه الهجري.
class UpcomingFast {
  const UpcomingFast({
    required this.date,
    required this.reasons,
    required this.hijri,
  });

  final DateTime date;
  final List<String> reasons;
  final HijriDate hijri;
}

/// أيام الصيام المجدولة من [from] (شاملًا) خلال [days] يومًا.
List<UpcomingFast> upcomingFastingDays(
  DateTime from,
  AppSettings settings, {
  int days = 14,
}) {
  final start = _dayOnly(from);
  final result = <UpcomingFast>[];
  for (var i = 0; i < days; i++) {
    final date = addCalendarDays(start, i);
    final reasons = fastingReasons(date, settings);
    if (reasons.isEmpty) continue;
    result.add(
      UpcomingFast(
        date: date,
        reasons: reasons,
        hijri: hijriFromGregorian(date, adjustment: settings.hijriAdjustment),
      ),
    );
  }
  return result;
}

/// هل سُجّلت عبادة في فترة بعينها؟
bool isDone(
  List<WorshipCheckIn> checkIns,
  WorshipType type,
  String periodKey,
) => checkIns.any((c) => c.type == type && c.periodKey == periodKey && c.done);

/// هل تمّت صدقة الفترة التي يقع فيها [date] بأي إيقاع؟
/// تبديل الإيقاع أسبوعي/شهري لا يمحو «تمّت» الفترة الحالية:
/// تسجيلها بمفتاح الإيقاع الآخر يُحتسب كما هو.
bool charityDoneForDate(List<WorshipCheckIn> checkIns, DateTime date) =>
    isDone(checkIns, WorshipType.charity, charityWeekKey(date)) ||
    isDone(checkIns, WorshipType.charity, charityMonthKey(date));

/// هل تمّت صدقة فترة [start]..[end] (شاملة)؟ بتسجيل فعلي
/// يومه داخلها، أيًا كان إيقاع تسجيله — فتسجيل شهري واحد
/// يُحتسب لأسبوع يومه فقط لا لأسابيع الشهر كلها، وتسجيل
/// أسبوعي يُحتسب لشهره. (يوم التسجيل داخل فترته دائمًا:
/// التطبيق يسجّل اليوم الحالي، والنسخة تتحقق من التطابق.)
bool charityDoneInRange(
  List<WorshipCheckIn> checkIns,
  DateTime start,
  DateTime end, {
  String? periodKey,
}) {
  final startKey = dateKeyOf(start);
  final endKey = dateKeyOf(end);
  return checkIns.any(
    (c) =>
        c.type == WorshipType.charity &&
        c.done &&
        (c.periodKey == periodKey ||
            (tryDateFromKey(c.dateKey) != null &&
                c.dateKey.compareTo(startKey) >= 0 &&
                c.dateKey.compareTo(endKey) <= 0)),
  );
}

/// عدد أيام الصيام المسجلة في شهر ميلادي (للهدف الشهري).
int fastingDoneInMonth(List<WorshipCheckIn> checkIns, int year, int month) {
  final prefix = 'fasting:day:$year-${month.toString().padLeft(2, '0')}-';
  return checkIns.where((c) {
    if (c.type != WorshipType.fasting || !c.done) return false;
    if (!c.periodKey.startsWith(prefix)) return false;
    // مفتاح قصير أو يوم مستحيل لا يُحتسب ولا يُسقط الحساب.
    return tryDateFromKey(c.periodKey.substring('fasting:day:'.length)) != null;
  }).length;
}

/// استمرارية هادئة: كم فترة صدقة أُتمّت من آخر [periods] فترة
/// (شاملة الحالية) دون لغة سلاسل عقابية. التسجيل بأي إيقاع
/// يُحتسب (انظر [charityDoneInRange]).
int charityDoneInLastPeriods(
  List<WorshipCheckIn> checkIns,
  DateTime today,
  AppSettings settings, {
  int periods = 8,
}) {
  var count = 0;
  var cursor = _dayOnly(today);
  for (var i = 0; i < periods; i++) {
    final weekly = settings.charityCadence == CharityCadence.weekly;
    final start = weekly
        ? weekStartOf(cursor)
        : DateTime(cursor.year, cursor.month, 1);
    final end = weekly
        ? addCalendarDays(start, 6)
        : DateTime(cursor.year, cursor.month + 1, 0);
    if (charityDoneInRange(
      checkIns,
      start,
      end,
      periodKey: charityPeriodKey(cursor, settings),
    )) {
      count++;
    }
    cursor = weekly
        ? addCalendarDays(cursor, -7)
        : DateTime(cursor.year, cursor.month - 1, 1);
  }
  return count;
}

/// عدد أيام الصيام المسجلة خلال آخر [weeks] أسبوعًا (شاملًا اليوم).
/// مفاتيح تالفة أو قصيرة تُتخطى ولا تُسقط الحساب.
int fastingDoneInLastWeeks(
  List<WorshipCheckIn> checkIns,
  DateTime today, {
  int weeks = 8,
}) {
  final startKey = dateKeyOf(
    addCalendarDays(_dayOnly(today), -(weeks * 7 - 1)),
  );
  final todayKey = dateKeyOf(today);
  return checkIns.where((c) {
    if (c.type != WorshipType.fasting || !c.done) return false;
    const prefix = 'fasting:day:';
    if (!c.periodKey.startsWith(prefix)) return false;
    final day = c.periodKey.substring(prefix.length);
    if (tryDateFromKey(day) == null) return false;
    return day.compareTo(startKey) >= 0 && day.compareTo(todayKey) <= 0;
  }).length;
}

/// تاريخ مفتاح فترة صدقة لعرض التاريخ (بداية الفترة).
/// مفتاح تالف («charity:week:garbage») يعيد null ولا يرمي.
DateTime? charityPeriodStart(String periodKey) {
  if (periodKey.startsWith('charity:week:')) {
    return tryDateFromKey(periodKey.substring('charity:week:'.length));
  }
  if (periodKey.startsWith('charity:month:')) {
    final match = RegExp(r'^(\d{4})-(\d{2})$')
        .firstMatch(periodKey.substring('charity:month:'.length));
    if (match == null) return null;
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) return null;
    return DateTime(int.parse(match.group(1)!), month, 1);
  }
  return null;
}

/// هل مفتاح فترة صالح لنوعه؟ لتصفية الصفوف التالفة عند
/// القراءة من القاعدة بدل إعادة تسميتها أو إسقاط الحسابات.
bool isValidPeriodKey(WorshipType type, String periodKey) {
  return switch (type) {
    WorshipType.charity => charityPeriodStart(periodKey) != null,
    WorshipType.fasting =>
      periodKey.startsWith('fasting:day:') &&
          tryDateFromKey(periodKey.substring('fasting:day:'.length)) != null,
  };
}
