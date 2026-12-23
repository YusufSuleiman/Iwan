// قاعدة بيانات إيوان المحلية (drift/SQLite):
// سجلات الصلاة اليومية وسجل حركات القضاء.
// المفتاح الأساسي (اليوم، الصلاة) يضمن سجلًا واحدًا لكل صلاة في اليوم.
// أرصدة القضاء مشتقة من سجل الحركة، فلا جدول أرصدة منفصل.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../shared/app_log.dart';
import '../qada/qada_models.dart';
import '../sunnah/sunnah_models.dart';
import '../worship/wird_models.dart';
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
/// الإضافة التلقائية تحمل تاريخ الصلاة الفائتة الأصلي ومفتاح
/// مصدر فريدًا يمنع ازدواجها عند إعادة الفتح أو الجدولة.
class QadaMovementRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get prayer => text()();
  IntColumn get delta => integer()();
  IntColumn get createdAtMs => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get originDateKey => text().nullable()();
  // الفرادة بفهرس لا بقيد عمود: SQLite لا يقبل إضافة عمود
  // UNIQUE بترحيل، والفهرس يُنشأ في beforeOpen لكل قاعدة.
  TextColumn get sourceKey => text().nullable()();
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

/// حالة ورد القرآن: صف واحد (id=1) بالموضع التالي للقراءة
/// وعدد الختمات المتمة وبداية الختمة الحالية.
class WirdStateRows extends Table {
  IntColumn get id => integer()();
  IntColumn get nextPage => integer().withDefault(const Constant(1))();
  IntColumn get completedKhatmas => integer().withDefault(const Constant(0))();
  IntColumn get khatmaStartedAtMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// صفحات الورد المقروءة في يوم واحد.
class WirdDayRows extends Table {
  TextColumn get dateKey => text()();
  IntColumn get pages => integer().withDefault(const Constant(0))();
  IntColumn get recordedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {dateKey};
}

/// تسجيل سنة يومية واحدة (راتبة أو ضحى أو وتر) في يوم واحد.
/// المفتاح (اليوم، السنة) يضمن تسجيلًا واحدًا لكل سنة في اليوم.
class SunnahCheckInRows extends Table {
  TextColumn get dateKey => text()();
  TextColumn get item => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get recordedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {dateKey, item};
}

@DriftDatabase(
  tables: [
    PrayerRecordRows,
    QadaMovementRows,
    WorshipCheckInRows,
    WirdStateRows,
    WirdDayRows,
    SunnahCheckInRows,
  ],
)
class RecordsDatabase extends _$RecordsDatabase {
  RecordsDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'iwan_records'));

  @override
  int get schemaVersion => 6;

  /// استبدال كل بيانات المستخدم في معاملة واحدة (استيراد نسخة
  /// احتياطية): إما تُستبدل الجداول الثلاثة كلها أو لا يتغير
  /// شيء، فلا توجد حالة نصف مستوردة عند أي فشل.
  Future<void> replaceAllData({
    required List<PrayerRecord> records,
    required List<QadaMovement> qadaMovements,
    required List<WorshipCheckIn> worshipCheckIns,
    WirdState wirdState = const WirdState(),
    List<WirdDayEntry> wirdEntries = const [],
    List<SunnahCheckIn> sunnahCheckIns = const [],
  }) {
    return transaction(() async {
      await delete(prayerRecordRows).go();
      await delete(qadaMovementRows).go();
      await delete(worshipCheckInRows).go();
      await delete(wirdStateRows).go();
      await delete(wirdDayRows).go();
      await delete(sunnahCheckInRows).go();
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
              originDateKey: Value(m.originDateKey),
              sourceKey: Value(m.sourceKey),
            ),
        ]);
        batch.insertAll(wirdStateRows, [
          WirdStateRowsCompanion.insert(
            id: const Value(1),
            nextPage: Value(wirdState.nextPage),
            completedKhatmas: Value(wirdState.completedKhatmas),
            khatmaStartedAtMs: Value(
              wirdState.khatmaStartedAt?.millisecondsSinceEpoch,
            ),
          ),
        ]);
        batch.insertAll(wirdDayRows, [
          for (final e in wirdEntries)
            WirdDayRowsCompanion.insert(
              dateKey: e.dateKey,
              pages: Value(e.pages),
              recordedAtMs: e.recordedAt.millisecondsSinceEpoch,
            ),
        ]);
        batch.insertAll(sunnahCheckInRows, [
          for (final c in sunnahCheckIns)
            SunnahCheckInRowsCompanion.insert(
              dateKey: c.dateKey,
              item: c.item.name,
              done: Value(c.done),
              recordedAtMs: c.recordedAt.millisecondsSinceEpoch,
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
    beforeOpen: (details) async {
      // الواجهة وisolate الخلفية يكتبان في القاعدة نفسها:
      // انتظار بدل فشل فوري عند القفل، وWAL حتى لا تحجب
      // الكتابة القراءة. WAL غير متاح لقواعد الذاكرة وبعض
      // الأنظمة، ففشله لا يمنع الفتح.
      await customStatement('PRAGMA busy_timeout = 5000');
      try {
        await customStatement('PRAGMA journal_mode = WAL');
      } catch (e, stack) {
        logAppError('تفعيل WAL لقاعدة السجلات', e, stack);
      }
      // مكررات مفتاح المصدر من قبل وجود الفهرس الفريد تمنع
      // إنشاءه أصلًا؛ نبقي أقدم حركة لكل مفتاح ونحذف الازدواج
      // حتى ينجح إنشاء الفهرس ولا يبقى رصيد مضاعف.
      await customStatement(
        'DELETE FROM qada_movement_rows '
        'WHERE source_key IS NOT NULL AND id NOT IN ('
        'SELECT MIN(id) FROM qada_movement_rows '
        'WHERE source_key IS NOT NULL GROUP BY source_key)',
      );
      // مفتاح مصدر واحد لكل إضافة تلقائية، حتى بين isolate
      // الخلفية والواجهة. القيم الفارغة لا تتعارض في SQLite.
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_qada_source_key '
        'ON qada_movement_rows (source_key)',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // الإصدار ٢: جدول سجل حركات القضاء.
        await m.createTable(qadaMovementRows);
      }
      if (from < 3) {
        // الإصدار ٣: جدول تسجيلات العبادات المتكررة.
        await m.createTable(worshipCheckInRows);
      }
      if (from < 4) {
        // الإصدار ٤: حالة ورد القرآن وسجل أيامه.
        await m.createTable(wirdStateRows);
        await m.createTable(wirdDayRows);
      }
      if (from < 5) {
        // الإصدار ٥: تسجيلات السنن اليومية الاختيارية.
        await m.createTable(sunnahCheckInRows);
      }
      if (from >= 2 && from < 6) {
        // الإصدار ٦: تاريخ الصلاة الفائتة ومفتاح مصدر الإضافة
        // التلقائية في سجل حركات القضاء. (من قبل الإصدار ٢
        // يُنشأ الجدول أعلاه بصيغته الحالية فلا أعمدة تُضاف.)
        // التحقق من الأعمدة أولًا: ترحيل جزئي سابق أو جدول
        // أُنشئ بصيغته الحالية لا يجب أن يكسر الترقية.
        final columns = await customSelect(
          'PRAGMA table_info(qada_movement_rows)',
        ).get();
        final names = {for (final row in columns) row.read<String>('name')};
        if (!names.contains('origin_date_key')) {
          await m.addColumn(qadaMovementRows, qadaMovementRows.originDateKey);
        }
        if (!names.contains('source_key')) {
          await m.addColumn(qadaMovementRows, qadaMovementRows.sourceKey);
        }
      }
    },
  );
}
