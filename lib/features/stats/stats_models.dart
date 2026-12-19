// حسابات إحصائيات إيوان النقية: مقام صريح وفترات محددة،
// ولغة وصفية هادئة. «غير مسجلة» لا تعني بالضرورة «فائتة»؛
// فقد تكون صُلّيت ولم تُسجَّل، أو ما زال وقتها مفتوحًا.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import '../worship/wird_models.dart';
import '../worship/worship_models.dart';

/// فترات العرض. السجلات المحمّلة في التطبيق آخر ٦٠ يومًا،
/// لذلك لا نسمّي الفترة الأطول «الكل» حتى لا نوحي بتاريخ أطول.
enum StatsPeriod {
  week(7, '7 أيام'),
  month(30, '30 يومًا'),
  twoMonths(60, '60 يومًا');

  const StatsPeriod(this.days, this.arabicLabel);
  final int days;
  final String arabicLabel;
}

class PrayerBreakdown {
  const PrayerBreakdown({
    required this.prayer,
    required this.prayed,
    required this.due,
    required this.explicitNotPrayed,
    required this.mosque,
    required this.onTime,
    required this.late,
    required this.missed,
  });

  final PrayerId prayer;
  final int prayed;

  /// صلوات دخل وقتها داخل الفترة ومنذ بدء التتبع المعروف.
  final int due;
  final int explicitNotPrayed;
  final int mosque;

  /// تصنيف التوقيت داخل الفترة: في وقتها / متأخرة في وقتها /
  /// فائتة (تشمل المسجلة غير مؤدّاة والمؤدّاة بعد نافذتها).
  /// «غير مسجلة» خارج الثلاثة لأنها قد تكون صُلّيت ولم تُسجَّل.
  final int onTime;
  final int late;
  final int missed;

  int get unrecorded => (due - prayed - explicitNotPrayed).clamp(0, due);
  double? get adherence => due == 0 ? null : prayed / due * 100;
  double? get mosquePercent => prayed == 0 ? null : mosque / prayed * 100;
  double? get onTimePercent => due == 0 ? null : onTime / due * 100;
  double? get latePercent => due == 0 ? null : late / due * 100;
  double? get missedPercent => due == 0 ? null : missed / due * 100;
}

class DailyPrayerStat {
  const DailyPrayerStat({
    required this.date,
    required this.prayed,
    required this.due,
  });

  final DateTime date;
  final int prayed;
  final int due;

  double? get adherence => due == 0 ? null : prayed / due * 100;
  bool get isComplete => due == PrayerId.obligatory.length && prayed == due;
}

class TrendBucket {
  const TrendBucket({
    required this.start,
    required this.end,
    required this.prayed,
    required this.due,
  });

  final DateTime start;
  final DateTime end;
  final int prayed;
  final int due;

  double? get adherence => due == 0 ? null : prayed / due * 100;
}

class PrayerStatsSummary {
  const PrayerStatsSummary({
    required this.period,
    required this.periodStart,
    required this.trackingStart,
    required this.prayed,
    required this.due,
    required this.explicitNotPrayed,
    required this.previousAdherence,
    required this.mosqueCount,
    required this.onTimeCount,
    required this.lateCount,
    required this.missedCount,
    required this.breakdown,
    required this.weakestPrayer,
    required this.mostLatePrayer,
    required this.daily,
    required this.trend,
    required this.completeDays,
    required this.currentCompleteStreak,
    required this.bestCompleteStreak,
    required this.bestDay,
  });

  final StatsPeriod period;
  final DateTime periodStart;

  /// أول يوم معروف في السجلات المحمّلة، أو null بلا سجلات.
  final DateTime? trackingStart;
  final int prayed;
  final int due;
  final int explicitNotPrayed;

  /// نسبة الفترة السابقة المساوية في الطول، إن توفرت بياناتها.
  final double? previousAdherence;
  final int mosqueCount;

  /// مجاميع تصنيف التوقيت في الفترة (انظر [PrayerBreakdown]).
  final int onTimeCount;
  final int lateCount;
  final int missedCount;
  final List<PrayerBreakdown> breakdown;

  /// أقل صلاة تسجيلًا عند توفر عينة كافية؛ تُعرض كفرصة تحسين.
  final PrayerId? weakestPrayer;

  /// أكثر صلاة «متأخرة في وقتها» عند توفر عينة كافية.
  final PrayerId? mostLatePrayer;
  final List<DailyPrayerStat> daily;
  final List<TrendBucket> trend;
  final int completeDays;
  final int currentCompleteStreak;
  final int bestCompleteStreak;
  final DailyPrayerStat? bestDay;

  bool get hasPrayerData => due > 0;
  int get unrecorded => (due - prayed - explicitNotPrayed).clamp(0, due);
  double? get adherence => due == 0 ? null : prayed / due * 100;
  double? get mosquePercent => prayed == 0 ? null : mosqueCount / prayed * 100;
  double? get onTimePercent => due == 0 ? null : onTimeCount / due * 100;
  double? get latePercent => due == 0 ? null : lateCount / due * 100;
  double? get missedPercent => due == 0 ? null : missedCount / due * 100;

  /// فرق نقاط مئوية عن الفترة السابقة، موجب يعني تحسنًا.
  double? get adherenceDelta {
    final current = adherence;
    final previous = previousAdherence;
    if (current == null || previous == null) return null;
    return current - previous;
  }
}

DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
DateTime _addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// يحسب إحصائيات الصلاة لفترة تنتهي الآن.
///
/// المقام: الصلوات التي دخل وقتها فقط. الأيام السابقة كاملة،
/// واليوم الحالي بحسب [todaySchedule] إن توفر؛ وبلا جدول لا
/// نخمّن صلوات مستقبلية، فنحتسب المسجل اليوم فقط. يبدأ المقام
/// من أول سجل معروف، وفي يومه الأول من أول صلاة مسجلة، حتى لا
/// يُعاقَب مستخدم جديد على ما قبل بدء التتبع. التسجيل المبكر
/// اليدوي لصلاة اليوم يدخل البسط والمقام معًا فلا تتجاوز النسبة ١٠٠٪.
PrayerStatsSummary computePrayerStats(
  List<PrayerRecord> records,
  DateTime now, {
  StatsPeriod period = StatsPeriod.month,
  Map<PrayerId, DateTime>? todaySchedule,

  /// مواقيت أيام بمفتاح التاريخ لاشتقاق حدود التصنيف
  /// (شروق الفجر وثلث/نصف ليل العشاء ونوافذ الباقي).
  /// السجل بلا مواقيت يومه يُصنَّف بالاحتياط الموثّق في
  /// prayer_classification.dart.
  Map<String, DayPrayerTimes> schedules = const {},
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
}) {
  final today = _dayOnly(now);
  final periodStart = _addDays(today, -(period.days - 1));

  // إزالة التكرار دفاعيًا (قاعدة البيانات تمنعه أصلًا): المؤدّاة
  // تتقدم على غير المؤدّاة، ثم الأحدث أداءً.
  final byKey = <String, PrayerRecord>{};
  for (final record in records) {
    if (!PrayerId.obligatory.contains(record.prayer)) continue;
    DateTime date;
    try {
      date = dateFromKey(record.dateKey);
    } on FormatException {
      continue;
    }
    if (date.isAfter(today)) continue;
    final key = '${record.dateKey}|${record.prayer.name}';
    final existing = byKey[key];
    if (existing == null ||
        (record.prayed && !existing.prayed) ||
        (record.prayed == existing.prayed &&
            (record.prayedAt?.isAfter(existing.prayedAt ?? DateTime(0)) ??
                false))) {
      byKey[key] = record;
    }
  }
  final valid = byKey.values.toList();

  DateTime? trackingStart;
  var trackingStartPrayerIndex = 0;
  if (valid.isNotEmpty) {
    trackingStart = valid
        .map((r) => dateFromKey(r.dateKey))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final firstKey = dateKeyOf(trackingStart);
    trackingStartPrayerIndex = valid
        .where((r) => r.dateKey == firstKey)
        .map((r) => PrayerId.obligatory.indexOf(r.prayer))
        .reduce((a, b) => a < b ? a : b);
  }

  PrayerRecord? recordFor(DateTime date, PrayerId prayer) =>
      byKey['${dateKeyOf(date)}|${prayer.name}'];

  bool isDue(DateTime date, PrayerId prayer) {
    if (trackingStart == null || date.isBefore(trackingStart)) return false;
    if (date.isAfter(today)) return false;
    if (date == trackingStart &&
        PrayerId.obligatory.indexOf(prayer) < trackingStartPrayerIndex) {
      return false;
    }
    if (date == today) {
      final record = recordFor(date, prayer);
      if (record?.prayed ?? false) return true;
      final scheduled = todaySchedule?[prayer];
      if (scheduled != null) return !scheduled.isAfter(now);
      // بلا مواقيت اليوم لا نخمّن: المسجل صراحة فقط.
      return record != null;
    }
    return true;
  }

  ({int prayed, int due, int explicitNotPrayed}) countRange(
    DateTime start,
    DateTime end,
  ) {
    var prayed = 0;
    var due = 0;
    var explicitNotPrayed = 0;
    for (var date = start; !date.isAfter(end); date = _addDays(date, 1)) {
      for (final prayer in PrayerId.obligatory) {
        if (!isDue(date, prayer)) continue;
        due++;
        final record = recordFor(date, prayer);
        if (record?.prayed ?? false) {
          prayed++;
        } else if (record != null) {
          explicitNotPrayed++;
        }
      }
    }
    return (prayed: prayed, due: due, explicitNotPrayed: explicitNotPrayed);
  }

  final effectiveStart = trackingStart == null
      ? periodStart
      : (trackingStart.isAfter(periodStart) ? trackingStart : periodStart);
  final totals = countRange(effectiveStart, today);

  double? previousAdherence;
  if (period != StatsPeriod.twoMonths) {
    final previousEnd = _addDays(periodStart, -1);
    final previousStart = _addDays(previousEnd, -(period.days - 1));
    final previous = countRange(previousStart, previousEnd);
    // عينة صغيرة جدًا تجعل المقارنة مضللة.
    if (previous.due >= 5) {
      previousAdherence = previous.prayed / previous.due * 100;
    }
  }

  final breakdown = <PrayerBreakdown>[];
  var mosqueCount = 0;
  var onTimeCount = 0;
  var lateCount = 0;
  var missedCount = 0;
  for (final prayer in PrayerId.obligatory) {
    var prayed = 0;
    var due = 0;
    var explicitNotPrayed = 0;
    var mosque = 0;
    var onTime = 0;
    var late = 0;
    var missed = 0;
    for (
      var date = effectiveStart;
      !date.isAfter(today);
      date = _addDays(date, 1)
    ) {
      if (!isDue(date, prayer)) continue;
      due++;
      final record = recordFor(date, prayer);
      if (record == null) continue;
      if (record.prayed) {
        prayed++;
        if (record.mosque) mosque++;
      } else {
        explicitNotPrayed++;
      }
      final category = classifyPrayerRecord(
        record,
        day: schedules[dateKeyOf(date)],
        nextDay: schedules[dateKeyOf(_addDays(date, 1))],
        lateThresholdMinutes: lateThresholdMinutes,
      );
      switch (category) {
        case PrayerTimingCategory.onTime:
          onTime++;
        case PrayerTimingCategory.late:
          late++;
        case PrayerTimingCategory.missed:
          missed++;
      }
    }
    mosqueCount += mosque;
    onTimeCount += onTime;
    lateCount += late;
    missedCount += missed;
    breakdown.add(
      PrayerBreakdown(
        prayer: prayer,
        prayed: prayed,
        due: due,
        explicitNotPrayed: explicitNotPrayed,
        mosque: mosque,
        onTime: onTime,
        late: late,
        missed: missed,
      ),
    );
  }

  PrayerId? weakest;
  var weakestAdherence = double.infinity;
  for (final item in breakdown) {
    final adherence = item.adherence;
    if (adherence == null || item.due < 3 || adherence >= 100) continue;
    if (adherence < weakestAdherence) {
      weakestAdherence = adherence;
      weakest = item.prayer;
    }
  }

  PrayerId? mostLate;
  var worstLate = 0;
  for (final item in breakdown) {
    if (item.due < 3 || item.late == 0) continue;
    if (item.late > worstLate) {
      worstLate = item.late;
      mostLate = item.prayer;
    }
  }

  final daily = <DailyPrayerStat>[];
  if (trackingStart != null) {
    final dailyStart = trackingStart.isAfter(_addDays(today, -59))
        ? trackingStart
        : _addDays(today, -59);
    for (
      var date = dailyStart;
      !date.isAfter(today);
      date = _addDays(date, 1)
    ) {
      final counts = countRange(date, date);
      daily.add(
        DailyPrayerStat(date: date, prayed: counts.prayed, due: counts.due),
      );
    }
  }

  final periodDaily = daily
      .where((day) => !day.date.isBefore(effectiveStart))
      .toList();
  final trend = <TrendBucket>[];
  if (period == StatsPeriod.twoMonths) {
    for (var i = 0; i < periodDaily.length; i += 7) {
      final chunk = periodDaily.skip(i).take(7).toList();
      trend.add(
        TrendBucket(
          start: chunk.first.date,
          end: chunk.last.date,
          prayed: chunk.fold(0, (sum, day) => sum + day.prayed),
          due: chunk.fold(0, (sum, day) => sum + day.due),
        ),
      );
    }
  } else {
    trend.addAll(
      periodDaily.map(
        (day) => TrendBucket(
          start: day.date,
          end: day.date,
          prayed: day.prayed,
          due: day.due,
        ),
      ),
    );
  }

  final completeDays = daily.where((day) => day.isComplete).length;
  var currentStreak = 0;
  for (final day in daily.reversed) {
    if (day.date == today && !day.isComplete) continue;
    if (!day.isComplete) break;
    currentStreak++;
  }
  var bestStreak = 0;
  var runningStreak = 0;
  DailyPrayerStat? bestDay;
  for (final day in daily) {
    if (day.isComplete) {
      runningStreak++;
      if (runningStreak > bestStreak) bestStreak = runningStreak;
    } else if (day.date != today) {
      runningStreak = 0;
    }
    if (day.due > 0 && (bestDay == null || day.prayed >= bestDay.prayed)) {
      bestDay = day;
    }
  }

  return PrayerStatsSummary(
    period: period,
    periodStart: periodStart,
    trackingStart: trackingStart,
    prayed: totals.prayed,
    due: totals.due,
    explicitNotPrayed: totals.explicitNotPrayed,
    previousAdherence: previousAdherence,
    mosqueCount: mosqueCount,
    onTimeCount: onTimeCount,
    lateCount: lateCount,
    missedCount: missedCount,
    breakdown: breakdown,
    weakestPrayer: weakest,
    mostLatePrayer: mostLate,
    daily: daily,
    trend: trend,
    completeDays: completeDays,
    currentCompleteStreak: currentStreak,
    bestCompleteStreak: bestStreak,
    bestDay: bestDay,
  );
}

class WorshipStatsSummary {
  const WorshipStatsSummary({
    required this.charityDone,
    required this.charityDue,
    required this.fastingDone,
    required this.fastingScheduledDue,
    required this.fastingScheduledDone,
    required this.fastingThisMonth,
    this.wirdPages30 = 0,
    this.wirdGoalDays30 = 0,
    this.wirdStreak = 0,
    this.wirdKhatmaProgress = 0,
    this.wirdCompletedKhatmas = 0,
    this.wirdNextPage = 1,
  });

  /// صدقة آخر ٨ فترات مستحقة منذ بدء التتبع المعروف.
  final int charityDone;
  final int charityDue;

  /// كل أيام الصيام المسجلة آخر ٣٠ يومًا، ومنها المجدولة المستحقة.
  final int fastingDone;
  final int fastingScheduledDue;
  final int fastingScheduledDone;
  final int fastingThisMonth;

  /// ورد القرآن: صفحات آخر ٣٠ يومًا وأيام بلوغ الهدف فيها
  /// والسلسلة الحالية وتقدم الختمة والختمات المتمة والموضع.
  final int wirdPages30;
  final int wirdGoalDays30;
  final int wirdStreak;
  final double wirdKhatmaProgress;
  final int wirdCompletedKhatmas;
  final int wirdNextPage;

  double? get charityPercent =>
      charityDue == 0 ? null : charityDone / charityDue * 100;
  double? get fastingPercent => fastingScheduledDue == 0
      ? null
      : fastingScheduledDone / fastingScheduledDue * 100;
}

/// إحصائيات عبادات بمقامات لا تسبق أول تسجيل معروف. إعدادات
/// الصيام الحالية تُستخدم لتعريف «المجدول»؛ تغيير الأنماط لاحقًا
/// قد يغيّر قراءة الماضي، لذلك تُسمّى في الواجهة بأنماطك الحالية.
WorshipStatsSummary computeWorshipStats(
  List<WorshipCheckIn> checkIns,
  AppSettings settings,
  DateTime now, {
  WirdState wirdState = const WirdState(),
  List<WirdDayEntry> wirdEntries = const [],
}) {
  final today = _dayOnly(now);

  final charityCheckIns = checkIns
      .where((c) => c.type == WorshipType.charity && c.done)
      .toList();
  var charityDone = 0;
  var charityDue = 0;
  if (charityCheckIns.isNotEmpty) {
    final firstStarts = charityCheckIns
        .map((c) => charityPeriodStart(c.periodKey))
        .whereType<DateTime>()
        .toList();
    final firstStart = firstStarts.isEmpty
        ? null
        : firstStarts.reduce((a, b) => a.isBefore(b) ? a : b);
    var cursor = today;
    for (var i = 0; i < 8; i++) {
      final periodStart = settings.charityCadence == CharityCadence.weekly
          ? weekStartOf(cursor)
          : DateTime(cursor.year, cursor.month, 1);
      if (firstStart != null && periodStart.isBefore(firstStart)) break;
      final done = isDone(
        checkIns,
        WorshipType.charity,
        charityPeriodKey(cursor, settings),
      );
      final dueDate = charityDueDate(cursor, settings);
      // الفترة الحالية لا تدخل المقام قبل يوم استحقاقها إلا إن تمّت.
      if (done || dueDate.isBefore(today)) {
        charityDue++;
        if (done) charityDone++;
      }
      cursor = settings.charityCadence == CharityCadence.weekly
          ? _addDays(cursor, -7)
          : DateTime(cursor.year, cursor.month - 1, 1);
    }
  }

  final fastingCheckIns = checkIns
      .where((c) => c.type == WorshipType.fasting && c.done)
      .toList();
  DateTime? firstFastingDate;
  for (final checkIn in fastingCheckIns) {
    if (!checkIn.periodKey.startsWith('fasting:day:')) continue;
    try {
      final date = dateFromKey(
        checkIn.periodKey.substring('fasting:day:'.length),
      );
      if (firstFastingDate == null || date.isBefore(firstFastingDate)) {
        firstFastingDate = date;
      }
    } on FormatException {
      continue;
    }
  }

  var fastingDone = 0;
  var fastingScheduledDue = 0;
  var fastingScheduledDone = 0;
  final fastingStart = _addDays(today, -29);
  for (
    var date = fastingStart;
    !date.isAfter(today);
    date = _addDays(date, 1)
  ) {
    final done = isDone(checkIns, WorshipType.fasting, fastingDayKey(date));
    if (done) fastingDone++;
    if (firstFastingDate == null || date.isBefore(firstFastingDate)) continue;
    if (!isFastingDay(date, settings)) continue;
    // اليوم المجدول الحالي لا يُحتسب فائتًا قبل انتهائه.
    if (date == today && !done) continue;
    fastingScheduledDue++;
    if (done) fastingScheduledDone++;
  }

  return WorshipStatsSummary(
    charityDone: charityDone,
    charityDue: charityDue,
    fastingDone: fastingDone,
    fastingScheduledDue: fastingScheduledDue,
    fastingScheduledDone: fastingScheduledDone,
    fastingThisMonth: fastingDoneInMonth(checkIns, today.year, today.month),
    wirdPages30: wirdPagesInLastDays(wirdEntries, today),
    wirdGoalDays30: wirdHistory(
      wirdEntries,
      today,
    ).where((d) => d.pages >= settings.wirdDailyGoalPages).length,
    wirdStreak: wirdStreak(wirdEntries, today),
    wirdKhatmaProgress: wirdState.khatmaProgress,
    wirdCompletedKhatmas: wirdState.completedKhatmas,
    wirdNextPage: wirdState.nextPage,
  );
}

/// ملخص أسبوعي ذكي: أضعف صلاة، وأفضل تقدم عن الأسبوع
/// السابق، وخطوة واحدة هادئة للأسبوع القادم. لغة وصفية
/// بلا تأنيب؛ «غير مسجلة» لا تعني «فائتة».
class WeeklySummary {
  const WeeklySummary({
    required this.current,
    required this.weakestPrayer,
    required this.bestProgressPrayer,
    required this.bestProgressDelta,
    required this.step,
  });

  final PrayerStatsSummary current;
  final PrayerId? weakestPrayer;

  /// صلاة تحسّن تسجيلها أكثر عن الأسبوع السابق (عينة كافية).
  final PrayerId? bestProgressPrayer;
  final double? bestProgressDelta;

  /// خطوة واحدة مقترحة للأسبوع القادم.
  final String step;

  bool get hasData => current.hasPrayerData;
}

WeeklySummary computeWeeklySummary(
  List<PrayerRecord> records,
  DateTime now, {
  Map<PrayerId, DateTime>? todaySchedule,
  Map<String, DayPrayerTimes> schedules = const {},
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
}) {
  final current = computePrayerStats(
    records,
    now,
    period: StatsPeriod.week,
    todaySchedule: todaySchedule,
    schedules: schedules,
    lateThresholdMinutes: lateThresholdMinutes,
  );
  // الأسبوع السابق: نفس الحساب منتهيًا قبل ٧ أيام، فتكون
  // فترته هي الأيام السبعة التي تسبق الأسبوع الحالي.
  final previous = computePrayerStats(
    records,
    now.subtract(const Duration(days: 7)),
    period: StatsPeriod.week,
    schedules: schedules,
    lateThresholdMinutes: lateThresholdMinutes,
  );

  PrayerId? bestProgress;
  double? bestDelta;
  for (final prayer in PrayerId.obligatory) {
    final nowItem = current.breakdown.firstWhere((b) => b.prayer == prayer);
    final prevItem = previous.breakdown.firstWhere((b) => b.prayer == prayer);
    if (nowItem.due < 3 || prevItem.due < 3) continue;
    final delta = (nowItem.adherence ?? 0) - (prevItem.adherence ?? 0);
    if (delta > 0 && (bestDelta == null || delta > bestDelta)) {
      bestDelta = delta;
      bestProgress = prayer;
    }
  }

  final weakest = current.weakestPrayer;
  final mostLate = current.mostLatePrayer;
  final step = !current.hasPrayerData
      ? 'سجّل أول صلاة هذا الأسبوع، وستبدأ الصورة في الظهور هنا.'
      : weakest != null
      ? 'خطوة الأسبوع القادم: اربط ${weakest.arabicName} بعادة ثابتة '
            'قريبة من وقتها، وسجّلها فور أدائها.'
      : mostLate != null &&
            current.breakdown.firstWhere((b) => b.prayer == mostLate).late >= 2
      ? 'خطوة الأسبوع القادم: قدّم ${mostLate.arabicName} قليلًا '
            'نحو أول وقتها متى تيسّر، فهي الأكثر تأخرًا هذا الأسبوع.'
      : 'خطوة الأسبوع القادم: حافظ على الإيقاع نفسه بهدوء، '
            'فالثبات القليل الدائم خير من الكثير المنقطع.';

  return WeeklySummary(
    current: current,
    weakestPrayer: weakest,
    bestProgressPrayer: bestProgress,
    bestProgressDelta: bestDelta,
    step: step,
  );
}
