import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';

/// مصدر مواقيت ثابت للاختبارات ولقطات الشاشة: مواقيت القاهرة
/// الفعلية من AlAdhan في 18 ديسمبر 2026، لكل أيام الشهر المطلوب.
class FakePrayerSource implements PrayerTimesSource {
  @override
  PrayerTimesSourceKind get kind => PrayerTimesSourceKind.api;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return [
      for (var day = 1; day <= daysInMonth; day++)
        DayPrayerTimes(
          date: DateTime(year, month, day),
          hijriLabel: '9 رَجَب 1448 هـ',
          times: {
            PrayerId.fajr: DateTime(year, month, day, 5, 12),
            PrayerId.sunrise: DateTime(year, month, day, 6, 45),
            PrayerId.dhuhr: DateTime(year, month, day, 11, 52),
            PrayerId.asr: DateTime(year, month, day, 14, 40),
            PrayerId.maghrib: DateTime(year, month, day, 16, 58),
            PrayerId.isha: DateTime(year, month, day, 18, 21),
          },
        ),
    ];
  }
}
