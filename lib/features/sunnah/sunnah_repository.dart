// مستودع السنن اليومية في drift: تسجيل واحد لكل (يوم، سنة)؛
// التراجع يقلب done إلى false فيبقى أثر بدء التتبع دون حذف،
// على نهج تسجيلات العبادات.
import 'package:drift/drift.dart';

import '../records/prayer_record.dart' show dateKeyOf, tryDateFromKey;
import '../records/records_database.dart';
import 'sunnah_models.dart';

abstract interface class SunnahRepository {
  /// كل التسجيلات، الأحدث تسجيلًا أولًا.
  Future<List<SunnahCheckIn>> checkIns();

  /// يضبط حالة سنة في يوم (تم/تراجع).
  Future<void> setDone(DateTime date, SunnahItem item, bool done);

  /// استبدال كل التسجيلات دفعة واحدة (استيراد نسخة احتياطية).
  Future<void> replaceAll(List<SunnahCheckIn> checkIns);
}

/// صف تالف (سنة مجهولة أو مفتاح تاريخ غير صالح) يُتخطى عند
/// القراءة بدل إعادة تسميته راتبة فجر صامتًا.
SunnahCheckIn? _fromRow(SunnahCheckInRow row) {
  final item = SunnahItem.values.where((i) => i.name == row.item).firstOrNull;
  if (item == null || tryDateFromKey(row.dateKey) == null) return null;
  return SunnahCheckIn(
    dateKey: row.dateKey,
    item: item,
    done: row.done,
    recordedAt: DateTime.fromMillisecondsSinceEpoch(row.recordedAtMs),
  );
}

class DriftSunnahRepository implements SunnahRepository {
  DriftSunnahRepository([RecordsDatabase? database])
    : _db = database ?? RecordsDatabase();

  final RecordsDatabase _db;

  @override
  Future<List<SunnahCheckIn>> checkIns() async {
    final query = _db.select(_db.sunnahCheckInRows)
      ..orderBy([(t) => OrderingTerm.desc(t.recordedAtMs)]);
    return (await query.get())
        .map(_fromRow)
        .whereType<SunnahCheckIn>()
        .toList();
  }

  @override
  Future<void> setDone(DateTime date, SunnahItem item, bool done) async {
    await _db
        .into(_db.sunnahCheckInRows)
        .insertOnConflictUpdate(
          SunnahCheckInRowsCompanion.insert(
            dateKey: dateKeyOf(date),
            item: item.name,
            done: Value(done),
            recordedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  @override
  Future<void> replaceAll(List<SunnahCheckIn> checkIns) {
    return _db.transaction(() async {
      await _db.delete(_db.sunnahCheckInRows).go();
      await _db.batch((batch) {
        batch.insertAll(_db.sunnahCheckInRows, [
          for (final c in checkIns)
            SunnahCheckInRowsCompanion.insert(
              dateKey: c.dateKey,
              item: c.item.name,
              done: Value(c.done),
              recordedAtMs: c.recordedAt.millisecondsSinceEpoch,
            ),
        ]);
      });
    });
  }
}

/// تنفيذ ذاكرة للاختبارات ولقطات الشاشة فقط.
class InMemorySunnahRepository implements SunnahRepository {
  InMemorySunnahRepository([Iterable<SunnahCheckIn> seed = const []])
    : _checkIns = [...seed];

  final List<SunnahCheckIn> _checkIns;

  @override
  Future<List<SunnahCheckIn>> checkIns() async {
    final sorted = [..._checkIns]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return sorted;
  }

  @override
  Future<void> setDone(DateTime date, SunnahItem item, bool done) async {
    final entry = SunnahCheckIn(
      dateKey: dateKeyOf(date),
      item: item,
      done: done,
      recordedAt: DateTime.now(),
    );
    final index = _checkIns.indexWhere(
      (c) => c.dateKey == entry.dateKey && c.item == item,
    );
    if (index >= 0) {
      _checkIns[index] = entry;
    } else {
      _checkIns.add(entry);
    }
  }

  @override
  Future<void> replaceAll(List<SunnahCheckIn> checkIns) async {
    _checkIns
      ..clear()
      ..addAll(checkIns);
  }
}
