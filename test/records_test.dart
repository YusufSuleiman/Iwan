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
  });

  group('computeStats', () {
    final today = DateTime(2026, 12, 18);

    test('empty records give calm empty stats', () {
      final stats = computeStats(const [], today);
      expect(stats.hasData, isFalse);
      expect(stats.completion7, isNull);
      expect(stats.mostDelayed, isNull);
    });

    test('completion, mosque, average delay, most delayed', () {
      final records = <PrayerRecord>[];
      // ٧ أيام كاملة ما عدا عشاء اليوم، الفجر متأخر ٤٠ دقيقة دائمًا،
      // ونصف الصلوات في المسجد تقريبًا (الفجر والظهر).
      for (var offset = 6; offset >= 0; offset--) {
        final day = today.subtract(Duration(days: offset));
        for (final prayer in PrayerId.obligatory) {
          if (offset == 0 && prayer == PrayerId.isha) continue;
          records.add(
            _record(
              day,
              prayer,
              delayMinutes: prayer == PrayerId.fajr ? 40 : 10,
              mosque: prayer == PrayerId.fajr || prayer == PrayerId.dhuhr,
            ),
          );
        }
      }
      final stats = computeStats(records, today);
      expect(stats.hasData, isTrue);
      // ٣٤ من ٣٥.
      expect(stats.completion7, closeTo(34 / 35 * 100, 0.01));
      // المقام يبدأ من أول سجل، فالنسبة نفسها لآخر ٣٠ يومًا.
      expect(stats.completion30, closeTo(34 / 35 * 100, 0.01));
      expect(stats.averageDelay[PrayerId.fajr], 40);
      expect(stats.averageDelay[PrayerId.asr], 10);
      expect(stats.mostDelayed, PrayerId.fajr);
      // ١٤ من ٣٤ في المسجد.
      expect(stats.mosquePercent, closeTo(14 / 34 * 100, 0.01));
      expect(stats.completionByPrayer[PrayerId.fajr], 100);
      expect(stats.completionByPrayer[PrayerId.isha], closeTo(6 / 7 * 100, 0.01));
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
    expect(find.textContaining('بعد الأذان بـ٢٥ دقيقة'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('تراجع'), findsNothing);
    expect(state.recordFor(now, PrayerId.fajr), isNull);
    final stored = await records.recordsBetween(
      dateKeyOf(now),
      dateKeyOf(now),
    );
    expect(stored, isEmpty);
  });
}
