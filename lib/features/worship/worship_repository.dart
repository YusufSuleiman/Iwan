// مستودع العبادات المتكررة: تسجيلات الصدقة والصيام في drift.
// تسجيل واحد لكل (نوع، فترة)؛ التراجع يقلب done إلى false فيبقى
// أثر هادئ دون حذف، والتاريخ يعرض المُتمّ فقط.
import 'package:drift/drift.dart';

import '../records/prayer_record.dart' show dateKeyOf, tryDateFromKey;
import '../records/records_database.dart';
import 'worship_models.dart';

abstract interface class WorshipRepository {
  /// كل التسجيلات، الأحدث تسجيلًا أولًا.
  Future<List<WorshipCheckIn>> checkIns();

  /// يضبط حالة فترة (تم/تراجع) ويسجّل يوم التنفيذ.
  Future<void> setDone(
    WorshipType type,
    String periodKey,
    DateTime date,
    bool done,
  );

  /// استبدال كل التسجيلات دفعة واحدة (استيراد نسخة احتياطية).
  Future<void> replaceAll(List<WorshipCheckIn> checkIns);
}

/// صف تالف (نوع مجهول أو مفتاح فترة/يوم غير صالح) يُتخطى
/// عند القراءة بدل إعادة تسميته صدقة صامتًا أو إسقاط
/// الإحصائيات لاحقًا.
WorshipCheckIn? _fromRow(WorshipCheckInRow row) {
  final type = WorshipType.values.where((t) => t.name == row.type).firstOrNull;
  if (type == null) return null;
  if (!isValidPeriodKey(type, row.periodKey)) return null;
  if (tryDateFromKey(row.dateKey) == null) return null;
  return WorshipCheckIn(
    type: type,
    periodKey: row.periodKey,
    dateKey: row.dateKey,
    done: row.done,
    recordedAt: DateTime.fromMillisecondsSinceEpoch(row.recordedAtMs),
  );
}

class DriftWorshipRepository implements WorshipRepository {
  DriftWorshipRepository([RecordsDatabase? database])
    : _db = database ?? RecordsDatabase();

  final RecordsDatabase _db;

  @override
  Future<List<WorshipCheckIn>> checkIns() async {
    final query = _db.select(_db.worshipCheckInRows)
      ..orderBy([(t) => OrderingTerm.desc(t.recordedAtMs)]);
    return (await query.get())
        .map(_fromRow)
        .whereType<WorshipCheckIn>()
        .toList();
  }

  @override
  Future<void> setDone(
    WorshipType type,
    String periodKey,
    DateTime date,
    bool done,
  ) async {
    await _db
        .into(_db.worshipCheckInRows)
        .insertOnConflictUpdate(
          WorshipCheckInRowsCompanion.insert(
            type: type.name,
            periodKey: periodKey,
            dateKey: dateKeyOf(date),
            done: Value(done),
            recordedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  @override
  Future<void> replaceAll(List<WorshipCheckIn> checkIns) {
    return _db.transaction(() async {
      await _db.delete(_db.worshipCheckInRows).go();
      await _db.batch((batch) {
        batch.insertAll(_db.worshipCheckInRows, [
          for (final c in checkIns)
            WorshipCheckInRowsCompanion.insert(
              type: c.type.name,
              periodKey: c.periodKey,
              dateKey: c.dateKey,
              done: Value(c.done),
              recordedAtMs: c.recordedAt.millisecondsSinceEpoch,
            ),
        ]);
      });
    });
  }
}

/// تنفيذ ذاكرة للاختبارات ولقطات الشاشة فقط.
class InMemoryWorshipRepository implements WorshipRepository {
  InMemoryWorshipRepository([Iterable<WorshipCheckIn> seed = const []])
    : _checkIns = [...seed];

  final List<WorshipCheckIn> _checkIns;

  @override
  Future<List<WorshipCheckIn>> checkIns() async {
    final sorted = [..._checkIns]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return sorted;
  }

  @override
  Future<void> setDone(
    WorshipType type,
    String periodKey,
    DateTime date,
    bool done,
  ) async {
    final entry = WorshipCheckIn(
      type: type,
      periodKey: periodKey,
      dateKey: dateKeyOf(date),
      done: done,
      recordedAt: DateTime.now(),
    );
    final index = _checkIns.indexWhere(
      (c) => c.type == type && c.periodKey == periodKey,
    );
    if (index >= 0) {
      _checkIns[index] = entry;
    } else {
      _checkIns.add(entry);
    }
  }

  @override
  Future<void> replaceAll(List<WorshipCheckIn> checkIns) async {
    _checkIns
      ..clear()
      ..addAll(checkIns);
  }
}
