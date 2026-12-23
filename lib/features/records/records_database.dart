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

  /// إنشاء الجداول والأعمدة الغائبة في قاعدة جزئية.
  /// الصيغ مطابقة لتعريفات drift أعلاه؛ ما وُجد لا يُمسّ.
  Future<void> _ensureSchema() async {
    const tables = <String, String>{
      'prayer_record_rows':
          'CREATE TABLE IF NOT EXISTS prayer_record_rows ('
          'date_key TEXT NOT NULL, prayer TEXT NOT NULL, '
          'prayed INTEGER NOT NULL DEFAULT 0, '
          'scheduled_at_ms INTEGER NOT NULL, prayed_at_ms INTEGER, '
          'mosque INTEGER NOT NULL DEFAULT 0, '
          'PRIMARY KEY (date_key, prayer))',
      'qada_movement_rows':
          'CREATE TABLE IF NOT EXISTS qada_movement_rows ('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'type TEXT NOT NULL, prayer TEXT NOT NULL, '
          'delta INTEGER NOT NULL, created_at_ms INTEGER NOT NULL, '
          'note TEXT, origin_date_key TEXT, source_key TEXT)',
      'worship_check_in_rows':
          'CREATE TABLE IF NOT EXISTS worship_check_in_rows ('
          'type TEXT NOT NULL, period_key TEXT NOT NULL, '
          'date_key TEXT NOT NULL, '
          'done INTEGER NOT NULL DEFAULT 0, '
          'recorded_at_ms INTEGER NOT NULL, '
          'PRIMARY KEY (type, period_key))',
      'wird_state_rows':
          'CREATE TABLE IF NOT EXISTS wird_state_rows ('
          'id INTEGER NOT NULL, '
          'next_page INTEGER NOT NULL DEFAULT 1, '
          'completed_khatmas INTEGER NOT NULL DEFAULT 0, '
          'khatma_started_at_ms INTEGER, PRIMARY KEY (id))',
      'wird_day_rows':
          'CREATE TABLE IF NOT EXISTS wird_day_rows ('
          'date_key TEXT NOT NULL, '
          'pages INTEGER NOT NULL DEFAULT 0, '
          'recorded_at_ms INTEGER NOT NULL, PRIMARY KEY (date_key))',
      'sunnah_check_in_rows':
          'CREATE TABLE IF NOT EXISTS sunnah_check_in_rows ('
          'date_key TEXT NOT NULL, item TEXT NOT NULL, '
          'done INTEGER NOT NULL DEFAULT 0, '
          'recorded_at_ms INTEGER NOT NULL, '
          'PRIMARY KEY (date_key, item))',
    };
    // أعمدة قد تغيب عن جدول قائم من ترحيل جزئي، بصيغة
    // إضافتها (قابلة للفراغ أو بقيمة افتراضية كما يقبل SQLite).
    const columns = <String, Map<String, String>>{
      'prayer_record_rows': {
        'prayed': 'INTEGER NOT NULL DEFAULT 0',
        'prayed_at_ms': 'INTEGER',
        'mosque': 'INTEGER NOT NULL DEFAULT 0',
      },
      'qada_movement_rows': {
        'note': 'TEXT',
        'origin_date_key': 'TEXT',
        'source_key': 'TEXT',
      },
      'worship_check_in_rows': {'done': 'INTEGER NOT NULL DEFAULT 0'},
      'wird_state_rows': {
        'next_page': 'INTEGER NOT NULL DEFAULT 1',
        'completed_khatmas': 'INTEGER NOT NULL DEFAULT 0',
        'khatma_started_at_ms': 'INTEGER',
      },
      'wird_day_rows': {'pages': 'INTEGER NOT NULL DEFAULT 0'},
      'sunnah_check_in_rows': {'done': 'INTEGER NOT NULL DEFAULT 0'},
    };
    for (final entry in tables.entries) {
      await customStatement(entry.value);
      final existing = await customSelect('PRAGMA table_info(${entry.key})')
          .get();
      final names = {for (final row in existing) row.read<String>('name')};
      for (final column in (columns[entry.key] ?? const {}).entries) {
        if (!names.contains(column.key)) {
          await customStatement(
            'ALTER TABLE ${entry.key} ADD COLUMN ${column.key} '
            '${column.value}',
          );
        }
      }
    }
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
      // قاعدة جزئية (ترحيل انقطع أو ملف ناقص الجداول) لا
      // يجب أن تفشل كلها عند أول DELETE/فهرس: ننشئ ما غاب
      // من الجداول والأعمدة أولًا، فيفتح ما سلم من البيانات
      // بدل فراغ كاذب في كل الشاشات.
      await _ensureSchema();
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
