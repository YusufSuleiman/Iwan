// حسابات إحصائيات إيوان النقية: مقام صريح وفترات محددة،
// ولغة وصفية هادئة. «غير مسجلة» لا تعني بالضرورة «فائتة»؛
// فقد تكون صُلّيت ولم تُسجَّل، أو ما زال وقتها مفتوحًا.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import '../worship/wird_models.dart';
import '../worship/worship_models.dart';

part 'worship_stats_models.dart';

/// فترات العرض. السجلات المحمّلة في التطبيق تغطي الشهر
/// السابق والحالي و٦٠ يومًا على الأقل، لذلك لا نسمّي الفترة
/// الأطول «الكل» حتى لا نوحي بتاريخ أطول.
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
    this.pending = 0,
    this.beforeTime = 0,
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

  /// مسجلة غير مؤدّاة ونافذتها لم تخرج بعد (ليست فائتة)،
  /// ومؤدّاة بوقت يسبق الأذان بفارق كبير (ليست في وقتها).
  final int pending;
  final int beforeTime;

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

  /// مكتمل يعني الأيام كلها بصلواتها الخمس، لا ما دخل وقته
  /// فقط: صلاتان من صلاتين دخلتا اليوم ليستا يومًا مكتملًا.
  bool get isComplete =>
      prayed == due &&
      due == PrayerId.obligatory.length * (end.difference(start).inDays + 1);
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
    this.pendingCount = 0,
    this.beforeTimeCount = 0,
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
  final int pendingCount;
  final int beforeTimeCount;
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
/// نخمّن صلوات مستقبلية، فنحتسب المسجل اليوم فقط. عشاء أمس
/// لا تدخل المقام قبل فجر اليوم ما لم تُسجَّل، فما زال وقتها
/// مفتوحًا حتى الفجر. يبدأ المقام من أول سجل معروف، وفي يومه
/// الأول من أول صلاة مسجلة، حتى لا يُعاقَب مستخدم جديد على ما
/// قبل بدء التتبع. التسجيل المبكر اليدوي لصلاة اليوم يدخل
/// البسط والمقام معًا فلا تتجاوز النسبة ١٠٠٪.
PrayerStatsSummary computePrayerStats(
  List<PrayerRecord> records,
  DateTime now, {
  StatsPeriod period = StatsPeriod.month,
  Map<PrayerId, DateTime>? todaySchedule,

  /// الفترة منتهية في الماضي ويومها الأخير مكتمل كله،
  /// فيدخل مقامه كاملًا ولو بلا جدول مواقيت لذلك اليوم
  /// (الأسبوع السابق في الملخص الأسبوعي مثلًا).
  bool endDayIsComplete = false,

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

  final yesterday = _addDays(today, -1);

  /// عشاء أمس ما زال وقتها مفتوحًا: قبل فجر اليوم ولم تُسجَّل.
  bool yesterdayIshaPending() {
    if (recordFor(yesterday, PrayerId.isha) != null) return false;
    final fajr =
        todaySchedule?[PrayerId.fajr] ??
        schedules[dateKeyOf(today)]?[PrayerId.fajr];
    if (fajr != null) return now.isBefore(fajr);
    final isha = schedules[dateKeyOf(yesterday)]?[PrayerId.isha];
    return isha != null && isha.isAfter(now);
  }

  bool isDue(DateTime date, PrayerId prayer) {
    if (trackingStart == null || date.isBefore(trackingStart)) return false;
    if (date.isAfter(today)) return false;
    if (date == trackingStart &&
        PrayerId.obligatory.indexOf(prayer) < trackingStartPrayerIndex) {
      return false;
    }
    if (date == today) {
      if (endDayIsComplete) return true;
      final record = recordFor(date, prayer);
      if (record?.prayed ?? false) return true;
      final scheduled = todaySchedule?[prayer];
      if (scheduled != null) return !scheduled.isAfter(now);
      // بلا مواقيت اليوم لا نخمّن: المسجل صراحة فقط.
      return record != null;
    }
    // عشاء أمس لا تُحتسب مستحقة قبل فجر اليوم؛ وقتها مفتوح
    // حتى الفجر، فلا تظهر غير مسجلة وهي لم تخرج بعد.
    if (date == yesterday &&
        prayer == PrayerId.isha &&
        yesterdayIshaPending()) {
      return false;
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
  var pendingCount = 0;
  var beforeTimeCount = 0;
  for (final prayer in PrayerId.obligatory) {
    var prayed = 0;
    var due = 0;
    var explicitNotPrayed = 0;
    var mosque = 0;
    var onTime = 0;
    var late = 0;
    var missed = 0;
    var pending = 0;
    var beforeTime = 0;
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
        now: now,
      );
      switch (category) {
        case PrayerTimingCategory.onTime:
          onTime++;
        case PrayerTimingCategory.late:
          late++;
        case PrayerTimingCategory.missed:
          missed++;
        case PrayerTimingCategory.pending:
          pending++;
        case PrayerTimingCategory.beforeTime:
          beforeTime++;
      }
    }
    mosqueCount += mosque;
    onTimeCount += onTime;
    lateCount += late;
    missedCount += missed;
    pendingCount += pending;
    beforeTimeCount += beforeTime;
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
        pending: pending,
        beforeTime: beforeTime,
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

  // يوم لم يكتمل بعد لا يكسر السلسلة: اليوم الحالي، وأمس
  // إن كانت عشاؤه ما زالت مفتوحة وباقي صلواته مؤدّاة.
  bool isPendingDay(DailyPrayerStat day) =>
      !day.isComplete &&
      (day.date == today ||
          (day.date == yesterday &&
              yesterdayIshaPending() &&
              day.prayed == day.due));

  final completeDays = daily.where((day) => day.isComplete).length;
  var currentStreak = 0;
  for (final day in daily.reversed) {
    // اليوم الحالي وحده يُتخطى وهو لم يكتمل؛ عشاء أمس غير
    // المكتملة تقطع السلسلة الحالية حتى تتمّ، فلا تُعرض
    // سلسلة عبر يوم لم يكتمل بعد.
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
    } else if (!isPendingDay(day)) {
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
    pendingCount: pendingCount,
    beforeTimeCount: beforeTimeCount,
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
