// السنن والنوافل اليومية الاختيارية: الرواتب والضحى والوتر.
//
// اختيارية تمامًا ومغلقة افتراضيًا (AppSettings.sunnahEnabled):
// عند إغلاقها لا تظهر في أي شاشة ولا تدخل أي نسبة، ولا تُمسّ
// نسب الفرائض بها أبدًا — إحصاؤها منفصل دائمًا.
//
// الرواتب: ركعتان قبل الفجر، وقبل الظهر أربع أو ركعتان (اختيار
// المستخدم، الافتراضي أربع ليكتمل مجموع الرواتب اثنتي عشرة
// ركعة) وركعتان بعدها، وركعتان بعد المغرب، وركعتان بعد العشاء.
// لا راتبة للعصر. والضحى والوتر بلا عدد ركعات مفروض في العرض.
import '../records/prayer_record.dart'
    show dateFromKey, dateKeyOf, addCalendarDays, calendarDaysBetween;

enum SunnahItem {
  fajrBefore('قبل الفجر', 'راتبة الفجر'),
  duha('الضحى', 'ركعتان فأكثر'),
  dhuhrBefore('قبل الظهر', 'راتبة الظهر القبلية'),
  dhuhrAfter('بعد الظهر', 'راتبة الظهر البعدية'),
  maghribAfter('بعد المغرب', 'راتبة المغرب'),
  ishaAfter('بعد العشاء', 'راتبة العشاء'),
  witr('الوتر', 'خاتمة صلاة الليل');

  const SunnahItem(this.arabicName, this.detail);

  final String arabicName;

  /// وصف قصير تحت الاسم في بطاقة اليوم.
  final String detail;

  /// عدد الركعات المعروض؛ قبل الظهر يتبع اختيار المستخدم،
  /// والضحى والوتر بلا عدد ثابت (null).
  int? rakats({required int dhuhrBeforeRakats}) => switch (this) {
    SunnahItem.fajrBefore ||
    SunnahItem.dhuhrAfter ||
    SunnahItem.maghribAfter ||
    SunnahItem.ishaAfter => 2,
    SunnahItem.dhuhrBefore => dhuhrBeforeRakats == 2 ? 2 : 4,
    SunnahItem.duha || SunnahItem.witr => null,
  };

  /// هل هي من الرواتب (لا الضحى والوتر)؟
  bool get isRawatib => this != SunnahItem.duha && this != SunnahItem.witr;
}

/// مجموع ركعات الرواتب اليومية حسب اختيار قبل الظهر:
/// ١٢ مع أربع قبل الظهر، و١٠ مع ركعتين.
int rawatibDailyRakats(int dhuhrBeforeRakats) =>
    dhuhrBeforeRakats == 2 ? 10 : 12;

/// تسجيل سنة واحدة في يوم واحد.
class SunnahCheckIn {
  const SunnahCheckIn({
    required this.dateKey,
    required this.item,
    required this.done,
    required this.recordedAt,
  });

  final String dateKey;
  final SunnahItem item;
  final bool done;
  final DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      other is SunnahCheckIn &&
      other.dateKey == dateKey &&
      other.item == item &&
      other.done == done &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(dateKey, item, done, recordedAt);
}

/// هل سُجّلت سنة بعينها في يوم بعينه؟
bool sunnahDoneOn(
  List<SunnahCheckIn> checkIns,
  DateTime date,
  SunnahItem item,
) {
  final key = dateKeyOf(date);
  return checkIns.any((c) => c.dateKey == key && c.item == item && c.done);
}

/// عدد سنن اليوم المُتمّة (من سبع).
int sunnahDoneCountOn(List<SunnahCheckIn> checkIns, DateTime date) => SunnahItem
    .values
    .where((item) => sunnahDoneOn(checkIns, date, item))
    .length;

/// ملخص سنن فترة: منفصل تمامًا عن نسب الفرائض.
class SunnahStatsSummary {
  const SunnahStatsSummary({
    required this.days,
    required this.trackedDays,
    required this.done,
    required this.perItem,
    required this.rawatibDone,
    required this.completeDays,
  });

  /// طول الفترة المطلوبة بالأيام.
  final int days;

  /// أيام المقام: من أول تسجيل معروف داخل الفترة إلى اليوم،
  /// فلا تُحتسب أيام ما قبل بدء التتبع. صفر بلا أي تسجيل.
  final int trackedDays;

  /// مجموع السنن المُتمّة داخل الفترة.
  final int done;

  /// المُتمّ من كل سنة داخل الفترة.
  final Map<SunnahItem, int> perItem;

  /// المُتمّ من الرواتب وحدها داخل الفترة.
  final int rawatibDone;

  /// أيام أُتمّت فيها السنن السبع كلها داخل الفترة.
  final int completeDays;

  /// أقصى ممكن داخل المقام (سبع سنن في كل يوم متتبَّع).
  int get possible => trackedDays * SunnahItem.values.length;

  double? get percent => possible == 0 ? null : done / possible * 100;

  bool get hasData => trackedDays > 0;
}

/// إحصاء السنن لآخر [days] يومًا شاملًا اليوم. المقام يبدأ من
/// أول تسجيل معروف (حتى لو كان تراجعًا done=false، فهو بدء
/// تتبع)، ولا يسبق بداية الفترة إن كان التتبع أقدم منها.
SunnahStatsSummary computeSunnahStats(
  List<SunnahCheckIn> checkIns,
  DateTime now, {
  int days = 30,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final periodStart = addCalendarDays(today, -(days - 1));

  DateTime? firstTracked;
  for (final checkIn in checkIns) {
    final date = dateFromKey(checkIn.dateKey);
    if (date.isAfter(today)) continue;
    if (firstTracked == null || date.isBefore(firstTracked)) {
      firstTracked = date;
    }
  }
  final trackedStart = firstTracked == null
      ? null
      : (firstTracked.isBefore(periodStart) ? periodStart : firstTracked);
  final trackedDays = trackedStart == null
      ? 0
      : calendarDaysBetween(trackedStart, today) + 1;

  final perItem = {for (final item in SunnahItem.values) item: 0};
  final donePerDay = <String, int>{};
  var done = 0;
  var rawatibDone = 0;
  for (final checkIn in checkIns) {
    if (!checkIn.done) continue;
    final date = dateFromKey(checkIn.dateKey);
    if (date.isBefore(periodStart) || date.isAfter(today)) continue;
    done++;
    if (checkIn.item.isRawatib) rawatibDone++;
    perItem[checkIn.item] = perItem[checkIn.item]! + 1;
    donePerDay[checkIn.dateKey] = (donePerDay[checkIn.dateKey] ?? 0) + 1;
  }
  final completeDays = donePerDay.values
      .where((count) => count >= SunnahItem.values.length)
      .length;

  return SunnahStatsSummary(
    days: days,
    trackedDays: trackedDays,
    done: done,
    perItem: perItem,
    rawatibDone: rawatibDone,
    completeDays: completeDays,
  );
}
