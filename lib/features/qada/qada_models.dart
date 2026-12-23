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

/// هل يمكن التراجع عن إضافة تلقائية بعينها الآن، ولماذا لا؟
enum AutoAddUndoAvailability {
  /// قائمة لم يُتراجع عنها والمتبقي يسمح بخصمها.
  available,

  /// تُراجع عنها من قبل (حركة التراجع موجودة في السجل).
  alreadyUndone,

  /// المتبقي من صلاتها صفر: قُضيت أو عُدّلت حتى الصفر،
  /// والتراجع الآن يجعل المتبقي سالبًا فيرفضه المستودع.
  balanceZero,

  /// ليست إضافة تلقائية أصلًا.
  notAutoAdd,
}

/// توفّر التراجع عن [movement] بحسب سجل [movements] كاملًا.
///
/// يطابق حارسَي المستودع في undoAutoMissed تمامًا حتى لا تعرض
/// الواجهة زرًا مصيره الرفض أو اللاشيء: إضافة قائمة لم
/// يُتراجع عنها، ومتبقٍّ من صلاتها لا يقل عن واحد. المتبقي
/// وحده هو الحسم لا نسبة الخصم إلى هذه الإضافة بعينها: إن
/// قُضيت وبقي متبقٍّ من إضافات أخرى فالتراجع يخصم واحدًا من
/// المجموع، وهو الصواب حسابيًا لأن الصلاة صُلّيت في وقتها
/// فلا قضاء عليها، وما قُضي يُحسب من غيرها.
AutoAddUndoAvailability autoAddUndoAvailability(
  List<QadaMovement> movements,
  QadaMovement movement,
) => autoAddUndoAvailabilities(movements)[movement]!;

/// توفّر التراجع عن كل حركة في [movements] بمسح واحد،
/// لشاشة تعرض السجل كله: استدعاء [autoAddUndoAvailability]
/// لكل حركة يعيد مسح السجل وحساب الأرصدة كل مرة، فيصير
/// بناء الشاشة تربيعيًا في عدد الحركات (آلاف الإضافات بعد
/// غياب طويل). هنا تُجمع التراجعات والأرصدة مرة واحدة.
Map<QadaMovement, AutoAddUndoAvailability> autoAddUndoAvailabilities(
  List<QadaMovement> movements,
) {
  // حركة التراجع تحمل معرّف الإضافة في آخر مفتاحها، وتبدأ
  // بمفتاح مصدرها؛ أيٌّ منهما يكفي إن غاب الآخر (بذور
  // اختبار بلا معرّفات مثلًا).
  final undoneIds = <String>{};
  final undoneSources = <String>{};
  for (final movement in movements) {
    final key = movement.sourceKey;
    if (key == null) continue;
    final marker = key.indexOf(':undo:');
    if (marker < 0) continue;
    undoneSources.add(key.substring(0, marker));
    undoneIds.add(key.substring(marker + ':undo:'.length));
  }
  final balances = QadaBalances.fromMovements(movements);
  return {
    for (final movement in movements)
      movement: !movement.isAutoAdd
          ? AutoAddUndoAvailability.notAutoAdd
          : (movement.id != null && undoneIds.contains('${movement.id}')) ||
                (movement.sourceKey != null &&
                    undoneSources.contains(movement.sourceKey))
          ? AutoAddUndoAvailability.alreadyUndone
          : balances[movement.prayer] < 1
          ? AutoAddUndoAvailability.balanceZero
          : AutoAddUndoAvailability.available,
  };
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
      // التراجع عن إضافة تلقائية (صلّاها ونسي التسجيل) يطرح
      // من المضاف، فلا يبقى في مقام التقدم ما لم يعد قائمًا.
      if (movement.type == QadaMovementType.adjust &&
          movement.delta < 0 &&
          (movement.sourceKey?.contains(':undo:') ?? false)) {
        added += movement.delta;
      }
      if (movement.type == QadaMovementType.deduct && movement.delta < 0) {
        paid += -movement.delta;
      }
    }
    return QadaBalances(
      byPrayer,
      totalAdded: added < 0 ? 0 : added,
      totalPaid: paid,
    );
  }

  final Map<PrayerId, int> byPrayer;

  /// مجموع ما أُضيف بعمليات الإضافة بعد طرح تراجعات الإضافة
  /// التلقائية، ومجموع ما قُضي بعمليات الخصم. التعديلات
  /// اليدوية لا تدخل فيهما حتى يبقى مؤشر التقدم صادقًا.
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

/// سقف ما تُضيفه عملية واحدة لكل صلاة في المعاينة. سقف
/// واحد لكل الأوضاع يمنع فيض الضرب (شهور × أيام شهر بأعداد
/// ضخمة تلتف سالبة) ومجاميع لا معنى لها من إدخال خاطئ.
const maxQadaAddPerPrayer = 1 << 30;

int _cappedProduct(int a, int b) {
  final x = a.clamp(0, maxQadaAddPerPrayer);
  final y = b.clamp(0, maxQadaAddPerPrayer);
  if (x == 0 || y == 0) return 0;
  // القسمة قبل الضرب: الناتج لا يتجاوز السقف ولا يفيض.
  return y > maxQadaAddPerPrayer ~/ x ? maxQadaAddPerPrayer : x * y;
}

/// معاينة ما سيُضاف لكل صلاة قبل التأكيد، حسب وضع الإدخال.
/// - صلوات محددة: كما أُدخلت لكل نوع.
/// - أيام: كل يوم صلاة واحدة من كل نوع.
/// - شهور: الشهور × أيام الشهر (الافتراضي ٣٠، قابل للتعديل).
/// كل وضع مسقوف بـ[maxQadaAddPerPrayer] لكل صلاة.
Map<PrayerId, int> qadaAddPreview({
  required QadaAddMode mode,
  Map<PrayerId, int> prayerCounts = const {},
  int days = 0,
  int months = 0,
  int daysPerMonth = defaultQadaDaysPerMonth,
}) {
  final perPrayer = switch (mode) {
    QadaAddMode.prayers => null,
    QadaAddMode.days => days.clamp(0, maxQadaAddPerPrayer),
    QadaAddMode.months => _cappedProduct(months, daysPerMonth),
  };
  return {
    for (final prayer in PrayerId.obligatory)
      prayer:
          perPrayer ??
          (prayerCounts[prayer] ?? 0).clamp(0, maxQadaAddPerPrayer),
  };
}
