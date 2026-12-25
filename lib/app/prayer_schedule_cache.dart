import '../features/prayer_times/prayer_models.dart';
import '../features/prayer_times/prayer_repository.dart';
import '../features/records/prayer_record.dart';
import '../features/records/records_repository.dart';

/// كاش مواقيت الصلاة وسجلات أشهر التقويم.
///
/// الحالة تملك الشهرين الحالي والتالي لأنهما يقودان الواجهة
/// والتذكيرات، بينما يملك هذا المكوّن الأشهر التاريخية اللازمة
/// لتصنيف آخر ستين يومًا وأشهر التقويم التي يتصفحها المستخدم.
/// كل جلب هنا صامت عند الفشل كما كان في [AppState]، حتى ترجع
/// الشاشات إلى احتياطها الموثّق بدل إسقاط التطبيق.
class PrayerScheduleCache {
  PrayerScheduleCache({
    required this._prayerRepository,
    required this._recordsRepository,
  });

  final PrayerRepository _prayerRepository;
  final RecordsRepository _recordsRepository;

  List<PrayerMonthResult> _historyMonths = const [];
  String? _historySignature;
  final _calendarMonths = <String, PrayerMonthResult>{};
  final _calendarRecords = <String, List<PrayerRecord>>{};

  /// عدّادا جيل: جلب بدأ قبل إبطال (تغيّر إعدادات أو تعديل
  /// سجل) واكتمل بعده لا يجوز أن يكتب نتيجته القديمة فوق
  /// الأحدث؛ الإبطال وبدء جلب جديد يقدّمان الجيل، والنتيجة
  /// تُختم فقط إن بقي جيلها هو الحالي عند وصولها.
  var _historyGeneration = 0;
  var _calendarRecordsGeneration = 0;

  List<PrayerMonthResult> get historyMonths => _historyMonths;

  /// إبطال المواقيت التاريخية عند تغيّر الإعدادات المؤثرة فيها.
  void invalidateHistory() {
    _historyGeneration++;
    _historyMonths = const [];
    _historySignature = null;
  }

  /// إبطال كاش سجلات التقويم بعد تعديل سجل.
  void invalidateCalendarRecords() {
    _calendarRecordsGeneration++;
    _calendarRecords.clear();
  }

  /// يجلب مواقيت الشهرين السابقين مرة واحدة لكل إعدادات،
  /// حتى تُصنَّف سجلات آخر ٦٠ يومًا بحدودها الفعلية.
  Future<void> ensureHistoryTimes(AppSettings settings) async {
    final signature =
        '${settings.apiCacheSignature}|${settings.source.name}'
        '|${settings.adjustments}';
    if (_historySignature == signature) return;
    final generation = ++_historyGeneration;
    final now = DateTime.now();
    final months = <PrayerMonthResult>[];
    for (final back in [2, 1]) {
      final target = DateTime(now.year, now.month - back);
      try {
        final result = await _prayerRepository.month(
          target.year,
          target.month,
          settings,
        );
        if (result.days.isNotEmpty) months.add(result);
      } catch (_) {
        // شهر بلا مواقيت: سجلاته تُصنَّف بالاحتياط مؤقتًا.
      }
    }
    // جيل أحدث بدأ أو إبطال وقع أثناء الجلب: النتيجة قديمة
    // فلا تطغى على ما خُتم بعدها.
    if (generation != _historyGeneration) return;
    _historyMonths = months;
    // البصمة تُختم بعد نجاح الجلب كاملًا فقط: فشل شهر لا
    // يُجمَّد طوال الجلسة، والمحاولة التالية تعيد الجلب.
    _historySignature = months.length == 2 ? signature : null;
  }

  /// مواقيت شهر تقويم بعينه، مع إعادة استعمال الشهر الحالي
  /// المحمّل بدل جلبه ثانية.
  Future<PrayerMonthResult?> monthTimes({
    required int year,
    required int month,
    required AppSettings settings,
    required PrayerMonthResult? currentMonth,
  }) async {
    final now = DateTime.now();
    if (year == now.year && month == now.month && currentMonth != null) {
      return currentMonth;
    }
    final key =
        '$year-$month|${settings.source.name}|'
        '${settings.apiCacheSignature}|${settings.adjustments}';
    final cached = _calendarMonths[key];
    if (cached != null) return cached;
    try {
      final result = await _prayerRepository.month(year, month, settings);
      _calendarMonths[key] = result;
      return result;
    } catch (_) {
      return null;
    }
  }

  /// سجلات شهر بعينه لنقاط حالة التقويم.
  Future<List<PrayerRecord>> recordsForMonth(int year, int month) async {
    final key = '$year-$month';
    final cached = _calendarRecords[key];
    if (cached != null) return cached;
    final generation = _calendarRecordsGeneration;
    try {
      final first = DateTime(year, month, 1);
      final last = DateTime(year, month + 1, 0);
      final records = await _recordsRepository.recordsBetween(
        dateKeyOf(first),
        dateKeyOf(last),
      );
      // إبطال أثناء القراءة (تعديل سجل): اللقطة أقدم من
      // التعديل فتُعاد لقارئها ولا تُخزَّن فوق الإبطال.
      if (generation == _calendarRecordsGeneration) {
        _calendarRecords[key] = records;
      }
      return records;
    } catch (_) {
      return const [];
    }
  }

  /// مواقيت يوم من الأشهر المحمّلة أو بجلب شهره عند الحاجة.
  Future<DayPrayerTimes?> timesForDate({
    required DateTime date,
    required AppSettings settings,
    required DayPrayerTimes? loadedDay,
  }) async {
    if (loadedDay != null) return loadedDay;
    try {
      final result = await _prayerRepository.month(
        date.year,
        date.month,
        settings,
      );
      return result.dayFor(date);
    } catch (_) {
      return null;
    }
  }
}
