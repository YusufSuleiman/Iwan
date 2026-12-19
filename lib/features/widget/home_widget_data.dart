// ودجت الشاشة الرئيسية (أندرويد): جسر البيانات بين Flutter
// وAppWidgetProvider الأصلي.
//
// الفكرة: Flutter يكتب جدول مواقيت الأيام القادمة (حتى ١٤ يومًا)
// وحالة التسجيل ونظام الأرقام JSON في SharedPreferences، والودجت
// الأصلية تحسب الصلاة الحالية/التالية والعدّاد بنفسها عند كل
// تحديث (كل دقيقة بمنبّه، و٣٠ دقيقة كحد أدنى نظامي احتياطي)،
// فتظل صحيحة دون فتح التطبيق ما دام الجدول لم ينفد.
// لا مكتبة إضافية: قناة MethodChannel صغيرة لطلب تحديث فوري
// عند تغيّر الحالة داخل التطبيق.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';

/// مفتاح بيانات الودجت في SharedPreferences.
/// الجانب الأصلي يقرأه من ملف FlutterSharedPreferences بالمفتاح
/// `flutter.home_widget_data_v1` (بادئة إضافة shared_preferences).
const homeWidgetDataKey = 'home_widget_data_v1';

const _channel = MethodChannel('com.yusufsuleiman.iwan/widget');

/// نهاية نافذة صلاة: الفجر بالشروق، والعشاء بمنتصف الليل،
/// والباقي بالصلاة التالية. نفس منطق شاشة اليوم.
DateTime prayerWindowEnd(DayPrayerTimes day, PrayerId prayer) {
  return switch (prayer) {
    PrayerId.fajr => day[PrayerId.sunrise],
    PrayerId.dhuhr => day[PrayerId.asr],
    PrayerId.asr => day[PrayerId.maghrib],
    PrayerId.maghrib => day[PrayerId.isha],
    PrayerId.isha => DateTime(day.date.year, day.date.month, day.date.day + 1),
    PrayerId.sunrise => day[prayer],
  };
}

/// لقطة ما تعرضه الودجت في لحظة معينة. الحساب هنا مرآة لمنطق
/// الجانب الأصلي، ويُستخدم للاختبار ولأي عرض مستقبلي داخل التطبيق.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    this.current,
    this.currentPrayed = false,
    this.windowStart,
    this.windowEnd,
    this.next,
    this.nextTime,
  });

  /// الصلاة التي نحن في وقتها الآن، إن وجدت.
  final PrayerId? current;
  final bool currentPrayed;
  final DateTime? windowStart;
  final DateTime? windowEnd;

  /// الصلاة التالية ووقتها (قد تكون فجر الغد).
  final PrayerId? next;
  final DateTime? nextTime;

  bool get hasData => current != null || next != null;

  /// تقدّم النافذة الحالية ٠..١، أو null خارج أي نافذة.
  double? windowProgress(DateTime now) {
    if (windowStart == null || windowEnd == null) return null;
    final total = windowEnd!.difference(windowStart!).inSeconds;
    if (total <= 0) return null;
    return (now.difference(windowStart!).inSeconds / total).clamp(0.0, 1.0);
  }
}

/// يحسب لقطة الودجت من مواقيت أيام مرتبة وسجلات التسجيل.
HomeWidgetSnapshot computeHomeWidgetSnapshot({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required DateTime now,
}) {
  DayPrayerTimes? today;
  DayPrayerTimes? tomorrow;
  for (final day in days) {
    if (dateKeyOf(day.date) == dateKeyOf(now)) today = day;
    if (dateKeyOf(day.date) == dateKeyOf(now.add(const Duration(days: 1)))) {
      tomorrow = day;
    }
  }
  if (today == null) return const HomeWidgetSnapshot();

  PrayerId? current;
  for (final prayer in PrayerId.obligatory) {
    if (!now.isBefore(today[prayer]) &&
        now.isBefore(prayerWindowEnd(today, prayer))) {
      current = prayer;
      break;
    }
  }

  PrayerId? next;
  DateTime? nextTime;
  for (final prayer in PrayerId.obligatory) {
    if (today[prayer].isAfter(now)) {
      next = prayer;
      nextTime = today[prayer];
      break;
    }
  }
  if (next == null && tomorrow != null) {
    next = PrayerId.fajr;
    nextTime = tomorrow[PrayerId.fajr];
  }

  final currentPrayed =
      current != null &&
      records.any(
        (r) => r.dateKey == dateKeyOf(now) && r.prayer == current && r.prayed,
      );

  return HomeWidgetSnapshot(
    current: current,
    currentPrayed: currentPrayed,
    windowStart: current == null ? null : today[current],
    windowEnd: current == null ? null : prayerWindowEnd(today, current),
    next: next,
    nextTime: nextTime,
  );
}

/// يبني JSON جدول الودجت: من اليوم حتى [maxDays] يومًا من الأيام
/// المحمّلة، مع الصلوات المسجلة مؤدّاة لكل يوم.
Map<String, dynamic> buildHomeWidgetData({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required NumeralSystem numerals,
  required DateTime now,
  int maxDays = 14,
}) {
  final todayKey = dateKeyOf(now);
  final upcoming =
      days.where((d) => dateKeyOf(d.date).compareTo(todayKey) >= 0).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
  return {
    'version': 1,
    'numerals': numerals.name,
    'updatedAtMs': now.millisecondsSinceEpoch,
    'days': [
      for (final day in upcoming.take(maxDays))
        {
          'dateKey': dateKeyOf(day.date),
          'hijri': day.hijriLabel,
          // الميلادي بجانب الهجري في الودجت، دون اسم اليوم
          // اختصارًا للمساحة، وبنظام الأرقام المختار.
          'gregorian': formatGregorianLabel(
            day.date,
            numerals,
            includeWeekday: false,
          ),
          'times': {
            for (final prayer in PrayerId.values)
              prayer.name: day[prayer].millisecondsSinceEpoch,
          },
          'prayed': [
            for (final record in records)
              if (record.dateKey == dateKeyOf(day.date) && record.prayed)
                record.prayer.name,
          ],
        },
    ],
  };
}

/// يكتب بيانات الودجت ويطلب تحديثًا فوريًا من الجانب الأصلي.
/// كل خطوة محمية: غياب القناة (اختبارات/منصة أخرى) لا يكسر شيئًا،
/// والودجت تلتقط البيانات عند تحديثها الدوري على أي حال.
Future<void> updateHomeWidgetData({
  required List<DayPrayerTimes> days,
  required List<PrayerRecord> records,
  required NumeralSystem numerals,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final data = buildHomeWidgetData(
      days: days,
      records: records,
      numerals: numerals,
      now: DateTime.now(),
    );
    await prefs.setString(homeWidgetDataKey, jsonEncode(data));
  } catch (_) {
    // الكتابة فشلت؛ الودجت تبقى على آخر بيانات صالحة.
  }
  // دون انتظار: في بيئة الاختبار لا يردّ أحد على القناة فيعلّق
  // الانتظار، والتحديث الدوري للودجت يغطي غياب الرد على أي حال.
  _channel.invokeMethod<void>('refresh').catchError((_) {});
}

/// يعلّم صلاة مسجلة في بيانات الودجت المخزّنة، لاستخدامه من
/// isolate إجراءات الإشعارات في الخلفية دون جدول مواقيت كامل.
/// الودجت تعرض الحالة الجديدة عند تحديثها التالي (خلال دقيقة).
Future<void> markPrayedInHomeWidgetData(String dateKey, PrayerId prayer) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(homeWidgetDataKey);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final days = data['days'] as List<dynamic>? ?? const [];
    for (final entry in days) {
      final day = entry as Map<String, dynamic>;
      if (day['dateKey'] != dateKey) continue;
      final prayed = (day['prayed'] as List<dynamic>? ?? []).cast<String>();
      if (!prayed.contains(prayer.name)) {
        prayed.add(prayer.name);
        day['prayed'] = prayed;
      }
    }
    await prefs.setString(homeWidgetDataKey, jsonEncode(data));
  } catch (_) {
    // عند فتح التطبيق تُعاد كتابة البيانات كاملة على أي حال.
  }
}
