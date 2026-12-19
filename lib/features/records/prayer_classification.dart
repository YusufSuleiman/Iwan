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
  missed('فائتة');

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

/// نهاية نافذة صلاة في يومها: الفجر بالشروق، والعشاء بفجر
/// اليوم التالي (وقت الضرورة)، والباقي بالصلاة التالية.
///
/// [nextDay] لازم لفجر غد العشاء؛ بدونه فقط نقدّره بفجر
/// اليوم نفسه +٢٤ ساعة (آخر يوم في جدول محمّل لا يليه يوم).
/// عرض «الصلاة الحالية» في اليوم والودجت يتبع تاريخ اليوم،
/// فبعد منتصف الليل على الساعة تظهر التالية فجرًا وإن ظلّت
/// عشاء الأمس قابلة للأداء حتى الفجر في التصنيف.
DateTime prayerWindowEnd(
  DayPrayerTimes day,
  DayPrayerTimes? nextDay,
  PrayerId prayer,
) {
  return switch (prayer) {
    PrayerId.fajr => day[PrayerId.sunrise],
    PrayerId.dhuhr => day[PrayerId.asr],
    PrayerId.asr => day[PrayerId.maghrib],
    PrayerId.maghrib => day[PrayerId.isha],
    PrayerId.isha =>
      nextDay?[PrayerId.fajr] ??
          day[PrayerId.fajr].add(const Duration(days: 1)),
    PrayerId.sunrise => day[prayer],
  };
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
///   اليوم نفسه +٢٤ ساعة؛ وإن غاب اليوم كله قُدّر الثلث
///   بعد الأذان بساعتين وفجر الغد بعد تسع ساعات.
PrayerTimingBounds prayerTimingBounds(
  PrayerRecord record, {
  DayPrayerTimes? day,
  DayPrayerTimes? nextDay,
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
}) {
  final adhan = record.scheduledAt;
  switch (record.prayer) {
    case PrayerId.fajr:
      final sunrise =
          day?[PrayerId.sunrise] ?? adhan.add(const Duration(minutes: 90));
      return PrayerTimingBounds(
        lateAfter: sunrise,
        windowEnd: sunrise,
        isApproximate: day == null,
      );
    case PrayerId.dhuhr || PrayerId.asr || PrayerId.maghrib:
      final windowEnd = day == null
          ? DateTime(adhan.year, adhan.month, adhan.day + 1)
          : prayerWindowEnd(day, nextDay, record.prayer);
      return PrayerTimingBounds(
        lateAfter: adhan.add(Duration(minutes: lateThresholdMinutes)),
        windowEnd: windowEnd,
        isApproximate: day == null,
      );
    case PrayerId.isha:
      if (day != null) {
        final maghrib = day[PrayerId.maghrib];
        final nextFajr =
            nextDay?[PrayerId.fajr] ??
            day[PrayerId.fajr].add(const Duration(days: 1));
        return PrayerTimingBounds(
          lateAfter: nightFirstThirdEnd(maghrib, nextFajr),
          windowEnd: nextFajr,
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

/// تصنيف سجل واحد. «غير مؤدّاة» صراحة فائتة، وصلاة المسجد
/// في وقتها مهما تأخر التسجيل، والمؤدّاة بلا وقت أداء محفوظ
/// (بيانات قديمة) تُحتسب في وقتها لتعذّر الحكم عليها.
PrayerTimingCategory classifyPrayerRecord(
  PrayerRecord record, {
  DayPrayerTimes? day,
  DayPrayerTimes? nextDay,
  int lateThresholdMinutes = AppSettings.defaultLateThresholdMinutes,
}) {
  if (!record.prayed) return PrayerTimingCategory.missed;
  if (record.mosque) return PrayerTimingCategory.onTime;
  final prayedAt = record.prayedAt;
  if (prayedAt == null) return PrayerTimingCategory.onTime;
  final bounds = prayerTimingBounds(
    record,
    day: day,
    nextDay: nextDay,
    lateThresholdMinutes: lateThresholdMinutes,
  );
  if (!prayedAt.isBefore(bounds.windowEnd)) {
    return PrayerTimingCategory.missed;
  }
  if (prayedAt.isAfter(bounds.lateAfter)) return PrayerTimingCategory.late;
  return PrayerTimingCategory.onTime;
}
