part of 'stats_models.dart';

/// ملخصات إحصائيات العبادات والملخص الأسبوعي.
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
    // بداية التتبع من بداية فترة التسجيل أو يومه الفعلي،
    // أيهما أبكر؛ مفاتيح تالفة تُتخطى ولا تُسقط الحساب.
    final firstStarts = [
      ...charityCheckIns
          .map((c) => charityPeriodStart(c.periodKey))
          .whereType<DateTime>(),
      ...charityCheckIns
          .map((c) => tryDateFromKey(c.dateKey))
          .whereType<DateTime>(),
    ];
    final firstStart = firstStarts.isEmpty
        ? null
        : firstStarts.reduce((a, b) => a.isBefore(b) ? a : b);
    var cursor = today;
    for (var i = 0; i < 8; i++) {
      final periodStart = settings.charityCadence == CharityCadence.weekly
          ? weekStartOf(cursor)
          : DateTime(cursor.year, cursor.month, 1);
      final periodEnd = settings.charityCadence == CharityCadence.weekly
          ? _addDays(periodStart, 6)
          : DateTime(cursor.year, cursor.month + 1, 0);
      // فترة تنتهي قبل بدء التتبع خارج المقام؛ فترة تبدأ
      // قبله وتمتد داخله (تبديل إيقاع) تُحتسب ولا تكسر
      // الحلقة كلها.
      if (firstStart != null && periodEnd.isBefore(firstStart)) break;
      // تسجيل بأي إيقاع يُحتسب لفترة يومه، فتبديل الإيقاع
      // لا يمحو الإحصائية.
      final done = charityDoneInRange(
        checkIns,
        periodStart,
        periodEnd,
        periodKey: charityPeriodKey(cursor, settings),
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
    final date = tryDateFromKey(
      checkIn.periodKey.substring('fasting:day:'.length),
    );
    if (date == null) continue;
    if (firstFastingDate == null || date.isBefore(firstFastingDate)) {
      firstFastingDate = date;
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
  // الأسبوع السابق: الأيام السبعة التي تسبق الأسبوع الحالي،
  // منتهيًا بنهاية آخر أيامه تقويميًا ومقامه كامل: يومه الأخير
  // ماضٍ مكتمل، فلا يُحتسب جزئيًا بحسب ساعة اليوم ولا
  // بالمسجل فقط عند غياب جدوله.
  final previousEnd = DateTime(now.year, now.month, now.day - 7);
  final previous = computePrayerStats(
    records,
    DateTime(previousEnd.year, previousEnd.month, previousEnd.day, 23, 59, 59),
    period: StatsPeriod.week,
    todaySchedule: schedules[dateKeyOf(previousEnd)]?.times,
    endDayIsComplete: true,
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
      ? 'سجّل أول صلاة، وستبدأ الصورة في الظهور هنا.'
      : weakest != null
      ? 'خطوة الأسبوع القادم: اربط ${weakest.arabicName} بعادة ثابتة '
            'قريبة من وقتها، وسجّلها فور أدائها.'
      : mostLate != null &&
            current.breakdown.firstWhere((b) => b.prayer == mostLate).late >= 2
      ? 'خطوة الأسبوع القادم: قدّم ${mostLate.arabicName} قليلًا '
            'نحو أول وقتها متى تيسّر، فهي الأكثر تأخرًا في آخر سبعة أيام.'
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
