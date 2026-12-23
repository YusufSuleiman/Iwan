// اختبارات السنن اليومية الاختيارية: مغلقة افتراضيًا وتختفي
// تمامًا عند إغلاقها، تسجيل يومي محفوظ، اختيار راتبة الظهر
// القبلية ٤/٢، إحصاء منفصل عن الفرائض، ونسخ احتياطي ذهابًا
// وعودة مع توافق النسخ القديمة (ترجع مغلقة).
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/settings/settings_screen.dart';
import 'package:iwan/features/stats/stats_models.dart';
import 'package:iwan/features/sunnah/sunnah_models.dart';
import 'package:iwan/features/sunnah/sunnah_repository.dart';
import 'package:iwan/features/today/today_screen.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

SunnahCheckIn _checkIn(DateTime date, SunnahItem item, {bool done = true}) =>
    SunnahCheckIn(
      dateKey: dateKeyOf(date),
      item: item,
      done: done,
      recordedAt: DateTime(date.year, date.month, date.day, 21),
    );

AppState _state({
  AppSettings settings = const AppSettings(),
  InMemorySunnahRepository? sunnahRepository,
  List<PrayerRecord> records = const [],
}) => AppState(
  repository: PrayerRepository(apiSource: FakePrayerSource()),
  recordsRepository: InMemoryRecordsRepository(records),
  qadaRepository: InMemoryQadaRepository(),
  worshipRepository: InMemoryWorshipRepository(),
  sunnahRepository: sunnahRepository ?? InMemorySunnahRepository(),
  initialSettings: settings,
);

Widget _harness(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: iwanLightTheme(),
  home: Scaffold(body: child),
);

void main() {
  SharedPreferences.setMockInitialValues({});

  group('settings', () {
    test('off by default, dhuhr-before defaults to 4', () {
      const settings = AppSettings();
      expect(settings.sunnahEnabled, isFalse);
      expect(settings.sunnahDhuhrBeforeRakats, 4);
    });

    test('old settings json (no sunnah keys) defaults off / 4', () {
      final settings = AppSettings.fromJson(const {'city': 'Cairo'});
      expect(settings.sunnahEnabled, isFalse);
      expect(settings.sunnahDhuhrBeforeRakats, 4);
    });

    test('dhuhr-before config round-trips; invalid value falls back to 4', () {
      const settings = AppSettings(
        sunnahEnabled: true,
        sunnahDhuhrBeforeRakats: 2,
      );
      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored.sunnahEnabled, isTrue);
      expect(restored.sunnahDhuhrBeforeRakats, 2);
      expect(
        AppSettings.fromJson(const {'sunnahDhuhrBeforeRakats': 3})
            .sunnahDhuhrBeforeRakats,
        4,
      );
      expect(
        settings.copyWith(sunnahDhuhrBeforeRakats: 4).sunnahDhuhrBeforeRakats,
        4,
      );
    });

    test('rawatib rakats follow the dhuhr-before choice', () {
      expect(rawatibDailyRakats(4), 12);
      expect(rawatibDailyRakats(2), 10);
      expect(SunnahItem.dhuhrBefore.rakats(dhuhrBeforeRakats: 4), 4);
      expect(SunnahItem.dhuhrBefore.rakats(dhuhrBeforeRakats: 2), 2);
      for (final item in [
        SunnahItem.fajrBefore,
        SunnahItem.dhuhrAfter,
        SunnahItem.maghribAfter,
        SunnahItem.ishaAfter,
      ]) {
        expect(item.rakats(dhuhrBeforeRakats: 4), 2, reason: item.name);
        expect(item.isRawatib, isTrue);
      }
      expect(SunnahItem.duha.rakats(dhuhrBeforeRakats: 4), isNull);
      expect(SunnahItem.witr.rakats(dhuhrBeforeRakats: 4), isNull);
      expect(SunnahItem.duha.isRawatib, isFalse);
      expect(SunnahItem.witr.isRawatib, isFalse);
      // لا راتبة للعصر: سبع سنن يومية فقط.
      expect(SunnahItem.values, hasLength(7));
    });
  });

  group('persistence', () {
    test('drift check-in persists, undo keeps a done=false trace', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftSunnahRepository(db);
      final today = DateTime(2026, 12, 20);

      await repo.setDone(today, SunnahItem.fajrBefore, true);
      await repo.setDone(today, SunnahItem.witr, true);
      // مستودع جديد على القاعدة نفسها يرى التسجيلات.
      var all = await DriftSunnahRepository(db).checkIns();
      expect(all, hasLength(2));
      expect(sunnahDoneOn(all, today, SunnahItem.fajrBefore), isTrue);
      expect(sunnahDoneCountOn(all, today), 2);

      await repo.setDone(today, SunnahItem.fajrBefore, false);
      all = await repo.checkIns();
      expect(all, hasLength(2));
      expect(sunnahDoneOn(all, today, SunnahItem.fajrBefore), isFalse);
      expect(sunnahDoneCountOn(all, today), 1);

      await repo.replaceAll([_checkIn(today, SunnahItem.duha)]);
      all = await repo.checkIns();
      expect(all.single.item, SunnahItem.duha);
    });

    test('migration v4 -> v5 keeps data and creates sunnah table', () async {
      final dir = await Directory.systemTemp.createTemp('iwan_migration5');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/iwan.sqlite');

      final rawDb = RecordsDatabase(NativeDatabase(file));
      await rawDb.customStatement('DROP TABLE IF EXISTS sunnah_check_in_rows');
      await rawDb.customStatement(
        'INSERT INTO prayer_record_rows '
        '(date_key, prayer, prayed, scheduled_at_ms, prayed_at_ms, mosque) '
        "VALUES ('2026-12-19', 'fajr', 1, 1000, 2000, 0)",
      );
      await rawDb.customStatement('PRAGMA user_version = 4');
      await rawDb.close();

      final migrated = RecordsDatabase(NativeDatabase(file));
      addTearDown(migrated.close);
      expect(migrated.schemaVersion, 6);
      final records = await migrated.select(migrated.prayerRecordRows).get();
      expect(records, hasLength(1));
      final repo = DriftSunnahRepository(migrated);
      expect(await repo.checkIns(), isEmpty);
      await repo.setDone(DateTime(2026, 12, 20), SunnahItem.duha, true);
      expect(await repo.checkIns(), hasLength(1));
    });

    test(
      'app state loads and toggles check-ins through the repository',
      () async {
        final repo = InMemorySunnahRepository();
        final state = _state(
          settings: const AppSettings(sunnahEnabled: true),
          sunnahRepository: repo,
        );
        final today = DateTime.now();
        await state.setSunnahDone(today, SunnahItem.maghribAfter, true);
        expect(state.sunnahDoneFor(today, SunnahItem.maghribAfter), isTrue);
        expect(state.sunnahDoneCountFor(today), 1);
        expect(await repo.checkIns(), hasLength(1));

        // إعادة تحميل من المستودع (كما بعد إعادة تشغيل التطبيق).
        final reloaded = _state(
          settings: const AppSettings(sunnahEnabled: true),
          sunnahRepository: repo,
        );
        await reloaded.loadSunnah();
        expect(reloaded.sunnahDoneFor(today, SunnahItem.maghribAfter), isTrue);
      },
    );
  });

  group('stats separation', () {
    final now = DateTime(2026, 12, 20, 21);

    test('sunnah summary counts only sunnah, from first tracked day', () {
      final checkIns = [
        // قبل الفترة: لا يدخل العدّ، لكنه يثبت أن التتبع أقدم.
        _checkIn(DateTime(2026, 11, 1), SunnahItem.witr),
        // يوم مكتمل قبل يومين.
        for (final item in SunnahItem.values)
          _checkIn(DateTime(2026, 12, 18), item),
        // أمس: رواتب فقط، واليوم: فجر وضحى، وتراجع لا يُعدّ.
        _checkIn(DateTime(2026, 12, 19), SunnahItem.fajrBefore),
        _checkIn(DateTime(2026, 12, 19), SunnahItem.dhuhrBefore),
        _checkIn(DateTime(2026, 12, 20), SunnahItem.fajrBefore),
        _checkIn(DateTime(2026, 12, 20), SunnahItem.duha),
        _checkIn(DateTime(2026, 12, 20), SunnahItem.witr, done: false),
      ];
      final summary = computeSunnahStats(checkIns, now, days: 30);
      // المقام من بداية الفترة لأن التتبع أقدم منها.
      expect(summary.trackedDays, 30);
      expect(summary.done, 7 + 2 + 2);
      // اليوم بلا مواقيت: مقامه المسجل تمّ فقط، لا سبع كاملة
      // من منتصف الليل تعاقب سنن لم يدخل وقتها.
      expect(summary.possible, 29 * 7 + 2);
      expect(summary.percent, closeTo(11 / 205 * 100, 0.001));
      expect(summary.rawatibDone, 5 + 2 + 1);
      expect(summary.completeDays, 1);
      expect(summary.perItem[SunnahItem.fajrBefore], 3);
      expect(summary.perItem[SunnahItem.witr], 1);
    });

    test('denominator starts at first check-in, empty has no percent', () {
      final summary = computeSunnahStats(
        [_checkIn(DateTime(2026, 12, 19), SunnahItem.duha)],
        now,
        days: 30,
      );
      expect(summary.trackedDays, 2);
      // يوم البدء من أول سنة سُجّلت (الضحى: ست سنن)، واليوم
      // بلا مواقيت ولا تسجيل خارج المقام.
      expect(summary.possible, 6);
      expect(summary.percent, closeTo(1 / 6 * 100, 0.001));

      final empty = computeSunnahStats(const [], now, days: 30);
      expect(empty.hasData, isFalse);
      expect(empty.percent, isNull);
    });

    test('fard percentages are identical with or without sunnah data', () {
      final today = DateTime(2026, 12, 20);
      final records = [
        for (var offset = 6; offset >= 0; offset--)
          for (final prayer in PrayerId.obligatory)
            if (!(offset == 0 && prayer == PrayerId.isha))
              PrayerRecord(
                dateKey: dateKeyOf(today.subtract(Duration(days: offset))),
                prayer: prayer,
                prayed: true,
                scheduledAt: DateTime(2026, 12, 20 - offset, 12),
                prayedAt: DateTime(2026, 12, 20 - offset, 12, 10),
              ),
      ];
      final schedule = {
        for (final prayer in PrayerId.obligatory)
          prayer: DateTime(2026, 12, 20, 5 + prayer.index * 3),
      };
      final fard = computePrayerStats(
        records,
        now,
        period: StatsPeriod.week,
        todaySchedule: schedule,
      );
      // وجود تسجيلات سنن كثيرة لا يغيّر أي رقم فرضي: حساب
      // الفرائض لا يقرأها أصلًا، وحساب السنن مستقل بجواره.
      final sunnah = computeSunnahStats(
        [
          for (var offset = 6; offset >= 0; offset--)
            for (final item in SunnahItem.values)
              _checkIn(today.subtract(Duration(days: offset)), item),
        ],
        now,
        days: 7,
      );
      expect(sunnah.percent, 100);
      final fardAgain = computePrayerStats(
        records,
        now,
        period: StatsPeriod.week,
        todaySchedule: schedule,
      );
      expect(fardAgain.adherence, fard.adherence);
      expect(fardAgain.due, fard.due);
      expect(fardAgain.prayed, records.length);
    });
  });

  group('backup', () {
    IwanBackup sample() => IwanBackup(
      exportedAt: DateTime.utc(2026, 12, 20, 10),
      settings: const AppSettings(
        sunnahEnabled: true,
        sunnahDhuhrBeforeRakats: 2,
      ),
      records: const [],
      qadaMovements: const [],
      worshipCheckIns: const [],
      sunnahCheckIns: [
        _checkIn(DateTime(2026, 12, 19), SunnahItem.fajrBefore),
        _checkIn(DateTime(2026, 12, 19), SunnahItem.witr, done: false),
        _checkIn(DateTime(2026, 12, 20), SunnahItem.duha),
      ],
    );

    test('round-trip keeps sunnah check-ins and settings', () {
      final decoded = IwanBackup.decode(sample().encode());
      expect(decoded.settings.sunnahEnabled, isTrue);
      expect(decoded.settings.sunnahDhuhrBeforeRakats, 2);
      expect(decoded.sunnahCheckIns, sample().sunnahCheckIns);
    });

    test('old backup without sunnah section defaults off and empty', () {
      final json = jsonDecode(sample().encode()) as Map<String, dynamic>;
      json.remove('sunnahCheckIns');
      (json['settings'] as Map<String, dynamic>)
        ..remove('sunnahEnabled')
        ..remove('sunnahDhuhrBeforeRakats');
      final decoded = IwanBackup.decode(jsonEncode(json));
      expect(decoded.sunnahCheckIns, isEmpty);
      expect(decoded.settings.sunnahEnabled, isFalse);
      expect(decoded.settings.sunnahDhuhrBeforeRakats, 4);
    });

    test('corrupt sunnah entries are rejected', () {
      for (final mutate in [
        (Map<String, dynamic> j) =>
            (j['sunnahCheckIns'] as List).first['item'] = 'asrAfter',
        (Map<String, dynamic> j) => (j['sunnahCheckIns'] as List).add(
          Map<String, dynamic>.from((j['sunnahCheckIns'] as List).first as Map),
        ),
        (Map<String, dynamic> j) =>
            (j['sunnahCheckIns'] as List).first['dateKey'] = '2026-02-29',
      ]) {
        final json = jsonDecode(sample().encode()) as Map<String, dynamic>;
        mutate(json);
        expect(
          () => IwanBackup.decode(jsonEncode(json)),
          throwsA(isA<BackupException>()),
        );
      }
    });

    test('restore then export preserves sunnah through app state', () async {
      final state = _state();
      await state.restoreBackup(sample());
      expect(state.settings.sunnahEnabled, isTrue);
      expect(state.sunnahCheckIns, hasLength(3));
      expect(
        state.sunnahDoneFor(DateTime(2026, 12, 20), SunnahItem.duha),
        isTrue,
      );
      final exported = await state.buildBackup();
      expect(exported.sunnahCheckIns.toSet(), sample().sunnahCheckIns.toSet());
      // استيراد نسخة قديمة فوقها يمسح السنن ويرجع الإعداد مغلقًا.
      final oldJson = jsonDecode(sample().encode()) as Map<String, dynamic>;
      oldJson.remove('sunnahCheckIns');
      (oldJson['settings'] as Map<String, dynamic>).remove('sunnahEnabled');
      await state.restoreBackup(IwanBackup.decode(jsonEncode(oldJson)));
      expect(state.settings.sunnahEnabled, isFalse);
      expect(state.sunnahCheckIns, isEmpty);
    });
  });

  group('widgets', () {
    testWidgets('toggle off hides sunnah entirely on Today', (tester) async {
      final state = _state(
        sunnahRepository: InMemorySunnahRepository([
          _checkIn(DateTime.now(), SunnahItem.fajrBefore),
        ]),
      );
      await state.refresh();
      await tester.pumpWidget(
        _harness(
          TodayScreen(
            state: state,
            nowOverride: DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day,
              13,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('صلوات اليوم'), findsOneWidget);
      expect(find.text('سنن اليوم'), findsNothing);
      expect(find.text('قبل الفجر'), findsNothing);
      expect(find.text('الوتر'), findsNothing);
    });

    testWidgets('enabled: check-in from Today persists and toggles back', (
      tester,
    ) async {
      final repo = InMemorySunnahRepository();
      final state = _state(
        settings: const AppSettings(sunnahEnabled: true),
        sunnahRepository: repo,
      );
      await state.refresh();
      final now = DateTime.now();
      await tester.pumpWidget(
        _harness(
          TodayScreen(
            state: state,
            nowOverride: DateTime(now.year, now.month, now.day, 13),
          ),
        ),
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('سنن اليوم'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('قبل الفجر'), findsOneWidget);
      expect(find.text('الضحى'), findsOneWidget);
      expect(find.text('الوتر'), findsOneWidget);

      await tester.ensureVisible(find.text('قبل الفجر'));
      await tester.pump();
      await tester.tap(find.text('قبل الفجر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(state.sunnahDoneFor(now, SunnahItem.fajrBefore), isTrue);
      expect(await repo.checkIns(), hasLength(1));
      expect(find.text('تمّت'), findsOneWidget);

      await tester.tap(find.text('قبل الفجر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(state.sunnahDoneFor(now, SunnahItem.fajrBefore), isFalse);
    });

    testWidgets('settings toggle reveals dhuhr-before 4/2 choice', (
      tester,
    ) async {
      final state = _state();
      await tester.pumpWidget(_harness(SettingsScreen(state: state)));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('تتبع السنن اليومية'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.textContaining('ركعات قبل الظهر'), findsNothing);

      await tester.ensureVisible(find.text('تتبع السنن اليومية'));
      await tester.pump();
      await tester.tap(find.text('تتبع السنن اليومية'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(state.settings.sunnahEnabled, isTrue);
      expect(find.textContaining('ركعات قبل الظهر'), findsWidgets);

      await tester.ensureVisible(find.textContaining('ركعتان قبل الظهر'));
      await tester.pump();
      await tester.tap(find.textContaining('ركعتان قبل الظهر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(state.settings.sunnahDhuhrBeforeRakats, 2);
    });
  });
}
