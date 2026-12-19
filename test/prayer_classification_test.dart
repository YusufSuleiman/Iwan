// حدود تصنيف التوقيت: فجر بلا متأخرة، عشاء بثلث الليل
// وفجر الغد، وحدّ ٤٠ دقيقة للباقي، وصلاة المسجد دائمًا
// في وقتها.
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/records/prayer_classification.dart';
import 'package:iwan/features/records/prayer_record.dart';

DayPrayerTimes _day(DateTime date) {
  DateTime at(int h, int m) => DateTime(date.year, date.month, date.day, h, m);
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

PrayerRecord _record(
  PrayerId prayer,
  DateTime prayedAt, {
  bool mosque = false,
  DateTime? scheduledAt,
}) {
  final day = _day(DateTime(2026, 12, 19));
  return PrayerRecord(
    dateKey: '2026-12-19',
    prayer: prayer,
    prayed: true,
    scheduledAt: scheduledAt ?? day[prayer],
    prayedAt: prayedAt,
    mosque: mosque,
  );
}

void main() {
  final today = DateTime(2026, 12, 19);
  final day = _day(today);
  final tomorrow = _day(today.add(const Duration(days: 1)));

  PrayerTimingCategory classify(
    PrayerRecord record, {
    int lateThresholdMinutes = 40,
    bool withSchedules = true,
  }) => classifyPrayerRecord(
    record,
    day: withSchedules ? day : null,
    nextDay: withSchedules ? tomorrow : null,
    lateThresholdMinutes: lateThresholdMinutes,
  );

  group('الفجر: لا متأخرة', () {
    test('قبل الشروق في وقتها ولو بعد الأذان بساعة', () {
      expect(
        classify(_record(PrayerId.fajr, DateTime(2026, 12, 19, 6, 12))),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(_record(PrayerId.fajr, DateTime(2026, 12, 19, 6, 44))),
        PrayerTimingCategory.onTime,
      );
    });

    test('عند الشروق وبعده فائتة، لا متأخرة أبدًا', () {
      expect(
        classify(_record(PrayerId.fajr, DateTime(2026, 12, 19, 6, 45))),
        PrayerTimingCategory.missed,
      );
      expect(
        classify(_record(PrayerId.fajr, DateTime(2026, 12, 19, 9, 0))),
        PrayerTimingCategory.missed,
      );
    });
  });

  group('العشاء: ثلث الليل وفجر الغد', () {
    // الليل ١٦:٥٨ ← ٠٥:١٢ = ١٢س١٤د؛ ثلثه ينتهي ٢١:٠٢:٤٠،
    // ونصفه ٢٣:٠٥، وفجر الغد ٠٥:١٢.
    test('حساب ثلث الليل ونصفه تلقائيًا', () {
      final maghrib = day[PrayerId.maghrib];
      final nextFajr = tomorrow[PrayerId.fajr];
      expect(
        nightFirstThirdEnd(maghrib, nextFajr),
        DateTime(2026, 12, 19, 21, 2, 40),
      );
      expect(nightHalfEnd(maghrib, nextFajr), DateTime(2026, 12, 19, 23, 5));
    });

    test('حتى ثلث الليل في وقتها', () {
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 19, 21, 2))),
        PrayerTimingCategory.onTime,
      );
    });

    test('بعد الثلث متأخرة، وبعد نصف الليل ما زالت متأخرة لا فائتة', () {
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 19, 21, 3))),
        PrayerTimingCategory.late,
      );
      // وقت الضرورة يمتد للفجر: ٢٣:٣٠ و٠٣:٠٠ متأخرة في وقتها.
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 19, 23, 30))),
        PrayerTimingCategory.late,
      );
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 20, 3, 0))),
        PrayerTimingCategory.late,
      );
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 20, 5, 11))),
        PrayerTimingCategory.late,
      );
    });

    test('عند فجر الغد وبعده فائتة', () {
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 20, 5, 12))),
        PrayerTimingCategory.missed,
      );
      expect(
        classify(_record(PrayerId.isha, DateTime(2026, 12, 20, 7, 0))),
        PrayerTimingCategory.missed,
      );
    });

    test('نهاية نافذة العشاء فجر الغد لا نصف الليل', () {
      expect(
        prayerWindowEnd(day, tomorrow, PrayerId.isha),
        DateTime(2026, 12, 20, 5, 12),
      );
    });
  });

  group('الظهر والعصر والمغرب: حدّ ٤٠ دقيقة', () {
    test('عند ٤٠ دقيقة بالضبط في وقتها، وبعدها متأخرة', () {
      // الظهر ١١:٥٢؛ ١٢:٣٢ = ٤٠ دقيقة بالضبط.
      expect(
        classify(_record(PrayerId.dhuhr, DateTime(2026, 12, 19, 12, 32))),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(_record(PrayerId.dhuhr, DateTime(2026, 12, 19, 12, 32, 1))),
        PrayerTimingCategory.late,
      );
      expect(
        classify(_record(PrayerId.asr, DateTime(2026, 12, 19, 15, 21))),
        PrayerTimingCategory.late,
      );
      expect(
        classify(_record(PrayerId.maghrib, DateTime(2026, 12, 19, 17, 38))),
        PrayerTimingCategory.onTime,
      );
    });

    test('عند الصلاة التالية فائتة', () {
      expect(
        classify(_record(PrayerId.dhuhr, DateTime(2026, 12, 19, 14, 40))),
        PrayerTimingCategory.missed,
      );
      expect(
        classify(_record(PrayerId.asr, DateTime(2026, 12, 19, 16, 58))),
        PrayerTimingCategory.missed,
      );
      expect(
        classify(_record(PrayerId.maghrib, DateTime(2026, 12, 19, 18, 21))),
        PrayerTimingCategory.missed,
      );
    });

    test('تغيير الحدّ يغيّر التصنيف', () {
      final record = _record(PrayerId.dhuhr, DateTime(2026, 12, 19, 12, 42));
      expect(classify(record), PrayerTimingCategory.late);
      expect(
        classify(record, lateThresholdMinutes: 60),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(record, lateThresholdMinutes: 30),
        PrayerTimingCategory.late,
      );
    });
  });

  group('صلاة المسجد', () {
    test('في وقتها دائمًا مهما تأخر التسجيل', () {
      expect(
        classify(
          _record(PrayerId.dhuhr, DateTime(2026, 12, 19, 16, 0), mosque: true),
        ),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(
          _record(PrayerId.fajr, DateTime(2026, 12, 19, 9, 0), mosque: true),
        ),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(
          _record(PrayerId.isha, DateTime(2026, 12, 20, 7, 0), mosque: true),
        ),
        PrayerTimingCategory.onTime,
      );
    });
  });

  group('بلا مواقيت اليوم: احتياط موثّق', () {
    test('الظهر بعد الحدّ متأخرة لا فائتة في يومها', () {
      expect(
        classify(
          _record(PrayerId.dhuhr, DateTime(2026, 12, 19, 13, 30)),
          withSchedules: false,
        ),
        PrayerTimingCategory.late,
      );
    });

    test('الفجر بعد ساعة ونصف تقديرًا فائتة', () {
      expect(
        classify(
          _record(PrayerId.fajr, DateTime(2026, 12, 19, 6, 30)),
          withSchedules: false,
        ),
        PrayerTimingCategory.onTime,
      );
      expect(
        classify(
          _record(PrayerId.fajr, DateTime(2026, 12, 19, 8, 0)),
          withSchedules: false,
        ),
        PrayerTimingCategory.missed,
      );
    });

    test('غير المؤدّاة صراحة فائتة', () {
      final record = PrayerRecord(
        dateKey: '2026-12-19',
        prayer: PrayerId.asr,
        prayed: false,
        scheduledAt: day[PrayerId.asr],
      );
      expect(classify(record), PrayerTimingCategory.missed);
    });
  });
}
