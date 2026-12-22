// نماذج قضاء الفوائت: سجل الحركة هو مصدر الحقيقة،
// والأرصدة مشتقة منه دائمًا (لا رصيد مخزّن قد يختلف عن السجل).
import '../prayer_times/prayer_models.dart';

enum QadaMovementType {
  add('إضافة'),
  autoAdd('إضافة تلقائية'),
  deduct('قضاء'),
  adjust('تعديل');

  const QadaMovementType(this.arabicName);
  final String arabicName;
}

/// حركة واحدة في سجل القضاء: إضافة أو خصم قضاء أو تعديل يدوي.
/// [delta] موجبة للإضافة وسالبة للخصم، وقد تكون أيًّا منهما في التعديل.
class QadaMovement {
  const QadaMovement({
    this.id,
    required this.type,
    required this.prayer,
    required this.delta,
    required this.createdAt,
    this.note,
    this.originDateKey,
    this.sourceKey,
  });

  final int? id;
  final QadaMovementType type;
  final PrayerId prayer;
  final int delta;
  final DateTime createdAt;
  final String? note;

  /// تاريخ الصلاة الفائتة الأصلي «2026-12-22» للإضافة التلقائية
  /// وتراجعها؛ null للإدخال اليدوي المجمل.
  final String? originDateKey;

  /// مفتاح مصدر فريد يمنع ازدواج الإضافة التلقائية عند إعادة
  /// فتح التطبيق أو إعادة الجدولة، ويُبقي التراجع مانعًا لإعادتها.
  final String? sourceKey;

  bool get isAutoAdd => type == QadaMovementType.autoAdd;
}

/// أرصدة القضاء المشتقة من سجل الحركة.
class QadaBalances {
  const QadaBalances(this.byPrayer, {this.totalAdded = 0, this.totalPaid = 0});

  factory QadaBalances.fromMovements(Iterable<QadaMovement> movements) {
    final byPrayer = {for (final p in PrayerId.obligatory) p: 0};
    var added = 0;
    var paid = 0;
    for (final movement in movements) {
      byPrayer[movement.prayer] =
          (byPrayer[movement.prayer] ?? 0) + movement.delta;
      if ((movement.type == QadaMovementType.add ||
              movement.type == QadaMovementType.autoAdd) &&
          movement.delta > 0) {
        added += movement.delta;
      }
      if (movement.type == QadaMovementType.deduct && movement.delta < 0) {
        paid += -movement.delta;
      }
    }
    return QadaBalances(byPrayer, totalAdded: added, totalPaid: paid);
  }

  final Map<PrayerId, int> byPrayer;

  /// مجموع ما أُضيف بعمليات الإضافة، ومجموع ما قُضي بعمليات الخصم.
  /// التعديلات اليدوية لا تدخل فيهما حتى يبقى مؤشر التقدم صادقًا.
  final int totalAdded;
  final int totalPaid;

  int operator [](PrayerId prayer) => byPrayer[prayer] ?? 0;

  int get totalRemaining =>
      byPrayer.values.fold(0, (sum, value) => sum + value);

  bool get isEmpty => totalRemaining == 0;

  /// نسبة ما قُضي مما أُضيف (٠..١)، أو null إن لم يُضف شيء بعد.
  double? get progress =>
      totalAdded == 0 ? null : (totalPaid / totalAdded).clamp(0.0, 1.0);

  /// اقتراح لطيف للصلاة التالية في القضاء: أكبر رصيد،
  /// وعند التعادل الأسبق في ترتيب اليوم. مجرد اقتراح تنظيمي،
  /// فترتيب القضاء محل خلاف والتطبيق لا يفرض رأيًا.
  PrayerId? get suggestedNext {
    PrayerId? best;
    for (final prayer in PrayerId.obligatory) {
      final balance = this[prayer];
      if (balance <= 0) continue;
      if (best == null || balance > this[best]) best = prayer;
    }
    return best;
  }
}

enum QadaAddMode {
  prayers('صلوات محددة'),
  days('أيام'),
  months('شهور');

  const QadaAddMode(this.arabicName);
  final String arabicName;
}

/// الشهر الافتراضي في حساب القضاء (قابل للتعديل في المعاينة).
const defaultQadaDaysPerMonth = 30;

/// معاينة ما سيُضاف لكل صلاة قبل التأكيد، حسب وضع الإدخال.
/// - صلوات محددة: كما أُدخلت لكل نوع.
/// - أيام: كل يوم صلاة واحدة من كل نوع.
/// - شهور: الشهور × أيام الشهر (الافتراضي ٣٠، قابل للتعديل).
Map<PrayerId, int> qadaAddPreview({
  required QadaAddMode mode,
  Map<PrayerId, int> prayerCounts = const {},
  int days = 0,
  int months = 0,
  int daysPerMonth = defaultQadaDaysPerMonth,
}) {
  final perPrayer = switch (mode) {
    QadaAddMode.prayers => null,
    QadaAddMode.days => days < 0 ? 0 : days,
    QadaAddMode.months =>
      (months < 0 ? 0 : months) * (daysPerMonth < 0 ? 0 : daysPerMonth),
  };
  return {
    for (final prayer in PrayerId.obligatory)
      prayer: perPrayer ?? (prayerCounts[prayer] ?? 0).clamp(0, 1 << 30),
  };
}
