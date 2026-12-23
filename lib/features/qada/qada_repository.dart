// مستودع القضاء: سجل الحركة في drift هو مصدر الحقيقة،
// والأرصدة تُشتق منه عند كل قراءة فلا تختلف عنه أبدًا.
//
// حارس الرصيد السالب: الخصم أو التعديل أو حذف حركة لا يجوز أن
// يجعل رصيد صلاة أقل من صفر؛ يُرفض بـ[QadaBalanceException]
// والواجهة تشرح للمستخدم بهدوء وتقترح البديل.
import 'package:drift/drift.dart';

import '../prayer_times/prayer_models.dart';
import '../records/records_database.dart';
import 'auto_qada_planner.dart';
import 'qada_models.dart';

class QadaBalanceException implements Exception {
  const QadaBalanceException(this.prayer, this.message);

  final PrayerId prayer;
  final String message;

  @override
  String toString() => message;
}

abstract interface class QadaRepository {
  /// كل الحركات، الأحدث أولًا.
  Future<List<QadaMovement>> movements();

  /// إضافة أرصدة (حركة إضافة لكل صلاة بعدد موجب) في عملية واحدة.
  Future<void> addBalances(Map<PrayerId, int> amounts, {String? note});

  /// خصم صلاة قضاء واحدة. يرمي [QadaBalanceException] إن كان
  /// الرصيد صفرًا. يعيد الحركة المسجلة (للتراجع).
  Future<QadaMovement> deduct(PrayerId prayer, {String? note});

  /// تعديل يدوي بمقدار [delta] (موجب أو سالب) مع سبب.
  /// يرمي إن صار الرصيد سالبًا.
  Future<QadaMovement> adjust(PrayerId prayer, int delta, {String? note});

  /// حذف حركة (التراجع عن خصم مثلًا). يرمي إن صار الرصيد سالبًا.
  /// الإضافة التلقائية لا تُحذف بل يُتراجع عنها بـ[undoAutoMissed]
  /// حتى يبقى مفتاح مصدرها مانعًا لإعادتها.
  Future<void> deleteMovement(int id);

  /// إضافة صلاة فائتة تلقائيًا بتاريخها الأصلي، مرة واحدة فقط
  /// مهما تكرر الفتح أو الجدولة. يعيد الحركة الجديدة أو null
  /// إن كانت مضافة من قبل (ولو تُراجع عنها). [explicit] لفعل
  /// صريح من المستخدم (تسجيلها غير مؤدّاة بعد تراجع) فيعيد
  /// الإضافة إن كان الصافي صفرًا.
  Future<QadaMovement?> addAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    bool explicit = false,
  });

  /// إضافة دفعة فوائت تلقائية (مزامنة غياب طويل) في معاملة
  /// واحدة، بقاعدة منع الازدواج نفسها في [addAutoMissed]
  /// دون فعل صريح. يعيد الحركات المضافة فعلًا فقط، بترتيب
  /// المرشحين، فتُحسب رسالة فترة الغياب بعددها الصحيح.
  Future<List<QadaMovement>> addAutoMissedBatch(
    List<AutoQadaCandidate> candidates,
  );

  /// التراجع عن إضافة تلقائية (صلّاها ونسي التسجيل):
  /// حركة عكسية بتاريخ الصلاة نفسه، فلا تعود الإضافة
  /// عند إعادة الفتح. يعيد حركة التراجع أو null إن لا إضافة
  /// قائمة. يرمي إن كان المتبقي صفرًا (قُضيت فعلًا).
  Future<QadaMovement?> undoAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    String? note,
  });

  /// استبدال سجل الحركات كله دفعة واحدة (استيراد نسخة احتياطية)،
  /// مع الحفاظ على المعرفات إن وُجدت.
  Future<void> replaceAll(List<QadaMovement> movements);
}

/// صف تالف (نوع أو صلاة مجهولة) يُتخطى عند القراءة بدل
/// إعادة تسميته تعديلَ فجرٍ صامتًا يغيّر المتبقي عليك.
QadaMovement? _fromRow(QadaMovementRow row) {
  final type = QadaMovementType.values
      .where((t) => t.name == row.type)
      .firstOrNull;
  final prayer = PrayerId.values.where((p) => p.name == row.prayer).firstOrNull;
  if (type == null || prayer == null || !PrayerId.obligatory.contains(prayer)) {
    return null;
  }
  return QadaMovement(
    id: row.id,
    type: type,
    prayer: prayer,
    delta: row.delta,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMs),
    note: row.note,
    originDateKey: row.originDateKey,
    sourceKey: row.sourceKey,
  );
}

class DriftQadaRepository implements QadaRepository {
  DriftQadaRepository([RecordsDatabase? database])
    : _db = database ?? RecordsDatabase();

  final RecordsDatabase _db;

  @override
  Future<List<QadaMovement>> movements() async {
    final query = _db.select(_db.qadaMovementRows)
      ..orderBy([
        (t) => OrderingTerm.desc(t.createdAtMs),
        (t) => OrderingTerm.desc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_fromRow).whereType<QadaMovement>().toList();
  }

  Future<int> _balanceOf(PrayerId prayer) async {
    final balances = QadaBalances.fromMovements(await movements());
    return balances[prayer];
  }

  Future<QadaMovement> _insert(
    QadaMovementType type,
    PrayerId prayer,
    int delta,
    String? note, {
    String? originDateKey,
    String? sourceKey,
  }) async {
    final now = DateTime.now();
    final id = await _db
        .into(_db.qadaMovementRows)
        .insert(
          QadaMovementRowsCompanion.insert(
            type: type.name,
            prayer: prayer.name,
            delta: delta,
            createdAtMs: now.millisecondsSinceEpoch,
            note: Value(note),
            originDateKey: Value(originDateKey),
            sourceKey: Value(sourceKey),
          ),
        );
    return QadaMovement(
      id: id,
      type: type,
      prayer: prayer,
      delta: delta,
      createdAt: now,
      note: note,
      originDateKey: originDateKey,
      sourceKey: sourceKey,
    );
  }

  @override
  Future<void> addBalances(Map<PrayerId, int> amounts, {String? note}) {
    return _db.transaction(() async {
      for (final prayer in PrayerId.obligatory) {
        final amount = amounts[prayer] ?? 0;
        if (amount <= 0) continue;
        await _insert(QadaMovementType.add, prayer, amount, note);
      }
    });
  }

  @override
  Future<QadaMovement> deduct(PrayerId prayer, {String? note}) {
    // فحص الرصيد والإدراج في معاملة واحدة، فلا يسبق خصمان
    // متزامنان بعضهما إلى رصيد سالب.
    return _db.transaction(() async {
      if (await _balanceOf(prayer) <= 0) {
        throw QadaBalanceException(
          prayer,
          'المتبقي من قضاء ${prayer.arabicName} صفر الآن، '
          'فلا شيء يُخصم منه.',
        );
      }
      return _insert(QadaMovementType.deduct, prayer, -1, note);
    });
  }

  @override
  Future<QadaMovement> adjust(PrayerId prayer, int delta, {String? note}) {
    // فحص الرصيد والإدراج في معاملة واحدة كالخصم.
    return _db.transaction(() async {
      if (delta == 0) {
        throw QadaBalanceException(
          prayer,
          'التعديل بمقدار صفر لا يغيّر شيئًا.',
        );
      }
      if (await _balanceOf(prayer) + delta < 0) {
        throw QadaBalanceException(
          prayer,
          'هذا التعديل يجعل المتبقي من ${prayer.arabicName} أقل من صفر.',
        );
      }
      return _insert(QadaMovementType.adjust, prayer, delta, note);
    });
  }

  @override
  Future<void> deleteMovement(int id) {
    // قراءة السجل وفحص الرصيد والحذف في معاملة واحدة، فلا
    // يتغير الرصيد بين الفحص والحذف بعملية متزامنة.
    return _db.transaction(() async {
      final all = await movements();
      final target = all.where((m) => m.id == id).firstOrNull;
      if (target == null) return;
      if (target.isAutoAdd) {
        throw QadaBalanceException(
          target.prayer,
          'الإضافة التلقائية لا تُحذف؛ تراجع عنها من زر التراجع '
          'حتى لا تعود عند إعادة فتح التطبيق.',
        );
      }
      final remaining = QadaBalances.fromMovements(
        all.where((m) => m.id != id),
      );
      if (remaining[target.prayer] < 0) {
        throw QadaBalanceException(
          target.prayer,
          'حذف هذه الحركة يجعل المتبقي من ${target.prayer.arabicName} '
          'أقل من صفر، فأبقيناها كما هي.',
        );
      }
      await (_db.delete(
        _db.qadaMovementRows,
      )..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<QadaMovement?> addAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    bool explicit = false,
  }) {
    return _db.transaction(() async {
      final all = await movements();
      final plan = _autoAddPlan(all, prayer, originDateKey, explicit);
      if (plan == null) return null;
      return _insert(
        QadaMovementType.autoAdd,
        prayer,
        1,
        'أُضيفت تلقائيًا بعد خروج وقتها دون تسجيل',
        originDateKey: originDateKey,
        sourceKey: plan,
      );
    });
  }

  @override
  Future<List<QadaMovement>> addAutoMissedBatch(
    List<AutoQadaCandidate> candidates,
  ) {
    if (candidates.isEmpty) return Future.value(const []);
    // قراءة الحركات مرة واحدة والإدراج كله في معاملة واحدة:
    // مزامنة شهور غياب لا تتحول إلى مئات المعاملات، وفشل
    // أي إدراج يرجع بالدفعة كلها فلا حالة نصف مضافة.
    return _db.transaction(() async {
      final plan = _autoAddBatchPlan(await movements(), candidates);
      final added = <QadaMovement>[];
      for (final (candidate, sourceKey) in plan) {
        added.add(
          await _insert(
            QadaMovementType.autoAdd,
            candidate.prayer,
            1,
            'أُضيفت تلقائيًا بعد خروج وقتها دون تسجيل',
            originDateKey: candidate.originDateKey,
            sourceKey: sourceKey,
          ),
        );
      }
      return added;
    });
  }

  @override
  Future<QadaMovement?> undoAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    String? note,
  }) {
    return _db.transaction(() async {
      final all = await movements();
      final target = _pendingAutoAdd(all, prayer, originDateKey);
      if (target == null) return null;
      if (QadaBalances.fromMovements(all)[prayer] < 1) {
        throw QadaBalanceException(
          prayer,
          'المتبقي من قضاء ${prayer.arabicName} صفر الآن، '
          'فلا يمكن التراجع عن الإضافة التلقائية بعد قضائها.',
        );
      }
      return _insert(
        QadaMovementType.adjust,
        prayer,
        -1,
        note ?? 'تراجع عن إضافة تلقائية',
        originDateKey: originDateKey,
        sourceKey: '${target.sourceKey}:undo:${target.id}',
      );
    });
  }

  @override
  Future<void> replaceAll(List<QadaMovement> movements) {
    return _db.transaction(() async {
      await _db.delete(_db.qadaMovementRows).go();
      await _db.batch((batch) {
        batch.insertAll(_db.qadaMovementRows, [
          for (final m in movements)
            QadaMovementRowsCompanion.insert(
              id: Value.absentIfNull(m.id),
              type: m.type.name,
              prayer: m.prayer.name,
              delta: m.delta,
              createdAtMs: m.createdAt.millisecondsSinceEpoch,
              note: Value(m.note),
              originDateKey: Value(m.originDateKey),
              sourceKey: Value(m.sourceKey),
            ),
        ]);
      });
    });
  }
}

/// تنفيذ ذاكرة: للاختبارات ولقطات الشاشة فقط، لا يلمس قرصًا.
/// يطبق قواعد الحارس نفسها حتى تختبر الواجهة بصدق.
class InMemoryQadaRepository implements QadaRepository {
  InMemoryQadaRepository([Iterable<QadaMovement> seed = const []])
    : _movements = [...seed] {
    var next = 1;
    for (var i = 0; i < _movements.length; i++) {
      final m = _movements[i];
      if (m.id == null) {
        _movements[i] = QadaMovement(
          id: next++,
          type: m.type,
          prayer: m.prayer,
          delta: m.delta,
          createdAt: m.createdAt,
          note: m.note,
          originDateKey: m.originDateKey,
          sourceKey: m.sourceKey,
        );
      } else if (m.id! >= next) {
        next = m.id! + 1;
      }
    }
    _nextId = next;
  }

  final List<QadaMovement> _movements;
  late int _nextId;

  @override
  Future<List<QadaMovement>> movements() async {
    final sorted = [..._movements]
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return sorted;
  }

  int _balanceOf(PrayerId prayer) =>
      QadaBalances.fromMovements(_movements)[prayer];

  QadaMovement _insert(
    QadaMovementType type,
    PrayerId prayer,
    int delta,
    String? note, {
    String? originDateKey,
    String? sourceKey,
  }) {
    final movement = QadaMovement(
      id: _nextId++,
      type: type,
      prayer: prayer,
      delta: delta,
      createdAt: DateTime.now(),
      note: note,
      originDateKey: originDateKey,
      sourceKey: sourceKey,
    );
    _movements.add(movement);
    return movement;
  }

  @override
  Future<void> addBalances(Map<PrayerId, int> amounts, {String? note}) async {
    for (final prayer in PrayerId.obligatory) {
      final amount = amounts[prayer] ?? 0;
      if (amount <= 0) continue;
      _insert(QadaMovementType.add, prayer, amount, note);
    }
  }

  @override
  Future<QadaMovement> deduct(PrayerId prayer, {String? note}) async {
    if (_balanceOf(prayer) <= 0) {
      throw QadaBalanceException(
        prayer,
        'المتبقي من قضاء ${prayer.arabicName} صفر الآن، '
        'فلا شيء يُخصم منه.',
      );
    }
    return _insert(QadaMovementType.deduct, prayer, -1, note);
  }

  @override
  Future<QadaMovement> adjust(
    PrayerId prayer,
    int delta, {
    String? note,
  }) async {
    if (delta == 0) {
      throw QadaBalanceException(prayer, 'التعديل بمقدار صفر لا يغيّر شيئًا.');
    }
    if (_balanceOf(prayer) + delta < 0) {
      throw QadaBalanceException(
        prayer,
        'هذا التعديل يجعل المتبقي من ${prayer.arabicName} أقل من صفر.',
      );
    }
    return _insert(QadaMovementType.adjust, prayer, delta, note);
  }

  @override
  Future<void> deleteMovement(int id) async {
    final target = _movements.where((m) => m.id == id).firstOrNull;
    if (target == null) return;
    if (target.isAutoAdd) {
      throw QadaBalanceException(
        target.prayer,
        'الإضافة التلقائية لا تُحذف؛ تراجع عنها من زر التراجع '
        'حتى لا تعود عند إعادة فتح التطبيق.',
      );
    }
    final remaining = QadaBalances.fromMovements(
      _movements.where((m) => m.id != id),
    );
    if (remaining[target.prayer] < 0) {
      throw QadaBalanceException(
        target.prayer,
        'حذف هذه الحركة يجعل المتبقي من ${target.prayer.arabicName} '
        'أقل من صفر، فأبقيناها كما هي.',
      );
    }
    _movements.removeWhere((m) => m.id == id);
  }

  @override
  Future<QadaMovement?> addAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    bool explicit = false,
  }) async {
    final plan = _autoAddPlan(_movements, prayer, originDateKey, explicit);
    if (plan == null) return null;
    return _insert(
      QadaMovementType.autoAdd,
      prayer,
      1,
      'أُضيفت تلقائيًا بعد خروج وقتها دون تسجيل',
      originDateKey: originDateKey,
      sourceKey: plan,
    );
  }

  @override
  Future<List<QadaMovement>> addAutoMissedBatch(
    List<AutoQadaCandidate> candidates,
  ) async {
    return [
      for (final (candidate, sourceKey) in _autoAddBatchPlan(
        _movements,
        candidates,
      ))
        _insert(
          QadaMovementType.autoAdd,
          candidate.prayer,
          1,
          'أُضيفت تلقائيًا بعد خروج وقتها دون تسجيل',
          originDateKey: candidate.originDateKey,
          sourceKey: sourceKey,
        ),
    ];
  }

  @override
  Future<QadaMovement?> undoAutoMissed({
    required PrayerId prayer,
    required String originDateKey,
    String? note,
  }) async {
    final target = _pendingAutoAdd(_movements, prayer, originDateKey);
    if (target == null) return null;
    if (_balanceOf(prayer) < 1) {
      throw QadaBalanceException(
        prayer,
        'المتبقي من قضاء ${prayer.arabicName} صفر الآن، '
        'فلا يمكن التراجع عن الإضافة التلقائية بعد قضائها.',
      );
    }
    return _insert(
      QadaMovementType.adjust,
      prayer,
      -1,
      note ?? 'تراجع عن إضافة تلقائية',
      originDateKey: originDateKey,
      sourceKey: '${target.sourceKey}:undo:${target.id}',
    );
  }

  @override
  Future<void> replaceAll(List<QadaMovement> movements) async {
    _movements.clear();
    var next = 1;
    for (final m in movements) {
      final id = m.id ?? next;
      if (id >= next) next = id + 1;
      _movements.add(
        QadaMovement(
          id: id,
          type: m.type,
          prayer: m.prayer,
          delta: m.delta,
          createdAt: m.createdAt,
          note: m.note,
          originDateKey: m.originDateKey,
          sourceKey: m.sourceKey,
        ),
      );
    }
    _nextId = next;
  }
}

/// خطة دفعة إضافات تلقائية بلا فعل صريح: مرشح يُقبل فقط
/// إن لم توجد أي إضافة تلقائية سابقة لصلاته وتاريخه — ولو
/// تُراجع عنها — ولم يتكرر داخل الدفعة نفسها. يكافئ تطبيق
/// [_autoAddPlan] بلا explicit على كل مرشح، ببحث مباشر في
/// مجموعة حتى لا تطول مزامنة غياب بلا سقف.
List<(AutoQadaCandidate, String)> _autoAddBatchPlan(
  List<QadaMovement> movements,
  List<AutoQadaCandidate> candidates,
) {
  final existing = {
    for (final m in movements)
      if (m.isAutoAdd && m.originDateKey != null)
        '${m.originDateKey}/${m.prayer.name}',
  };
  final plan = <(AutoQadaCandidate, String)>[];
  for (final candidate in candidates) {
    final key = '${candidate.originDateKey}/${candidate.prayer.name}';
    if (!existing.add(key)) continue;
    plan.add((
      candidate,
      autoQadaSourceKey(candidate.originDateKey, candidate.prayer),
    ));
  }
  return plan;
}

/// مفتاح مصدر الإضافة التلقائية التالية، أو null إن لا إضافة:
/// أول مرة المفتاح الأساسي، وبعد تراجع لا إعادة إلا بفعل صريح
/// وبمفتاح إعادة مميز، وصافٍ قائم يمنع أي تكرار.
String? _autoAddPlan(
  List<QadaMovement> movements,
  PrayerId prayer,
  String originDateKey,
  bool explicit,
) {
  final adds = movements
      .where(
        (m) =>
            m.isAutoAdd &&
            m.prayer == prayer &&
            m.originDateKey == originDateKey,
      )
      .length;
  if (adds == 0) return autoQadaSourceKey(originDateKey, prayer);
  if (!explicit) return null;
  if (_pendingAutoAdd(movements, prayer, originDateKey) != null) return null;
  return '${autoQadaSourceKey(originDateKey, prayer)}:readd:$adds';
}

/// أحدث إضافة تلقائية قائمة لم يُتراجع عنها بعد، أو null.
QadaMovement? _pendingAutoAdd(
  List<QadaMovement> movements,
  PrayerId prayer,
  String originDateKey,
) {
  final undoneIds = <String>{
    for (final m in movements)
      if (m.sourceKey != null && m.sourceKey!.contains(':undo:'))
        m.sourceKey!.split(':undo:').last,
  };
  QadaMovement? pending;
  for (final m in movements) {
    if (!m.isAutoAdd ||
        m.prayer != prayer ||
        m.originDateKey != originDateKey) {
      continue;
    }
    if (m.id != null && undoneIds.contains('${m.id}')) continue;
    if (pending == null ||
        m.createdAt.isAfter(pending.createdAt) ||
        (m.createdAt.isAtSameMomentAs(pending.createdAt) &&
            (m.id ?? 0) > (pending.id ?? 0))) {
      pending = m;
    }
  }
  return pending;
}
