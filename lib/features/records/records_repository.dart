// مستودع سجلات الصلاة: واجهة واحدة بتنفيذ drift الحقيقي
// وتنفيذ ذاكرة للاختبارات ولقطات الشاشة.
import 'package:drift/drift.dart';

import '../prayer_times/prayer_models.dart';
import 'prayer_record.dart';
import 'records_database.dart';

abstract interface class RecordsRepository {
  /// كل السجلات من [fromKey] إلى [toKey] شاملًا، مرتبة بالتاريخ.
  Future<List<PrayerRecord>> recordsBetween(String fromKey, String toKey);

  /// إدخال أو تحديث سجل (نفس اليوم والصلاة يُستبدل).
  Future<void> upsert(PrayerRecord record);

  /// حذف سجل (إلغاء التسجيل).
  Future<void> delete(String dateKey, PrayerId prayer);

  /// استبدال كل السجلات دفعة واحدة (استيراد نسخة احتياطية).
  Future<void> replaceAll(List<PrayerRecord> records);
}

class DriftRecordsRepository implements RecordsRepository {
  DriftRecordsRepository([RecordsDatabase? database])
    : _db = database ?? RecordsDatabase();

  final RecordsDatabase _db;

  @override
  Future<List<PrayerRecord>> recordsBetween(
    String fromKey,
    String toKey,
  ) async {
    final query = _db.select(_db.prayerRecordRows)
      ..where(
        (t) =>
            t.dateKey.isBiggerOrEqualValue(fromKey) &
            t.dateKey.isSmallerOrEqualValue(toKey),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.dateKey)]);
    final rows = await query.get();
    return rows.map(_fromRow).whereType<PrayerRecord>().toList();
  }

  @override
  Future<void> upsert(PrayerRecord record) {
    return _db
        .into(_db.prayerRecordRows)
        .insertOnConflictUpdate(
          PrayerRecordRowsCompanion.insert(
            dateKey: record.dateKey,
            prayer: record.prayer.name,
            prayed: Value(record.prayed),
            scheduledAtMs: record.scheduledAt.millisecondsSinceEpoch,
            prayedAtMs: Value(record.prayedAt?.millisecondsSinceEpoch),
            mosque: Value(record.mosque),
          ),
        );
  }

  @override
  Future<void> delete(String dateKey, PrayerId prayer) {
    return (_db.delete(_db.prayerRecordRows)..where(
          (t) => t.dateKey.equals(dateKey) & t.prayer.equals(prayer.name),
        ))
        .go();
  }

  @override
  Future<void> replaceAll(List<PrayerRecord> records) {
    return _db.transaction(() async {
      await _db.delete(_db.prayerRecordRows).go();
      await _db.batch((batch) {
        batch.insertAll(_db.prayerRecordRows, [
          for (final record in records)
            PrayerRecordRowsCompanion.insert(
              dateKey: record.dateKey,
              prayer: record.prayer.name,
              prayed: Value(record.prayed),
              scheduledAtMs: record.scheduledAt.millisecondsSinceEpoch,
              prayedAtMs: Value(record.prayedAt?.millisecondsSinceEpoch),
              mosque: Value(record.mosque),
            ),
        ]);
      });
    });
  }

  /// صف تالف (صلاة مجهولة أو مفتاح تاريخ غير صالح) يُتخطى
  /// عند القراءة بدل إعادة تسميته فجرًا صامتًا.
  PrayerRecord? _fromRow(PrayerRecordRow row) {
    final prayer = PrayerId.values
        .where((p) => p.name == row.prayer)
        .firstOrNull;
    if (prayer == null || !PrayerId.obligatory.contains(prayer)) {
      return null;
    }
    if (tryDateFromKey(row.dateKey) == null) return null;
    return PrayerRecord(
      dateKey: row.dateKey,
      prayer: prayer,
      prayed: row.prayed,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(row.scheduledAtMs),
      prayedAt: row.prayedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.prayedAtMs!),
      mosque: row.mosque,
    );
  }
}

/// تنفيذ ذاكرة: للاختبارات ولقطات الشاشة فقط، لا يلمس قرصًا.
class InMemoryRecordsRepository implements RecordsRepository {
  InMemoryRecordsRepository([Iterable<PrayerRecord> seed = const []])
    : _records = {for (final r in seed) _key(r.dateKey, r.prayer): r};

  final Map<String, PrayerRecord> _records;

  static String _key(String dateKey, PrayerId prayer) =>
      '$dateKey/${prayer.name}';

  @override
  Future<List<PrayerRecord>> recordsBetween(
    String fromKey,
    String toKey,
  ) async {
    final result =
        _records.values
            .where(
              (r) =>
                  r.dateKey.compareTo(fromKey) >= 0 &&
                  r.dateKey.compareTo(toKey) <= 0,
            )
            .toList()
          ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return result;
  }

  @override
  Future<void> upsert(PrayerRecord record) async {
    _records[_key(record.dateKey, record.prayer)] = record;
  }

  @override
  Future<void> delete(String dateKey, PrayerId prayer) async {
    _records.remove(_key(dateKey, prayer));
  }

  @override
  Future<void> replaceAll(List<PrayerRecord> records) async {
    _records
      ..clear()
      ..addEntries(records.map((r) => MapEntry(_key(r.dateKey, r.prayer), r)));
  }
}
