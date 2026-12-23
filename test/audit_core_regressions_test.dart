// اختبارات انحدار تدقيق النواة: خطوط العرض العالية، فصل
// الموقع، أحاديث أول مُسلَّم والتكرار، فجوات الأيام وحدّ
// الشهر، بديل AlAdhan، إجراء الإشعار، إعادة مسح الإعدادات،
// وحساب الغد تقويميًا.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/location/cities.dart';
import 'package:iwan/features/notifications/hadith_data.dart';
import 'package:iwan/features/notifications/hadith_selector.dart';
import 'package:iwan/features/notifications/notification_actions.dart';
import 'package:iwan/features/notifications/qada_reminder_planner.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:iwan/features/qada/auto_qada_planner.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_classification.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final double value;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => 0;
}

DayPrayerTimes _dayAt(
  DateTime date, {
  int fajrH = 5,
  int maghribH = 17,
  int ishaH = 19,
}) {
  DateTime at(int h, [int m = 0]) =>
      DateTime(date.year, date.month, date.day, h, m);
  return DayPrayerTimes(
    date: DateTime(date.year, date.month, date.day),
    times: {
      PrayerId.fajr: at(fajrH),
      PrayerId.sunrise: at(6, 30),
      PrayerId.dhuhr: at(12),
      PrayerId.asr: at(15),
      PrayerId.maghrib: at(maghribH),
      PrayerId.isha: at(ishaH),
    },
  );
}

void main() {
  group('خطوط العرض العالية', () {
    test('لندن صيفًا: عشاء لها تذكيرات ولا متأخرة عند الأذان، كل الطرق', () {
      const src = LocalCalculationSource(utcOffset: Duration(hours: 1));
      for (final method in CalculationMethodOption.all) {
        final settings = AppSettings(
          method: method,
          latitude: 51.5074,
          longitude: -0.1278,
        );
        final d1 = src.calculateDay(DateTime(2026, 6, 21), settings);
        final d2 = src.calculateDay(DateTime(2026, 6, 22), settings);
        final planned = planReminders(
          days: [d1, d2],
          records: const [],
          pattern: ReminderPattern.balanced,
          enabled: true,
          now: DateTime(2026, 6, 21, 12),
          hadithSelector: HadithSelector(HadithRotationState()),
        );
        final isha = planned.where(
          (r) => r.prayer == PrayerId.isha && r.dateKey == '2026-06-21',
        );
        expect(isha, isNotEmpty, reason: method.id);
        expect(isha.first.isAdhan, isTrue, reason: method.id);
        final bounds = prayerTimingBounds(
          PrayerRecord(
            dateKey: '2026-06-21',
            prayer: PrayerId.isha,
            prayed: true,
            scheduledAt: d1[PrayerId.isha],
            prayedAt: d1[PrayerId.isha],
          ),
          day: d1,
          nextDay: d2,
        );
        expect(
          bounds.lateAfter.isAfter(d1[PrayerId.isha]),
          isTrue,
          reason: method.id,
        );
      }
    });

    test('ترومسو صيفًا وشتاءً: مواقيت مرتبة ومدى معقول', () {
      const src = LocalCalculationSource(utcOffset: Duration(hours: 2));
      for (final date in [DateTime(2026, 6, 21), DateTime(2026, 12, 21)]) {
        final d = src.calculateDay(
          date,
          AppSettings(latitude: 69.6492, longitude: 18.9553),
        );
        final ordered = PrayerId.values.map((p) => d[p]).toList();
        for (var i = 1; i < ordered.length; i++) {
          expect(
            ordered[i].isAfter(ordered[i - 1]),
            isTrue,
            reason: '$date ${PrayerId.values[i]}',
          );
        }
        expect(d[PrayerId.maghrib].difference(d.date).inDays, lessThan(2));
      }
    });

    test('عشاء بعد نصف الليل من أي مصدر: خانة أذان مضمونة', () {
      // مغرب ٢١:٠٠ وعشاء ٠١:٠٠ وفجر الغد ٠٣:٠٠: نصف الليل
      // ٠٠:٠٠ قبل الأذان، فالسقف الفعلي الأذان + ٥ دقائق.
      final day = DayPrayerTimes(
        date: DateTime(2026, 6, 21),
        times: {
          PrayerId.fajr: DateTime(2026, 6, 21, 3),
          PrayerId.sunrise: DateTime(2026, 6, 21, 4, 30),
          PrayerId.dhuhr: DateTime(2026, 6, 21, 13),
          PrayerId.asr: DateTime(2026, 6, 21, 17),
          PrayerId.maghrib: DateTime(2026, 6, 21, 21),
          PrayerId.isha: DateTime(2026, 6, 22, 1),
        },
      );
      final next = _dayAt(DateTime(2026, 6, 22), fajrH: 3);
      expect(
        reminderWindowEnd(day, next, PrayerId.isha),
        DateTime(2026, 6, 22, 1, 5),
      );
      final planned = planReminders(
        days: [day, next],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 6, 21, 12),
        hadithSelector: HadithSelector(HadithRotationState()),
      );
      final isha = planned.where(
        (r) => r.prayer == PrayerId.isha && r.dateKey == '2026-06-21',
      );
      expect(isha.map((r) => r.slot), contains(0));
    });

    test('نافذة صفر: لا قضاء لحظة دخول الصلاة وخانة أذان موجودة', () {
      final day = _dayAt(DateTime(2026, 12, 19), maghribH: 19, ishaH: 19);
      final next = _dayAt(DateTime(2026, 12, 20));
      final planned = planReminders(
        days: [day, next],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 19, 12),
        hadithSelector: HadithSelector(HadithRotationState()),
      );
      expect(
        planned.where(
          (r) =>
              r.prayer == PrayerId.maghrib &&
              r.dateKey == '2026-12-19' &&
              r.isAdhan,
        ),
        hasLength(1),
      );
      List<AutoQadaCandidate> candidatesAt(DateTime now) => planAutoQada(
        days: [day, next],
        records: const [],
        movements: const [],
        now: now,
        since: DateTime(2026, 12, 19),
      );
      expect(
        candidatesAt(DateTime(2026, 12, 19, 19, 2))
            .where((c) => c.prayer == PrayerId.maghrib),
        isEmpty,
      );
      expect(
        candidatesAt(DateTime(2026, 12, 19, 19, 6))
            .where((c) => c.prayer == PrayerId.maghrib),
        hasLength(1),
      );
    });
  });

  group('أحاديث: سابقة الفجر وأول مُسلَّم والتكرار', () {
    test('لا w1 في فجر اليوم التالي بعد فوات عشاء أمس', () {
      final state = HadithRotationState(
        warningCounts: {
          for (final h in warningHadiths)
            if (h.id != 'w1') h.id: 99,
        },
      );
      final planned = planReminders(
        days: [
          _dayAt(DateTime(2026, 12, 18)),
          _dayAt(DateTime(2026, 12, 19)),
          _dayAt(DateTime(2026, 12, 20)),
        ],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 19, 4),
        hadithSelector: HadithSelector(state, random: _FixedRandom(0)),
      );
      final fajrHadiths = planned
          .where((r) => r.dateKey == '2026-12-19' && r.prayer == PrayerId.fajr)
          .map((r) => r.hadith?.id)
          .toList();
      expect(fajrHadiths, isNot(contains('w1')));
    });

    test('أول حديث يصل فعلًا ترغيب ولو فاتت خانة +٥', () {
      final planned = planReminders(
        days: [_dayAt(DateTime(2026, 12, 19)), _dayAt(DateTime(2026, 12, 20))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 19, 12, 10),
        hadithSelector: HadithSelector(
          HadithRotationState(),
          random: _FixedRandom(0),
        ),
      );
      final dhuhr = planned
          .where((r) => r.prayer == PrayerId.dhuhr && r.slot > 0)
          .toList();
      expect(dhuhr.first.hadith?.tone, HadithTone.encouragement);
    });

    test('حديث سُلّم في +٥ يجعل التالي غير أول', () {
      // تعيين قائم لخانة +٥ الماضية: سُلّمت، فخانة +٣٠ ثاني
      // حديث ويجوز فيها الترهيب باحتماله.
      final state = HadithRotationState(
        assignments: {
          '2026-12-19/dhuhr/1': HadithAssignment(
            hadithId: 'e1',
            fireAt: DateTime(2026, 12, 19, 12, 5),
          ),
        },
      );
      final planned = planReminders(
        days: [_dayAt(DateTime(2026, 12, 19)), _dayAt(DateTime(2026, 12, 20))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 19, 12, 10),
        hadithSelector: HadithSelector(state, random: _FixedRandom(0)),
      );
      final dhuhr = planned
          .where((r) => r.prayer == PrayerId.dhuhr && r.slot > 0)
          .toList();
      expect(dhuhr.first.hadith?.tone, HadithTone.warning);
      // الظاهر سُجّل لمنع التكرار ومعرفة التسليم لاحقًا.
      expect(state.shownHadithBySlot['2026-12-19/dhuhr/1'], 'e1');
    });

    test('لا تكرار داخل الصلاة أو اليوم عبر أسبوع مخطط', () {
      final days = [
        for (var i = 0; i < 9; i++) _dayAt(DateTime(2026, 12, 18 + i)),
      ];
      final planned = planReminders(
        days: days,
        records: const [],
        pattern: ReminderPattern.intensive,
        enabled: true,
        now: DateTime(2026, 12, 18, 4),
        hadithSelector: HadithSelector(
          HadithRotationState(),
          random: Random(42),
        ),
      );
      final byDay = <String, List<String>>{};
      for (final r in planned.where((r) => r.hadith != null)) {
        byDay.putIfAbsent(r.dateKey, () => []).add(r.hadith!.id);
      }
      for (final entry in byDay.entries) {
        expect(
          entry.value.toSet().length,
          entry.value.length,
          reason: entry.key,
        );
      }
    });

    test('نفاد السلة بالحجز الأسبوعي لا يكرر داخل الصلاة', () {
      // كل الترغيب محجوز لخانات أيام قادمة؛ اختيار خانات ظهر
      // اليوم بعشوائية ثابتة كان يكرر الحديث نفسه متتاليًا.
      final state = HadithRotationState(
        assignments: {
          for (var i = 0; i < encouragementHadiths.length; i++)
            '2026-12-${22 + (i % 7)}/dhuhr/${1 + i ~/ 7}': HadithAssignment(
              hadithId: encouragementHadiths[i].id,
              fireAt: DateTime(2026, 12, 22 + (i % 7), 12, 5),
            ),
        },
      );
      final selector = HadithSelector(state, random: _FixedRandom(0.99));
      final picked = [
        for (var slot = 1; slot <= 4; slot++)
          selector
              .pick(
                slotKey: '2026-12-21/dhuhr/$slot',
                prayer: PrayerId.dhuhr,
                date: DateTime(2026, 12, 21),
                fireAt: DateTime(2026, 12, 21, 12, 5 * slot),
                hadithOrdinal: slot - 1,
              )
              ?.id,
      ];
      expect(picked.toSet().length, picked.length);
      expect(picked, isNot(contains(null)));
    });
  });

  group('فصل GPS عن المدينة', () {
    test('يدوي القاهرة لا يستعمل إحداثيات GPS الإسكندرية الباقية', () {
      const settings = AppSettings(
        locationMode: LocationMode.manual,
        city: 'Cairo',
        country: 'Egypt',
        latitude: 31.2001,
        longitude: 29.9187,
      );
      expect(settings.apiCacheSignature, contains('city:cairo'));
      expect(settings.effectiveLatitude, closeTo(30.0444, 0.001));
    });

    test('التبديل بين الوضعين يبدّل الموقع الفعلي ويحتفظ بالآخر', () {
      var settings = const AppSettings(
        locationMode: LocationMode.gps,
        gpsLatitude: 31.2001,
        gpsLongitude: 29.9187,
      );
      expect(settings.effectiveLatitude, closeTo(31.2001, 0.001));
      settings = cityByEnglishName('Cairo', 'Egypt')!.applyTo(settings);
      expect(settings.locationMode, LocationMode.manual);
      expect(settings.effectiveLatitude, closeTo(30.0444, 0.001));
      expect(settings.apiCacheSignature, contains('coords:30.044'));
      settings = settings.copyWith(locationMode: LocationMode.gps);
      expect(settings.effectiveLatitude, closeTo(31.2001, 0.001));
      expect(settings.hasGpsCoordinates, isTrue);
    });

    test('هجرة الصيغة القديمة: يدوي قاهرة بإحداثيات بعيدة تعود لـGPS', () {
      final restored = AppSettings.fromJson({
        'locationMode': 'manual',
        'city': 'Cairo',
        'country': 'Egypt',
        'latitude': 31.2001,
        'longitude': 29.9187,
      });
      expect(restored.effectiveLatitude, closeTo(30.0444, 0.001));
      expect(restored.gpsLatitude, closeTo(31.2001, 0.001));
      expect(restored.cityLatitude, isNull);
    });

    test('هجرة الصيغة القديمة: مدينة مختارة تحتفظ بإحداثياتها', () {
      final restored = AppSettings.fromJson({
        'locationMode': 'manual',
        'city': 'Alexandria',
        'country': 'Egypt',
        'latitude': 31.2001,
        'longitude': 29.9187,
      });
      expect(restored.effectiveLatitude, closeTo(31.2001, 0.001));
      expect(restored.cityLatitude, closeTo(31.2001, 0.001));
    });
  });

  group('فجوة الأيام وحدّ الشهر', () {
    test('فجوة أيام: تذكيرات العشاء لا تصل ظهر اليوم التالي', () {
      final planned = planReminders(
        days: [
          _dayAt(DateTime(2026, 1, 30)),
          _dayAt(DateTime(2026, 2, 1)), // ٣١ يناير مفقود
        ],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 1, 30, 12),
        hadithSelector: HadithSelector(HadithRotationState()),
      );
      final isha = planned
          .where((r) => r.dateKey == '2026-01-30' && r.prayer == PrayerId.isha)
          .toList();
      expect(isha, isNotEmpty);
      expect(
        isha.every((r) => r.fireAt.isBefore(DateTime(2026, 1, 31, 5))),
        isTrue,
      );
    });

    test('عشاء آخر يوم في الشهر: تذكيرات بعد منتصف الليل تبقى', () {
      DayPrayerTimes lateIsha(DateTime date) => DayPrayerTimes(
        date: date,
        times: {
          PrayerId.fajr: DateTime(date.year, date.month, date.day, 5),
          PrayerId.sunrise: DateTime(date.year, date.month, date.day, 6, 30),
          PrayerId.dhuhr: DateTime(date.year, date.month, date.day, 12),
          PrayerId.asr: DateTime(date.year, date.month, date.day, 15),
          PrayerId.maghrib: DateTime(date.year, date.month, date.day, 21),
          PrayerId.isha: DateTime(date.year, date.month, date.day, 23, 30),
        },
      );
      final planned = planReminders(
        days: [lateIsha(DateTime(2026, 1, 31)), _dayAt(DateTime(2026, 2, 1))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 1, 31, 23, 45),
        hadithSelector: HadithSelector(HadithRotationState()),
      );
      final afterMidnight = planned.where(
        (r) =>
            r.dateKey == '2026-01-31' &&
            r.prayer == PrayerId.isha &&
            r.fireAt.day == 1 &&
            r.fireAt.month == 2,
      );
      expect(afterMidnight, isNotEmpty);
    });
  });

  group('AlAdhan: بديل يومي وجزئي', () {
    Map<String, dynamic> dayData(String date) => {
      'timings': {
        'Fajr': '05:00',
        'Sunrise': '06:30',
        'Dhuhr': '12:00',
        'Asr': '15:00',
        'Maghrib': '17:00',
        'Isha': '19:00',
      },
      'date': {
        'gregorian': {'date': date},
      },
    };

    test('رد شهر تالف يسقط للبديل اليومي', () async {
      var dailyCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path.contains('calendar')) {
          return http.Response('<html>not json</html>', 200);
        }
        dailyCalls++;
        final date = request.url.pathSegments.last;
        return http.Response(
          jsonEncode({'code': 200, 'data': dayData(date)}),
          200,
        );
      });
      final days = await AlAdhanSource(client: client)
          .fetchMonth(2026, 12, const AppSettings());
      expect(days.length, 31);
      expect(dailyCalls, 31);
    });

    test('خطأ شبكة في الشهر يسقط للبديل، وفشل يوم يرجع الباقي', () async {
      final client = MockClient((request) async {
        if (request.url.path.contains('calendar')) {
          throw http.ClientException('network down');
        }
        final date = request.url.pathSegments.last;
        if (date.startsWith('03-')) {
          return http.Response('{"code":500}', 500);
        }
        return http.Response(
          jsonEncode({'code': 200, 'data': dayData(date)}),
          200,
        );
      });
      final days = await AlAdhanSource(client: client)
          .fetchMonth(2026, 12, const AppSettings());
      expect(days.length, 30);
      expect(days.any((d) => d.date.day == 3), isFalse);
    });

    test('فشل الكل يرمي استثناء مصدر لا خطأ خامًا', () async {
      final client = MockClient((request) async {
        throw http.ClientException('network down');
      });
      await expectLater(
        AlAdhanSource(client: client).fetchMonth(2026, 12, const AppSettings()),
        throwsA(isA<AlAdhanException>()),
      );
    });
  });

  test('إجراء صلّيت في المقدمة يلغي الإضافة التلقائية فورًا', () async {
    SharedPreferences.setMockInitialValues({});
    final qada = InMemoryQadaRepository();
    await qada.addAutoMissed(
      prayer: PrayerId.dhuhr,
      originDateKey: '2026-12-19',
    );
    final state = AppState(
      recordsRepository: InMemoryRecordsRepository(),
      qadaRepository: qada,
    );
    await state.loadQada();
    expect(state.qadaBalances[PrayerId.dhuhr], 1);
    state.notifications.onPrayerAction!(
      NotificationPrayerAction(
        dateKey: '2026-12-19',
        prayer: PrayerId.dhuhr,
        scheduledAt: DateTime(2026, 12, 19, 12),
        mosque: false,
        at: DateTime(2026, 12, 19, 12, 30),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(state.qadaBalances[PrayerId.dhuhr], 0);
    state.dispose();
  });

  test('مفاتيح إلغاء تذكيرات القضاء عند الصفر تغطي الأفق', () {
    final keys = qadaReminderDateKeysToCancel(DateTime(2026, 12, 21));
    expect(keys.first, '2026-12-21');
    expect(keys, contains('2026-12-28'));
    expect(keys.length, 14);
  });

  test('تغيير إعداد يقدّم نهاية نافذة قبل آخر مزامنة يعيد المسح', () async {
    final now = DateTime.now();
    final yesterday = addCalendarDays(
      DateTime(now.year, now.month, now.day),
      -1,
    );
    final yesterdayKey = dateKeyOf(yesterday);
    // تفعيل أمس ١٥:٠٠ وآخر مزامنة أمس ١٨:٠٠؛ مغرب أمس
    // نافذته تنتهي بعشاء ١٨:٢١ فلم تُضف بعد.
    SharedPreferences.setMockInitialValues({
      'onboarding_completed_v1': true,
      'auto_qada_since_v1': DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        15,
      ).millisecondsSinceEpoch,
      'auto_qada_last_sync_v1': DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        18,
      ).millisecondsSinceEpoch,
    });
    PrayerRecord prayed(PrayerId prayer, int hour) => PrayerRecord(
      dateKey: yesterdayKey,
      prayer: prayer,
      prayed: true,
      scheduledAt: DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        hour,
      ),
      prayedAt: DateTime(yesterday.year, yesterday.month, yesterday.day, hour),
    );
    final qada = InMemoryQadaRepository();
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository([
        prayed(PrayerId.fajr, 5),
        prayed(PrayerId.dhuhr, 12),
        prayed(PrayerId.asr, 15),
      ]),
      qadaRepository: qada,
    );
    await state.load();
    bool maghribAdded() => state.qadaMovements.any(
      (m) =>
          m.isAutoAdd &&
          m.originDateKey == yesterdayKey &&
          m.prayer == PrayerId.maghrib,
    );
    // تعديل العشاء -١٢٠ دقيقة يقدّم نهاية نافذة المغرب إلى
    // ١٦:٢١ أمس، قبل آخر مزامنة؛ إعادة المسح تلتقطها.
    await state.updateSettings(
      state.settings.copyWith(adjustments: {PrayerId.isha: -120}),
    );
    expect(maghribAdded(), isTrue);
    // إعادة مسح ثانية لا تكررها: مفتاح المصدر يمنع الازدواج.
    await state.updateSettings(state.settings.copyWith(adjustments: const {}));
    expect(
      state.qadaMovements
          .where(
            (m) =>
                m.isAutoAdd &&
                m.originDateKey == yesterdayKey &&
                m.prayer == PrayerId.maghrib,
          )
          .length,
      1,
    );
    state.dispose();
  });

  test('فجر الغد تقويميًا لا +٢٤ ساعة في نهاية نافذة العشاء', () {
    final day = _dayAt(DateTime(2026, 10, 29));
    expect(
      prayerWindowEnd(day, null, PrayerId.isha),
      DateTime(2026, 10, 30, 5),
    );
    final bounds = prayerTimingBounds(
      PrayerRecord(
        dateKey: '2026-10-29',
        prayer: PrayerId.isha,
        prayed: true,
        scheduledAt: day[PrayerId.isha],
        prayedAt: day[PrayerId.isha],
      ),
      day: day,
    );
    expect(bounds.windowEnd, DateTime(2026, 10, 30, 5));
  });
}
