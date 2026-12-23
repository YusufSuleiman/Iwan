// محرك تخطيط التذكيرات: دالة نقية قابلة للاختبار تحوّل مواقيت أيام
// قادمة + سجلات الأداء + النمط المختار إلى قائمة إشعارات مخططة.
//
// قواعد محسومة (انظر docs/PLAN.md):
// - الأذان وحده بلا حديث، وبعده بخمس دقائق أول تنبيه حديث.
// - المتوازن: الأذان، +٥، +٣٠ دقيقة، وقبل نهاية الوقت بـ٣٠ و١٥.
// - الهادئ: الأذان، +٥، وقبل نهاية الوقت بـ٣٠ دقيقة.
// - المكثّف: الأذان، +٥، ثم كل ٣٠ دقيقة حتى نهاية الوقت.
// - كل تنبيه بعد الأذان يحمل حديثًا إن كان مفتاحه مفتوحًا،
//   وتُدمج المواعيد المتقاربة في النوافذ القصيرة.
// - تتوقف تذكيرات الصلاة فور تسجيلها مؤدّاة أو غير مؤدّاة
//   صراحة، وتُتخطّى خارج وقتها.
// - نهاية وقت الفجر الشروق، ونهاية وقت العشاء للتذكيرات «منتصف الليل
//   الشرعي» (منتصف المسافة بين المغرب وفجر اليوم التالي) حتى لا تأتي
//   تذكيرات العشاء قبل الفجر فتوقظ المستخدم.
// - نص الإشعار مقصودًا مختصر: العنوان «تنبيه صلاة كذا» فقط،
//   والجسم الحديث فقط إن وُجد؛ لا وقت متبقٍّ ولا شرح زائد.
import '../prayer_times/prayer_models.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import 'hadith_data.dart';
import 'hadith_selector.dart';
import 'notification_ids.dart';

/// إشعار واحد مخطط، جاهز للجدولة كما هو.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.dateKey,
    required this.prayer,
    required this.slot,
    required this.fireAt,
    required this.scheduledAt,
    required this.title,
    required this.body,
    this.hadith,
  });

  /// معرّف ثابت مشتق من (اليوم، الصلاة، الخانة) حتى تلغي إعادة
  /// الجدولة النسخ القديمة نفسها دون تتبّع خارجي.
  final int id;
  final String dateKey;
  final PrayerId prayer;

  /// ترتيب التذكير داخل صلاته (٠ = الأذان).
  final int slot;
  final DateTime fireAt;

  /// وقت أذان الصلاة نفسها (يُحفظ في السجل عند التسجيل من الإشعار).
  final DateTime scheduledAt;
  final String title;
  final String body;

  /// حديث هذا التنبيه؛ null في الأذان أو عند إغلاق المفتاح.
  final PrayerHadith? hadith;

  bool get isAdhan => slot == 0;

  /// حمولة الإشعار: كل ما يحتاجه معالج الإجراء لتسجيل الصلاة.
  String get payload =>
      '$dateKey|${prayer.name}|${scheduledAt.millisecondsSinceEpoch}';

  @override
  String toString() => 'PlannedReminder($dateKey ${prayer.name}#$slot $fireAt)';
}

/// معرّف إشعار بنيوي بلا تصادم (انظر notification_ids.dart).
int reminderId(String dateKey, PrayerId prayer, int slot) =>
    prayerReminderId(dateKey, prayer, slot);

/// أقصى خانات ممكنة لصلاة واحدة (لإلغاء تذكيراتها من الخلفية).
const maxReminderSlots = 24;

/// نهاية نافذة تذكيرات صلاة في يومها: نهاية نافذة الصلاة
/// نفسها، إلا العشاء فسقف تذكيراتها نصف الليل الشرعي حتى
/// لا تنبّه طوال الليل؛ فواتها شرعًا عند فجر الغد (وقت
/// الضرورة) وهو ما يتبعه التصنيف، لا التذكير. [nextDay]
/// لازم لنصف الليل؛ بدونه منتصف الليل على الساعة احتياطًا
/// لآخر يوم في الأفق، وهو الموضع الوحيد الباقي فيه حدّ الساعة.
///
/// السقف لا يسبق الأذان أبدًا: في خطوط العرض العالية صيفًا
/// قد يقع أذان العشاء بعد نصف الليل الشرعي، فكان المخطط
/// يتخطى العشاء كلها بلا حتى تنبيه أذان. السقف الفعلي
/// الأكبر من نصف الليل والأذان + [minPrayerWindow]، فخانة
/// الأذان مضمونة دائمًا.
DateTime reminderWindowEnd(
  DayPrayerTimes day,
  DayPrayerTimes? nextDay,
  PrayerId prayer,
) {
  if (prayer != PrayerId.isha) return prayerWindowEnd(day, nextDay, prayer);
  final cap = nextDay == null
      ? DateTime(day.date.year, day.date.month, day.date.day + 1)
      : nightHalfEnd(day[PrayerId.maghrib], nextDay[PrayerId.fajr]);
  final floor = day[PrayerId.isha].add(minPrayerWindow);
  return cap.isAfter(floor) ? cap : floor;
}

List<DateTime> _offsetsFor(
  ReminderPattern pattern,
  DateTime adhan,
  DateTime windowEnd,
) {
  final times = <DateTime>{adhan, adhan.add(const Duration(minutes: 5))};
  switch (pattern) {
    case ReminderPattern.balanced:
      times
        ..add(adhan.add(const Duration(minutes: 30)))
        ..add(windowEnd.subtract(const Duration(minutes: 30)))
        ..add(windowEnd.subtract(const Duration(minutes: 15)));
    case ReminderPattern.gentle:
      times.add(windowEnd.subtract(const Duration(minutes: 30)));
    case ReminderPattern.intensive:
      var t = adhan.add(const Duration(minutes: 30));
      while (t.isBefore(windowEnd)) {
        times.add(t);
        t = t.add(const Duration(minutes: 30));
      }
  }
  // لا تذكير عند نهاية الوقت أو بعدها، ولا قبل الأذان.
  final sorted =
      times.where((t) => !t.isBefore(adhan) && t.isBefore(windowEnd)).toList()
        ..sort();
  // دمج المتقارب في النوافذ القصيرة (المغرب خصوصًا): لا
  // تنبيهين في أقل من عشر دقائق، والأذان و+٥ محفوظان.
  final merged = <DateTime>[];
  for (final t in sorted) {
    // الأذان و+٥ محفوظان دائمًا رغم قربهما؛ الدمج لما بعدهما.
    if (merged.length < 2 ||
        t.difference(merged.last) >= const Duration(minutes: 10)) {
      merged.add(t);
    }
  }
  // سقف الخانات: نافذة شديدة الطول في المكثّف (خطوط عرض عالية)
  // تولّد خانات بلا حد، وإلغاء تذكيرات صلاة من الخلفية يدور على
  // maxReminderSlots فقط، فما زاد عنها لا يمكن إلغاؤه عند التسجيل
  // ويصطدم بترميز المعرّفات. تُقطع الزيادة من آخر النافذة.
  if (merged.length > maxReminderSlots) {
    return merged.sublist(0, maxReminderSlots);
  }
  return merged;
}

/// يخطط تذكيرات الأيام المعطاة (مرتبة زمنيًا، ويُفضَّل أن تشمل يومًا
/// إضافيًا بعد الأفق لحساب نهاية عشاء آخر يوم).
///
/// [records] سجلات الأداء المعروفة؛ الصلاة المسجّلة مؤدّاة أو غير
/// مؤدّاة صراحة لا تذكيرات لها في يومها.
/// تُستبعد التذكيرات الماضية وبعيدة الأفق ([horizonDays] من [now]).
List<PlannedReminder> planReminders({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required ReminderPattern pattern,
  required bool enabled,
  required DateTime now,
  int horizonDays = 7,
  bool hadithEnabled = true,
  HadithSelector? hadithSelector,
}) {
  // بلا أيام لا نعرف الخطة، فلا نمسّ تعيينات الأحاديث: مسحها هنا
  // يفقد حجزها وحساب ظهورها لمجرد تعذّر تحميل المواقيت مؤقتًا.
  if (days.isEmpty) return const [];
  // أي سجل صريح يوقف تذكيرات صلاته، مؤدّاة كانت أو غير مؤدّاة:
  // من سجّلها غير مؤدّاة حسم أمرها، فلا معنى لملاحقته بتنبيهاتها.
  final recordedKeys = {
    for (final r in records) '${r.dateKey}/${r.prayer.name}',
  };
  // المؤدّاة وحدها تنفي فوات صلاة سابقة عند اختيار الحديث؛ غير
  // المؤدّاة صراحة فائتة فعلًا.
  final prayedKeys = {
    for (final r in records)
      if (r.prayed) '${r.dateKey}/${r.prayer.name}',
  };
  final horizon = now.add(Duration(days: horizonDays));
  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));

  // هيكل الخطة الحالية قبل اختيار أي حديث، لمصالحة التعيينات
  // المحفوظة معها: خانة لم تعد في الخطة (تغيّر النمط، إغلاق
  // التذكيرات أو الحديث، أو تسجيل الصلاة) لا تُحسب ظاهرة ولا
  // تحجز حديثها عن خانات قائمة، وخانة ماضية بقيت في هيكل خطة
  // صلاة غير مسجّلة يُفترض أنها ظهرت فتُحسب.
  // خانات حديث سُلّمت فعلًا قبل الآن: كان لها تعيين مجدول
  // (قبل تسوية هذا التخطيط) أو سُوّيت ظاهرة في تخطيط سابق.
  // خانة ماضية بلا تعيين لم تُجدول أصلًا (فُتح التطبيق أو
  // فُعّلت التذكيرات بعد موعدها)، فلا تُحسب مُسلَّمة.
  final deliveredSlotKeys = <String>{
    ...?hadithSelector?.state.assignments.keys,
    ...?hadithSelector?.state.shownHadithBySlot.keys,
  };
  final entries =
      <
        ({
          DayPrayerTimes day,
          DayPrayerTimes? prevDay,
          DayPrayerTimes? nextDay,
          String dateKey,
          PrayerId prayer,
          DateTime adhan,
          DateTime windowEnd,
          List<DateTime> offsets,
          int deliveredHadiths,
        })
      >[];
  final activeHadithSlots = <String>{};
  final shownHadithSlots = <String>{};
  for (var i = 0; i < sorted.length; i++) {
    final day = sorted[i];
    // التجاور التقويمي شرط: فجوة في الأيام (جلب جزئي عند حدّ
    // الشهر مثلًا) تعني أن «اليوم التالي في القائمة» ليس غدًا،
    // فمعاملته كغد تمدّ تذكيرات العشاء لظهر اليوم التالي.
    // بلا مجاور يُعامل اليوم كآخر يوم في الأفق.
    final prevDay =
        i > 0 && calendarDaysBetween(sorted[i - 1].date, day.date) == 1
        ? sorted[i - 1]
        : null;
    final nextDay =
        i + 1 < sorted.length &&
            calendarDaysBetween(day.date, sorted[i + 1].date) == 1
        ? sorted[i + 1]
        : null;
    final dateKey = dateKeyOf(day.date);
    for (final prayer in PrayerId.obligatory) {
      final adhan = day[prayer];
      final windowEnd = reminderWindowEnd(day, nextDay, prayer);
      // نافذة التذكير بعد الأذان دائمًا (حدّ أدنى في
      // reminderWindowEnd وprayerWindowEnd)، فخانة الأذان
      // موجودة حتى في مواقيت خطوط العرض العالية.
      final offsets = _offsetsFor(pattern, adhan, windowEnd);
      var deliveredHadiths = 0;
      if (!recordedKeys.contains('$dateKey/${prayer.name}')) {
        for (var slot = 1; slot < offsets.length; slot++) {
          final fireAt = offsets[slot];
          final slotKey = '$dateKey/${prayer.name}/$slot';
          if (!fireAt.isAfter(now)) {
            shownHadithSlots.add(slotKey);
            if (deliveredSlotKeys.contains(slotKey)) deliveredHadiths++;
          } else if (enabled && hadithEnabled && !fireAt.isAfter(horizon)) {
            activeHadithSlots.add(slotKey);
          }
        }
      }
      entries.add((
        day: day,
        prevDay: prevDay,
        nextDay: nextDay,
        dateKey: dateKey,
        prayer: prayer,
        adhan: adhan,
        windowEnd: windowEnd,
        offsets: offsets,
        deliveredHadiths: deliveredHadiths,
      ));
    }
  }
  // المصالحة تتم حتى والتذكيرات أو الحديث مغلقان، حتى تُمسح
  // تعيينات الخانات القادمة بدل بقائها حاجزة أو محسوبة لاحقًا
  // كأنها ظهرت وهي لم تُجدول أصلًا.
  hadithSelector?.settle(
    now,
    activeSlotKeys: activeHadithSlots,
    shownSlotKeys: shownHadithSlots,
  );
  if (!enabled) return const [];

  final planned = <PlannedReminder>[];
  for (final entry in entries) {
    final (
      :day,
      :prevDay,
      :nextDay,
      :dateKey,
      :prayer,
      :adhan,
      :windowEnd,
      :offsets,
      :deliveredHadiths,
    ) = entry;
    if (recordedKeys.contains('$dateKey/${prayer.name}')) continue;
    // ترتيب الحديث بين ما سُلّم فعلًا لا برقم الخانة: إن فاتت
    // خانة +٥ قبل أول جدولة، فأول خانة مستقبلية هي أول حديث
    // يصل المستخدم، فتُعامل كأولى (لا ترهيب فيها أبدًا).
    var hadithOrdinal = deliveredHadiths;
    for (var slot = 0; slot < offsets.length; slot++) {
      final fireAt = offsets[slot];
      if (!fireAt.isAfter(now) || fireAt.isAfter(horizon)) continue;
      final hadith = (slot > 0 && hadithEnabled && hadithSelector != null)
          ? hadithSelector.pick(
              slotKey: '$dateKey/${prayer.name}/$slot',
              prayer: prayer,
              date: day.date,
              fireAt: fireAt,
              hadithOrdinal: hadithOrdinal,
              windowExpired: !fireAt.isBefore(windowEnd),
              previousPrayerMissed: _previousPrayerMissed(
                day: day,
                prevDay: prevDay,
                nextDay: nextDay,
                dateKey: dateKey,
                prayer: prayer,
                fireAt: fireAt,
                prayedKeys: prayedKeys,
              ),
            )
          : null;
      if (hadith != null) hadithOrdinal++;
      planned.add(
        PlannedReminder(
          id: reminderId(dateKey, prayer, slot),
          dateKey: dateKey,
          prayer: prayer,
          slot: slot,
          fireAt: fireAt,
          scheduledAt: adhan,
          title: 'تنبيه صلاة ${prayer.arabicName}',
          body: hadith?.line ?? '',
          hadith: hadith,
        ),
      );
    }
  }
  planned.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return planned;
}

/// هل فاتت صلاة سابقة لهذه الصلاة دون تسجيل مؤدّاة؟ يمنع
/// حديث ترك الصلاة (w1) أن يظهر كحكم بعد الفوات. سابقة
/// الفجر عشاء أمس: فواتها بفجر اليوم، فلا يظهر w1 في فجر
/// اليوم التالي بعد فواتها. بلا مواقيت أمس في اللقطة يُفترض
/// فواتها ما لم تُسجَّل مؤدّاة — كتم w1 وحده هو الثمن، وهو
/// الاتجاه الآمن؛ ولقطة إعادة الجدولة تشمل الشهر السابق
/// أصلًا فتتوفر مواقيتها عند حدّ الشهر.
bool _previousPrayerMissed({
  required DayPrayerTimes day,
  required DayPrayerTimes? prevDay,
  required DayPrayerTimes? nextDay,
  required String dateKey,
  required PrayerId prayer,
  required DateTime fireAt,
  required Set<String> prayedKeys,
}) {
  if (prayer == PrayerId.fajr) {
    final yesterdayKey = dateKeyOf(addCalendarDays(day.date, -1));
    if (prayedKeys.contains('$yesterdayKey/${PrayerId.isha.name}')) {
      return false;
    }
    if (prevDay == null) return true;
    return !prayerWindowEnd(prevDay, day, PrayerId.isha).isAfter(fireAt);
  }
  return PrayerId.obligatory.any(
    (earlier) =>
        earlier.index < prayer.index &&
        !prayedKeys.contains('$dateKey/${earlier.name}') &&
        !reminderWindowEnd(day, nextDay, earlier).isAfter(fireAt),
  );
}
