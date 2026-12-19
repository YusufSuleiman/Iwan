import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/widget/home_widget_data.dart';

DayPrayerTimes day(DateTime date) {
  DateTime at(int h, int m) => DateTime(date.year, date.month, date.day, h, m);
  return DayPrayerTimes(
    date: date,
    hijriLabel: '٩ رجب ١٤٤٨ هـ',
    times: {
      PrayerId.fajr: at(5, 12),
      PrayerId.sunrise: at(6, 38),
      PrayerId.dhuhr: at(11, 55),
      PrayerId.asr: at(14, 40),
      PrayerId.maghrib: at(17, 5),
      PrayerId.isha: at(18, 21),
    },
  );
}

void main() {
  final today = DateTime(2026, 12, 19);
  final days = [day(today), day(today.add(const Duration(days: 1)))];

  test('قبل الفجر: لا حالية، والتالية الفجر', () {
    final s = computeHomeWidgetSnapshot(
      days: days,
      records: const [],
      now: DateTime(2026, 12, 19, 4, 0),
    );
    expect(s.current, isNull);
    expect(s.next, PrayerId.fajr);
    expect(s.nextTime, DateTime(2026, 12, 19, 5, 12));
  });

  test('في وقت العصر: حالية غير مسجلة والتالية المغرب', () {
    final s = computeHomeWidgetSnapshot(
      days: days,
      records: const [],
      now: DateTime(2026, 12, 19, 15, 30),
    );
    expect(s.current, PrayerId.asr);
    expect(s.currentPrayed, isFalse);
    expect(s.windowEnd, DateTime(2026, 12, 19, 17, 5));
    expect(s.next, PrayerId.maghrib);
    expect(
      s.windowProgress(DateTime(2026, 12, 19, 15, 30)),
      closeTo(0.34, 0.01),
    );
  });

  test('الحالية مسجلة مؤدّاة', () {
    final s = computeHomeWidgetSnapshot(
      days: days,
      records: [
        PrayerRecord(
          dateKey: '2026-12-19',
          prayer: PrayerId.asr,
          prayed: true,
          scheduledAt: DateTime(2026, 12, 19, 14, 40),
          prayedAt: DateTime(2026, 12, 19, 15, 0),
        ),
      ],
      now: DateTime(2026, 12, 19, 15, 30),
    );
    expect(s.currentPrayed, isTrue);
  });

  test('بين الشروق والظهر: لا حالية', () {
    final s = computeHomeWidgetSnapshot(
      days: days,
      records: const [],
      now: DateTime(2026, 12, 19, 9, 0),
    );
    expect(s.current, isNull);
    expect(s.next, PrayerId.dhuhr);
  });

  test('بعد العشاء: حالية حتى فجر الغد والتالية فجر الغد', () {
    final s = computeHomeWidgetSnapshot(
      days: days,
      records: const [],
      now: DateTime(2026, 12, 19, 23, 0),
    );
    expect(s.current, PrayerId.isha);
    // نافذة العشاء حتى فجر الغد (وقت الضرورة)، لا نصف الليل.
    expect(s.windowEnd, DateTime(2026, 12, 20, 5, 12));
    expect(s.next, PrayerId.fajr);
    expect(s.nextTime, DateTime(2026, 12, 20, 5, 12));
  });

  test('دون مواقيت اليوم: لا بيانات', () {
    final s = computeHomeWidgetSnapshot(
      days: const [],
      records: const [],
      now: DateTime(2026, 12, 19, 15, 0),
    );
    expect(s.hasData, isFalse);
  });

  test('بناء JSON: أيام قادمة فقط مع التسجيل والأرقام', () {
    final data = buildHomeWidgetData(
      days: [day(today.subtract(const Duration(days: 1))), ...days],
      records: [
        PrayerRecord(
          dateKey: '2026-12-19',
          prayer: PrayerId.dhuhr,
          prayed: true,
          scheduledAt: DateTime(2026, 12, 19, 11, 55),
          prayedAt: DateTime(2026, 12, 19, 12, 5),
        ),
      ],
      numerals: NumeralSystem.western,
      now: DateTime(2026, 12, 19, 15, 0),
    );
    expect(data['numerals'], 'western');
    final jsonDays = data['days'] as List<dynamic>;
    expect(jsonDays.length, 2);
    final first = jsonDays.first as Map<String, dynamic>;
    expect(first['dateKey'], '2026-12-19');
    expect(first['hijri'], '٩ رجب ١٤٤٨ هـ');
    // الميلادي بجانب الهجري، دون اسم اليوم، وبأرقام غربية هنا
    // لأن نظام الأرقام الممرَّر غربي.
    expect(first['gregorian'], '19 ديسمبر 2026 م');
    expect(first['prayed'], ['dhuhr']);
    final times = first['times'] as Map<String, dynamic>;
    expect(times['asr'], DateTime(2026, 12, 19, 14, 40).millisecondsSinceEpoch);
  });
}
