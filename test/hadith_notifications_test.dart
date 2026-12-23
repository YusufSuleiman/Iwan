import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/notifications/hadith_data.dart';
import 'package:iwan/features/notifications/hadith_selector.dart';
import 'package:iwan/features/notifications/qada_reminder_planner.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/records/prayer_record.dart';

DayPrayerTimes _day(DateTime date) => DayPrayerTimes(
  date: DateTime(date.year, date.month, date.day),
  times: {
    PrayerId.fajr: DateTime(date.year, date.month, date.day, 5, 12),
    PrayerId.sunrise: DateTime(date.year, date.month, date.day, 6, 45),
    PrayerId.dhuhr: DateTime(date.year, date.month, date.day, 11, 52),
    PrayerId.asr: DateTime(date.year, date.month, date.day, 14, 40),
    PrayerId.maghrib: DateTime(date.year, date.month, date.day, 16, 58),
    PrayerId.isha: DateTime(date.year, date.month, date.day, 18, 21),
  },
);

void main() {
  group('بيانات الأحاديث', () {
    test('٤١ ترغيبًا و١٢ ترهيبًا بلا تكرار معرّفات', () {
      expect(encouragementHadiths.length, 41);
      expect(warningHadiths.length, 12);
      expect(
        allPrayerHadiths.map((h) => h.id).toSet().length,
        allPrayerHadiths.length,
      );
      expect(warningHadiths.every((h) => h.tone == HadithTone.warning), true);
    });

    test('قرارات المراجعة: حذف ونقل واستبدال', () {
      final ids = allPrayerHadiths.map((h) => h.id).toSet();
      // حذف أجر الحاج، ومن سمع النداء، والتحريق.
      expect(ids.contains('e20'), false);
      expect(ids.contains('w4'), false);
      expect(ids.contains('w5'), false);
      // ذمة الفجر منقولة إلى الترغيب للفجر فقط.
      final dhimma = hadithById('e42')!;
      expect(dhimma.tone, HadithTone.encouragement);
      expect(dhimma.appliesTo(PrayerId.fajr, DateTime(2026, 12, 21)), true);
      expect(dhimma.appliesTo(PrayerId.isha, DateTime(2026, 12, 21)), false);
      // استبدالات المراجعة.
      expect(hadithById('e8')!.text, contains('قُمْ يَا بِلَالُ'));
      expect(hadithById('e9')!.text, contains('مُقْبِلٌ عَلَيْهِمَا'));
      expect(hadithById('e16')!.text, contains('رَضِيتُ بِاللَّهِ رَبًّا'));
      expect(hadithById('e27')!.text, contains('جَلَسَ فِي مُصَلَّاهُ'));
      expect(hadithById('e34')!.text, contains('تَوَارَتْ بِالْحِجَابِ'));
      expect(hadithById('w15')!.text, contains('اخْتِلَاسٌ'));
      // حديث ترك الصلاة بشرح محايد دائمًا.
      expect(hadithById('w1')!.note, contains('الجمهور على عدم تكفيره'));
      expect(hadithById('w1')!.severeWarning, true);
    });

    test('أحاديث الجمعة لا تظهر في الخمس', () {
      final monday = DateTime(2026, 12, 21);
      final friday = DateTime(2026, 12, 25);
      for (final h in allPrayerHadiths.where(
        (h) => h.category == HadithCategory.jumuah,
      )) {
        for (final prayer in PrayerId.obligatory) {
          expect(h.appliesTo(prayer, monday), false, reason: h.id);
        }
        expect(h.appliesTo(PrayerId.dhuhr, friday), true, reason: h.id);
        expect(h.appliesTo(PrayerId.asr, friday), false, reason: h.id);
      }
    });

    test('حديث القضاء لا يدخل دوران الصلاة الحاضرة', () {
      final qada = encouragementHadiths.firstWhere(
        (h) => h.category == HadithCategory.qada,
      );
      for (final prayer in PrayerId.obligatory) {
        expect(qada.appliesTo(prayer, DateTime(2026, 12, 21)), false);
      }
    });
  });

  group('الاختيار الموزون', () {
    test('لا ترهيب في أول تنبيه حديث أبدًا', () {
      final selector = HadithSelector(HadithRotationState(), random: Random(7));
      for (var i = 0; i < 200; i++) {
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.asr,
          date: DateTime(2026, 12, 21),
          fireAt: DateTime(2026, 12, 21, 15).add(Duration(days: i)),
          hadithOrdinal: 0,
        );
        expect(hadith!.tone, HadithTone.encouragement);
      }
    });

    test('الترهيب نحو واحد من عشرة بعد الأول', () {
      final selector = HadithSelector(
        HadithRotationState(),
        random: Random(42),
      );
      var warnings = 0;
      const total = 2000;
      for (var i = 0; i < total; i++) {
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 21),
          fireAt: DateTime(2026, 12, 21, 12).add(Duration(minutes: i)),
          hadithOrdinal: 1,
        );
        if (hadith!.tone == HadithTone.warning) warnings++;
        // تسوية فورية حتى تدور السلة كما في الاستعمال الفعلي.
        selector.settle(
          DateTime(2026, 12, 21, 12).add(Duration(minutes: i + 1)),
        );
      }
      expect(warnings / total, inInclusiveRange(0.06, 0.14));
    });

    test('غير الظاهر أولًا حتى تنفد السلة ثم دورة جديدة', () {
      final state = HadithRotationState();
      final selector = HadithSelector(state, random: Random(3));
      final seen = <String>{};
      // أول تنبيه يفضل الأذان والخاصة: للظهر ٦ أذان + ٢ خاصة.
      for (var i = 0; i < 8; i++) {
        final fireAt = DateTime(2026, 12, 21, 12).add(Duration(days: i));
        final hadith = selector.pick(
          slotKey: 'dhuhr-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 21).add(Duration(days: i)),
          fireAt: fireAt,
          hadithOrdinal: 0,
        )!;
        expect(seen.add(hadith.id), true, reason: 'تكرار قبل النفاد: $i');
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
    });

    test('نفاد الترغيب لا يرفع نسبة الترهيب', () {
      // كل الترغيب ظهر مرة: السلة في دورة جديدة، والاحتمال
      // الثابت وحده يحسم، فلا يتركز الترهيب في الآخر.
      final state = HadithRotationState(
        encouragementCounts: {for (final h in encouragementHadiths) h.id: 1},
      );
      final selector = HadithSelector(state, random: Random(11));
      var warnings = 0;
      const total = 1000;
      for (var i = 0; i < total; i++) {
        final fireAt = DateTime(2026, 12, 21, 12).add(Duration(minutes: i));
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 21),
          fireAt: fireAt,
          hadithOrdinal: 2,
        )!;
        if (hadith.tone == HadithTone.warning) warnings++;
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
      expect(warnings / total, inInclusiveRange(0.05, 0.15));
    });

    test('إغلاق أحاديث المسجد والجماعة يمنعها كلها', () {
      final selector = HadithSelector(
        HadithRotationState(),
        random: Random(9),
        mosqueJamaahHadithEnabled: false,
      );
      for (var i = 0; i < 500; i++) {
        final fireAt = DateTime(2026, 12, 21, 12).add(Duration(minutes: i));
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 21),
          fireAt: fireAt,
          hadithOrdinal: 1,
        )!;
        expect(hadith.mosqueOrJamaah, false, reason: hadith.id);
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
    });

    test('لا كفر أو حبط أو نفاق بعد فوات الوقت', () {
      final selector = HadithSelector(HadithRotationState(), random: Random(4));
      for (var i = 0; i < 500; i++) {
        final fireAt = DateTime(2026, 12, 21, 15).add(Duration(minutes: i));
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.asr,
          date: DateTime(2026, 12, 21),
          fireAt: fireAt,
          hadithOrdinal: 1,
          windowExpired: true,
        )!;
        expect(hadith.severeWarning, false, reason: hadith.id);
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
    });

    test('تعيين قديم محذوف أو مخالف للسياق يُستبدل', () {
      final state = HadithRotationState(
        assignments: {
          'a': HadithAssignment(
            hadithId: 'w5',
            fireAt: DateTime(2026, 12, 21, 15),
          ),
          'b': HadithAssignment(
            hadithId: 'w9',
            fireAt: DateTime(2026, 12, 21, 15),
          ),
        },
      );
      final selector = HadithSelector(state, random: Random(2));
      final a = selector.pick(
        slotKey: 'a',
        prayer: PrayerId.asr,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 15),
        hadithOrdinal: 1,
      )!;
      final b = selector.pick(
        slotKey: 'b',
        prayer: PrayerId.asr,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 15),
        hadithOrdinal: 1,
      )!;
      expect(a.id, isNot('w5'));
      expect(b.id, isNot('w9'));
    });

    test('قيود المراجعة: توزيع الرواتب وغسل الجمعة وترهيبها', () {
      expect(hadithById('e10')!.text, contains('تَطَوُّعًا غَيْرَ فَرِيضَةٍ'));
      expect(hadithById('e10')!.note, contains('توزيعها عند الترمذي'));
      expect(hadithById('e39')!.firstHadithOnly, true);
      expect(hadithById('w9')!.contextGated, true);
      expect(hadithById('w10')!.contextGated, true);
      // غسل الجمعة في أول تنبيه فقط، وترهيب الجمعة لا يصل
      // لمن أغلق أحاديث المسجد والجماعة.
      final selector = HadithSelector(
        HadithRotationState(),
        random: Random(6),
        mosqueJamaahHadithEnabled: false,
      );
      for (var i = 0; i < 500; i++) {
        final fireAt = DateTime(2026, 12, 25, 12).add(Duration(minutes: i));
        final hadith = selector.pick(
          slotKey: 'fri-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 25),
          fireAt: fireAt,
          hadithOrdinal: 1,
        )!;
        expect(hadith.id, isNot('e39'));
        expect(hadith.contextGated, false, reason: hadith.id);
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
    });

    test('حديث ترك الصلاة لا يظهر بعد فوات صلاة سابقة', () {
      final selector = HadithSelector(HadithRotationState(), random: Random(8));
      for (var i = 0; i < 500; i++) {
        final fireAt = DateTime(2026, 12, 21, 12).add(Duration(minutes: i));
        final hadith = selector.pick(
          slotKey: 'slot-$i',
          prayer: PrayerId.dhuhr,
          date: DateTime(2026, 12, 21),
          fireAt: fireAt,
          hadithOrdinal: 1,
          previousPrayerMissed: true,
        )!;
        expect(hadith.id, isNot('w1'));
        selector.settle(fireAt.add(const Duration(minutes: 1)));
      }
    });

    test('التعيين ثابت عند إعادة الجدولة', () {
      final state = HadithRotationState();
      final first = HadithSelector(state, random: Random(1)).pick(
        slotKey: '2026-12-21/asr/1',
        prayer: PrayerId.asr,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 14, 45),
        hadithOrdinal: 0,
      );
      final again = HadithSelector(state, random: Random(99)).pick(
        slotKey: '2026-12-21/asr/1',
        prayer: PrayerId.asr,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 14, 45),
        hadithOrdinal: 0,
      );
      expect(again!.id, first!.id);
    });
    test('تعيين خانة خرجت من الخطة لا يُحسب ظاهرًا ولا يحجز حديثه', () {
      final state = HadithRotationState(
        encouragementCounts: {
          for (final h in encouragementHadiths) h.id: h.id == 'e26' ? 0 : 10,
        },
        assignments: {
          // خانة ماضية لم تعد في الخطة: لم تظهر فلا تُحسب.
          '2026-12-21/asr/9': HadithAssignment(
            hadithId: 'e1',
            fireAt: DateTime(2026, 12, 21, 14, 45),
          ),
          // خانة قادمة خرجت من الخطة: لا تحجز حديثها عن غيرها.
          '2026-12-21/isha/9': HadithAssignment(
            hadithId: 'e26',
            fireAt: DateTime(2026, 12, 21, 18, 26),
          ),
        },
      );
      final selector = HadithSelector(state, random: Random(1));
      selector.settle(
        DateTime(2026, 12, 21, 15),
        activeSlotKeys: const {},
        shownSlotKeys: const {},
      );
      expect(state.assignments, isEmpty);
      expect(state.encouragementCounts['e1'], 10);
      // e26 الأقل ظهورًا ومفضّل للفجر؛ لو بقي محجوزًا لاختير غيره.
      final picked = selector.pick(
        slotKey: '2026-12-22/fajr/1',
        prayer: PrayerId.fajr,
        date: DateTime(2026, 12, 22),
        fireAt: DateTime(2026, 12, 22, 5, 17),
        hadithOrdinal: 0,
      );
      expect(picked!.id, 'e26');
    });

    test('سقف المسجد يشمل تعيينًا قائمًا لخانة لاحقة في اليوم', () {
      final state = HadithRotationState(
        encouragementCounts: {
          for (final h in encouragementHadiths) h.id: h.id == 'e26' ? 0 : 10,
        },
        assignments: {
          '2026-12-21/isha/1': HadithAssignment(
            hadithId: 'e17',
            fireAt: DateTime(2026, 12, 21, 18, 26),
          ),
        },
      );
      final selector = HadithSelector(state, random: Random(1));
      // e26 مفضّل للفجر والأقل ظهورًا، لكن تعيين العشاء القائم
      // استهلك حديث المسجد/الجماعة الوحيد لهذا اليوم.
      final picked = selector.pick(
        slotKey: '2026-12-21/fajr/1',
        prayer: PrayerId.fajr,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 5, 17),
        hadithOrdinal: 0,
      );
      expect(picked!.mosqueOrJamaah, false);
    });

    test('حديث مسجد ظهر اليوم وسُوّي يستهلك سقف اليوم', () {
      final state = HadithRotationState(
        encouragementCounts: {
          for (final h in encouragementHadiths) h.id: h.id == 'e36' ? 0 : 10,
        },
        assignments: {
          '2026-12-21/fajr/1': HadithAssignment(
            hadithId: 'e26',
            fireAt: DateTime(2026, 12, 21, 5, 17),
          ),
        },
      );
      final selector = HadithSelector(state, random: Random(1));
      selector.settle(
        DateTime(2026, 12, 21, 6),
        activeSlotKeys: const {},
        shownSlotKeys: const {'2026-12-21/fajr/1'},
      );
      expect(state.encouragementCounts['e26'], 11);
      // e36 مفضّل للعشاء والأقل ظهورًا، لكن سقف اليوم استُهلك فجرًا.
      final picked = selector.pick(
        slotKey: '2026-12-21/isha/1',
        prayer: PrayerId.isha,
        date: DateTime(2026, 12, 21),
        fireAt: DateTime(2026, 12, 21, 18, 26),
        hadithOrdinal: 0,
      );
      expect(picked!.mosqueOrJamaah, false);
    });
  });

  group('المخطط', () {
    test('الأذان وحده و+٥ أول حديث وحديث مع كل تنبيه', () {
      final planned = planReminders(
        days: [_day(DateTime(2026, 12, 21)), _day(DateTime(2026, 12, 22))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 21, 4),
        hadithSelector: HadithSelector(
          HadithRotationState(),
          random: Random(5),
        ),
      );
      final asr = planned
          .where((r) => r.prayer == PrayerId.asr && r.dateKey == '2026-12-21')
          .toList();
      expect(asr.first.isAdhan, true);
      expect(asr.first.hadith, isNull);
      expect(asr[1].fireAt, DateTime(2026, 12, 21, 14, 45));
      expect(asr[1].hadith, isNotNull);
      expect(asr[1].hadith!.tone, HadithTone.encouragement);
      expect(asr.skip(1).every((r) => r.hadith != null), true);
      expect(asr.every((r) => r.title == 'تنبيه صلاة العصر'), true);
      expect(asr.first.body, isEmpty);
      expect(asr.skip(1).every((r) => r.body == r.hadith!.line), true);
      // لا تكرار حديث داخل اليوم نفسه.
      final dayIds = planned
          .where((r) => r.dateKey == '2026-12-21' && r.hadith != null)
          .map((r) => r.hadith!.id)
          .toList();
      expect(dayIds.toSet().length, dayIds.length);
    });

    test('إغلاق مفتاح الحديث يبقي العنوان فقط', () {
      final planned = planReminders(
        days: [_day(DateTime(2026, 12, 21)), _day(DateTime(2026, 12, 22))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 21, 4),
        hadithEnabled: false,
        hadithSelector: HadithSelector(HadithRotationState()),
      );
      expect(planned.every((r) => r.hadith == null), true);
      expect(planned.every((r) => r.body.isEmpty), true);
      expect(
        planned.every((r) => r.title == 'تنبيه صلاة ${r.prayer.arabicName}'),
        true,
      );
    });
    test('تعيين صلاة مسجّلة أو خانة خارج الخطة لا يُحسب، والظاهر يُحسب', () {
      final state = HadithRotationState(
        assignments: {
          // العصر سُجّلت: تنبيهها لم يظهر فلا يُحسب.
          '2026-12-21/asr/1': HadithAssignment(
            hadithId: 'e1',
            fireAt: DateTime(2026, 12, 21, 14, 45),
          ),
          // خانة ٩ ليست في خطة المتوازن أصلًا.
          '2026-12-21/asr/9': HadithAssignment(
            hadithId: 'e2',
            fireAt: DateTime(2026, 12, 21, 16),
          ),
          // الظهر غير مسجّلة وخانتها في الخطة ومرّت: ظهرت.
          '2026-12-21/dhuhr/1': HadithAssignment(
            hadithId: 'e3',
            fireAt: DateTime(2026, 12, 21, 11, 57),
          ),
          // المغرب قادمة في الخطة: تعيينها يبقى كما هو.
          '2026-12-21/maghrib/1': HadithAssignment(
            hadithId: 'e4',
            fireAt: DateTime(2026, 12, 21, 17, 3),
          ),
        },
      );
      final planned = planReminders(
        days: [_day(DateTime(2026, 12, 21)), _day(DateTime(2026, 12, 22))],
        records: [
          PrayerRecord(
            dateKey: '2026-12-21',
            prayer: PrayerId.asr,
            prayed: true,
            scheduledAt: DateTime(2026, 12, 21, 14, 40),
            prayedAt: DateTime(2026, 12, 21, 14, 50),
          ),
        ],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 21, 15),
        hadithSelector: HadithSelector(state, random: Random(5)),
      );
      expect(state.encouragementCounts['e1'], isNull);
      expect(state.encouragementCounts['e2'], isNull);
      expect(state.encouragementCounts['e3'], 1);
      expect(state.assignments.keys, isNot(contains('2026-12-21/asr/1')));
      expect(state.assignments.keys, isNot(contains('2026-12-21/asr/9')));
      expect(state.assignments.keys, isNot(contains('2026-12-21/dhuhr/1')));
      final maghribFirstHadith = planned.singleWhere(
        (r) =>
            r.dateKey == '2026-12-21' &&
            r.prayer == PrayerId.maghrib &&
            r.slot == 1,
      );
      expect(maghribFirstHadith.hadith!.id, 'e4');
    });

    test('سقف المسجد في الخطة يشمل تعيين عشاء قائمًا', () {
      final state = HadithRotationState(
        encouragementCounts: {
          for (final h in encouragementHadiths) h.id: h.id == 'e26' ? 0 : 10,
        },
        warningCounts: {for (final h in warningHadiths) h.id: 10},
        assignments: {
          '2026-12-21/isha/1': HadithAssignment(
            hadithId: 'e17',
            fireAt: DateTime(2026, 12, 21, 18, 26),
          ),
        },
      );
      final planned = planReminders(
        days: [_day(DateTime(2026, 12, 21)), _day(DateTime(2026, 12, 22))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 21, 4),
        hadithSelector: HadithSelector(state, random: Random(5)),
      );
      final mosqueThatDay = planned.where(
        (r) => r.dateKey == '2026-12-21' && (r.hadith?.mosqueOrJamaah ?? false),
      );
      expect(mosqueThatDay.length, 1);
      expect(mosqueThatDay.single.prayer, PrayerId.isha);
      expect(mosqueThatDay.single.hadith!.id, 'e17');
    });

    test('إغلاق التذكيرات أو الحديث يمسح تعيينات الخانات القادمة', () {
      for (final (enabled, hadithEnabled) in [(false, true), (true, false)]) {
        final state = HadithRotationState(
          assignments: {
            '2026-12-21/asr/1': HadithAssignment(
              hadithId: 'e1',
              fireAt: DateTime(2026, 12, 21, 14, 45),
            ),
          },
        );
        planReminders(
          days: [_day(DateTime(2026, 12, 21)), _day(DateTime(2026, 12, 22))],
          records: const [],
          pattern: ReminderPattern.balanced,
          enabled: enabled,
          hadithEnabled: hadithEnabled,
          now: DateTime(2026, 12, 21, 4),
          hadithSelector: HadithSelector(state, random: Random(5)),
        );
        expect(state.assignments, isEmpty);
        expect(state.encouragementCounts['e1'], isNull);
      }
    });

    test('تعيين قائم يتبع موعد خانته إذا تحرّكت المواقيت', () {
      final base = _day(DateTime(2026, 12, 21));
      final shifted = DayPrayerTimes(
        date: base.date,
        times: {
          for (final entry in base.times.entries)
            entry.key: entry.value.add(const Duration(minutes: 10)),
        },
      );
      final state = HadithRotationState(
        assignments: {
          '2026-12-21/asr/1': HadithAssignment(
            hadithId: 'e11',
            fireAt: DateTime(2026, 12, 21, 14, 45),
          ),
        },
      );
      final planned = planReminders(
        days: [shifted, _day(DateTime(2026, 12, 22))],
        records: const [],
        pattern: ReminderPattern.balanced,
        enabled: true,
        now: DateTime(2026, 12, 21, 4),
        hadithSelector: HadithSelector(state, random: Random(5)),
      );
      final asrFirstHadith = planned.singleWhere(
        (r) =>
            r.dateKey == '2026-12-21' &&
            r.prayer == PrayerId.asr &&
            r.slot == 1,
      );
      expect(asrFirstHadith.fireAt, DateTime(2026, 12, 21, 14, 55));
      expect(asrFirstHadith.hadith!.id, 'e11');
      expect(
        state.assignments['2026-12-21/asr/1']!.fireAt,
        DateTime(2026, 12, 21, 14, 55),
      );
    });
  });

  group('تذكير القضاء', () {
    final balances = QadaBalances.fromMovements([
      QadaMovement(
        type: QadaMovementType.add,
        prayer: PrayerId.fajr,
        delta: 3,
        createdAt: DateTime(2026, 12, 1),
      ),
    ]);

    test('ثلاث مرات أسبوعيًا مساءً والحديث مرة أسبوعيًا', () {
      // الاثنين ٢١ ديسمبر ٢٠٢٦.
      final planned = planQadaReminders(
        enabled: true,
        hour: 20,
        balances: balances,
        movements: const [],
        now: DateTime(2026, 12, 21, 10),
      );
      expect(planned.map((r) => r.fireAt.weekday), [
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      ]);
      expect(planned.every((r) => r.fireAt.hour == 20), true);
      expect(planned.where((r) => r.body.contains('قال ﷺ')).length, 1);
    });

    test('صامت في يوم قضى فيه، ومتوقف عند صفر المتبقي', () {
      final paidMonday = planQadaReminders(
        enabled: true,
        hour: 20,
        balances: balances,
        movements: [
          QadaMovement(
            type: QadaMovementType.deduct,
            prayer: PrayerId.fajr,
            delta: -1,
            createdAt: DateTime(2026, 12, 21, 9),
          ),
        ],
        now: DateTime(2026, 12, 21, 10),
      );
      expect(paidMonday.any((r) => r.fireAt.weekday == DateTime.monday), false);
      expect(
        planQadaReminders(
          enabled: true,
          hour: 20,
          balances: QadaBalances.fromMovements(const []),
          movements: const [],
          now: DateTime(2026, 12, 21, 10),
        ),
        isEmpty,
      );
      expect(
        planQadaReminders(
          enabled: false,
          hour: 20,
          balances: balances,
          movements: const [],
          now: DateTime(2026, 12, 21, 10),
        ),
        isEmpty,
      );
    });
  });
}
