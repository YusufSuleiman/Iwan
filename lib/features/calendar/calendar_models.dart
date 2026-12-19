// منطق التقويم الشهري النقي: شبكة الشهر (الأسبوع يبدأ
// الاثنين كسائر التطبيق) وحالة صلوات اليوم من سجلاته.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';

/// خلايا شبكة شهر [year]/[month]: أيام الشهر مسبوقة بفراغات
/// (null) حتى يبدأ كل صف بالاثنين.
List<DateTime?> calendarGridCells(int year, int month) {
  final first = DateTime(year, month, 1);
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final leading = first.weekday - DateTime.monday;
  return [
    for (var i = 0; i < leading; i++) null,
    for (var day = 1; day <= daysInMonth; day++) DateTime(year, month, day),
  ];
}

/// الشهر السابق/التالي مع التفاف السنة.
({int year, int month}) shiftMonth(int year, int month, int delta) {
  final shifted = DateTime(year, month + delta, 1);
  return (year: shifted.year, month: shifted.month);
}

/// حالة صلاة في يوم ماضٍ لنقطة التقويم.
enum DayPrayerDot { prayed, mosque, notPrayed, unrecorded }

/// نقاط الصلوات الخمس ليوم [date] من [records] (سجلات الشهر).
List<DayPrayerDot> dayPrayerDots(List<PrayerRecord> records, DateTime date) {
  final key = dateKeyOf(date);
  return [
    for (final prayer in PrayerId.obligatory)
      switch (records
          .where((r) => r.dateKey == key && r.prayer == prayer)
          .firstOrNull) {
        null => DayPrayerDot.unrecorded,
        final record when !record.prayed => DayPrayerDot.notPrayed,
        final record when record.mosque => DayPrayerDot.mosque,
        _ => DayPrayerDot.prayed,
      },
  ];
}
