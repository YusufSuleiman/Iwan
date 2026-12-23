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
import '../prayer_times/prayer_models.dart' show PrayerId;
import '../records/prayer_record.dart'
    show tryDateFromKey, dateKeyOf, addCalendarDays, calendarDaysBetween;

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

/// وقت دخول سنة في يومها من مواقيت اليوم: راتبة الفجر
/// بدخول الفجر، والضحى بالشروق، وراتبتا الظهر بدخوله،
/// وراتبة المغرب بدخوله، وراتبة العشاء والوتر بدخولها.
/// قبل ذلك لا تُسجَّل إلا بتأكيد، ولا تدخل مقام الإحصاء.
DateTime? sunnahEntryTime(SunnahItem item, Map<PrayerId, DateTime> schedule) {
  final prayer = switch (item) {
    SunnahItem.fajrBefore => PrayerId.fajr,
    SunnahItem.duha => PrayerId.sunrise,
    SunnahItem.dhuhrBefore || SunnahItem.dhuhrAfter => PrayerId.dhuhr,
    SunnahItem.maghribAfter => PrayerId.maghrib,
    SunnahItem.ishaAfter || SunnahItem.witr => PrayerId.isha,
  };
  return schedule[prayer];
}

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
    required this.possible,
    required this.perItem,
    required this.perItemPossible,
    required this.rawatibDone,
    required this.completeDays,
  });

  /// طول الفترة المطلوبة بالأيام.
  final int days;

  /// أيام منذ أول تسجيل معروف داخل الفترة إلى اليوم، فلا
  /// تُحتسب أيام ما قبل بدء التتبع. صفر بلا أي تسجيل.
  final int trackedDays;

  /// مجموع السنن المُتمّة داخل الفترة.
  final int done;

  /// مقام النسبة: ما دخل وقته فقط. الأيام السابقة كاملة،
  /// واليوم بحسب مواقيته، ويوم بدء التتبع من أول سنة
  /// سُجّلت فيه فلا يُعاقَب على ما قبل بدئه.
  final int possible;

  /// المُتمّ من كل سنة داخل الفترة.
  final Map<SunnahItem, int> perItem;

  /// مقام كل سنة على حدة (أيام دخل وقتها فيها).
  final Map<SunnahItem, int> perItemPossible;

  /// المُتمّ من الرواتب وحدها داخل الفترة.
  final int rawatibDone;

  /// أيام أُتمّت فيها السنن السبع كلها داخل الفترة.
  final int completeDays;

  double? get percent => possible == 0 ? null : done / possible * 100;

  bool get hasData => trackedDays > 0;
}

/// إحصاء السنن لآخر [days] يومًا شاملًا اليوم. المقام يبدأ
/// من أول تسجيل معروف (حتى لو كان تراجعًا done=false، فهو
/// بدء تتبع)، وفي يومه الأول من أول سنة مسجلة، واليوم
/// الحالي بما دخل وقته من [todaySchedule]؛ وبلا مواقيت
/// اليوم يُستبعد اليوم من المقام والبسط معًا بدل معاقبة
/// سنن لم يدخل وقتها. مفاتيح تاريخ تالفة تُتخطى.
SunnahStatsSummary computeSunnahStats(
  List<SunnahCheckIn> checkIns,
  DateTime now, {
  int days = 30,
  Map<PrayerId, DateTime>? todaySchedule,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final periodStart = addCalendarDays(today, -(days - 1));

  // تسجيلات صالحة التاريخ حتى اليوم، مجمّعة باليوم.
  final byDay = <String, List<SunnahCheckIn>>{};
  DateTime? firstTracked;
  for (final checkIn in checkIns) {
    final date = tryDateFromKey(checkIn.dateKey);
    if (date == null || date.isAfter(today)) continue;
    byDay.putIfAbsent(checkIn.dateKey, () => []).add(checkIn);
    if (firstTracked == null || date.isBefore(firstTracked)) {
      firstTracked = date;
    }
  }
  if (firstTracked == null) {
    return SunnahStatsSummary(
      days: days,
      trackedDays: 0,
      done: 0,
      possible: 0,
      perItem: {for (final item in SunnahItem.values) item: 0},
      perItemPossible: {for (final item in SunnahItem.values) item: 0},
      rawatibDone: 0,
      completeDays: 0,
    );
  }
  final trackedStart = firstTracked.isBefore(periodStart)
      ? periodStart
      : firstTracked;
  final trackedDays = calendarDaysBetween(trackedStart, today) + 1;
  // أول سنة سُجّلت في يوم بدء التتبع: ما قبلها في ذلك اليوم
  // خارج المقام، على نهج إحصاء الفرائض.
  final firstDayItems = byDay[dateKeyOf(firstTracked)] ?? const [];
  final firstItemIndex = firstDayItems.isEmpty
      ? 0
      : firstDayItems.map((c) => c.item.index).reduce((a, b) => a < b ? a : b);

  final doneToday = <SunnahItem>{
    for (final c in byDay[dateKeyOf(today)] ?? const <SunnahCheckIn>[])
      if (c.done) c.item,
  };
  // سنن اليوم الداخلة في المقام: ما دخل وقته، وما سُجّل
  // تمّ فعلًا ولو قبل وقته (بيانات سابقة) حتى لا تتجاوز
  // النسبة مئة. بلا مواقيت: المسجل فقط.
  final todayPossible = <SunnahItem>{
    ...doneToday,
    if (todaySchedule != null)
      for (final item in SunnahItem.values)
        if (sunnahEntryTime(item, todaySchedule) case final entry?
            when !entry.isAfter(now))
          item,
  };

  bool inPossible(DateTime date, SunnahItem item) {
    if (date.isBefore(trackedStart) || date.isAfter(today)) return false;
    if (date == firstTracked && item.index < firstItemIndex) return false;
    if (date == today) return todayPossible.contains(item);
    return true;
  }

  final perItem = {for (final item in SunnahItem.values) item: 0};
  final perItemPossible = {for (final item in SunnahItem.values) item: 0};
  var possible = 0;
  for (
    var date = trackedStart;
    !date.isAfter(today);
    date = addCalendarDays(date, 1)
  ) {
    for (final item in SunnahItem.values) {
      if (!inPossible(date, item)) continue;
      possible++;
      perItemPossible[item] = perItemPossible[item]! + 1;
    }
  }

  var done = 0;
  var rawatibDone = 0;
  final donePerDay = <String, int>{};
  for (final entry in byDay.entries) {
    final date = tryDateFromKey(entry.key)!;
    if (date.isBefore(periodStart)) continue;
    // يوم بدء التتبع قبل الفترة: مقامه كامل داخلها.
    for (final checkIn in entry.value) {
      if (!checkIn.done) continue;
      if (!inPossible(date, checkIn.item) &&
          !(date == firstTracked && firstTracked.isBefore(periodStart))) {
        continue;
      }
      done++;
      if (checkIn.item.isRawatib) rawatibDone++;
      perItem[checkIn.item] = perItem[checkIn.item]! + 1;
      donePerDay[entry.key] = (donePerDay[entry.key] ?? 0) + 1;
    }
  }
  final completeDays = donePerDay.values
      .where((count) => count >= SunnahItem.values.length)
      .length;

  return SunnahStatsSummary(
    days: days,
    trackedDays: trackedDays,
    done: done,
    possible: possible,
    perItem: perItem,
    perItemPossible: perItemPossible,
    rawatibDone: rawatibDone,
    completeDays: completeDays,
  );
}
