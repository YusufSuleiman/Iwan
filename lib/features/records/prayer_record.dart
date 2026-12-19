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
