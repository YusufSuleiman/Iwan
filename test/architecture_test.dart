import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/prayer_schedule_cache.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/app/repository_bundle.dart';
import 'package:iwan/features/notifications/hadith_selector.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/wird_models.dart';
import 'package:iwan/features/worship/wird_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/method_channel_shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// مستودع سجلات يفشل دائمًا، لاختبار عزل أخطاء الفحص.
class _ThrowingRecordsRepository extends InMemoryRecordsRepository {
  @override
  Future<List<PrayerRecord>> recordsBetween(String fromKey, String toKey) =>
      Future.error(StateError('قاعدة مقفلة'));
}

class _CountingPrayerRepository extends PrayerRepository {
  int calls = 0;

  @override
  Future<PrayerMonthResult> month(
    int year,
    int month,
    AppSettings settings,
  ) async {
    calls++;
    return PrayerMonthResult(
      days: [
        DayPrayerTimes(
          date: DateTime(year, month, 1),
          times: {
            for (final prayer in PrayerId.values)
              prayer: DateTime(year, month, 1, 12),
          },
        ),
      ],
      usedSource: PrayerTimesSourceKind.local,
      fellBackToLocal: false,
      fromCache: false,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PreferencesStore', () {
    test('round-trips settings and onboarding flag', () async {
      SharedPreferences.setMockInitialValues({});
      const store = PreferencesStore();
      const settings = AppSettings(city: 'Alexandria');

      await store.saveSettings(settings);
      await store.saveOnboardingCompleted();
      final loaded = await store.load();

      expect(loaded.hadSavedSettings, isTrue);
      expect(loaded.settings?.city, 'Alexandria');
      expect(loaded.onboardingCompleted, isTrue);
    });

    test('corrupt stored values fall back to empty preferences', () async {
      SharedPreferences.setMockInitialValues({
        'app_settings_v1': 'not-json',
        'hadith_rotation_v1': 'not-json',
      });

      final loaded = await const PreferencesStore().load();

      expect(loaded.settings, isNull);
      expect(loaded.hadithRotation, isNull);
    });

    test('corrupt settings do not wipe qada cutoff or rotation', () async {
      final since = DateTime(2026, 12, 20, 8);
      SharedPreferences.setMockInitialValues({
        'app_settings_v1': 'not-json',
        'onboarding_completed_v1': true,
        'auto_qada_since_v1': since.millisecondsSinceEpoch,
        'hadith_rotation_v1': jsonEncode(
          HadithRotationState(encouragementCounts: {'h1': 2}).toJson(),
        ),
      });

      final loaded = await const PreferencesStore().load();

      expect(loaded.settings, isNull);
      expect(loaded.hadSavedSettings, isTrue);
      expect(loaded.onboardingCompleted, isTrue);
      expect(loaded.autoQadaSince, since);
      expect(loaded.hadithRotation?.encouragementCounts, {'h1': 2});
    });

    test('wrong-typed values fall alone, others survive', () async {
      final since = DateTime(2026, 12, 20, 8);
      SharedPreferences.setMockInitialValues({
        // نوع خاطئ: getString/getBool ترمي عند القراءة.
        'app_settings_v1': 42,
        'onboarding_completed_v1': 'yes',
        'auto_qada_since_v1': since.millisecondsSinceEpoch,
        'hadith_rotation_v1': jsonEncode(HadithRotationState().toJson()),
      });

      final loaded = await const PreferencesStore().load();

      expect(loaded.settings, isNull);
      expect(loaded.onboardingCompleted, isNull);
      expect(loaded.autoQadaSince, since);
      expect(loaded.hadithRotation, isNotNull);
    });

    test('corrupt rotation does not wipe settings or cutoff', () async {
      final since = DateTime(2026, 12, 20, 8);
      SharedPreferences.setMockInitialValues({
        'app_settings_v1': jsonEncode(
          const AppSettings(city: 'Alexandria').toJson(),
        ),
        'auto_qada_since_v1': since.millisecondsSinceEpoch,
        'hadith_rotation_v1': '[1,2]',
      });

      final loaded = await const PreferencesStore().load();

      expect(loaded.settings?.city, 'Alexandria');
      expect(loaded.autoQadaSince, since);
      expect(loaded.hadithRotation, isNull);
    });

    test('save reports platform false instead of swallowing it', () async {
      // منصة ترفض الكتابة بـfalse كما تفعل بعض قنوات أندرويد.
      SharedPreferencesStorePlatform.instance =
          MethodChannelSharedPreferencesStore();
      SharedPreferences.resetStatic();
      addTearDown(() {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        SharedPreferences.resetStatic();
      });
      const channel = MethodChannel('plugins.flutter.io/shared_preferences');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getAll') return <String, Object>{};
            return false;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      const store = PreferencesStore();
      expect(await store.saveSettings(const AppSettings()), isFalse);
      expect(await store.saveOnboardingCompleted(), isFalse);
      expect(await store.saveAutoQadaSince(DateTime(2026)), isFalse);
      expect(await store.saveHadithRotation(HadithRotationState()), isFalse);
    });

    test('successful saves report true', () async {
      SharedPreferences.setMockInitialValues({});
      const store = PreferencesStore();
      expect(await store.saveSettings(const AppSettings()), isTrue);
      expect(await store.saveOnboardingCompleted(), isTrue);
    });
  });

  group('RepositoryBundle', () {
    test('partial injection uses in-memory repositories', () async {
      final bundle = RepositoryBundle(records: InMemoryRecordsRepository());

      expect(bundle.database, isNull);
      expect(await bundle.hasExistingData(), isFalse);
    });

    test('wird position alone counts as existing data', () async {
      final bundle = RepositoryBundle(
        wird: InMemoryWirdRepository(
          state: const WirdState(nextPage: 50, completedKhatmas: 1),
        ),
      );

      expect(await bundle.hasExistingData(), isTrue);
    });

    test('one failing repository does not stop the whole check', () async {
      final bundle = RepositoryBundle(
        records: _ThrowingRecordsRepository(),
        wird: InMemoryWirdRepository(
          entries: [
            WirdDayEntry(
              dateKey: '2026-12-18',
              pages: 5,
              recordedAt: DateTime(2026, 12, 18),
            ),
          ],
        ),
      );

      expect(await bundle.hasExistingData(), isTrue);
    });

    test('failing repository with no data elsewhere reads as empty', () async {
      final bundle = RepositoryBundle(records: _ThrowingRecordsRepository());

      expect(await bundle.hasExistingData(), isFalse);
    });
  });

  group('PrayerScheduleCache', () {
    test('calendar month is fetched once and then cached', () async {
      final prayerRepository = _CountingPrayerRepository();
      final cache = PrayerScheduleCache(
        prayerRepository: prayerRepository,
        recordsRepository: InMemoryRecordsRepository(),
      );
      const settings = AppSettings();

      final first = await cache.monthTimes(
        year: 2025,
        month: 1,
        settings: settings,
        currentMonth: null,
      );
      final second = await cache.monthTimes(
        year: 2025,
        month: 1,
        settings: settings,
        currentMonth: null,
      );

      expect(first, same(second));
      expect(prayerRepository.calls, 1);
    });
  });
}
