import '../../shared/app_log.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'prayer_models.dart';
import 'prayer_times_source.dart';

/// نتيجة جلب مواقيت شهر، مع مصدرها الفعلي.
class PrayerMonthResult {
  const PrayerMonthResult({
    required this.days,
    required this.usedSource,
    required this.fellBackToLocal,
    required this.fromCache,
  });

  final List<DayPrayerTimes> days;
  final PrayerTimesSourceKind usedSource;

  /// صحيح إذا اختار المستخدم API وتعذّر الجلب فعُرض الحساب المحلي.
  final bool fellBackToLocal;
  final bool fromCache;

  DayPrayerTimes? dayFor(DateTime date) {
    for (final day in days) {
      if (day.date.year == date.year &&
          day.date.month == date.month &&
          day.date.day == date.day) {
        return day;
      }
    }
    return null;
  }
}

/// يجلب المواقيت من المصدر المختار، ويخزّن نتيجة API محليًا
/// (شهر كامل) ليعمل العرض دون اتصال بعد أول جلب.
class PrayerRepository {
  PrayerRepository({
    PrayerTimesSource? apiSource,
    PrayerTimesSource? localSource,
    Future<SharedPreferences> Function()? preferences,
    DateTime Function()? now,
  }) : _api = apiSource ?? AlAdhanSource(),
       _local = localSource ?? const LocalCalculationSource(),
       _preferences = preferences ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now;

  final PrayerTimesSource _api;
  final PrayerTimesSource _local;
  final Future<SharedPreferences> Function() _preferences;
  final DateTime Function() _now;

  static const _cacheMaxAge = Duration(days: 7);

  Future<PrayerMonthResult> month(
    int year,
    int month,
    AppSettings settings,
  ) async {
    if (settings.source == PrayerTimesSourceKind.local) {
      final days = await _local.fetchMonth(year, month, settings);
      return PrayerMonthResult(
        days: _adjusted(days, settings),
        usedSource: PrayerTimesSourceKind.local,
        fellBackToLocal: false,
        fromCache: false,
      );
    }

    final cacheKey = _cacheKey(year, month, settings);
    final cached = await _readCache(cacheKey);
    // كاش ناقص (من جلب جزئي سابق) لا يُعرض كأنه شهر كامل ولو
    // كان حديثًا؛ يُعاد الجلب ويُدمج معه قبل التخزين.
    if (cached != null &&
        _coversMonth(cached.days, year, month) &&
        _isFresh(cached)) {
      return PrayerMonthResult(
        days: _adjusted(cached.days, settings),
        usedSource: PrayerTimesSourceKind.api,
        fellBackToLocal: false,
        fromCache: true,
      );
    }

    try {
      final fetched = await _api.fetchMonth(year, month, settings);
      // جلب جزئي لا يمسح أيامًا مخزّنة: تُدمج أيام الكاش
      // الناقصة من الجلب (والجلب يتقدم عند التعارض) ثم
      // تُخزَّن النتيجة المدمجة وتُعرض.
      final days = _mergeWithCache(fetched, cached?.days, year, month);
      await _writeCache(cacheKey, days);
      return PrayerMonthResult(
        days: _adjusted(days, settings),
        usedSource: PrayerTimesSourceKind.api,
        fellBackToLocal: false,
        fromCache: false,
      );
    } catch (e, stack) {
      logAppError('جلب مواقيت AlAdhan', e, stack);
      if (cached != null) {
        // نسخة مخزّنة قديمة أفضل من لا شيء عند تعذّر الجلب.
        return PrayerMonthResult(
          days: _adjusted(cached.days, settings),
          usedSource: PrayerTimesSourceKind.api,
          fellBackToLocal: false,
          fromCache: true,
        );
      }
      final days = await _local.fetchMonth(year, month, settings);
      return PrayerMonthResult(
        days: _adjusted(days, settings),
        usedSource: PrayerTimesSourceKind.local,
        fellBackToLocal: true,
        fromCache: false,
      );
    }
  }

  /// حداثة الكاش: عمر بين صفر وسبعة أيام، وبإزاحة جهاز
  /// مطابقة لإزاحة لحظة الجلب. وقت جلب مستقبلي (ساعة
  /// قُدّمت ثم صُحّحت) عمره سالب فكان يُعدّ حديثًا حتى
  /// يلحقه الزمن بعد أسابيع، فيجمّد الجلب رغم أن عمره
  /// الحقيقي مجهول؛ هامش دقائق لانحراف ساعة عابر فقط.
  /// وإزاحة جهاز مختلفة تعني أن الأوقات المخزَّنة بساعة
  /// جدار المنطقة القديمة، فتُعاد كتابتها بجلب جديد
  /// (والفشل يرجع للمخزَّن كما هو في مسار الخطأ).
  bool _isFresh(
    ({List<DayPrayerTimes> days, DateTime fetchedAt, int? deviceOffsetMinutes})
    cached,
  ) {
    final now = _now();
    final age = now.difference(cached.fetchedAt);
    if (age < const Duration(minutes: -5) || age >= _cacheMaxAge) {
      return false;
    }
    return cached.deviceOffsetMinutes == now.timeZoneOffset.inMinutes;
  }

  /// هل تغطي الأيام كل أيام الشهر المطلوب؟
  bool _coversMonth(List<DayPrayerTimes> days, int year, int month) {
    final present = {
      for (final day in days)
        if (day.date.year == year && day.date.month == month) day.date.day,
    };
    return present.length == DateTime(year, month + 1, 0).day;
  }

  /// دمج أيام جلب (ربما جزئي) مع كاش الشهر نفسه: أيام الشهر
  /// فقط، مرتبة، والجلب يتقدم على الكاش عند تعارض اليوم.
  List<DayPrayerTimes> _mergeWithCache(
    List<DayPrayerTimes> fetched,
    List<DayPrayerTimes>? cached,
    int year,
    int month,
  ) {
    final byDay = <int, DayPrayerTimes>{};
    for (final day in [...?cached, ...fetched]) {
      if (day.date.year == year && day.date.month == month) {
        byDay[day.date.day] = day;
      }
    }
    return [for (final day in byDay.keys.toList()..sort()) byDay[day]!];
  }

  List<DayPrayerTimes> _adjusted(
    List<DayPrayerTimes> days,
    AppSettings settings,
  ) => [for (final day in days) day.adjusted(settings.adjustments)];

  String _cacheKey(int year, int month, AppSettings settings) =>
      'prayer_cache_${year}_$month|${settings.apiCacheSignature}';

  Future<
    ({List<DayPrayerTimes> days, DateTime fetchedAt, int? deviceOffsetMinutes})?
  >
  _readCache(String key) async {
    try {
      final prefs = await _preferences();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return (
        days: [
          for (final day in decoded['days'] as List)
            // كاش قديم حفظ الساعة والدقيقة فقط، فعشاء الغد
            // ٠٠:٣٠ تعود لتاريخ يومها؛ التطبيع يعيدها للغد.
            // الكاش الحالي لحظات كاملة فلا يمسّها التطبيع.
            normalizePrayerDayOrder(
              DayPrayerTimes.fromJson((day as Map).cast<String, dynamic>()),
            ),
        ],
        fetchedAt: DateTime.parse(decoded['fetchedAt'] as String),
        deviceOffsetMinutes: decoded['deviceOffsetMinutes'] as int?,
      );
    } catch (e, stack) {
      logAppError('قراءة كاش المواقيت', e, stack);
      return null;
    }
  }

  Future<void> _writeCache(String key, List<DayPrayerTimes> days) async {
    try {
      final prefs = await _preferences();
      await prefs.setString(
        key,
        jsonEncode({
          'fetchedAt': _now().toIso8601String(),
          'deviceOffsetMinutes': _now().timeZoneOffset.inMinutes,
          'days': [for (final day in days) day.toJson()],
        }),
      );
    } catch (e, stack) {
      logAppError('حفظ كاش المواقيت', e, stack);
      // فشل التخزين لا يجب أن يكسر العرض.
    }
  }
}
