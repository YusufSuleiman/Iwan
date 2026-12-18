// قاعدة بيانات إيوان المحلية (drift/SQLite):
// سجلات الصلاة اليومية وسجل حركات القضاء.
// المفتاح الأساسي (اليوم، الصلاة) يضمن سجلًا واحدًا لكل صلاة في اليوم.
// أرصدة القضاء مشتقة من سجل الحركة، فلا جدول أرصدة منفصل.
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
