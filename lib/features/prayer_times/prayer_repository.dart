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
    if (cached != null && _now().difference(cached.fetchedAt) < _cacheMaxAge) {
      return PrayerMonthResult(
        days: _adjusted(cached.days, settings),
        usedSource: PrayerTimesSourceKind.api,
        fellBackToLocal: false,
        fromCache: true,
      );
    }

    try {
      final days = await _api.fetchMonth(year, month, settings);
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

  List<DayPrayerTimes> _adjusted(
    List<DayPrayerTimes> days,
    AppSettings settings,
  ) => [for (final day in days) day.adjusted(settings.adjustments)];

  String _cacheKey(int year, int month, AppSettings settings) =>
      'prayer_cache_${year}_$month|${settings.apiCacheSignature}';

  Future<({List<DayPrayerTimes> days, DateTime fetchedAt})?> _readCache(
    String key,
  ) async {
    try {
      final prefs = await _preferences();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return (
        days: [
          for (final day in decoded['days'] as List)
            DayPrayerTimes.fromJson((day as Map).cast<String, dynamic>()),
        ],
        fetchedAt: DateTime.parse(decoded['fetchedAt'] as String),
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
          'days': [for (final day in days) day.toJson()],
        }),
      );
    } catch (e, stack) {
      logAppError('حفظ كاش المواقيت', e, stack);
      // فشل التخزين لا يجب أن يكسر العرض.
    }
  }
}
