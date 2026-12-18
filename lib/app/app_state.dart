import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/prayer_times/prayer_models.dart';
import '../features/prayer_times/prayer_repository.dart';
import '../features/records/prayer_record.dart';
import '../features/records/records_repository.dart';

/// حالة التطبيق: الإعدادات المحفوظة ومواقيت الشهر الحالي.
/// إطار خفيف مقصودًا (ChangeNotifier) بدل مكتبة إدارة حالة ثقيلة.
class AppState extends ChangeNotifier {
  AppState({
    PrayerRepository? repository,
    RecordsRepository? recordsRepository,
    AppSettings? initialSettings,
  }) : _repository = repository ?? PrayerRepository(),
       _recordsRepository = recordsRepository ?? DriftRecordsRepository(),
       _settings = initialSettings ?? const AppSettings();

  final PrayerRepository _repository;
  final RecordsRepository _recordsRepository;
  List<PrayerRecord> _records = const [];
  AppSettings _settings;
  PrayerMonthResult? _month;
  PrayerMonthResult? _nextMonth;
  bool _loading = true;
  String? _error;

  AppSettings get settings => _settings;

  /// سجلات آخر ٦٠ يومًا المحمّلة (لليوم والتاريخ والإحصائيات).
  List<PrayerRecord> get records => _records;

  PrayerRecord? recordFor(DateTime date, PrayerId prayer) {
    final key = dateKeyOf(date);
    for (final record in _records) {
      if (record.dateKey == key && record.prayer == prayer) return record;
    }
    return null;
  }

  Future<void> loadRecords() async {
    try {
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 59));
      _records = await _recordsRepository.recordsBetween(
        dateKeyOf(from),
        dateKeyOf(now),
      );
    } catch (_) {
      _records = const [];
    }
    notifyListeners();
  }

  /// تسجيل صلاة مؤدّاة الآن (أو في [at] عند تعديل يوم سابق).
  Future<void> markPrayed(
    DateTime date,
    PrayerId prayer,
    DateTime scheduledAt, {
    DateTime? at,
    bool mosque = false,
  }) async {
    final existing = recordFor(date, prayer);
    await _recordsRepository.upsert(
      PrayerRecord(
        dateKey: dateKeyOf(date),
        prayer: prayer,
        prayed: true,
        scheduledAt: scheduledAt,
        prayedAt: at ?? DateTime.now(),
        mosque: mosque || (existing?.mosque ?? false),
      ),
    );
    await loadRecords();
  }

  Future<void> unmarkPrayed(DateTime date, PrayerId prayer) async {
    await _recordsRepository.delete(dateKeyOf(date), prayer);
    await loadRecords();
  }

  Future<void> setMosque(DateTime date, PrayerId prayer, bool mosque) async {
    final existing = recordFor(date, prayer);
    if (existing == null) return;
    await _recordsRepository.upsert(existing.copyWith(mosque: mosque));
    await loadRecords();
  }

  Future<void> setPrayedAt(
    DateTime date,
    PrayerId prayer,
    DateTime prayedAt,
  ) async {
    final existing = recordFor(date, prayer);
    if (existing == null) return;
    await _recordsRepository.upsert(
      existing.copyWith(prayed: true, prayedAt: prayedAt),
    );
    await loadRecords();
  }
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
    await loadRecords();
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

  /// مواقيت أي يوم (يجلب شهره عند الحاجة) لتحرير أيام سابقة.
  Future<DayPrayerTimes?> timesForDate(DateTime date) async {
    final loaded = dayFor(date);
    if (loaded != null) return loaded;
    try {
      final result = await _repository.month(date.year, date.month, _settings);
      return result.dayFor(date);
    } catch (_) {
      return null;
    }
  }

  /// هل المواقيت المعروضة حاليًا بديل محلي لتعذّر API؟
  bool get fellBackToLocal => _month?.fellBackToLocal ?? false;
}
