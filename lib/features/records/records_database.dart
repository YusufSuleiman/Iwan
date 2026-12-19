// قاعدة بيانات إيوان المحلية (drift/SQLite):
// سجلات الصلاة اليومية وسجل حركات القضاء.
// المفتاح الأساسي (اليوم، الصلاة) يضمن سجلًا واحدًا لكل صلاة في اليوم.
// أرصدة القضاء مشتقة من سجل الحركة، فلا جدول أرصدة منفصل.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../qada/qada_models.dart';
import '../worship/worship_models.dart';
import 'prayer_record.dart';

part 'records_database.g.dart';

class PrayerRecordRows extends Table {
  TextColumn get dateKey => text()();
  TextColumn get prayer => text()();
  BoolColumn get prayed => boolean().withDefault(const Constant(false))();
  IntColumn get scheduledAtMs => integer()();
  IntColumn get prayedAtMs => integer().nullable()();
  BoolColumn get mosque => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {dateKey, prayer};
}

/// حركة قضاء واحدة: إضافة/خصم/تعديل بمقدار موقّع وملحوظة اختيارية.
class QadaMovementRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get prayer => text()();
  IntColumn get delta => integer()();
  IntColumn get createdAtMs => integer()();
  TextColumn get note => text().nullable()();
}

/// تسجيل عبادة متكررة في فترة واحدة (صدقة أسبوعية/شهرية أو يوم
/// صيام). المفتاح (النوع، مفتاح الفترة) يضمن تسجيلًا واحدًا للفترة.
/// لا مبالغ صدقة إطلاقًا.
class WorshipCheckInRows extends Table {
  TextColumn get type => text()();
  TextColumn get periodKey => text()();
  TextColumn get dateKey => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get recordedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {type, periodKey};
}

@DriftDatabase(tables: [PrayerRecordRows, QadaMovementRows, WorshipCheckInRows])
class RecordsDatabase extends _$RecordsDatabase {
  RecordsDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'iwan_records'));

  @override
  int get schemaVersion => 3;

  /// استبدال كل بيانات المستخدم في معاملة واحدة (استيراد نسخة
  /// احتياطية): إما تُستبدل الجداول الثلاثة كلها أو لا يتغير
  /// شيء، فلا توجد حالة نصف مستوردة عند أي فشل.
  Future<void> replaceAllData({
    required List<PrayerRecord> records,
    required List<QadaMovement> qadaMovements,
    required List<WorshipCheckIn> worshipCheckIns,
  }) {
    return transaction(() async {
      await delete(prayerRecordRows).go();
      await delete(qadaMovementRows).go();
      await delete(worshipCheckInRows).go();
      await batch((batch) {
        batch.insertAll(prayerRecordRows, [
          for (final r in records)
            PrayerRecordRowsCompanion.insert(
              dateKey: r.dateKey,
              prayer: r.prayer.name,
              prayed: Value(r.prayed),
              scheduledAtMs: r.scheduledAt.millisecondsSinceEpoch,
              prayedAtMs: Value(r.prayedAt?.millisecondsSinceEpoch),
              mosque: Value(r.mosque),
            ),
        ]);
        batch.insertAll(qadaMovementRows, [
          for (final m in qadaMovements)
            QadaMovementRowsCompanion.insert(
              id: Value.absentIfNull(m.id),
              type: m.type.name,
              prayer: m.prayer.name,
              delta: m.delta,
              createdAtMs: m.createdAt.millisecondsSinceEpoch,
              note: Value(m.note),
            ),
        ]);
        batch.insertAll(worshipCheckInRows, [
          for (final c in worshipCheckIns)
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

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // الإصدار ٢: جدول سجل حركات القضاء.
        await m.createTable(qadaMovementRows);
      }
      if (from < 3) {
        // الإصدار ٣: جدول تسجيلات العبادات المتكررة.
        await m.createTable(worshipCheckInRows);
      }
    },
  );
}
