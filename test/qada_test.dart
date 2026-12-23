import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_screen.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

void main() {
  SharedPreferences.setMockInitialValues({});
  group('qadaAddPreview conversion', () {
    test('specific prayer counts pass through, negatives clamp to zero', () {
      final preview = qadaAddPreview(
        mode: QadaAddMode.prayers,
        prayerCounts: {PrayerId.fajr: 7, PrayerId.isha: -3},
      );
      expect(preview[PrayerId.fajr], 7);
      expect(preview[PrayerId.dhuhr], 0);
      expect(preview[PrayerId.isha], 0);
    });

    test('days add one of each prayer per day', () {
      final preview = qadaAddPreview(mode: QadaAddMode.days, days: 3);
      for (final prayer in PrayerId.obligatory) {
        expect(preview[prayer], 3);
      }
    });

    test('months default to 30 days and respect editable days-per-month', () {
      final standard = qadaAddPreview(mode: QadaAddMode.months, months: 3);
      expect(standard[PrayerId.fajr], 90);

      final edited = qadaAddPreview(
        mode: QadaAddMode.months,
        months: 3,
        daysPerMonth: 29,
      );
      expect(edited[PrayerId.fajr], 87);
      expect(edited.values.fold(0, (a, b) => a + b), 87 * 5);
    });

    test('huge inputs cap per prayer instead of overflowing', () {
      // ضرب شهور ضخمة في أيام شهر ضخمة كان يفيض ويلتف سالبًا.
      final months = qadaAddPreview(
        mode: QadaAddMode.months,
        months: 1 << 62,
        daysPerMonth: 1 << 62,
      );
      for (final prayer in PrayerId.obligatory) {
        expect(months[prayer], maxQadaAddPerPrayer);
      }
      final days = qadaAddPreview(mode: QadaAddMode.days, days: 1 << 62);
      expect(days[PrayerId.fajr], maxQadaAddPerPrayer);
      final prayers = qadaAddPreview(
        mode: QadaAddMode.prayers,
        prayerCounts: {PrayerId.fajr: 1 << 62},
      );
      expect(prayers[PrayerId.fajr], maxQadaAddPerPrayer);
      // المجموع الكلي لا يفيض أيضًا.
      expect(months.values.fold(0, (a, b) => a + b), maxQadaAddPerPrayer * 5);
      // السالب ما زال صفرًا في كل وضع.
      expect(
        qadaAddPreview(
          mode: QadaAddMode.months,
          months: -5,
          daysPerMonth: 30,
        )[PrayerId.fajr],
        0,
      );
    });
  });

  group('parseLocalizedInt', () {
    test('reads Arabic-Indic, Western, and mixed input', () {
      expect(parseLocalizedInt('٩٠'), 90);
      expect(parseLocalizedInt('90'), 90);
      expect(parseLocalizedInt(' ٣ أيام '), 3);
      expect(parseLocalizedInt(''), isNull);
      expect(parseLocalizedInt('لا أرقام'), isNull);
    });
  });

  group('QadaBalances derivation', () {
    test('balances, progress, and suggestion derive from the log', () {
      final now = DateTime(2026, 12, 18);
      QadaMovement m(QadaMovementType type, PrayerId p, int delta) =>
          QadaMovement(type: type, prayer: p, delta: delta, createdAt: now);
      final balances = QadaBalances.fromMovements([
        m(QadaMovementType.add, PrayerId.fajr, 30),
        m(QadaMovementType.add, PrayerId.dhuhr, 30),
        m(QadaMovementType.deduct, PrayerId.fajr, -1),
        m(QadaMovementType.deduct, PrayerId.fajr, -1),
        m(QadaMovementType.adjust, PrayerId.dhuhr, -5),
      ]);
      expect(balances[PrayerId.fajr], 28);
      expect(balances[PrayerId.dhuhr], 25);
      expect(balances.totalRemaining, 53);
      expect(balances.totalAdded, 60);
      expect(balances.totalPaid, 2);
      expect(balances.progress, closeTo(2 / 60, 0.0001));
      expect(balances.suggestedNext, PrayerId.fajr);
    });

    test('suggestion ties break by chronological order, empty is null', () {
      final now = DateTime(2026, 12, 18);
      final balances = QadaBalances.fromMovements([
        QadaMovement(
          type: QadaMovementType.add,
          prayer: PrayerId.isha,
          delta: 10,
          createdAt: now,
        ),
        QadaMovement(
          type: QadaMovementType.add,
          prayer: PrayerId.asr,
          delta: 10,
          createdAt: now,
        ),
      ]);
      expect(balances.suggestedNext, PrayerId.asr);
      expect(QadaBalances.fromMovements(const []).suggestedNext, isNull);
      expect(QadaBalances.fromMovements(const []).progress, isNull);
    });

    test('auto-add undo subtracts from progress denominator', () {
      final now = DateTime(2026, 12, 18);
      QadaMovement m(
        QadaMovementType type,
        int delta, {
        String? sourceKey,
        String? originDateKey,
      }) => QadaMovement(
        type: type,
        prayer: PrayerId.fajr,
        delta: delta,
        createdAt: now,
        sourceKey: sourceKey,
        originDateKey: originDateKey,
      );
      final balances = QadaBalances.fromMovements([
        m(QadaMovementType.add, 10),
        m(
          QadaMovementType.autoAdd,
          1,
          sourceKey: 'auto:2026-12-17:fajr',
          originDateKey: '2026-12-17',
        ),
        // صلّاها ونسي التسجيل: التراجع يلغي الإضافة التلقائية.
        m(
          QadaMovementType.adjust,
          -1,
          sourceKey: 'auto:2026-12-17:fajr:undo:2',
          originDateKey: '2026-12-17',
        ),
        m(QadaMovementType.deduct, -1),
      ]);
      expect(balances[PrayerId.fajr], 9);
      expect(balances.totalAdded, 10);
      expect(balances.totalPaid, 1);
      expect(balances.progress, closeTo(0.1, 0.0001));

      // إضافة تلقائية وتراجعها وحدهما: لا مقام تقدم أصلًا.
      final undoneOnly = QadaBalances.fromMovements([
        m(
          QadaMovementType.autoAdd,
          1,
          sourceKey: 'auto:2026-12-17:fajr',
          originDateKey: '2026-12-17',
        ),
        m(
          QadaMovementType.adjust,
          -1,
          sourceKey: 'auto:2026-12-17:fajr:undo:1',
          originDateKey: '2026-12-17',
        ),
      ]);
      expect(undoneOnly.totalAdded, 0);
      expect(undoneOnly.progress, isNull);
      expect(undoneOnly.totalRemaining, 0);
    });
  });

  group('DriftQadaRepository', () {
    late RecordsDatabase db;
    late DriftQadaRepository repo;

    setUp(() {
      db = RecordsDatabase(NativeDatabase.memory());
      repo = DriftQadaRepository(db);
    });
    tearDown(() => db.close());

    test('add, deduct, undo, adjust, and log ordering', () async {
      await repo.addBalances(
        qadaAddPreview(mode: QadaAddMode.days, days: 2),
        note: 'تقدير أولي',
      );
      var balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances.totalRemaining, 10);

      final deduction = await repo.deduct(PrayerId.fajr);
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 1);
      expect(balances.totalPaid, 1);

      // التراجع عن الخصم بحذف حركته.
      await repo.deleteMovement(deduction.id!);
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 2);
      expect(balances.totalPaid, 0);

      await repo.adjust(PrayerId.fajr, 3, note: 'تذكّرت أيامًا أخرى');
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 5);

      // السجل الأحدث أولًا.
      final movements = await repo.movements();
      expect(movements.first.type, QadaMovementType.adjust);
      expect(movements.first.note, 'تذكّرت أيامًا أخرى');
      for (var i = 1; i < movements.length; i++) {
        expect(
          movements[i - 1].createdAt.isAfter(movements[i].createdAt) ||
              movements[i - 1].createdAt.isAtSameMomentAs(
                movements[i].createdAt,
              ),
          isTrue,
        );
      }
    });

    test('negative-balance guard: deduct, adjust, delete', () async {
      // خصم من رصيد صفر مرفوض.
      await expectLater(
        repo.deduct(PrayerId.maghrib),
        throwsA(isA<QadaBalanceException>()),
      );

      await repo.addBalances({PrayerId.maghrib: 1});
      // تعديل يجعل الرصيد سالبًا مرفوض، وصفر مرفوض.
      await expectLater(
        repo.adjust(PrayerId.maghrib, -2),
        throwsA(isA<QadaBalanceException>()),
      );
      await expectLater(
        repo.adjust(PrayerId.maghrib, 0),
        throwsA(isA<QadaBalanceException>()),
      );

      await repo.deduct(PrayerId.maghrib);
      // حذف حركة الإضافة بعد الخصم يجعل الرصيد سالبًا: مرفوض.
      final movements = await repo.movements();
      final addMovement = movements.firstWhere(
        (m) => m.type == QadaMovementType.add,
      );
      await expectLater(
        repo.deleteMovement(addMovement.id!),
        throwsA(isA<QadaBalanceException>()),
      );
      final balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.maghrib], 0);
    });

    test('concurrent deduct/adjust/delete never go negative', () async {
      await repo.addBalances({PrayerId.fajr: 2});
      // خمسة خصوم متزامنة على رصيد ٢: اثنان فقط ينجحان.
      final deductResults = await Future.wait([
        for (var i = 0; i < 5; i++)
          repo
              .deduct(PrayerId.fajr)
              .then<Object?>((_) => null)
              .onError<QadaBalanceException>((e, _) => e),
      ]);
      expect(deductResults.whereType<QadaBalanceException>(), hasLength(3));
      var balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.fajr], 0);

      // تعديلات متزامنة سالبة على رصيد ١: واحد فقط ينجح.
      await repo.addBalances({PrayerId.dhuhr: 1});
      final adjustResults = await Future.wait([
        for (var i = 0; i < 3; i++)
          repo
              .adjust(PrayerId.dhuhr, -1)
              .then<Object?>((_) => null)
              .onError<QadaBalanceException>((e, _) => e),
      ]);
      expect(adjustResults.whereType<QadaBalanceException>(), hasLength(2));
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.dhuhr], 0);

      // حذف حركة الإضافة متزامنًا مع خصم على رصيدها الوحيد:
      // أيًّا سبق، الرصيد لا يسلب أبدًا.
      await repo.addBalances({PrayerId.asr: 1});
      final addMovement = (await repo.movements()).firstWhere(
        (m) => m.type == QadaMovementType.add && m.prayer == PrayerId.asr,
      );
      final raceResults = await Future.wait([
        repo
            .deleteMovement(addMovement.id!)
            .then<Object?>((_) => null)
            .onError<QadaBalanceException>((e, _) => e),
        repo
            .deduct(PrayerId.asr)
            .then<Object?>((_) => null)
            .onError<QadaBalanceException>((e, _) => e),
      ]);
      // واحد ينجح والآخر يُرفض بحارس الرصيد.
      expect(raceResults.whereType<QadaBalanceException>(), hasLength(1));
      balances = QadaBalances.fromMovements(await repo.movements());
      expect(balances[PrayerId.asr], 0);
    });
  });

  group('schema migration v1 -> v2', () {
    test('existing records survive and qada table is created', () async {
      // نبني ملف قاعدة بحالة v1: جدول السجلات فقط وuser_version = 1.
      final dir = await Directory.systemTemp.createTemp('iwan_migration');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/iwan.sqlite');

      final rawDb = RecordsDatabase(NativeDatabase(file));
      await rawDb.customStatement('DROP TABLE IF EXISTS qada_movement_rows');
      await rawDb.customStatement(
        "INSERT INTO prayer_record_rows VALUES "
        "('2026-12-18', 'fajr', 1, 1000, 2000, 1)",
      );
      await rawDb.customStatement('PRAGMA user_version = 1');
      await rawDb.close();

      // إعادة الفتح تُشغّل الترقية من v1 إلى الإصدار الحالي.
      final migrated = RecordsDatabase(NativeDatabase(file));
      addTearDown(migrated.close);
      expect(migrated.schemaVersion, 6);
      final records = await migrated.select(migrated.prayerRecordRows).get();
      expect(records, hasLength(1));
      expect(records.single.prayer, 'fajr');
      // جدول القضاء موجود وفارغ وقابل للكتابة.
      final qada = DriftQadaRepository(migrated);
      expect(await qada.movements(), isEmpty);
      await qada.addBalances({PrayerId.fajr: 2});
      expect(await qada.movements(), hasLength(1));
    });
  });

  group('Qada tab widget', () {
    testWidgets('seeded balances show and quick deduct works with undo', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final qada = InMemoryQadaRepository([
        for (final prayer in PrayerId.obligatory)
          QadaMovement(
            type: QadaMovementType.add,
            prayer: prayer,
            delta: 30,
            createdAt: now.subtract(const Duration(days: 10)),
          ),
        QadaMovement(
          type: QadaMovementType.deduct,
          prayer: PrayerId.fajr,
          delta: -1,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ]);
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: qada,
      );
      await state.refresh();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          home: Scaffold(body: QadaScreen(state: state)),
        ),
      );
      await tester.pump();

      // المتبقي ١٤٩، والفجر ٢٩، والاقتراح للظهر (أكبر رصيد ٣٠).
      expect(find.text('المتبقي عليك من القضاء'), findsOneWidget);
      expect(find.text('١٤٩'), findsOneWidget);
      // صف الفجر أسفل الشاشة في قائمة كسولة؛ نمرّر حتى يظهر.
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('متبقٍّ ٢٩'), findsOneWidget);
      expect(find.textContaining('اقتراح اليوم: الظهر'), findsOneWidget);

      // خصم سريع من بطاقة الاقتراح ثم تراجع من الشريط.
      await tester.tap(find.text('سجّلت قضاء').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.qadaBalances[PrayerId.dhuhr], 29);
      expect(find.text('تراجع'), findsOneWidget);

      await tester.tap(find.text('تراجع'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.qadaBalances[PrayerId.dhuhr], 30);
    });
  });
}
