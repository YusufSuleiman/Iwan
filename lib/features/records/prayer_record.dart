// سجل أداء صلاة واحدة في يوم واحد.
import '../prayer_times/prayer_models.dart';

/// مفتاح تاريخ «2026-12-18» (يوم محلي).
String dateKeyOf(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime dateFromKey(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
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
