// اختبارات الإضافة التلقائية لقضاء الفوائت: خروج الوقت،
// التاريخ الأصلي، منع الازدواج، والتراجع.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/calendar/calendar_models.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/auto_qada_planner.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/qada/qada_screen.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/stats/stats_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

DayPrayerTimes _day(int day) => DayPrayerTimes(
  date: DateTime(2026, 12, day),
  times: {
    PrayerId.fajr: DateTime(2026, 12, day, 5, 12),
    PrayerId.sunrise: DateTime(2026, 12, day, 6, 45),
    PrayerId.dhuhr: DateTime(2026, 12, day, 11, 52),
    PrayerId.asr: DateTime(2026, 12, day, 14, 40),
    PrayerId.maghrib: DateTime(2026, 12, day, 16, 58),
    PrayerId.isha: DateTime(2026, 12, day, 18, 21),
  },
);

void main() {
  SharedPreferences.setMockInitialValues({});

  group('planAutoQada', () {
    test('expired unrecorded prayers are candidates with origin date', () {
      final candidates = planAutoQada(
        days: [_day(21), _day(22)],
        records: const [],
        movements: const [],
        // بعد شروق ٢٢ وقبل ظهره: فوائت ٢١ كلها وفجر ٢٢.
        now: DateTime(2026, 12, 22, 7),
        since: DateTime(2026, 12, 21),
      );
      expect(candidates, hasLength(6));
      expect(candidates.first.originDateKey, '2026-12-21');
      expect(candidates.first.prayer, PrayerId.fajr);
      expect(candidates.last.originDateKey, '2026-12-22');
      expect(candidates.last.prayer, PrayerId.fajr);
      expect(candidates.last.windowEnd, DateTime(2026, 12, 22, 6, 45));
    });

    test('prayed, before-since, and already-added are skipped', () {
      final candidates = planAutoQada(
        days: [_day(21), _day(22)],
        records: [
          PrayerRecord(
            dateKey: '2026-12-21',
            prayer: PrayerId.dhuhr,
            prayed: true,
            scheduledAt: DateTime(2026, 12, 21, 11, 52),
            prayedAt: DateTime(2026, 12, 21, 12),
          ),
        ],
        movements: [
          QadaMovement(
            id: 1,
            type: QadaMovementType.autoAdd,
            prayer: PrayerId.asr,
            delta: 1,
            createdAt: DateTime(2026, 12, 21, 17),
            originDateKey: '2026-12-21',
            sourceKey: autoQadaSourceKey('2026-12-21', PrayerId.asr),
          ),
        ],
        now: DateTime(2026, 12, 22, 7),
        // حد التفعيل بداية ٢٢: لا شيء من ٢١ إلا عشاؤها التي
        // يخرج وقتها بفجر ٢٢، وفجر ٢٢ بشروقه.
        since: DateTime(2026, 12, 22),
      );
      expect(candidates.map((c) => '${c.originDateKey}/${c.prayer.name}'), [
        '2026-12-21/isha',
        '2026-12-22/fajr',
      ]);
    });

    test('isha is not missed before next fajr', () {
      final candidates = planAutoQada(
        days: [_day(21), _day(22)],
        records: const [],
        movements: const [],
        now: DateTime(2026, 12, 22, 3),
        since: DateTime(2026, 12, 21),
      );
      expect(candidates.where((c) => c.prayer == PrayerId.isha), isEmpty);
    });
  });

  group('auto add repository', () {
    test('idempotent, undo prevents return, explicit re-adds', () async {
      final repo = InMemoryQadaRepository();
      final first = await repo.addAutoMissed(
        prayer: PrayerId.fajr,
        originDateKey: '2026-12-21',
      );
      expect(first, isNotNull);
      expect(first!.originDateKey, '2026-12-21');
      // إعادة فتح/جدولة: لا ازدواج.
      expect(
        await repo.addAutoMissed(
          prayer: PrayerId.fajr,
          originDateKey: '2026-12-21',
        ),
        isNull,
      );
      var balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 1);
      expect(balances.totalAdded, 1);

      // التراجع: حركة عكسية بالتاريخ نفسه، ولا عودة تلقائية.
      final undo = await repo.undoAutoMissed(
        prayer: PrayerId.fajr,
        originDateKey: '2026-12-21',
      );
      expect(undo, isNotNull);
      expect(undo!.delta, -1);
      expect(undo.originDateKey, '2026-12-21');
      expect(
        await repo.addAutoMissed(
          prayer: PrayerId.fajr,
          originDateKey: '2026-12-21',
        ),
        isNull,
      );
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 0);

      // فعل صريح بعد التراجع يعيدها مرة واحدة.
      expect(
        await repo.addAutoMissed(
          prayer: PrayerId.fajr,
          originDateKey: '2026-12-21',
          explicit: true,
        ),
        isNotNull,
      );
      expect(
        await repo.addAutoMissed(
          prayer: PrayerId.fajr,
          originDateKey: '2026-12-21',
          explicit: true,
        ),
        isNull,
      );
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 1);
    });

    test('auto add cannot be deleted, undo after paying is refused', () async {
      final repo = InMemoryQadaRepository();
      final added = await repo.addAutoMissed(
        prayer: PrayerId.maghrib,
        originDateKey: '2026-12-21',
      );
      await expectLater(
        repo.deleteMovement(added!.id!),
        throwsA(isA<QadaBalanceException>()),
      );
      await repo.deduct(PrayerId.maghrib);
      await expectLater(
        repo.undoAutoMissed(
          prayer: PrayerId.maghrib,
          originDateKey: '2026-12-21',
        ),
        throwsA(isA<QadaBalanceException>()),
      );
    });

    test('drift persists origin and source across reopen', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftQadaRepository(db);
      await repo.addAutoMissed(
        prayer: PrayerId.isha,
        originDateKey: '2026-12-20',
      );
      expect(
        await repo.addAutoMissed(
          prayer: PrayerId.isha,
          originDateKey: '2026-12-20',
        ),
        isNull,
      );
      final movements = await repo.movements();
      expect(movements, hasLength(1));
      expect(movements.single.originDateKey, '2026-12-20');
      expect(
        movements.single.sourceKey,
        autoQadaSourceKey('2026-12-20', PrayerId.isha),
      );
    });
  });

  test('schema migration v5 -> v6 keeps movements', () async {
    final dir = await Directory.systemTemp.createTemp('iwan_migration_v6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/iwan.sqlite');

    final rawDb = RecordsDatabase(NativeDatabase(file));
    // إعادة الجدول لحالة v5: بلا عمودي التاريخ والمصدر.
    await rawDb.customStatement('DROP TABLE qada_movement_rows');
    await rawDb.customStatement(
      'CREATE TABLE qada_movement_rows ('
      'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'type TEXT NOT NULL, prayer TEXT NOT NULL, '
      'delta INTEGER NOT NULL, created_at_ms INTEGER NOT NULL, '
      'note TEXT NULL)',
    );
    await rawDb.customStatement(
      "INSERT INTO qada_movement_rows "
      "(type, prayer, delta, created_at_ms, note) "
      "VALUES ('add', 'fajr', 3, 1000, NULL)",
    );
    await rawDb.customStatement('PRAGMA user_version = 5');
    await rawDb.close();

    final migrated = RecordsDatabase(NativeDatabase(file));
    addTearDown(migrated.close);
    expect(migrated.schemaVersion, 6);
    final repo = DriftQadaRepository(migrated);
    final movements = await repo.movements();
    expect(movements, hasLength(1));
    expect(movements.single.delta, 3);
    await repo.addAutoMissed(
      prayer: PrayerId.fajr,
      originDateKey: '2026-12-21',
    );
    expect(await repo.movements(), hasLength(2));
  });

  test('backup round-trips origin date and source key', () {
    final backup = IwanBackup(
      exportedAt: DateTime.utc(2026, 12, 22),
      settings: const AppSettings(),
      records: const [],
      qadaMovements: [
        QadaMovement(
          id: 1,
          type: QadaMovementType.autoAdd,
          prayer: PrayerId.fajr,
          delta: 1,
          createdAt: DateTime(2026, 12, 22, 7),
          originDateKey: '2026-12-21',
          sourceKey: autoQadaSourceKey('2026-12-21', PrayerId.fajr),
        ),
      ],
      worshipCheckIns: const [],
    );
    final decoded = IwanBackup.decode(backup.encode());
    expect(decoded.qadaMovements.single.originDateKey, '2026-12-21');
    expect(
      decoded.qadaMovements.single.sourceKey,
      autoQadaSourceKey('2026-12-21', PrayerId.fajr),
    );
  });

  testWidgets('qada screen shows origin date and undo works', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final qada = InMemoryQadaRepository();
    await qada.addAutoMissed(
      prayer: PrayerId.fajr,
      originDateKey: '2026-12-21',
    );
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
      qadaRepository: qada,
    );
    await state.refresh();
    expect(state.qadaBalances[PrayerId.fajr], 1);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: Scaffold(body: QadaScreen(state: state)),
      ),
    );
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تاريخ الصلاة الفائتة'), findsOneWidget);
    expect(find.textContaining('٢١ ديسمبر ٢٠٢٦'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // التراجع خيار واحد فقط: صلّاها ونسي التسجيل، وإلغاء لا يغيّر شيئًا.
    expect(find.text('صلّيتها ونسيت التسجيل'), findsOneWidget);
    expect(find.text('كنت معذورًا'), findsNothing);
    await tester.tap(find.text('إلغاء'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.qadaBalances[PrayerId.fajr], 1);
    await tester.tap(find.text('تراجع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('صلّيتها ونسيت التسجيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.qadaBalances[PrayerId.fajr], 0);
    final record = state.recordFor(DateTime(2026, 12, 21), PrayerId.fajr);
    expect(record?.prayed, isTrue);
    state.dispose();
  });

  test(
    'prayed-forgot undo marks performed and cancels qada exactly once',
    () async {
      final qada = InMemoryQadaRepository();
      final movement = await qada.addAutoMissed(
        prayer: PrayerId.fajr,
        originDateKey: '2026-12-21',
      );
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: qada,
      );
      await state.refresh();
      addTearDown(state.dispose);
      expect(state.qadaBalances[PrayerId.fajr], 1);

      await state.resolveAutoQadaAsPrayed(movement!);
      expect(state.qadaBalances[PrayerId.fajr], 0);
      final record = state.recordFor(DateTime(2026, 12, 21), PrayerId.fajr);
      expect(record?.prayed, isTrue);
      expect(record?.dateKey, '2026-12-21');
      // وقت الأداء أذان يومها، فلا تُصنَّف فائتة لتأخر التسجيل.
      expect(record?.prayedAt, DateTime(2026, 12, 21, 5, 12));
      final undos = (await qada.movements())
          .where((x) => x.sourceKey?.contains(':undo:') ?? false)
          .toList();
      expect(undos, hasLength(1));

      // تكرار التراجع لا يخصم ثانية ولا يضيف حركة أخرى.
      await state.resolveAutoQadaAsPrayed(movement);
      expect(state.qadaBalances[PrayerId.fajr], 0);
      expect(
        (await qada.movements()).where(
          (x) => x.sourceKey?.contains(':undo:') ?? false,
        ),
        hasLength(1),
      );
      final stats = computePrayerStats(
        state.records,
        DateTime(2026, 12, 22, 7),
      );
      expect(stats.prayed, 1);
      expect(stats.missedCount, 0);
      expect(
        dayPrayerDots(state.records, DateTime(2026, 12, 21)).first,
        DayPrayerDot.prayed,
      );
    },
  );

  group('autoAddUndoAvailability', () {
    QadaMovement auto({int id = 1, String source = 'auto:2026-12-21:fajr'}) =>
        QadaMovement(
          id: id,
          type: QadaMovementType.autoAdd,
          prayer: PrayerId.fajr,
          delta: 1,
          createdAt: DateTime(2026, 12, 21, 7),
          originDateKey: '2026-12-21',
          sourceKey: source,
        );

    test('قائمة ومتبقٍّ قائم: متاح', () {
      final movement = auto();
      expect(
        autoAddUndoAvailability([movement], movement),
        AutoAddUndoAvailability.available,
      );
    });

    test('بعد التراجع عنها: غير متاح', () {
      final movement = auto();
      final undo = QadaMovement(
        id: 2,
        type: QadaMovementType.adjust,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 22),
        originDateKey: '2026-12-21',
        sourceKey: 'auto:2026-12-21:fajr:undo:1',
      );
      expect(
        autoAddUndoAvailability([undo, movement], movement),
        AutoAddUndoAvailability.alreadyUndone,
      );
    });

    test('بعد قضائها حتى صفر المتبقي: غير متاح', () {
      final movement = auto();
      final paid = QadaMovement(
        id: 2,
        type: QadaMovementType.deduct,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 22),
      );
      expect(
        autoAddUndoAvailability([paid, movement], movement),
        AutoAddUndoAvailability.balanceZero,
      );
    });

    test('قُضيت وبقي متبقٍّ من إضافة أخرى: متاح بخصم المجموع', () {
      final movement = auto();
      final manual = QadaMovement(
        id: 2,
        type: QadaMovementType.add,
        prayer: PrayerId.fajr,
        delta: 5,
        createdAt: DateTime(2026, 12, 20),
      );
      final paid = QadaMovement(
        id: 3,
        type: QadaMovementType.deduct,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 22),
      );
      expect(
        autoAddUndoAvailability([paid, manual, movement], movement),
        AutoAddUndoAvailability.available,
      );
    });

    test('إعادة إضافة بعد تراجع: القديمة منتهية والجديدة متاحة', () {
      final old = auto();
      final undo = QadaMovement(
        id: 2,
        type: QadaMovementType.adjust,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 22),
        originDateKey: '2026-12-21',
        sourceKey: 'auto:2026-12-21:fajr:undo:1',
      );
      final readded = auto(id: 3, source: 'auto:2026-12-21:fajr:readd:1');
      final movements = [readded, undo, old];
      expect(
        autoAddUndoAvailability(movements, old),
        AutoAddUndoAvailability.alreadyUndone,
      );
      expect(
        autoAddUndoAvailability(movements, readded),
        AutoAddUndoAvailability.available,
      );
    });
  });

  test('نتيجة التراجع صادقة: إلغاء ثم لا شيء ثم صفر بعد القضاء', () async {
    final qada = InMemoryQadaRepository();
    final movement = await qada.addAutoMissed(
      prayer: PrayerId.fajr,
      originDateKey: '2026-12-21',
    );
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
      qadaRepository: qada,
    );
    await state.refresh();
    addTearDown(state.dispose);

    expect(
      await state.resolveAutoQadaAsPrayed(movement!),
      AutoQadaUndoOutcome.undone,
    );
    expect(state.qadaBalances[PrayerId.fajr], 0);
    // تكراره لا يدّعي إلغاءً ثانيًا.
    expect(
      await state.resolveAutoQadaAsPrayed(movement),
      AutoQadaUndoOutcome.nothingPending,
    );

    // إضافة ثانية لصلاة أخرى قُضيت قبل تسجيلها مؤدّاة:
    // التسجيل يتم والمتبقي لا يتغير، والنتيجة تقول ذلك.
    final second = await qada.addAutoMissed(
      prayer: PrayerId.dhuhr,
      originDateKey: '2026-12-21',
    );
    await state.loadQada();
    await state.deductQada(PrayerId.dhuhr);
    expect(state.qadaBalances[PrayerId.dhuhr], 0);
    expect(
      await state.resolveAutoQadaAsPrayed(second!),
      AutoQadaUndoOutcome.balanceZero,
    );
    expect(state.qadaBalances[PrayerId.dhuhr], 0);
    expect(
      state.recordFor(DateTime(2026, 12, 21), PrayerId.dhuhr)?.prayed,
      isTrue,
    );
  });

  testWidgets('زر التراجع يختفي بعد قضاء الإضافة التلقائية', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final qada = InMemoryQadaRepository();
    await qada.addAutoMissed(
      prayer: PrayerId.fajr,
      originDateKey: '2026-12-21',
    );
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
      qadaRepository: qada,
    );
    await state.refresh();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: Scaffold(body: QadaScreen(state: state)),
      ),
    );
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('تراجع'), findsOneWidget);

    // قضاء الفائتة يخفي الزر: لا فعل يعرضه مصيره الرفض.
    await state.deductQada(PrayerId.fajr);
    await tester.pump();
    expect(state.qadaBalances[PrayerId.fajr], 0);
    expect(find.text('تراجع'), findsNothing);
  });
}
