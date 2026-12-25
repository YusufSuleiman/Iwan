// اختبارات حسم البنود النظرية الخمسة من المراجعة الدقيقة
// الثانية (٢٣ ديسمبر ٢٠٢٦): سباق تحديث متزامن بلا عدّاد جيل،
// حالة قديمة عبر العمليات عند عودة الواجهة، نفاد أفق سبعة
// أيام أثناء الإطفاء، مدينة يدوية في منطقة زمنية مختلفة عن
// الجهاز، وكاش مواقيت بوقت جلب مستقبلي. كل اختبار إصلاح هنا
// كان يفشل قبل إصلاحه.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/prayer_schedule_cache.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

DayPrayerTimes _day(DateTime date, int fajrHour) => DayPrayerTimes(
  date: date,
  times: {
    PrayerId.fajr: DateTime(date.year, date.month, date.day, fajrHour),
    PrayerId.sunrise: DateTime(date.year, date.month, date.day, fajrHour + 2),
    PrayerId.dhuhr: DateTime(date.year, date.month, date.day, 12),
    PrayerId.asr: DateTime(date.year, date.month, date.day, 15),
    PrayerId.maghrib: DateTime(date.year, date.month, date.day, 18),
    PrayerId.isha: DateTime(date.year, date.month, date.day, 20),
  },
);

/// مستودع مواقيت يعلّق جلب مدينة بعينها حتى يُحرَّر، لترتيب
/// وصول نتائج جلبين متزامنين عكس ترتيب بدئهما.
class _GatedRepository extends PrayerRepository {
  final gate = Completer<void>();

  @override
  Future<PrayerMonthResult> month(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final slow = settings.city == 'SlowCity';
    if (slow) await gate.future;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return PrayerMonthResult(
      days: [
        for (var d = 1; d <= daysInMonth; d++)
          _day(DateTime(year, month, d), slow ? 4 : 6),
      ],
      usedSource: PrayerTimesSourceKind.api,
      fellBackToLocal: false,
      fromCache: false,
    );
  }
}

/// سجلات تُعلَّق قراءتها حتى تُحرَّر.
class _GatedRecords extends InMemoryRecordsRepository {
  final gate = Completer<void>();
  var gated = true;

  @override
  Future<List<PrayerRecord>> recordsBetween(
    String fromKey,
    String toKey,
  ) async {
    // لقطة لحظة بدء القراءة، كما ترجع قراءة قاعدة بدأت قبل
    // التسجيل واكتملت بعده.
    final snapshot = await super.recordsBetween(fromKey, toKey);
    if (gated) await gate.future;
    return snapshot;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('١ سباق تحديث متزامن', () {
    test('جلب تاريخي بطيء بإعدادات قديمة لا يطغى على الأحدث', () async {
      final repo = _GatedRepository();
      final cache = PrayerScheduleCache(
        prayerRepository: repo,
        recordsRepository: InMemoryRecordsRepository(),
      );
      const slowSettings = AppSettings(
        locationMode: LocationMode.manual,
        city: 'SlowCity',
        country: 'X',
      );
      const fastSettings = AppSettings(
        locationMode: LocationMode.manual,
        city: 'FastCity',
        country: 'X',
      );
      // بدء جلب الإعدادات القديمة، ثم تغيّر الإعدادات (إبطال
      // كما يفعل refresh) وجلب الأحدث يكتمل أولًا، ثم يصل
      // البطيء أخيرًا فلا يجوز أن يطغى.
      final slowFuture = cache.ensureHistoryTimes(slowSettings);
      cache.invalidateHistory();
      await cache.ensureHistoryTimes(fastSettings);
      repo.gate.complete();
      await slowFuture;
      expect(cache.historyMonths, isNotEmpty);
      expect(
        cache.historyMonths.first.days.first.times[PrayerId.fajr]!.hour,
        6,
        reason: 'مواقيت المدينة الأحدث هي الباقية لا البطيئة القديمة',
      );
    });

    test('قراءة سجلات تقويم معلّقة لا تعيد إحياء كاش أُبطل', () async {
      final records = _GatedRecords();
      final cache = PrayerScheduleCache(
        prayerRepository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: records,
      );
      final now = DateTime.now();
      final pending = cache.recordsForMonth(now.year, now.month);
      // تسجيل صلاة أثناء القراءة المعلّقة يبطل الكاش؛ القراءة
      // القديمة (قبل التسجيل) تصل بعده فلا تُخزَّن.
      await records.upsert(
        PrayerRecord(
          dateKey: dateKeyOf(now),
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: now,
          prayedAt: now,
        ),
      );
      cache.invalidateCalendarRecords();
      records.gated = false;
      records.gate.complete();
      await pending;
      final after = await cache.recordsForMonth(now.year, now.month);
      expect(after, hasLength(1));
    });
  });

  group('٢ حالة قديمة عبر العمليات عند عودة الواجهة', () {
    test('رسالة فوائت كتبتها الخلفية تظهر عند العودة للمقدمة', () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        'onboarding_completed_v1': true,
        'auto_qada_since_v1': now.millisecondsSinceEpoch,
        'auto_qada_last_sync_v1': now.millisecondsSinceEpoch,
      });
      final records = InMemoryRecordsRepository();
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: records,
        qadaRepository: InMemoryQadaRepository(),
        initialSettings: const AppSettings(numerals: NumeralSystem.western),
      );
      addTearDown(state.dispose);
      await state.load();
      expect(state.pendingAutoQadaCatchUpNoticeCount, 0);
      // كاش سجلات التقويم يُملأ فارغًا قبل كتابة الخلفية.
      expect(await state.recordsForMonth(now.year, now.month), isEmpty);

      // محاكاة isolate الخلفية (إعادة جدولة تغيّر المنطقة
      // الزمنية): أضافت فوائت وكتبت عدد الرسالة، وسجّلت صلاة
      // من إشعار، بينما الواجهة في الخلفية.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('auto_qada_catch_up_notice_count_v1', 17);
      await records.upsert(
        PrayerRecord(
          dateKey: dateKeyOf(now),
          prayer: PrayerId.fajr,
          prayed: true,
          scheduledAt: now,
          prayedAt: now,
        ),
      );

      await state.onResumed();
      expect(
        state.pendingAutoQadaCatchUpNoticeCount,
        17,
        reason: 'رسالة الخلفية لا تنتظر إعادة تشغيل التطبيق',
      );
      expect(
        await state.recordsForMonth(now.year, now.month),
        hasLength(1),
        reason: 'كاش التقويم لا يعرض فراغًا بعد تسجيل الخلفية',
      );
    });
  });

  group('٣ أفق سبعة أيام والإطفاء الطويل', () {
    test('مستقبِل إعادة التخطيط يستقبل إقلاع الجهاز أيضًا', () {
      // التذكيرات تُخطط لأفق سبعة أيام فقط؛ إطفاء أطول منه
      // يعني أن كل المجدول ماضٍ عند الإقلاع، ومستقبِل إقلاع
      // الإضافة يعيد تسجيل المخزَّن وحده فلا يبقى شيء. إعادة
      // التخطيط الكاملة عند الإقلاع هي ما يعيد التذكيرات دون
      // فتح التطبيق.
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final receiverStart = manifest.indexOf('.TimeChangeReceiver');
      expect(receiverStart, greaterThanOrEqualTo(0));
      final receiverBlock = manifest.substring(
        receiverStart,
        manifest.indexOf('</receiver>', receiverStart),
      );
      expect(receiverBlock, contains('android.intent.action.BOOT_COMPLETED'));
      expect(
        receiverBlock,
        contains('android.intent.action.MY_PACKAGE_REPLACED'),
      );
    });
  });

  group('٤ مدينة في منطقة زمنية مختلفة عن الجهاز', () {
    test('مواقيت API تُحوَّل من منطقة المدينة إلى لحظة صحيحة', () {
      // فجر دبي ٠٥:٠٠ بتوقيت دبي (+٤) لحظته ٠١:٠٠ UTC مهما
      // كانت منطقة الجهاز؛ تفسيره بساعة الجهاز يزيح التذكير
      // بفرق المنطقتين كاملًا.
      final body = jsonEncode({
        'code': 200,
        'data': {
          'timings': {
            'Fajr': '05:00',
            'Sunrise': '06:30',
            'Dhuhr': '12:30',
            'Asr': '15:30',
            'Maghrib': '18:00',
            'Isha': '19:30',
          },
          'date': {
            'gregorian': {'date': '24-12-2026'},
            'hijri': {
              'day': '5',
              'month': {'ar': 'رجب'},
              'year': '1448',
            },
          },
          'meta': {'timezone': 'Asia/Dubai'},
        },
      });
      final day = AlAdhanSource.parseTimingsResponse(body, 200);
      expect(day.times[PrayerId.fajr]!.toUtc().hour, 1);
      expect(day.times[PrayerId.isha]!.toUtc().hour, 15);
      expect(day.times[PrayerId.isha]!.toUtc().minute, 30);
    });
  });

  group('٥ كاش بوقت جلب مستقبلي', () {
    test('كاش من ساعة مقدَّمة لا يُعدّ حديثًا أبدًا', () async {
      final now = DateTime(2026, 12, 24, 8);
      var apiCalls = 0;
      final source = _CountingApiSource(() => apiCalls++);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const settings = AppSettings(
        locationMode: LocationMode.manual,
        city: 'Cairo',
        country: 'Egypt',
      );
      // كاش كامل كُتب وساعة الجهاز مقدَّمة شهرًا ثم صُحّحت:
      // عمره الحقيقي مجهول، فلا يجمّد الجلب حتى يلحقه الزمن.
      final days = [
        for (var d = 1; d <= 31; d++) _day(DateTime(2026, 12, d), 4),
      ];
      await prefs.setString(
        'prayer_cache_2026_12|${settings.apiCacheSignature}',
        jsonEncode({
          'fetchedAt': now.add(const Duration(days: 30)).toIso8601String(),
          'deviceOffsetMinutes': now.timeZoneOffset.inMinutes,
          'days': [for (final day in days) day.toJson()],
        }),
      );
      final repo = PrayerRepository(
        apiSource: source,
        preferences: () async => prefs,
        now: () => now,
      );
      final result = await repo.month(2026, 12, settings);
      expect(apiCalls, 1, reason: 'يُعاد الجلب بدل تصديق وقت مستقبلي');
      expect(result.fromCache, isFalse);
    });
  });
}

class _CountingApiSource extends FakePrayerSource {
  _CountingApiSource(this.onCall);
  final void Function() onCall;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) {
    onCall();
    return super.fetchMonth(year, month, settings);
  }
}
