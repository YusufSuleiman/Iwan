// تحويل هجري حسابي (جدولي/مدني، دورة ٣٠ سنة) على الجهاز،
// حتى تعمل الأيام البيض في وضع الحساب المحلي ودون إنترنت.
//
// الدقة: التقويم الجدولي قد يختلف يومًا واحدًا عن الرؤية أو عن
// تقويم أم القرى الذي تستخدمه AlAdhan (مثال: ١٨ ديسمبر ٢٠٢٦
// جدوليًا ٨ رجب ١٤٤٨، وبأم القرى ٩ رجب). لذلك يوجد إعداد
// تعديل ±١ يوم في شاشة العبادات يضبطه المستخدم على بلده.
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';

class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month; // ١..١٢
  final int day; // ١..٣٠

  static const monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName => monthNames[month - 1];

  bool get isWhiteDay => day >= 13 && day <= 15;

  /// «١٣ رجب ١٤٤٨ هـ» بنظام الأرقام المختار.
  String label(NumeralSystem numerals) =>
      '${formatNumber(day, numerals)} $monthName '
      '${formatNumber(year, numerals)} هـ';

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day/$month/$year هـ';
}

/// رقم اليوم اليولياني لتاريخ ميلادي (يوم محلي).
int _julianDayNumber(DateTime date) {
  final a = (14 - date.month) ~/ 12;
  final y = date.year + 4800 - a;
  final m = date.month + 12 * a - 3;
  return date.day +
      (153 * m + 2) ~/ 5 +
      365 * y +
      y ~/ 4 -
      y ~/ 100 +
      y ~/ 400 -
      32045;
}

/// التاريخ الهجري الجدولي المقابل ليوم ميلادي، مع [adjustment]
/// اختياري (−١ أو ٠ أو +١) لمطابقة رؤية البلد.
HijriDate hijriFromGregorian(DateTime date, {int adjustment = 0}) {
  final shifted = DateTime(date.year, date.month, date.day + adjustment);
  var l = _julianDayNumber(shifted) - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  final day = l - (709 * month) ~/ 24;
  final year = 30 * n + j - 30;
  return HijriDate(year, month, day);
}
