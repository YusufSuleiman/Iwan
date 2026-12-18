// سجل أداء صلاة واحدة في يوم واحد، وحسابات الإحصائيات المشتقة منه.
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

  /// وقت الأذان كما كان معروضًا وقت التسجيل (لحساب التأخير بثبات
  /// حتى لو تغيّرت الإعدادات لاحقًا).
  final DateTime scheduledAt;

  /// وقت الأداء الفعلي إن صُلّيت.
  final DateTime? prayedAt;
  final bool mosque;

  /// التأخير عن الأذان بالدقائق (سالب إن سُجّلت قبل الوقت بتعديل يدوي).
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

/// إحصائيات مشتقة من السجلات. كلها نسب/متوسطات هادئة بلا تأنيب.
class PrayerStats {
  const PrayerStats({
    required this.hasData,
    required this.completion7,
    required this.completion30,
    required this.mosquePercent,
    required this.averageDelay,
    required this.completionByPrayer,
    required this.mostDelayed,
  });

  final bool hasData;

  /// نسبة الإتمام ٠..١٠٠ خلال آخر ٧ / ٣٠ يومًا، أو null بلا بيانات كافية.
  final double? completion7;
  final double? completion30;

  /// نسبة الصلاة في المسجد من الصلوات المؤدّاة ٠..١٠٠.
  final double? mosquePercent;

  /// متوسط التأخير بالدقائق لكل صلاة (فقط صلوات لها سجلات مؤدّاة).
  final Map<PrayerId, double> averageDelay;

  /// نسبة إتمام كل صلاة ٠..١٠٠ خلال آخر ٣٠ يومًا.
  final Map<PrayerId, double> completionByPrayer;

  /// أكثر صلاة تتأخر في المتوسط.
  final PrayerId? mostDelayed;
}

/// يحسب الإحصائيات من [records] حتى [today] (شاملًا).
///
/// مقام نسب الإتمام يبدأ من أول يوم له سجل داخل النافذة، حتى لا يُعاقَب
/// مستخدم جديد على أيام قبل بدء الاستخدام. اليوم الحالي يُحتسب كاملًا
/// في المقام؛ النسبة ترتفع كلما سجّل صلوات اليوم.
PrayerStats computeStats(List<PrayerRecord> records, DateTime today) {
  final todayKey = dateKeyOf(today);
  final past = records.where((r) => r.dateKey.compareTo(todayKey) <= 0);
  if (past.isEmpty) {
    return const PrayerStats(
      hasData: false,
      completion7: null,
      completion30: null,
      mosquePercent: null,
      averageDelay: {},
      completionByPrayer: {},
      mostDelayed: null,
    );
  }

  double? completion(int windowDays) {
    final start = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: windowDays - 1));
    final startKey = dateKeyOf(start);
    final inWindow =
        past.where((r) => r.dateKey.compareTo(startKey) >= 0).toList();
    if (inWindow.isEmpty) return null;
    final firstKey = inWindow
        .map((r) => r.dateKey)
        .reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    final firstDate = dateFromKey(firstKey);
    final days = DateTime(today.year, today.month, today.day)
            .difference(firstDate)
            .inDays +
        1;
    final prayed = inWindow.where((r) => r.prayed).length;
    return prayed / (days * PrayerId.obligatory.length) * 100;
  }

  final prayedRecords = past.where((r) => r.prayed).toList();
  final mosquePercent = prayedRecords.isEmpty
      ? null
      : prayedRecords.where((r) => r.mosque).length /
          prayedRecords.length *
          100;

  final averageDelay = <PrayerId, double>{};
  for (final prayer in PrayerId.obligatory) {
    final delays = prayedRecords
        .where((r) => r.prayer == prayer && r.delayMinutes != null)
        .map((r) => r.delayMinutes!)
        .toList();
    if (delays.isNotEmpty) {
      averageDelay[prayer] =
          delays.reduce((a, b) => a + b) / delays.length;
    }
  }

  PrayerId? mostDelayed;
  var worst = double.negativeInfinity;
  averageDelay.forEach((prayer, avg) {
    if (avg > worst) {
      worst = avg;
      mostDelayed = prayer;
    }
  });

  // إتمام كل صلاة خلال ٣٠ يومًا، بمقام يبدأ من أول سجل في النافذة.
  final completionByPrayer = <PrayerId, double>{};
  final start30 = DateTime(today.year, today.month, today.day)
      .subtract(const Duration(days: 29));
  final start30Key = dateKeyOf(start30);
  final in30 = past.where((r) => r.dateKey.compareTo(start30Key) >= 0);
  if (in30.isNotEmpty) {
    final firstKey = in30
        .map((r) => r.dateKey)
        .reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    final days = DateTime(today.year, today.month, today.day)
            .difference(dateFromKey(firstKey))
            .inDays +
        1;
    for (final prayer in PrayerId.obligatory) {
      final prayed = in30.where((r) => r.prayer == prayer && r.prayed).length;
      completionByPrayer[prayer] = prayed / days * 100;
    }
  }

  return PrayerStats(
    hasData: true,
    completion7: completion(7),
    completion30: completion(30),
    mosquePercent: mosquePercent,
    averageDelay: averageDelay,
    completionByPrayer: completionByPrayer,
    mostDelayed: mostDelayed,
  );
}
