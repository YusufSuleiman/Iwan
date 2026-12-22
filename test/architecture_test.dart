import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/prayer_schedule_cache.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/app/repository_bundle.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  });

  group('RepositoryBundle', () {
    test('partial injection uses in-memory repositories', () async {
      final bundle = RepositoryBundle(records: InMemoryRecordsRepository());

      expect(bundle.database, isNull);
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
