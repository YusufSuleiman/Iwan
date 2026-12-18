// قاعدة بيانات سجلات الصلاة المحلية (drift/SQLite).
// المفتاح الأساسي (اليوم، الصلاة) يضمن سجلًا واحدًا لكل صلاة في اليوم.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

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

@DriftDatabase(tables: [PrayerRecordRows])
class RecordsDatabase extends _$RecordsDatabase {
  RecordsDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'iwan_records'));

  @override
  int get schemaVersion => 1;
}
