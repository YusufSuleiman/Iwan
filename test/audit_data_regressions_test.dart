// اختبارات انحدار دائمة لباجز مراجعة البيانات: قاعدة جزئية،
// إعدادات تالفة الحقول، مقامات سنن/إحصائيات صادقة، ورد بلا
// صفحات وهمية، صدقة بأي إيقاع، مفاتيح تالفة، تصنيف قبل خروج
// الوقت، ثيم معطّل مميّز، وإعادة محاولة مواقيت التاريخ.
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/prayer_schedule_cache.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_classification.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/stats/stats_models.dart';
import 'package:iwan/features/sunnah/sunnah_models.dart';
import 'package:iwan/features/sunnah/sunnah_repository.dart';
import 'package:iwan/features/worship/wird_models.dart';
import 'package:iwan/features/worship/wird_repository.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_prayer_source.dart';

class _FailingRecordsRepository implements RecordsRepository {
  @override
  Future<List<PrayerRecord>> recordsBetween(String from, String to) =>
      throw StateError('قاعدة تالفة');
  @override
  Future<void> upsert(PrayerRecord record) async {}
  @override
  Future<void> delete(String dateKey, PrayerId prayer) async {}
  @override
  Future<void> replaceAll(List<PrayerRecord> records) async {}
}

class _FlakySource implements PrayerTimesSource {
  var calls = 0;
  var failuresLeft = 2;

  @override
  PrayerTimesSourceKind get kind => PrayerTimesSourceKind.local;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    calls++;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError('فشل جلب');
    }
    return FakePrayerSource().fetchMonth(year, month, settings);
  }
}

WorshipCheckIn _charity(String periodKey, String dateKey) => WorshipCheckIn(
  type: WorshipType.charity,
  periodKey: periodKey,
  dateKey: dateKey,
  done: true,
  recordedAt: DateTime(2026, 12, 20),
);

void main() {
  group('partial database', () {
    test('missing tables are recreated, surviving data opens', () async {
      final dir = await Directory.systemTemp.createTemp('iwan_partial');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/iwan.sqlite');

      final raw = RecordsDatabase(NativeDatabase(file));
      await DriftRecordsRepository(raw).upsert(
        PrayerRecord(
          dateKey: '2026-12-20',
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: DateTime(2026, 12, 20, 5),
          prayedAt: DateTime(2026, 12, 20, 5, 10),
        ),
      );
      // قاعدة جزئية: جداول غائبة وعمود غائب، والإصدار كما هو.
      await raw.customStatement('DROP TABLE qada_movement_rows');
      await raw.customStatement('DROP TABLE sunnah_check_in_rows');
      await raw.customStatement(
        'ALTER TABLE prayer_record_rows DROP COLUMN mosque',
      );
      await raw.close();

      final db = RecordsDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final records = await DriftRecordsRepository(db)
          .recordsBetween('2026-12-01', '2026-12-31');
      expect(records, hasLength(1));
      expect(await DriftQadaRepository(db).movements(), isEmpty);
      expect(await DriftSunnahRepository(db).checkIns(), isEmpty);
    });

    test('load failure surfaces an error instead of false empty', () async {
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: _FailingRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
        wirdRepository: InMemoryWirdRepository(),
        sunnahRepository: InMemorySunnahRepository(),
      );
      addTearDown(state.dispose);
      expect(state.dataLoadError, isNull);
      await state.loadRecords();
      expect(state.dataLoadError, isNotNull);
    });
  });

  group('settings decoding', () {
    test('one corrupt field does not wipe the rest', () {
      final settings = AppSettings.fromJson({
        'city': 'Alexandria',
        'remindersEnabled': 'yes',
        'themeId': 42,
        'adjustments': 'broken',
        'latitude': 'north',
        'sunnahEnabled': true,
      });
      expect(settings.city, 'Alexandria');
      expect(settings.sunnahEnabled, isTrue);
      expect(settings.remindersEnabled, isTrue);
      expect(settings.themeId, IwanThemeId.emerald);
      expect(settings.latitude, isNull);
    });

    test('out-of-range coordinates are rejected', () {
      final settings = AppSettings.fromJson({
        'latitude': 999,
        'longitude': -999,
      });
      expect(settings.latitude, isNull);
      expect(settings.longitude, isNull);
      expect(settings.hasCoordinates, isFalse);
      final ok = AppSettings.fromJson({'latitude': 30.0, 'longitude': 31.2});
      expect(ok.hasCoordinates, isTrue);
    });
  });

  group('sunnah denominator', () {
    final schedule = {
      PrayerId.fajr: DateTime(2026, 12, 20, 5),
      PrayerId.sunrise: DateTime(2026, 12, 20, 6, 30),
      PrayerId.dhuhr: DateTime(2026, 12, 20, 12),
      PrayerId.asr: DateTime(2026, 12, 20, 15),
      PrayerId.maghrib: DateTime(2026, 12, 20, 17),
      PrayerId.isha: DateTime(2026, 12, 20, 19),
    };

    test('today counts only what entered its time', () {
      final summary = computeSunnahStats(
        [
          SunnahCheckIn(
            dateKey: '2026-12-19',
            item: SunnahItem.fajrBefore,
            done: true,
            recordedAt: DateTime(2026, 12, 19, 5),
          ),
        ],
        DateTime(2026, 12, 20, 7),
        days: 30,
        todaySchedule: schedule,
      );
      // أمس كاملًا (٧) واليوم فجر وضحى فقط دخل وقتهما.
      expect(summary.possible, 7 + 2);
      expect(summary.perItemPossible[SunnahItem.witr], 1);
    });

    test('first tracking day is not a full seven', () {
      final summary = computeSunnahStats(
        [
          SunnahCheckIn(
            dateKey: '2026-12-20',
            item: SunnahItem.maghribAfter,
            done: true,
            recordedAt: DateTime(2026, 12, 20, 17, 30),
          ),
        ],
        DateTime(2026, 12, 20, 17, 30),
        days: 30,
        todaySchedule: schedule,
      );
      // من راتبة المغرب: هي والوتر وراتبة العشاء لم يدخل
      // وقتها بعد، فالمقام المسجل وحده.
      expect(summary.possible, 1);
      expect(summary.percent, 100);
    });
  });

  group('wird', () {
    test('zeroing and restoring a past day creates no phantom pages', () async {
      final repo = InMemoryWirdRepository(
        state: const WirdState(nextPage: 6),
        entries: [
          WirdDayEntry(
            dateKey: '2026-12-19',
            pages: 20,
            recordedAt: DateTime(2026, 12, 19),
          ),
        ],
      );
      await repo.setDayPages(DateTime(2026, 12, 19), 0);
      expect((await repo.state()).nextPage, 1);
      await repo.setDayPages(DateTime(2026, 12, 19), 20);
      // عاد الموضع لما كان، لا ٢٠ صفحة وهمية فوقه.
      expect((await repo.state()).nextPage, 6);
    });

    test('day pages are capped at the backup import limit', () async {
      final repo = InMemoryWirdRepository();
      await repo.setDayPages(DateTime(2026, 12, 20), 999999);
      final entries = await repo.entries();
      expect(entries.single.pages, maxWirdDayPages);
    });

    test('parseLocalizedInt rejects sign and decimal point', () {
      expect(parseLocalizedInt('-5'), isNull);
      expect(parseLocalizedInt('1.5'), isNull);
      expect(parseLocalizedInt('١٫٥'), isNull);
      expect(parseLocalizedInt('٥'), 5);
      expect(parseLocalizedInt('12'), 12);
    });
  });

  group('charity cadence switch', () {
    test('done under either cadence counts for the current period', () {
      final today = DateTime(2026, 12, 20);
      final weekly = [_charity(charityWeekKey(today), '2026-12-20')];
      final monthly = [_charity(charityMonthKey(today), '2026-12-20')];
      expect(charityDoneForDate(weekly, today), isTrue);
      expect(charityDoneForDate(monthly, today), isTrue);
      // والإحصائية بعد التبديل لأي إيقاع تراها.
      for (final cadence in CharityCadence.values) {
        final settings = AppSettings(charityCadence: cadence);
        expect(charityDoneInLastPeriods(weekly, today, settings), 1);
        expect(charityDoneInLastPeriods(monthly, today, settings), 1);
        final stats = computeWorshipStats(weekly, settings, today);
        expect(stats.charityDone, 1);
      }
    });

    test('undo clears both cadence keys', () async {
      final worship = InMemoryWorshipRepository();
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: worship,
        wirdRepository: InMemoryWirdRepository(),
        sunnahRepository: InMemorySunnahRepository(),
        initialSettings: const AppSettings(
          charityCadence: CharityCadence.monthly,
        ),
      );
      addTearDown(state.dispose);
      final today = DateTime.now();
      await worship.setDone(
        WorshipType.charity,
        charityWeekKey(today),
        today,
        true,
      );
      await state.loadWorship();
      expect(state.charityDoneFor(today), isTrue);
      await state.setCharityDone(today, false);
      expect(state.charityDoneFor(today), isFalse);
    });
  });

  group('corrupt keys and rows', () {
    test('stats skip garbage keys instead of crashing', () {
      final checkIns = [
        _charity('charity:week:garbage', '2026-12-20'),
        _charity('charity:month:2026-13', 'not-a-date'),
        WorshipCheckIn(
          type: WorshipType.fasting,
          periodKey: 'fasting:day:2026-12',
          dateKey: '2026-12-20',
          done: true,
          recordedAt: DateTime(2026, 12, 20),
        ),
        WorshipCheckIn(
          type: WorshipType.fasting,
          periodKey: 'x',
          dateKey: '2026-12-20',
          done: true,
          recordedAt: DateTime(2026, 12, 20),
        ),
      ];
      final today = DateTime(2026, 12, 20);
      expect(charityPeriodStart('charity:week:garbage'), isNull);
      expect(fastingDoneInLastWeeks(checkIns, today), 0);
      expect(fastingDoneInMonth(checkIns, 2026, 12), 0);
      final stats = computeWorshipStats(
        checkIns,
        const AppSettings(),
        today,
        wirdEntries: [
          WirdDayEntry(
            dateKey: '2026-12',
            pages: -50,
            recordedAt: DateTime(2026, 12, 20),
          ),
        ],
      );
      expect(stats.wirdPages30, 0);
      // سنن بمفتاح تالف وسجل صلاة بمفتاح ناقص لا يُسقطان شيئًا.
      final sunnah = computeSunnahStats([
        SunnahCheckIn(
          dateKey: '2026-12',
          item: SunnahItem.witr,
          done: true,
          recordedAt: DateTime(2026, 12, 20),
        ),
      ], today);
      expect(sunnah.hasData, isFalse);
      final prayer = computePrayerStats([
        PrayerRecord(
          dateKey: '2026-12',
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: DateTime(2026, 12, 1, 5),
        ),
      ], today);
      expect(prayer.due, 0);
    });

    test('unknown types are skipped at read, not renamed', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        "INSERT INTO worship_check_in_rows "
        "(type, period_key, date_key, done, recorded_at_ms) VALUES "
        "('mystery', 'charity:week:2026-12-14', '2026-12-20', 1, 1), "
        "('charity', 'charity:week:garbage', '2026-12-20', 1, 2)",
      );
      await db.customStatement(
        "INSERT INTO prayer_record_rows "
        "(date_key, prayer, prayed, scheduled_at_ms) VALUES "
        "('2026-12-20', 'mystery', 1, 1), ('2026-12', 'fajr', 1, 2)",
      );
      await db.customStatement(
        "INSERT INTO wird_day_rows (date_key, pages, recorded_at_ms) "
        "VALUES ('2026-12-20', -7, 1), ('garbage', 5, 2)",
      );
      expect(await DriftWorshipRepository(db).checkIns(), isEmpty);
      expect(
        await DriftRecordsRepository(db)
            .recordsBetween('2026-01-01', '2026-12-31'),
        isEmpty,
      );
      final wird = await DriftWirdRepository(db).entries();
      expect(wird.single.pages, 0);
    });
  });

  group('honest stats display values', () {
    test('trend bucket of entered prayers only is not complete', () {
      final today = DateTime(2026, 12, 20);
      expect(
        TrendBucket(start: today, end: today, prayed: 2, due: 2).isComplete,
        isFalse,
      );
      expect(
        TrendBucket(start: today, end: today, prayed: 5, due: 5).isComplete,
        isTrue,
      );
    });

    test('current streak does not cross incomplete yesterday isha', () {
      PrayerRecord rec(DateTime day, PrayerId prayer, {bool prayed = true}) =>
          PrayerRecord(
            dateKey: dateKeyOf(day),
            prayer: prayer,
            prayed: prayed,
            scheduledAt: DateTime(day.year, day.month, day.day, 12),
            prayedAt: prayed
                ? DateTime(day.year, day.month, day.day, 12, 10)
                : null,
          );
      final records = <PrayerRecord>[
        for (var offset = 4; offset >= 2; offset--)
          for (final prayer in PrayerId.obligatory)
            rec(DateTime(2026, 12, 20 - offset), prayer),
        // أمس: أربع مؤدّاة والعشاء غير مسجلة ووقتها مفتوح
        // (الآن بعد منتصف الليل وقبل فجر اليوم).
        for (final prayer in PrayerId.obligatory.take(4))
          rec(DateTime(2026, 12, 19), prayer),
      ];
      final schedule = {
        PrayerId.fajr: DateTime(2026, 12, 20, 5),
        PrayerId.sunrise: DateTime(2026, 12, 20, 6, 30),
        PrayerId.dhuhr: DateTime(2026, 12, 20, 12),
        PrayerId.asr: DateTime(2026, 12, 20, 15),
        PrayerId.maghrib: DateTime(2026, 12, 20, 17),
        PrayerId.isha: DateTime(2026, 12, 20, 19),
      };
      final stats = computePrayerStats(
        records,
        DateTime(2026, 12, 20, 2),
        todaySchedule: schedule,
      );
      expect(stats.currentCompleteStreak, 0);
      expect(stats.bestCompleteStreak, 3);
    });
  });

  group('classification gates', () {
    final day = DayPrayerTimes(
      date: DateTime(2026, 12, 20),
      times: {
        PrayerId.fajr: DateTime(2026, 12, 20, 5),
        PrayerId.sunrise: DateTime(2026, 12, 20, 6, 30),
        PrayerId.dhuhr: DateTime(2026, 12, 20, 12),
        PrayerId.asr: DateTime(2026, 12, 20, 15),
        PrayerId.maghrib: DateTime(2026, 12, 20, 17),
        PrayerId.isha: DateTime(2026, 12, 20, 19),
      },
    );

    test('explicit not-prayed before window end is not missed', () {
      final record = PrayerRecord(
        dateKey: '2026-12-20',
        prayer: PrayerId.dhuhr,
        prayed: false,
        scheduledAt: DateTime(2026, 12, 20, 12),
      );
      expect(
        classifyPrayerRecord(record, day: day, now: DateTime(2026, 12, 20, 13)),
        PrayerTimingCategory.pending,
      );
      expect(
        classifyPrayerRecord(record, day: day, now: DateTime(2026, 12, 20, 16)),
        PrayerTimingCategory.missed,
      );
    });

    test('prayed hours before adhan is not on time', () {
      final record = PrayerRecord(
        dateKey: '2026-12-20',
        prayer: PrayerId.dhuhr,
        prayed: true,
        scheduledAt: DateTime(2026, 12, 20, 12),
        prayedAt: DateTime(2026, 12, 20, 8),
      );
      expect(
        classifyPrayerRecord(record, day: day, now: DateTime(2026, 12, 20, 13)),
        PrayerTimingCategory.beforeTime,
      );
    });
  });

  group('theme disabled states and unrecorded contrast', () {
    double contrast(Color a, Color b) {
      double luminance(Color c) {
        double channel(double v) => v <= 0.03928
            ? v / 12.92
            : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
        return 0.2126 * channel(c.r) +
            0.7152 * channel(c.g) +
            0.0722 * channel(c.b);
      }

      final la = luminance(a);
      final lb = luminance(b);
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    test('unrecorded segment contrasts with card in every theme', () {
      for (final id in IwanThemeId.values) {
        for (final brightness in Brightness.values) {
          final palette = iwanPalette(id, brightness);
          expect(
            contrast(palette.unrecorded, palette.card),
            greaterThanOrEqualTo(3.0),
            reason: '$id $brightness',
          );
        }
      }
    });

    test('segmented/switch/checkbox/radio disabled differ from enabled', () {
      for (final theme in [iwanLightTheme(), iwanDarkTheme()]) {
        final segmented = theme.segmentedButtonTheme.style!;
        for (final selected in [
          <WidgetState>{},
          {WidgetState.selected},
        ]) {
          expect(
            segmented.backgroundColor!.resolve({
              ...selected,
              WidgetState.disabled,
            }),
            isNot(segmented.backgroundColor!.resolve(selected)),
          );
          expect(
            segmented.foregroundColor!.resolve({
              ...selected,
              WidgetState.disabled,
            }),
            isNot(segmented.foregroundColor!.resolve(selected)),
          );
        }
        final switchTheme = theme.switchTheme;
        for (final selected in [
          <WidgetState>{},
          {WidgetState.selected},
        ]) {
          expect(
            switchTheme.trackColor!.resolve({
              ...selected,
              WidgetState.disabled,
            }),
            isNot(switchTheme.trackColor!.resolve(selected)),
          );
          expect(
            switchTheme.thumbColor!.resolve({
              ...selected,
              WidgetState.disabled,
            }),
            isNot(switchTheme.thumbColor!.resolve(selected)),
          );
        }
        expect(
          theme.checkboxTheme.fillColor!.resolve({
            WidgetState.selected,
            WidgetState.disabled,
          }),
          isNot(theme.checkboxTheme.fillColor!.resolve({WidgetState.selected})),
        );
        expect(
          theme.radioTheme.fillColor!.resolve({
            WidgetState.selected,
            WidgetState.disabled,
          }),
          isNot(theme.radioTheme.fillColor!.resolve({WidgetState.selected})),
        );
        expect(
          theme.radioTheme.fillColor!.resolve({WidgetState.disabled}),
          isNot(theme.radioTheme.fillColor!.resolve({})),
        );
      }
    });
  });

  test('failed history fetch is retried, not frozen for the session', () async {
    final source = _FlakySource();
    final cache = PrayerScheduleCache(
      prayerRepository: PrayerRepository(localSource: source),
      recordsRepository: InMemoryRecordsRepository(),
    );
    const settings = AppSettings(source: PrayerTimesSourceKind.local);
    await cache.ensureHistoryTimes(settings);
    expect(cache.historyMonths, isEmpty);
    await cache.ensureHistoryTimes(settings);
    expect(cache.historyMonths, hasLength(2));
  });

  test('deeply nested backup is rejected as BackupException', () {
    final raw = '[' * 200000 + ']' * 200000;
    expect(() => IwanBackup.decode(raw), throwsA(isA<BackupException>()));
  });
}
