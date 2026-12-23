// اختبارات الميزات الخمس: إعداد أول تشغيل، ملخص أسبوعي،
// تعديل سجلات، بحث مدن، واتجاه قبلة.
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/location/cities.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/qibla/qibla.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/stats/stats_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

PrayerRecord _record(DateTime day, PrayerId prayer, {bool prayed = true}) {
  final scheduled = DateTime(day.year, day.month, day.day, 12);
  return PrayerRecord(
    dateKey: dateKeyOf(day),
    prayer: prayer,
    prayed: prayed,
    scheduledAt: scheduled,
    prayedAt: prayed ? scheduled.add(const Duration(minutes: 10)) : null,
  );
}

void main() {
  group('onboarding gating', () {
    test('shows only for a genuinely new user', () {
      expect(
        shouldShowOnboarding(
          completedFlag: null,
          hadSavedSettings: false,
          hasExistingData: false,
        ),
        isTrue,
      );
      expect(
        shouldShowOnboarding(
          completedFlag: true,
          hadSavedSettings: false,
          hasExistingData: false,
        ),
        isFalse,
      );
      expect(
        shouldShowOnboarding(
          completedFlag: false,
          hadSavedSettings: true,
          hasExistingData: true,
        ),
        isFalse,
      );
      // مستخدم قائم بإعدادات محفوظة لا يُجبَر على الإعداد.
      expect(
        shouldShowOnboarding(
          completedFlag: null,
          hadSavedSettings: true,
          hasExistingData: false,
        ),
        isFalse,
      );
      // بيانات موجودة دون إعدادات (استعادة نسخة) تعني مستخدمًا قائمًا.
      expect(
        shouldShowOnboarding(
          completedFlag: null,
          hadSavedSettings: false,
          hasExistingData: true,
        ),
        isFalse,
      );
    });

    test('completeOnboarding persists flag and applies settings', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
        onboardingCompleted: false,
      );
      expect(state.onboardingCompleted, isFalse);
      await state.completeOnboarding(
        const AppSettings(numerals: NumeralSystem.western),
      );
      expect(state.onboardingCompleted, isTrue);
      expect(state.settings.numerals, NumeralSystem.western);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
      // آخر مزامنة قضاء تبدأ من لحظة الإعداد نفسها، فلا
      // تُحسب صلوات يوم التثبيت قبلها ولو غاب بعدها طويلًا.
      expect(prefs.getInt('auto_qada_since_v1'), isNotNull);
      expect(
        prefs.getInt('auto_qada_last_sync_v1'),
        prefs.getInt('auto_qada_since_v1'),
      );
    });
  });

  group('weekly summary', () {
    test('weakest, best progress, and a gentle step', () {
      final now = DateTime(2026, 12, 19, 20);
      final records = <PrayerRecord>[];
      // أسبوعان: الفجر يتحسن كثيرًا، والعشاء الأضعف هذا الأسبوع.
      for (var offset = 13; offset >= 0; offset--) {
        final day = DateTime(2026, 12, 19 - offset);
        for (final prayer in PrayerId.obligatory) {
          final thisWeek = offset < 7;
          if (prayer == PrayerId.fajr && !thisWeek && offset.isEven) {
            continue; // فجر الأسبوع السابق ناقص
          }
          if (prayer == PrayerId.isha && thisWeek && offset.isEven) {
            continue; // عشاء هذا الأسبوع الأضعف
          }
          records.add(_record(day, prayer));
        }
      }
      final summary = computeWeeklySummary(records, now);
      expect(summary.hasData, isTrue);
      expect(summary.weakestPrayer, PrayerId.isha);
      expect(summary.bestProgressPrayer, PrayerId.fajr);
      expect(summary.bestProgressDelta, greaterThan(0));
      expect(summary.step, contains('العشاء'));
    });

    test('no data gives a starting step, no blame', () {
      final summary = computeWeeklySummary(const [], DateTime(2026, 12, 19));
      expect(summary.hasData, isFalse);
      expect(summary.weakestPrayer, isNull);
      expect(summary.step, contains('أول صلاة'));
    });
  });

  group('record editing', () {
    test('save, mark not prayed, delete, and qada adjustment', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
      );
      final day = DateTime.now().subtract(const Duration(days: 2));
      final scheduled = DateTime(day.year, day.month, day.day, 5, 12);

      await state.saveRecord(
        PrayerRecord(
          dateKey: dateKeyOf(day),
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: scheduled,
          prayedAt: scheduled.add(const Duration(minutes: 40)),
          mosque: true,
        ),
      );
      var record = state.recordFor(day, PrayerId.fajr);
      expect(record?.prayed, isTrue);
      expect(record?.mosque, isTrue);
      expect(record?.delayMinutes, 40);

      await state.markNotPrayed(day, PrayerId.fajr, scheduled);
      record = state.recordFor(day, PrayerId.fajr);
      expect(record, isNotNull);
      expect(record?.prayed, isFalse);
      expect(record?.prayedAt, isNull);

      // التسجيل الصريح غير مؤدّاة أضافها للقضاء بتاريخها.
      expect(state.qadaBalances[PrayerId.fajr], 1);
      expect(state.qadaMovements.single.originDateKey, dateKeyOf(day));

      await state.deleteRecord(day, PrayerId.fajr);
      expect(state.recordFor(day, PrayerId.fajr), isNull);
      // حذف السجل لا يضاعف الإضافة التلقائية.
      expect(state.qadaBalances[PrayerId.fajr], 1);

      // خصم القضاء عند تصحيح سجل كان مضافًا إليه.
      await state.addQadaBalances({PrayerId.fajr: 2});
      expect(state.qadaBalances[PrayerId.fajr], 3);
      await state.adjustQada(PrayerId.fajr, -1, note: 'تصحيح سجل');
      expect(state.qadaBalances[PrayerId.fajr], 2);
    });
  });

  group('city search', () {
    test('Arabic normalization finds cities', () {
      expect(searchCities('الاسكندريه').first.englishName, 'Alexandria');
      expect(searchCities('مكه').first.englishName, 'Mecca');
      expect(searchCities('القاهرة').first.englishName, 'Cairo');
      expect(searchCities('riyadh').first.arabicName, 'الرياض');
      expect(searchCities('مدينة غير موجودة xyz'), isEmpty);
      expect(searchCities(''), arabCities);
    });

    test('listed city carries coordinates for both sources', () {
      final alexandria = searchCities('الإسكندرية').first;
      final settings = alexandria.applyTo(const AppSettings());
      expect(settings.locationMode, LocationMode.manual);
      expect(settings.effectiveLatitude, closeTo(31.2001, 0.001));
      expect(settings.apiCacheSignature, contains('coords:31.200'));
      expect(cityForSettings(settings)?.englishName, 'Alexandria');
    });

    test('all cities have sane coordinates and unique names', () {
      final names = <String>{};
      for (final city in arabCities) {
        expect(city.latitude, inInclusiveRange(-90, 90));
        expect(city.longitude, inInclusiveRange(-180, 180));
        expect(names.add('${city.englishName}|${city.englishCountry}'), isTrue);
      }
      expect(arabCities.length, greaterThanOrEqualTo(50));
    });
  });

  group('qibla bearing', () {
    test('known bearings', () {
      // القاهرة: نحو ١٣٦° (جنوب شرقي).
      expect(qiblaBearing(30.0444, 31.2357), closeTo(136.1, 0.5));
      // الرياض: نحو ٢٤٤° (جنوب غربي).
      expect(qiblaBearing(24.7136, 46.6753), closeTo(243.8, 0.5));
      // عند الكعبة نفسها الاتجاه غير معرّف عمليًا؛ لا ننهار.
      expect(
        qiblaBearing(kaabaLatitude, kaabaLongitude),
        inInclusiveRange(0, 360),
      );
      // شمال الكعبة مباشرة: القبلة جنوبًا.
      expect(qiblaBearing(30, kaabaLongitude), closeTo(180, 1));
    });

    test('angle difference wraps correctly', () {
      expect(angleDifference(350, 10), 20);
      expect(angleDifference(10, 350), -20);
      expect(angleDifference(0, 180), 180);
      expect(compassDirectionLabel(136), 'الجنوب الشرقي');
      expect(compassDirectionLabel(0), 'الشمال');
    });
  });
}
