// مستودع القضاء: سجل الحركة في drift هو مصدر الحقيقة،
// والأرصدة تُشتق منه عند كل قراءة فلا تختلف عنه أبدًا.
//
// حارس الرصيد السالب: الخصم أو التعديل أو حذف حركة لا يجوز أن
// يجعل رصيد صلاة أقل من صفر؛ يُرفض بـ[QadaBalanceException]
// والواجهة تشرح للمستخدم بهدوء وتقترح البديل.
import 'package:drift/drift.dart';

import '../prayer_times/prayer_models.dart';
import '../records/records_database.dart';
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
  Future<void> deleteMovement(int id);

  /// استبدال سجل الحركات كله دفعة واحدة (استيراد نسخة احتياطية)،
  /// مع الحفاظ على المعرفات إن وُجدت.
  Future<void> replaceAll(List<QadaMovement> movements);
}

QadaMovement _fromRow(QadaMovementRow row) {
  return QadaMovement(
    id: row.id,
    type: QadaMovementType.values.firstWhere(
      (t) => t.name == row.type,
      orElse: () => QadaMovementType.adjust,
    ),
    prayer: PrayerId.values.firstWhere(
      (p) => p.name == row.prayer,
      orElse: () => PrayerId.fajr,
    ),
    delta: row.delta,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMs),
    note: row.note,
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
    return rows.map(_fromRow).toList();
  }

  Future<int> _balanceOf(PrayerId prayer) async {
    final balances = QadaBalances.fromMovements(await movements());
    return balances[prayer];
  }

  Future<QadaMovement> _insert(
    QadaMovementType type,
    PrayerId prayer,
    int delta,
    String? note,
  ) async {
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
          ),
        );
    return QadaMovement(
      id: id,
      type: type,
      prayer: prayer,
      delta: delta,
      createdAt: now,
      note: note,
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
  Future<QadaMovement> deduct(PrayerId prayer, {String? note}) async {
    if (await _balanceOf(prayer) <= 0) {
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
    if (await _balanceOf(prayer) + delta < 0) {
      throw QadaBalanceException(
        prayer,
        'هذا التعديل يجعل المتبقي من ${prayer.arabicName} أقل من صفر.',
      );
    }
    return _insert(QadaMovementType.adjust, prayer, delta, note);
  }

  @override
  Future<void> deleteMovement(int id) async {
    final all = await movements();
    final target = all.where((m) => m.id == id).firstOrNull;
    if (target == null) return;
    final remaining = QadaBalances.fromMovements(all.where((m) => m.id != id));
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
    String? note,
  ) {
    final movement = QadaMovement(
      id: _nextId++,
      type: type,
      prayer: prayer,
      delta: delta,
      createdAt: DateTime.now(),
      note: note,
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
        ),
      );
    }
    _nextId = next;
  }
}
