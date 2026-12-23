import 'dart:io';
import 'dart:ui' show Size;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/iwan_app.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

PrayerRecord _record(
  DateTime date,
  PrayerId prayer, {
  int delayMinutes = 10,
  bool mosque = false,
  bool prayed = true,
}) {
  final scheduled = DateTime(date.year, date.month, date.day, 12);
  return PrayerRecord(
    dateKey: dateKeyOf(date),
    prayer: prayer,
    prayed: prayed,
    scheduledAt: scheduled,
    prayedAt: prayed ? scheduled.add(Duration(minutes: delayMinutes)) : null,
    mosque: mosque,
  );
}

void main() {
  SharedPreferences.setMockInitialValues({});

  group('DriftRecordsRepository', () {
    late RecordsDatabase db;
    late DriftRecordsRepository repo;

    setUp(() {
      db = RecordsDatabase(NativeDatabase.memory());
      repo = DriftRecordsRepository(db);
    });
    tearDown(() => db.close());

    test('CRUD with (date, prayer) uniqueness', () async {
      final day = DateTime(2026, 12, 18);
      await repo.upsert(_record(day, PrayerId.fajr, delayMinutes: 20));
      // نفس اليوم والصلاة: تحديث لا تكرار.
      await repo.upsert(
        _record(day, PrayerId.fajr, delayMinutes: 5, mosque: true),
      );
      await repo.upsert(_record(day, PrayerId.dhuhr));

      var records = await repo.recordsBetween('2026-12-18', '2026-12-18');
      expect(records, hasLength(2));
      final fajr = records.firstWhere((r) => r.prayer == PrayerId.fajr);
      expect(fajr.delayMinutes, 5);
      expect(fajr.mosque, isTrue);
      expect(fajr.prayed, isTrue);

      await repo.delete('2026-12-18', PrayerId.fajr);
      records = await repo.recordsBetween('2026-12-01', '2026-12-31');
      expect(records, hasLength(1));
      expect(records.single.prayer, PrayerId.dhuhr);
    });

    test('range query excludes outside days', () async {
      await repo.upsert(_record(DateTime(2026, 12, 1), PrayerId.fajr));
      await repo.upsert(_record(DateTime(2026, 12, 20), PrayerId.fajr));
      final records = await repo.recordsBetween('2026-12-10', '2026-12-31');
      expect(records, hasLength(1));
      expect(records.single.dateKey, '2026-12-20');
    });

    test('busy timeout is set on open', () async {
      final row = await db.customSelect('PRAGMA busy_timeout').getSingle();
      expect(row.read<int>('timeout'), 5000);
    });
  });

  group('RecordsDatabase setup', () {
    test('file database opens in WAL mode', () async {
      final dir = await Directory.systemTemp.createTemp('iwan_db_test');
      addTearDown(() => dir.delete(recursive: true));
      final db = RecordsDatabase(
        NativeDatabase(File('${dir.path}/iwan.sqlite')),
      );
      addTearDown(db.close);

      final row = await db.customSelect('PRAGMA journal_mode').getSingle();
      expect(row.read<String>('journal_mode'), 'wal');
    });

    test('duplicate source keys are removed before unique index', () async {
      final dir = await Directory.systemTemp.createTemp('iwan_db_test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/iwan.sqlite');
      // قاعدة من قبل الفهرس الفريد: مكررات مفتاح مصدر موجودة،
      // وإنشاء الفهرس عليها كان سيفشل ويمنع فتح التطبيق.
      final seed = NativeDatabase(
        file,
        setup: (raw) {
          raw.execute('PRAGMA user_version = 6');
          raw.execute(
            'CREATE TABLE IF NOT EXISTS qada_movement_rows ('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'type TEXT NOT NULL, prayer TEXT NOT NULL, '
            'delta INTEGER NOT NULL, created_at_ms INTEGER NOT NULL, '
            'note TEXT, origin_date_key TEXT, source_key TEXT)',
          );
          raw.execute(
            "INSERT INTO qada_movement_rows "
            "(type, prayer, delta, created_at_ms, origin_date_key, source_key) "
            "VALUES ('autoAdd', 'fajr', 1, 1000, '2026-12-03', 'auto:1'), "
            "('autoAdd', 'fajr', 1, 2000, '2026-12-03', 'auto:1'), "
            "('add', 'fajr', 5, 3000, NULL, NULL), "
            "('add', 'fajr', 5, 4000, NULL, NULL)",
          );
        },
      );
      final seedDb = RecordsDatabase(seed);
      // أول فتح يزيل المكرر (يبقي الأقدم) وينشئ الفهرس.
      var rows = await seedDb.select(seedDb.qadaMovementRows).get();
      expect(rows, hasLength(3));
      expect(
        rows.where((r) => r.sourceKey == 'auto:1').single.createdAtMs,
        1000,
      );
      // والفهرس الفريد قائم فعلًا: مكرر جديد يُرفض.
      await expectLater(
        seedDb.customStatement(
          "INSERT INTO qada_movement_rows "
          "(type, prayer, delta, created_at_ms, source_key) "
          "VALUES ('autoAdd', 'fajr', 1, 5000, 'auto:1')",
        ),
        throwsA(anything),
      );
      await seedDb.close();

      // إعادة الفتح على القاعدة نفسها تعمل بلا حذف إضافي.
      final reopened = RecordsDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      rows = await reopened.select(reopened.qadaMovementRows).get();
      expect(rows, hasLength(3));
    });
  });

  group('recordsWindowStart', () {
    test('covers previous month start at month end, calendar based', () {
      // ٣١ أغسطس: أول يوليو أبعد من ٦٠ يومًا، وهو بداية
      // نافذة مزامنة القضاء (الشهر السابق) فلا يُقطع.
      expect(recordsWindowStart(DateTime(2026, 8, 31)), DateTime(2026, 7, 1));
      expect(
        recordsWindowStart(DateTime(2026, 8, 31, 23, 59)),
        DateTime(2026, 7, 1),
      );
      // أول الشهر: ٦٠ يومًا أبكر من أول الشهر السابق، فتُحفظ
      // نافذة الإحصائيات كاملة.
      expect(recordsWindowStart(DateTime(2027, 1, 2)), DateTime(2026, 11, 4));
      expect(recordsWindowStart(DateTime(2026, 3, 31)), DateTime(2026, 1, 31));
      // منتصف ليل تقويمي دائمًا، بلا انزلاق مدة عبر DST.
      final start = recordsWindowStart(DateTime(2026, 4, 15, 12));
      expect((start.hour, start.minute, start.second), (0, 0, 0));
    });

    test('loadRecords includes record at window start', () async {
      final start = recordsWindowStart(DateTime.now());
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository([
          _record(start, PrayerId.fajr),
        ]),
      );
      await state.loadRecords();
      expect(state.recordFor(start, PrayerId.fajr), isNotNull);
      state.dispose();
    });
  });

  group('numerals helpers', () {
    test('percent and delay in both systems', () {
      expect(formatPercent(85, NumeralSystem.arabicIndic), '٨٥٪');
      expect(formatPercent(85, NumeralSystem.western), '85%');
      expect(
        formatDelay(25, NumeralSystem.arabicIndic),
        'بعد الأذان بـ٢٥ دقيقة',
      );
      expect(formatDelay(0, NumeralSystem.arabicIndic), 'في أول وقتها');
      expect(
        formatDelay(75, NumeralSystem.western),
        'بعد الأذان بـساعة و15 دقيقة',
      );
      expect(
        formatDelay(10, NumeralSystem.arabicIndic),
        'بعد الأذان بـ١٠ دقائق',
      );
    });

    test('days and minutes carry their unit in both systems', () {
      // الوحدة بجانب الصفر المشرقي حتى لا يبدو كنقطة مفقودة.
      expect(formatDays(0, NumeralSystem.arabicIndic), '٠ يوم');
      expect(formatDays(1, NumeralSystem.arabicIndic), '١ يوم');
      expect(formatDays(2, NumeralSystem.arabicIndic), '٢ يومان');
      expect(formatDays(5, NumeralSystem.arabicIndic), '٥ أيام');
      expect(formatDays(15, NumeralSystem.arabicIndic), '١٥ يومًا');
      expect(formatDays(0, NumeralSystem.western), '0 يوم');
      expect(formatDays(5, NumeralSystem.western), '5 أيام');
      expect(formatMinutes(0, NumeralSystem.arabicIndic), '٠ دقيقة');
      expect(formatMinutes(2, NumeralSystem.arabicIndic), '٢ دقيقتان');
      expect(formatMinutes(10, NumeralSystem.arabicIndic), '١٠ دقائق');
      expect(formatMinutes(25, NumeralSystem.western), '25 دقيقة');
    });
  });

  testWidgets('prayed record shows undo and mosque, undo removes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final records = InMemoryRecordsRepository([
      PrayerRecord(
        dateKey: dateKeyOf(now),
        prayer: PrayerId.fajr,
        prayed: true,
        scheduledAt: DateTime(now.year, now.month, now.day, 5, 12),
        prayedAt: DateTime(now.year, now.month, now.day, 5, 37),
        mosque: true,
      ),
    ]);
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: records,
    );
    await state.refresh();
    await tester.pumpWidget(IwanApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('تراجع'), findsOneWidget);
    expect(find.text('في المسجد'), findsOneWidget);
    // التصنيف بدل وصف الفرق عن الأذان: فجر قبل الشروق في وقتها.
    expect(find.textContaining('في وقتها'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('تراجع'), findsNothing);
    expect(state.recordFor(now, PrayerId.fajr), isNull);
    final stored = await records.recordsBetween(dateKeyOf(now), dateKeyOf(now));
    expect(stored, isEmpty);
  });
}
