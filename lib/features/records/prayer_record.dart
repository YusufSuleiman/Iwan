// سجل أداء صلاة واحدة في يوم واحد.
import '../prayer_times/prayer_models.dart';

/// مفتاح تاريخ «2026-12-18» (يوم محلي).
String dateKeyOf(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// فكّ مفتاح تاريخ «2026-12-18» بتحقق صارم: صيغة ناقصة
/// («2026-12») أو تاريخ مستحيل («2026-02-30») يعيد null بدل
/// رمي RangeError أو الانزلاق صامتًا ليوم آخر، فتتخطى
/// الحسابات الصف التالف ولا تسقط كلها بسببه.
DateTime? tryDateFromKey(String key) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  // DateTime يطبع الفائض لشهر تالٍ؛ المطابقة ترفض المستحيل.
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// كـ[tryDateFromKey] لكنه يرمي [FormatException] عند التلف،
/// للمفاتيح التي ينتجها التطبيق نفسه ويُتوقع سلامتها.
DateTime dateFromKey(String key) {
  final date = tryDateFromKey(key);
  if (date == null) {
    throw FormatException('مفتاح تاريخ غير صالح', key);
  }
  return date;
}

/// إضافة أيام تقويمية مع الحفاظ على وقت اليوم المحلي.
/// `add(Duration(days: n))` يضيف ٢٤×n ساعة، فيقفز تاريخًا أو
/// يكرره حول انتقال التوقيت الصيفي (يوم ٢٣/٢٥ ساعة).
DateTime addCalendarDays(DateTime date, int days) => DateTime(
  date.year,
  date.month,
  date.day + days,
  date.hour,
  date.minute,
  date.second,
  date.millisecond,
  date.microsecond,
);

/// فرق الأيام التقويمية بين تاريخين محليين، بلا أثر للتوقيت
/// الصيفي أو وقت اليوم.
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

class PrayerRecord {
  const PrayerRecord({
    required this.dateKey,
    required this.prayer,
    required this.prayed,
    required this.scheduledAt,
    this.prayedAt,
    this.mosque = false,
  });

  final String dateKey;
  final PrayerId prayer;
  final bool prayed;

  /// وقت الأذان كما كان معروضًا وقت التسجيل (لتصنيف التوقيت بثبات
  /// حتى لو تغيّرت الإعدادات لاحقًا).
  final DateTime scheduledAt;

  /// وقت الأداء الفعلي إن صُلّيت.
  final DateTime? prayedAt;
  final bool mosque;

  /// الفرق عن الأذان بالدقائق (سالب إن سُجّلت قبل الوقت بتعديل يدوي).
  /// ليس حكم تأخير بذاته؛ التصنيف في prayer_classification.dart.
  int? get delayMinutes => prayedAt?.difference(scheduledAt).inMinutes;

  PrayerRecord copyWith({
    bool? prayed,
    DateTime? prayedAt,
    bool clearPrayedAt = false,
    bool? mosque,
    DateTime? scheduledAt,
  }) {
    return PrayerRecord(
      dateKey: dateKey,
      prayer: prayer,
      prayed: prayed ?? this.prayed,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      prayedAt: clearPrayedAt ? null : (prayedAt ?? this.prayedAt),
      mosque: mosque ?? this.mosque,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerRecord &&
      other.dateKey == dateKey &&
      other.prayer == prayer &&
      other.prayed == prayed &&
      other.scheduledAt == scheduledAt &&
      other.prayedAt == prayedAt &&
      other.mosque == mosque;

  @override
  int get hashCode =>
      Object.hash(dateKey, prayer, prayed, scheduledAt, prayedAt, mosque);
}
