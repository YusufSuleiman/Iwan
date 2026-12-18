import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/prayer_times/prayer_models.dart';
import '../features/prayer_times/prayer_repository.dart';

/// حالة التطبيق: الإعدادات المحفوظة ومواقيت الشهر الحالي.
/// إطار خفيف مقصودًا (ChangeNotifier) بدل مكتبة إدارة حالة ثقيلة.
class AppState extends ChangeNotifier {
  AppState({PrayerRepository? repository, AppSettings? initialSettings})
    : _repository = repository ?? PrayerRepository(),
      _settings = initialSettings ?? const AppSettings();

  final PrayerRepository _repository;
  AppSettings _settings;
  PrayerMonthResult? _month;
  PrayerMonthResult? _nextMonth;
  bool _loading = true;
  String? _error;

  AppSettings get settings => _settings;
  bool get loading => _loading;
  String? get error => _error;

  static const _settingsKey = 'app_settings_v1';

  /// تحميل الإعدادات المحفوظة ثم مواقيت الشهر الحالي والتالي
  /// (التالي لازم لعدّ الفجر بعد العشاء ولأواخر الشهر).
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsKey);
      if (raw != null) {
        _settings = AppSettings.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      // إعدادات تالفة: نكمل بالافتراضيات.
    }
    await refresh();
  }

  Future<void> refresh() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final now = DateTime.now();
      _month = await _repository.month(now.year, now.month, _settings);
      final next = DateTime(now.year, now.month + 1);
      _nextMonth = await _repository.month(next.year, next.month, _settings);
    } catch (_) {
      _error = 'تعذّر تحميل المواقيت الآن. حاول مرة أخرى بعد قليل.';
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings settings) async {
    final needsRefetch =
        settings.source != _settings.source ||
        settings.apiCacheSignature != _settings.apiCacheSignature ||
        settings.adjustments.toString() != _settings.adjustments.toString();
    _settings = settings;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (_) {
      // الحفظ فشل؛ الإعداد يعمل في هذه الجلسة على الأقل.
    }
    if (needsRefetch) await refresh();
  }

  /// مواقيت يوم بعينه إن كانت ضمن الشهر الحالي أو التالي المحمّلين.
  DayPrayerTimes? dayFor(DateTime date) =>
      _month?.dayFor(date) ?? _nextMonth?.dayFor(date);

  PrayerMonthResult? get currentMonth => _month;

  /// هل المواقيت المعروضة حاليًا بديل محلي لتعذّر API؟
  bool get fellBackToLocal => _month?.fellBackToLocal ?? false;
}
