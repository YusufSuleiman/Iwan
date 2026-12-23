// تصنيف أداء الصلاة: «في وقتها» أو «متأخرة في وقتها» أو
// «فائتة»، بقواعد المستخدم المحسومة:
//
// - الفجر: لا «متأخرة»؛ في وقتها قبل الشروق، وفائتة عند
//   الشروق أو بعده.
// - العشاء: في وقتها حتى ثلث الليل الأول، ومتأخرة بعده
//   حتى فجر اليوم التالي، وفائتة عند الفجر أو بعده؛ فوقت
//   الضرورة يمتد للفجر ونصف الليل ليس فواتًا. الليل من
//   المغرب إلى فجر الغد فيُحسب ثلثه تلقائيًا.
// - الظهر والعصر والمغرب: متأخرة بعد حدّ قابل للتعديل من
//   الأذان (٤٠ دقيقة افتراضيًا)، وفائتة عند دخول الصلاة
//   التالية.
// - صلاة المسجد في وقتها دائمًا: المسجد يصلي في الإقامة،
//   ووقت التسجيل بعد الرجوع ليس وقت الأداء.
//
// السجل وحده يحفظ الأذان ووقت الأداء وعلامة المسجد، لذا
// تُشتق الحدود من مواقيت اليوم المحمّلة متى توفرت. عند غياب
// مواقيت يوم السجل (سجل قديم لم تُجلب مواقيت شهره بعد) نلجأ
// لتقدير محافظ موثّق في [prayerTimingBounds] بدل ادعاء دقة
// غير موجودة.
import '../prayer_times/prayer_models.dart';
import 'prayer_record.dart';

enum PrayerTimingCategory {
  onTime('في وقتها'),
  late('متأخرة في وقتها'),
  missed('فائتة'),

  /// مسجلة غير مؤدّاة لكن نافذتها لم تخرج بعد: ليست فائتة
  /// بعد، فقد تُصلّى قبل خروج الوقت.
  pending('لم يخرج وقتها بعد'),

  /// وقت أداء يسبق الأذان بفارق لا يفسّره تقريب أو اختلاف
  /// ساعة: لا يُحسب «في وقتها».
  beforeTime('قبل وقتها');

  const PrayerTimingCategory(this.arabicLabel);
  final String arabicLabel;
}

/// حدّا تصنيف صلاة واحدة: بعد [lateAfter] تصبح متأخرة
/// (إن لم تكن فائتة)، وعند [windowEnd] أو بعده تصبح فائتة.
/// [lateAfter] يساوي [windowEnd] للفجر إذ لا متأخرة فيه.
class PrayerTimingBounds {
  const PrayerTimingBounds({
    required this.lateAfter,
    required this.windowEnd,

    /// صحيح إذا قُدّرت الحدود لغياب مواقيت اليوم الفعلية.
    this.isApproximate = false,
  });

  final DateTime lateAfter;
  final DateTime windowEnd;
  final bool isApproximate;
}

/// نهاية الثلث الأول من الليل (المغرب ← فجر الغد).
DateTime nightFirstThirdEnd(DateTime maghrib, DateTime nextFajr) => maghrib.add(
  Duration(milliseconds: nextFajr.difference(maghrib).inMilliseconds ~/ 3),
);

/// نصف الليل الشرعي (منتصف المسافة مغرب ← فجر الغد).
/// ليس حدّ فوات العشاء (وقت الضرورة للفجر)، لكنه سقف
/// عملي لتذكيراتها حتى لا تنبّه طوال الليل.
DateTime nightHalfEnd(DateTime maghrib, DateTime nextFajr) => maghrib.add(
  Duration(milliseconds: nextFajr.difference(maghrib).inMilliseconds ~/ 2),
);

/// أقل نافذة صلاة معترف بها: خمس دقائق بعد الأذان. مواقيت
/// خطوط العرض العالية (أو تعديل يدوي كبير) قد تجعل نهاية
/// النافذة عند الأذان أو قبله، فتُضاف الفائتة لحظة دخولها
/// ولا يبقى حتى تنبيه أذان؛ الحدّ الأدنى يمنع ذلك دون أن
/// يغيّر أي نافذة طبيعية.
const minPrayerWindow = Duration(minutes: 5);

/// نهاية نافذة صلاة في يومها: الفجر بالشروق، والعشاء بفجر
/// اليوم التالي (وقت الضرورة)، والباقي بالصلاة التالية،
/// وبحدّ أدنى [minPrayerWindow] بعد الأذان دائمًا.
///
/// [nextDay] لازم لفجر غد العشاء؛ بدونه فقط نقدّره بفجر
/// اليوم نفسه في الغد تقويميًا (آخر يوم في جدول محمّل لا
/// يليه يوم) — إضافة ٢٤ ساعة تكسر يوم الرجوع الشتوي
/// (٢٥ ساعة) فتبقى في التاريخ نفسه.
/// عرض «الصلاة الحالية» في اليوم والودجت يتبع تاريخ اليوم،
/// فبعد منتصف الليل على الساعة تظهر التالية فجرًا وإن ظلّت
/// عشاء الأمس قابلة للأداء حتى الفجر في التصنيف.
DateTime prayerWindowEnd(
  DayPrayerTimes day,
  DayPrayerTimes? nextDay,
  PrayerId prayer,
) {
  final end = switch (prayer) {
    PrayerId.fajr => day[PrayerId.sunrise],
    PrayerId.dhuhr => day[PrayerId.asr],
    PrayerId.asr => day[PrayerId.maghrib],
    PrayerId.maghrib => day[PrayerId.isha],
    PrayerId.isha =>
      nextDay?[PrayerId.fajr] ?? addCalendarDays(day[PrayerId.fajr], 1),
    PrayerId.sunrise => day[prayer],
  };
  if (prayer == PrayerId.sunrise) return end;
  final floor = day[prayer].add(minPrayerWindow);
  return end.isAfter(floor) ? end : floor;
}

/// حدود تصنيف [record] من مواقيت يومه [day] واليوم التالي
/// [nextDay] إن توفرا، وحدّ التأخير [lateThresholdMinutes]
/// للظهر والعصر والمغرب.
///
/// الاحتياط عند غياب المواقيت (سجل لا نملك جدول يومه):
/// - الفجر: الشروق مقدّرًا بعد الأذان بساعة ونصف.
/// - الظهر والعصر والمغرب: حدّ التأخير من الأذان كالمعتاد،
///   ونهاية النافذة آخر اليوم، فلا تُحكم «فائتة» بلا معرفة
///   وقت الصلاة التالية إلا إن صُلّيت في يوم لاحق.
/// - العشاء: إن عُرف يومها دون غدها قُدّر فجر الغد بفجر
///   اليوم نفسه في الغد تقويميًا؛ وإن غاب اليوم كله قُدّر
///   الثلث بعد الأذان بساعتين وفجر الغد بعد تسع ساعات.
///
/// في خطوط العرض العالية صيفًا قد يسبق ثلث الليل أذان
/// العشاء نفسه، فلا تُصنَّف الصلاة «متأخرة» لحظة أذانها:
/// حدّ التأخير لا يقل عن [minPrayerWindow] بعد الأذان،
/// ونهاية النافذة كذلك (انظر [prayerWindowEnd]).
PrayerTimingBounds prayerTimingBounds(
  PrayerRecord record, {
  DayPrayerTimes? day,
  DayPrayerTimes? nextDay,
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
}) {
  final adhan = record.scheduledAt;
  final floor = adhan.add(minPrayerWindow);
  switch (record.prayer) {
    case PrayerId.fajr:
      final sunrise =
          day?[PrayerId.sunrise] ?? adhan.add(const Duration(minutes: 90));
      final windowEnd = sunrise.isAfter(floor) ? sunrise : floor;
      return PrayerTimingBounds(
        lateAfter: windowEnd,
        windowEnd: windowEnd,
        isApproximate: day == null,
      );
    case PrayerId.dhuhr || PrayerId.asr || PrayerId.maghrib:
      var windowEnd = day == null
          ? DateTime(adhan.year, adhan.month, adhan.day + 1)
          : prayerWindowEnd(day, nextDay, record.prayer);
      if (!windowEnd.isAfter(floor)) windowEnd = floor;
      return PrayerTimingBounds(
        lateAfter: adhan.add(Duration(minutes: lateThresholdMinutes)),
        windowEnd: windowEnd,
        isApproximate: day == null,
      );
    case PrayerId.isha:
      if (day != null) {
        final maghrib = day[PrayerId.maghrib];
        final nextFajr =
            nextDay?[PrayerId.fajr] ?? addCalendarDays(day[PrayerId.fajr], 1);
        final third = nightFirstThirdEnd(maghrib, nextFajr);
        final windowEnd = prayerWindowEnd(day, nextDay, PrayerId.isha);
        var lateAfter = third.isAfter(floor) ? third : floor;
        if (lateAfter.isAfter(windowEnd)) lateAfter = windowEnd;
        return PrayerTimingBounds(
          lateAfter: lateAfter,
          windowEnd: windowEnd,
          isApproximate: nextDay == null,
        );
      }
      return PrayerTimingBounds(
        lateAfter: adhan.add(const Duration(hours: 2)),
        windowEnd: adhan.add(const Duration(hours: 9)),
        isApproximate: true,
      );
    case PrayerId.sunrise:
      return PrayerTimingBounds(lateAfter: adhan, windowEnd: adhan);
  }
}

/// هامش سماح قبل الأذان: تقريب دقائق المواقيت واختلاف
/// ساعة الجهاز لا يجعلان الأداء «قبل وقتها».
const beforeAdhanGrace = Duration(minutes: 30);

/// تصنيف سجل واحد. «غير مؤدّاة» صراحة فائتة فقط بعد خروج
/// نافذتها؛ قبل ذلك [PrayerTimingCategory.pending] فقد
/// تُصلّى بعد. وصلاة المسجد في وقتها مهما تأخر التسجيل،
/// والمؤدّاة بلا وقت أداء محفوظ (بيانات قديمة) تُحتسب في
/// وقتها لتعذّر الحكم عليها. أداء يسبق الأذان بأكثر من
/// [beforeAdhanGrace] ليس «في وقتها».
PrayerTimingCategory classifyPrayerRecord(
  PrayerRecord record, {
  DayPrayerTimes? day,
  DayPrayerTimes? nextDay,
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
  DateTime? now,
}) {
  final bounds = prayerTimingBounds(
    record,
    day: day,
    nextDay: nextDay,
    lateThresholdMinutes: lateThresholdMinutes,
  );
  if (!record.prayed) {
    return (now ?? DateTime.now()).isBefore(bounds.windowEnd)
        ? PrayerTimingCategory.pending
        : PrayerTimingCategory.missed;
  }
  if (record.mosque) return PrayerTimingCategory.onTime;
  final prayedAt = record.prayedAt;
  if (prayedAt == null) return PrayerTimingCategory.onTime;
  if (prayedAt.isBefore(record.scheduledAt.subtract(beforeAdhanGrace))) {
    return PrayerTimingCategory.beforeTime;
  }
  if (!prayedAt.isBefore(bounds.windowEnd)) {
    return PrayerTimingCategory.missed;
  }
  if (prayedAt.isAfter(bounds.lateAfter)) return PrayerTimingCategory.late;
  return PrayerTimingCategory.onTime;
}
