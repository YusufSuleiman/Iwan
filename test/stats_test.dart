import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/stats/stats_models.dart';
import 'package:iwan/features/worship/worship_models.dart';

PrayerRecord _record(
  DateTime date,
  PrayerId prayer, {
  int scheduledHour = 12,
  int delayMinutes = 10,
  bool mosque = false,
  bool prayed = true,
}) {
  final scheduled = DateTime(date.year, date.month, date.day, scheduledHour);
  return PrayerRecord(
    dateKey: dateKeyOf(date),
    prayer: prayer,
    prayed: prayed,
    scheduledAt: scheduled,
    prayedAt: prayed ? scheduled.add(Duration(minutes: delayMinutes)) : null,
    mosque: mosque,
  );
}

Map<PrayerId, DateTime> _schedule(DateTime day) => {
  PrayerId.fajr: DateTime(day.year, day.month, day.day, 5),
  PrayerId.dhuhr: DateTime(day.year, day.month, day.day, 12),
  PrayerId.asr: DateTime(day.year, day.month, day.day, 15),
  PrayerId.maghrib: DateTime(day.year, day.month, day.day, 18),
  PrayerId.isha: DateTime(day.year, day.month, day.day, 20),
};

void main() {
  group('computePrayerStats', () {
    test('empty records give an honest empty summary', () {
      final stats = computePrayerStats(
        const [],
        DateTime(2026, 12, 19, 13),
        todaySchedule: _schedule(DateTime(2026, 12, 19)),
      );
      expect(stats.hasPrayerData, isFalse);
      expect(stats.adherence, isNull);
      expect(stats.due, 0);
      expect(stats.weakestPrayer, isNull);
      expect(stats.trend, isEmpty);
    });

    test('partial today counts only prayers whose time entered', () {
      final today = DateTime(2026, 12, 19);
      final records = [
        // بدء التتبع أمس بكل الصلوات، واليوم الفجر فقط حتى الظهر.
        for (final prayer in PrayerId.obligatory)
          _record(today.subtract(const Duration(days: 1)), prayer),
        _record(today, PrayerId.fajr, scheduledHour: 5),
      ];
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 13),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      // أمس ٥ + فجر وظهر اليوم؛ العصر والمغرب والعشاء لم يدخلوا بعد.
      expect(stats.due, 7);
      expect(stats.prayed, 6);
      expect(stats.unrecorded, 1);
      expect(stats.adherence, closeTo(6 / 7 * 100, 0.01));
    });

    test('first tracking day starts at first recorded prayer', () {
      final today = DateTime(2026, 12, 19);
      final stats = computePrayerStats(
        [_record(today, PrayerId.asr, scheduledHour: 15)],
        DateTime(2026, 12, 19, 16),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      // لا يُعاقَب على فجر وظهر ما قبل أول تسجيل معروف.
      expect(stats.due, 1);
      expect(stats.adherence, 100);
    });

    test('early manual record enters numerator and denominator', () {
      final today = DateTime(2026, 12, 19);
      final records = [
        _record(
          today.subtract(const Duration(days: 1)),
          PrayerId.fajr,
          scheduledHour: 5,
        ),
        _record(today, PrayerId.isha, scheduledHour: 20, delayMinutes: -180),
      ];
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 13),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      // أمس من الفجر: ٥، واليوم فجر وظهر دخلا + عشاء مسجلة مبكرًا.
      expect(stats.due, 8);
      expect(stats.prayed, 2);
      expect(stats.adherence, lessThanOrEqualTo(100));
      final isha = stats.breakdown.firstWhere(
        (item) => item.prayer == PrayerId.isha,
      );
      // أداء قبل الأذان بثلاث ساعات ليس «في وقتها».
      expect(isha.onTime, 0);
      expect(isha.beforeTime, 1);
      expect(isha.late, 0);
    });

    test('explicit not prayed is separate from unrecorded', () {
      final today = DateTime(2026, 12, 19);
      final yesterday = today.subtract(const Duration(days: 1));
      final records = [
        _record(yesterday, PrayerId.fajr, prayed: false),
        _record(yesterday, PrayerId.dhuhr),
      ];
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 4),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      // عشاء أمس غير المسجلة لا تدخل المقام قبل فجر اليوم
      // (٥:٠٠)، فالمستحق ٤ لا ٥.
      expect(stats.due, 4);
      expect(stats.prayed, 1);
      expect(stats.explicitNotPrayed, 1);
      expect(stats.unrecorded, 2);
    });

    test('yesterday isha due only from today fajr, unless recorded', () {
      final today = DateTime(2026, 12, 19);
      final yesterday = DateTime(2026, 12, 18);
      final dayBefore = DateTime(2026, 12, 17);
      final records = [
        for (final prayer in PrayerId.obligatory) _record(dayBefore, prayer),
        // أمس: الأربع الأولى مؤدّاة والعشاء غير مسجلة بعد.
        for (final prayer in PrayerId.obligatory)
          if (prayer != PrayerId.isha) _record(yesterday, prayer),
      ];

      // ٢ فجرًا قبل فجر اليوم: عشاء أمس وقتها مفتوح، لا مقام.
      final beforeFajr = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 2),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(beforeFajr.due, 9);
      expect(beforeFajr.prayed, 9);
      expect(beforeFajr.unrecorded, 0);
      expect(beforeFajr.adherence, 100);

      // بعد فجر اليوم: عشاء أمس مستحقة، وفجر اليوم دخل أيضًا.
      final afterFajr = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 6),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(afterFajr.due, 11);
      expect(afterFajr.prayed, 9);
      expect(afterFajr.unrecorded, 2);

      // عشاء أمس مسجلة مؤدّاة قبل الفجر تدخل البسط والمقام.
      final recorded = computePrayerStats(
        [...records, _record(yesterday, PrayerId.isha, scheduledHour: 20)],
        DateTime(2026, 12, 19, 2),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(recorded.due, 10);
      expect(recorded.prayed, 10);
    });

    test('weekly summary previous week denominator is complete', () {
      final today = DateTime(2026, 12, 19);
      final records = <PrayerRecord>[];
      // أسبوعان كاملان مؤدّيان إلا عشاء آخر يوم في الأسبوع
      // السابق (قبل ٧ أيام) غير مسجلة.
      for (var offset = 13; offset >= 0; offset--) {
        final day = DateTime(today.year, today.month, today.day - offset);
        for (final prayer in PrayerId.obligatory) {
          if (offset == 7 && prayer == PrayerId.isha) continue;
          records.add(_record(day, prayer));
        }
      }
      // الآن ١٣:٠٠: يوم الأسبوع السابق الأخير ماضٍ مكتمل،
      // فمقام عشائه ٧ لا ٦ (المسجل فقط) ولا جزئي بساعة اليوم.
      final summary = computeWeeklySummary(
        records,
        DateTime(2026, 12, 19, 13),
        todaySchedule: _schedule(today),
      );
      expect(summary.bestProgressPrayer, PrayerId.isha);
      expect(summary.bestProgressDelta, closeTo(100 - 6 / 7 * 100, 0.01));
    });

    test('mosque, timing categories and weakest use period', () {
      final today = DateTime(2026, 12, 19);
      final records = <PrayerRecord>[];
      for (var offset = 6; offset >= 1; offset--) {
        final day = today.subtract(Duration(days: offset));
        for (final prayer in PrayerId.obligatory) {
          if (prayer == PrayerId.fajr && (offset == 4 || offset == 2)) {
            continue;
          }
          records.add(
            _record(
              day,
              prayer,
              delayMinutes: prayer == PrayerId.fajr
                  ? (offset == 6 ? 600 : 40)
                  : 10,
              mosque: prayer == PrayerId.dhuhr,
            ),
          );
        }
      }
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 4),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(stats.due, 30);
      expect(stats.prayed, 28);
      expect(stats.mosqueCount, 6);
      expect(stats.mosquePercent, closeTo(6 / 28 * 100, 0.01));
      final fajr = stats.breakdown.firstWhere(
        (item) => item.prayer == PrayerId.fajr,
      );
      // الفجر بلا «متأخرة»: ثلاث قبل الشروق التقديري في
      // وقتها، وواحدة بعد ٦٠٠ دقيقة فائتة.
      expect(fajr.onTime, 3);
      expect(fajr.late, 0);
      expect(fajr.missed, 1);
      expect(stats.weakestPrayer, PrayerId.fajr);
      expect(stats.mostLatePrayer, isNull);
    });

    test('complete-day streaks skip incomplete today', () {
      final today = DateTime(2026, 12, 19);
      final records = <PrayerRecord>[];
      for (var offset = 5; offset >= 1; offset--) {
        final day = today.subtract(Duration(days: offset));
        for (final prayer in PrayerId.obligatory) {
          if (offset == 4 && prayer == PrayerId.isha) continue;
          records.add(_record(day, prayer));
        }
      }
      records.add(_record(today, PrayerId.fajr, scheduledHour: 5));
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 13),
        period: StatsPeriod.month,
        todaySchedule: _schedule(today),
      );
      expect(stats.completeDays, 4);
      expect(stats.currentCompleteStreak, 3);
      expect(stats.bestCompleteStreak, 3);
      expect(stats.bestDay?.prayed, 5);
    });

    test('previous period comparison and trend buckets', () {
      final today = DateTime(2026, 12, 19);
      final records = <PrayerRecord>[];
      for (var offset = 13; offset >= 0; offset--) {
        final day = today.subtract(Duration(days: offset));
        for (final prayer in PrayerId.obligatory) {
          if (offset >= 7 && prayer != PrayerId.fajr) continue;
          if (offset == 0 && prayer != PrayerId.fajr) continue;
          records.add(_record(day, prayer));
        }
      }
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 6),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(stats.adherence, 100);
      expect(stats.previousAdherence, closeTo(20, 0.01));
      expect(stats.adherenceDelta, closeTo(80, 0.01));
      expect(stats.trend, hasLength(7));
    });

    test('timing categories from schedules, mosque and threshold', () {
      final today = DateTime(2026, 12, 19);
      final yesterday = today.subtract(const Duration(days: 1));
      DayPrayerTimes dayTimes(DateTime date) {
        DateTime at(int h, int m) =>
            DateTime(date.year, date.month, date.day, h, m);
        return DayPrayerTimes(
          date: date,
          times: {
            PrayerId.fajr: at(5, 12),
            PrayerId.sunrise: at(6, 45),
            PrayerId.dhuhr: at(11, 52),
            PrayerId.asr: at(14, 40),
            PrayerId.maghrib: at(16, 58),
            PrayerId.isha: at(18, 21),
          },
        );
      }

      PrayerRecord at(
        PrayerId prayer,
        DateTime prayedAt, {
        bool mosque = false,
      }) => PrayerRecord(
        dateKey: dateKeyOf(yesterday),
        prayer: prayer,
        prayed: true,
        scheduledAt: dayTimes(yesterday)[prayer],
        prayedAt: prayedAt,
        mosque: mosque,
      );

      final records = [
        // فجر بعد الشروق: فائتة.
        at(PrayerId.fajr, DateTime(2026, 12, 18, 7, 30)),
        // ظهر بعد ٥٠ دقيقة: متأخرة بحدّ ٤٠، في وقتها بحدّ ٦٠.
        at(PrayerId.dhuhr, DateTime(2026, 12, 18, 12, 42)),
        // عصر في المسجد وسُجّل متأخرًا: في وقتها دائمًا.
        at(PrayerId.asr, DateTime(2026, 12, 18, 16, 30), mosque: true),
        // مغرب بعد ١٠ دقائق: في وقتها.
        at(PrayerId.maghrib, DateTime(2026, 12, 18, 17, 8)),
        // عشاء ٢٣:٣٠ بعد ثلث الليل وقبل فجر الغد: متأخرة لا فائتة.
        at(PrayerId.isha, DateTime(2026, 12, 18, 23, 30)),
      ];
      final schedules = {
        dateKeyOf(yesterday): dayTimes(yesterday),
        dateKeyOf(today): dayTimes(today),
      };
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 4),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
        schedules: schedules,
      );
      expect(stats.due, 5);
      expect(stats.onTimeCount, 2);
      expect(stats.lateCount, 2);
      expect(stats.missedCount, 1);
      expect(stats.onTimePercent, closeTo(40, 0.01));
      // عينة يوم واحد لا تكفي لتسمية «الأكثر تأخرًا».
      expect(stats.mostLatePrayer, isNull);

      final relaxed = computePrayerStats(
        records,
        DateTime(2026, 12, 19, 4),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
        schedules: schedules,
        lateThresholdMinutes: 60,
      );
      expect(relaxed.onTimeCount, 3);
      expect(relaxed.lateCount, 1);
    });

    test('duplicates, sunrise and future records do not distort stats', () {
      final today = DateTime(2026, 12, 19);
      final fajr = _record(today, PrayerId.fajr, scheduledHour: 5);
      final stats = computePrayerStats(
        [
          fajr,
          fajr,
          _record(today, PrayerId.sunrise, scheduledHour: 6),
          _record(
            today.add(const Duration(days: 1)),
            PrayerId.fajr,
            scheduledHour: 5,
          ),
        ],
        DateTime(2026, 12, 19, 13),
        period: StatsPeriod.week,
        todaySchedule: _schedule(today),
      );
      expect(stats.prayed, 1);
      expect(stats.due, 2);
    });
  });

  group('computeWorshipStats', () {
    test('charity denominator starts at first known period', () {
      const settings = AppSettings();
      final today = DateTime(2026, 12, 19); // السبت
      final checkIns = [
        for (final weeksAgo in [0, 2])
          WorshipCheckIn(
            type: WorshipType.charity,
            periodKey: charityPeriodKey(
              today.subtract(Duration(days: weeksAgo * 7)),
              settings,
            ),
            dateKey: dateKeyOf(today.subtract(Duration(days: weeksAgo * 7))),
            done: true,
            recordedAt: today,
          ),
      ];
      final stats = computeWorshipStats(checkIns, settings, today);
      expect(stats.charityDone, 2);
      expect(stats.charityDue, 3);
      expect(stats.charityPercent, closeTo(2 / 3 * 100, 0.01));
    });

    test('fasting scheduled denominator excludes unfinished today', () {
      const settings = AppSettings(
        fastingWhiteDays: false,
        fastingMonThu: true,
      );
      // ٢١ ديسمبر ٢٠٢٦ الاثنين؛ بلا تسجيل اليوم لا يدخل المقام.
      final today = DateTime(2026, 12, 21);
      final previousThursday = DateTime(2026, 12, 17);
      final checkIns = [
        WorshipCheckIn(
          type: WorshipType.fasting,
          periodKey: fastingDayKey(previousThursday),
          dateKey: dateKeyOf(previousThursday),
          done: true,
          recordedAt: previousThursday,
        ),
      ];
      final stats = computeWorshipStats(checkIns, settings, today);
      expect(stats.fastingDone, 1);
      expect(stats.fastingScheduledDue, 1);
      expect(stats.fastingScheduledDone, 1);
      expect(stats.fastingPercent, 100);
    });

    test('no worship check-ins give null percents', () {
      final stats = computeWorshipStats(
        const [],
        const AppSettings(),
        DateTime(2026, 12, 19),
      );
      expect(stats.charityPercent, isNull);
      expect(stats.fastingPercent, isNull);
      expect(stats.fastingDone, 0);
    });
  });
}
