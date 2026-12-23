library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/backup/backup.dart';
import '../features/notifications/hadith_selector.dart';
import '../features/notifications/notification_actions.dart';
import '../features/notifications/notification_service.dart';
import '../features/prayer_times/prayer_models.dart';
import '../features/prayer_times/prayer_repository.dart';
import '../features/qada/auto_qada_planner.dart';
import '../features/qada/qada_models.dart';
import '../features/qada/qada_repository.dart';
import '../features/records/prayer_classification.dart';
import '../features/records/prayer_record.dart';
import '../shared/app_log.dart';
import '../features/records/records_repository.dart';
import '../features/sunnah/sunnah_models.dart';
import '../features/sunnah/sunnah_repository.dart';
import '../features/worship/wird_models.dart';
import '../features/worship/wird_repository.dart';
import '../features/worship/worship_models.dart';
import '../features/worship/worship_repository.dart';
import 'backup_coordinator.dart';
import 'prayer_schedule_cache.dart';
import 'preferences_store.dart';
import 'reminder_coordinator.dart';
import 'repository_bundle.dart';

part 'app_state_records.dart';
part 'app_state_qada.dart';
part 'app_state_worship.dart';

/// حسم ظهور إعداد أول تشغيل: يظهر فقط لمستخدم جديد فعلًا —
/// لا علم محفوظ، ولا إعدادات سابقة، ولا بيانات قائمة.
bool shouldShowOnboarding({
  required bool? completedFlag,
  required bool hadSavedSettings,
  required bool hasExistingData,
}) => completedFlag == null && !hadSavedSettings && !hasExistingData;

/// حالة التطبيق: الإعدادات المحفوظة ومواقيت الشهر الحالي.
/// إطار خفيف مقصودًا (ChangeNotifier) بدل مكتبة إدارة حالة ثقيلة.
class AppState extends ChangeNotifier {
  AppState({
    PrayerRepository? repository,
    RecordsRepository? recordsRepository,
    QadaRepository? qadaRepository,
    WorshipRepository? worshipRepository,
    WirdRepository? wirdRepository,
    SunnahRepository? sunnahRepository,
    AppSettings? initialSettings,
    NotificationService? notificationService,
    this._onboardingCompleted = true,
  }) : _repository = repository ?? PrayerRepository(),
       _settings = initialSettings ?? const AppSettings(),
       notifications = notificationService ?? NotificationService(),
       _repositories = RepositoryBundle(
         records: recordsRepository,
         qada: qadaRepository,
         worship: worshipRepository,
         wird: wirdRepository,
         sunnah: sunnahRepository,
       ) {
    _scheduleCache = PrayerScheduleCache(
      prayerRepository: _repository,
      recordsRepository: _repositories.records,
    );
    _backupCoordinator = BackupCoordinator(_repositories);
    _reminderCoordinator = ReminderCoordinator(
      notifications: notifications,
      preferences: _preferences,
    );
    notifications.onNotificationTap = () => todayTabRequests.value++;
    notifications.onWorshipTap = () => worshipTabRequests.value++;
    notifications.onQadaAction = (action) async {
      try {
        await _repositories.qada.deduct(action.prayer);
      } catch (_) {
        // الرصيد صفر: لا شيء يُخصم.
      }
      await loadQada();
      await rescheduleReminders();
    };
    notifications.onPrayerAction = (action) async {
      await applyPrayerAction(_repositories.records, action);
      await loadRecords();
      await rescheduleReminders();
      // إخفاء أي إشعار آخر معروض لنفس الصلاة.
      await notifications.cancelPrayer(action.dateKey, action.prayer);
    };
  }

  final PrayerRepository _repository;
  final RepositoryBundle _repositories;
  final PreferencesStore _preferences = const PreferencesStore();
  late final PrayerScheduleCache _scheduleCache;
  late final BackupCoordinator _backupCoordinator;
  late final ReminderCoordinator _reminderCoordinator;

  /// خدمة إشعارات الصلاة (تُحقن في الاختبارات عند الحاجة).
  final NotificationService notifications;

  /// يزداد عند لمس إشعار لتنتقل الواجهة إلى شاشة اليوم.
  final ValueNotifier<int> todayTabRequests = ValueNotifier(0);

  /// يزداد عند لمس إشعار عبادات لتنتقل الواجهة إلى شاشة العبادات.
  final ValueNotifier<int> worshipTabRequests = ValueNotifier(0);

  Timer? _midnightTimer;
  Timer? _autoQadaTimer;
  DateTime? _autoQadaSince;

  /// آخر لحظة وصلت إليها مزامنة القضاء التلقائي بنجاح؛
  /// منها تُجلب شهور الغياب كلها عند العودة بلا سقف.
  DateTime? _autoQadaLastSyncAt;

  /// عدد فوائت فترة غياب أُضيفت وتنتظر رسالتها للمستخدم.
  int _autoQadaCatchUpNoticeCount = 0;

  /// فوائت أُضيفت في مزامنة لم تكتمل لفشل جلب شهر؛ تنتظر
  /// اكتمالها لتظهر في الرسالة نفسها بالعدد الكلي.
  int _autoQadaCatchUpDeferredCount = 0;
  DateTime? _autoQadaCatchUpDeferredSince;

  /// سلسلة تسلسل مزامنات القضاء التلقائي، حتى لا تتداخل
  /// مزامنة عودة طويلة مع مزامنة مؤقّت أو إعادة فتح.
  Future<void> _autoQadaSyncQueue = Future.value();
  bool _disposed = false;
  PrayerMonthResult? _previousMonth;

  @override
  void dispose() {
    _disposed = true;
    _midnightTimer?.cancel();
    _autoQadaTimer?.cancel();
    super.dispose();
  }

  /// آخر يوم وإزاحة زمنية شوهدا، لكشف تغيّر اليوم أو المنطقة
  /// الزمنية أثناء بقاء التطبيق في الخلفية.
  String? _lastSeenDateKey;
  Duration? _lastUtcOffset;
  List<PrayerRecord> _records = const [];
  List<QadaMovement> _qadaMovements = const [];
  List<WorshipCheckIn> _worshipCheckIns = const [];
  WirdState _wirdState = const WirdState();
  List<WirdDayEntry> _wirdEntries = const [];
  List<SunnahCheckIn> _sunnahCheckIns = const [];
  AppSettings _settings;
  HadithRotationState _hadithRotation = HadithRotationState();
  bool _onboardingCompleted;
  PrayerMonthResult? _month;
  PrayerMonthResult? _nextMonth;

  bool _loading = true;
  String? _error;

  AppSettings get settings => _settings;

  /// إشعار المستمعين من امتدادات المجالات في ملفات `part`.
  /// بعد الإغلاق لا إشعار: مزامنة طويلة قد تنتهي بعد إغلاق
  /// الحالة في الخلفية، ونتائجها محفوظة على القرص أصلًا.
  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  /// هل انتهى إعداد أول تشغيل (أو تخطّاه)؟ في التشغيل الحقيقي
  /// يُحسم في [load]؛ الافتراضي true حتى لا تظهر شاشة الإعداد
  /// في الاختبارات واللقطات المحقونة.
  bool get onboardingCompleted => _onboardingCompleted;

  /// إنهاء إعداد أول تشغيل (إتمامًا أو تخطيًا) مع تطبيق
  /// الإعدادات المختارة إن وُجدت. لا يظهر بعدها أبدًا.
  Future<void> completeOnboarding([AppSettings? settings]) async {
    _onboardingCompleted = true;
    // الإضافة التلقائية تبدأ من لحظة الإعداد، فلا تُحسب صلوات
    // يوم التثبيت قبل أن يعرف التطبيق موقع المستخدم ومواقيته.
    _autoQadaSince ??= DateTime.now();
    // آخر مزامنة تبدأ من لحظة الإعداد نفسها، فغياب لاحق
    // يُقاس منها ولا تُحسب صلوات قبلها أبدًا.
    _autoQadaLastSyncAt ??= _autoQadaSince;
    await _preferences.saveAutoQadaSince(_autoQadaSince!);
    await _preferences.saveAutoQadaLastSyncAt(_autoQadaLastSyncAt!);
    notifyListeners();
    await _preferences.saveOnboardingCompleted();
    if (settings != null) await updateSettings(settings);
  }

  bool get loading => _loading;
  String? get error => _error;

  /// تحميل الإعدادات المحفوظة ثم مواقيت الشهر الحالي والتالي
  /// (التالي لازم لعدّ الفجر بعد العشاء ولأواخر الشهر).
  Future<void> load() async {
    final stored = await _preferences.load();
    final hadSavedSettings = stored.hadSavedSettings;
    final onboardingFlag = stored.onboardingCompleted;
    if (stored.settings != null) _settings = stored.settings!;
    if (stored.hadithRotation != null) {
      _hadithRotation = stored.hadithRotation!;
    }
    _autoQadaSince = stored.autoQadaSince;
    _autoQadaLastSyncAt = stored.autoQadaLastSyncAt;
    _autoQadaCatchUpNoticeCount = stored.autoQadaCatchUpNoticeCount;
    _autoQadaCatchUpDeferredCount = stored.autoQadaCatchUpDeferredCount;
    _autoQadaCatchUpDeferredSince = stored.autoQadaCatchUpDeferredSince;
    if (onboardingFlag != null) {
      _onboardingCompleted = onboardingFlag;
    } else {
      // مستخدم قائم من قبل وجود الإعداد الأول (إعدادات محفوظة
      // أو بيانات موجودة) لا يُجبَر عليه أبدًا.
      final hasData = hadSavedSettings
          ? true
          : await _repositories.hasExistingData();
      _onboardingCompleted = !shouldShowOnboarding(
        completedFlag: onboardingFlag,
        hadSavedSettings: hadSavedSettings,
        hasExistingData: hasData,
      );
      if (_onboardingCompleted) _preferences.persistOnboardingCompleted();
    }
    if (_autoQadaSince == null && _onboardingCompleted) {
      // أول تفعيل لمستخدم قائم: من بداية اليوم فقط، فلا فوائت
      // قديمة بأثر رجعي ولا ازدواج مع إدخال يدوي سابق.
      final now = DateTime.now();
      _autoQadaSince = DateTime(now.year, now.month, now.day);
      _autoQadaLastSyncAt ??= _autoQadaSince;
      await _preferences.saveAutoQadaSince(_autoQadaSince!);
      await _preferences.saveAutoQadaLastSyncAt(_autoQadaLastSyncAt!);
    }
    notifyListeners();
    await notifications.initialize();
    // إجراءات إشعارات لم تُطبَّق في الخلفية تُطبَّق الآن.
    await drainPendingPrayerActions(_repositories.records);
    // فتح التطبيق من إشعار عبادات يذهب لشاشة العبادات.
    final launchPayload = await notifications.launchNotificationPayload();
    if (launchPayload?.startsWith('worship|') ?? false) {
      worshipTabRequests.value++;
    }
    _lastSeenDateKey = dateKeyOf(DateTime.now());
    _lastUtcOffset = DateTime.now().timeZoneOffset;
    _armMidnightTimer();
    await refresh();
  }

  /// عند عودة التطبيق للمقدمة بعد بقائه في الخلفية.
  ///
  /// التسجيل من إشعار أثناء الخلفية يكتب في القاعدة من isolate
  /// أخرى، فدون هذا تظل الواجهة عارضة حالة قديمة. وتغيّر اليوم
  /// أو المنطقة الزمنية (سفر/توقيت صيفي) أثناء الخلفية يستلزم
  /// مواقيت وإعادة جدولة، لأن مؤقّت منتصف الليل لا يعمل معلَّقًا.
  Future<void> onResumed() async {
    await drainPendingPrayerActions(_repositories.records);
    await loadRecords();
    await loadQada();
    final now = DateTime.now();
    final dayChanged = _lastSeenDateKey != dateKeyOf(now);
    final zoneChanged = _lastUtcOffset != now.timeZoneOffset;
    _lastSeenDateKey = dateKeyOf(now);
    _lastUtcOffset = now.timeZoneOffset;
    if (dayChanged || zoneChanged) {
      _armMidnightTimer();
      await refresh();
    } else {
      // صلاة خرج وقتها أثناء بقاء التطبيق في الخلفية تُضاف الآن.
      await syncAutoQada();
      // إعادة الجدولة دائمًا بعد المزامنة، لا عند تغيّر مرئي فقط:
      // خصم قضاء من إشعار في الخلفية لا يمرّ بقائمة إجراءات
      // الصلاة، ومنح إذن الجدولة الدقيقة من إعدادات النظام أثناء
      // الخلفية لا يغيّر أي بيانات هنا، وكلاهما لا يظهر أثره إلا
      // بإعادة جدولة تلتقط الرصيد الجديد ووضع الدقة الجديد.
      await rescheduleReminders();
    }
  }

  /// عند منتصف الليل: مواقيت يوم جديد وإعادة جدولة التذكيرات.
  void _armMidnightTimer() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 1);
    _midnightTimer = Timer(nextMidnight.difference(now), () async {
      await refresh();
      _armMidnightTimer();
    });
  }

  /// يعيد تخطيط تذكيرات الأيام القادمة وجدولتها من المواقيت
  /// والسجلات والإعدادات الحالية. يُستدعى بعد كل تغيير مؤثر:
  /// تشغيل التطبيق، تسجيل صلاة أو إلغاؤه، تغيير المصدر/الموقع/
  /// النمط، ومنتصف الليل.
  Future<void> rescheduleReminders() async {
    await _reminderCoordinator.reschedule((
      days: <DayPrayerTimes>[...?_month?.days, ...?_nextMonth?.days],
      records: _records,
      settings: _settings,
      hadithRotation: _hadithRotation,
      qadaBalances: qadaBalances,
      qadaMovements: _qadaMovements,
      worshipCheckIns: _worshipCheckIns,
      wirdEntries: _wirdEntries,
    ));
  }

  Future<void> refresh() async {
    // مواقيت التاريخ القديمة قد لا تطابق الإعدادات الجديدة؛
    // تُعاد عند فتح الإحصائيات.
    _scheduleCache.invalidateHistory();
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final now = DateTime.now();
      _month = await _repository.month(now.year, now.month, _settings);
      final next = DateTime(now.year, now.month + 1);
      _nextMonth = await _repository.month(next.year, next.month, _settings);
      // الشهر السابق لعشاء أمس عند أول الشهر ولغياب طويل،
      // حتى تُضاف فوائته بتاريخها لا أن تضيع عند حدّ الشهر.
      final previous = DateTime(now.year, now.month - 1);
      try {
        _previousMonth = await _repository.month(
          previous.year,
          previous.month,
          _settings,
        );
      } catch (_) {
        // الشهر السابق مساعد للإضافة التلقائية فقط؛ فشله لا
        // يكسر مواقيت الشهر الحالي المحمّلة.
        _previousMonth = null;
      }
    } catch (_) {
      _error = 'تعذّر تحميل المواقيت الآن. حاول مرة أخرى بعد قليل.';
    }
    await loadRecords();
    await loadQada();
    await syncAutoQada();
    await loadWorship();
    await loadWird();
    await loadSunnah();
    _loading = false;
    notifyListeners();
    // فشل جلب المواقيت بلا أي شهر محمّل: إبقاء الجدولة القديمة
    // خير من إلغائها كلها، خصوصًا في إعادة جدولة الخلفية عند
    // تغيّر المنطقة الزمنية وانقطاع الشبكة معًا.
    if (_month != null || _nextMonth != null) {
      await rescheduleReminders();
    }
  }

  Future<void> updateSettings(AppSettings settings) async {
    final needsRefetch =
        settings.source != _settings.source ||
        settings.apiCacheSignature != _settings.apiCacheSignature ||
        settings.adjustments.toString() != _settings.adjustments.toString();
    _settings = settings;
    notifyListeners();
    await _preferences.saveSettings(settings);
    if (needsRefetch) {
      await refresh();
    } else {
      // تغيير النمط/المفتاح/الأرقام لا يحتاج جلبًا، لكنه يحتاج إعادة جدولة.
      await rescheduleReminders();
    }
  }

  /// مواقيت يوم بعينه إن كانت ضمن الأشهر المحمّلة.
  DayPrayerTimes? dayFor(DateTime date) {
    for (final result in [
      ..._scheduleCache.historyMonths,
      ?_previousMonth,
      ?_month,
      ?_nextMonth,
    ]) {
      final day = result.dayFor(date);
      if (day != null) return day;
    }
    return null;
  }

  /// كل الأيام المحمّلة بمفتاح التاريخ، لتصنيف السجلات.
  Map<String, DayPrayerTimes> get loadedSchedules => {
    for (final result in [
      ..._scheduleCache.historyMonths,
      ?_previousMonth,
      ?_month,
      ?_nextMonth,
    ])
      for (final day in result.days) dateKeyOf(day.date): day,
  };

  /// يجلب مواقيت الشهرين السابقين مرة واحدة لكل إعدادات،
  /// حتى تُصنَّف سجلات آخر ٦٠ يومًا بحدودها الفعلية.
  /// الفشل صامت: التصنيف يرجع لاحتياطه الموثّق.
  Future<void> ensureHistoryTimes() async {
    await _scheduleCache.ensureHistoryTimes(_settings);
    notifyListeners();
  }

  PrayerMonthResult? get currentMonth => _month;

  /// مواقيت شهر بعينه من المصدر الحالي (API مخزّن أو حساب
  /// محلي) لأشهر التقويم الماضية والقادمة.
  Future<PrayerMonthResult?> monthTimes(int year, int month) =>
      _scheduleCache.monthTimes(
        year: year,
        month: month,
        settings: _settings,
        currentMonth: _month,
      );

  /// سجلات شهر بعينه لنقاط حالة التقويم (السجلات المحمّلة
  /// في الحالة آخر ٦٠ يومًا فقط).
  Future<List<PrayerRecord>> recordsForMonth(int year, int month) =>
      _scheduleCache.recordsForMonth(year, month);

  /// إبطال كاش سجلات التقويم بعد تعديل سجل.
  void invalidateCalendarRecords() =>
      _scheduleCache.invalidateCalendarRecords();

  /// مواقيت أي يوم (يجلب شهره عند الحاجة) لتحرير أيام سابقة.
  Future<DayPrayerTimes?> timesForDate(DateTime date) => _scheduleCache
      .timesForDate(date: date, settings: _settings, loadedDay: dayFor(date));

  /// بناء نسخة احتياطية كاملة من كل بيانات المستخدم الحالية.
  /// إجراءات الإشعارات المنتظرة تُطبَّق أولًا حتى لا تضيع من النسخة.
  Future<IwanBackup> buildBackup() => _backupCoordinator.build(_settings);

  /// استيراد نسخة مُتحقق منها: استبدال كامل لبيانات المستخدم
  /// الحالية (لا دمج). التحقق الكامل يحدث في [IwanBackup.decode]
  /// قبل الوصول هنا، والاستبدال في معاملة واحدة، فلا حالة
  /// نصف مستوردة. الإعدادات تُطبَّق بعد البيانات وتعيد الجدولة
  /// والودجت من الحالة الجديدة.
  Future<void> restoreBackup(IwanBackup backup) async {
    await _backupCoordinator.replaceAll(backup);
    // رسالة فوائت معلّقة تخص البيانات المستبدَلة، فلا تظهر
    // بعد الاستيراد بعدد لا يطابق السجل الجديد.
    if (_autoQadaCatchUpNoticeCount != 0) {
      _autoQadaCatchUpNoticeCount = 0;
      await _preferences.saveAutoQadaCatchUpNoticeCount(0);
    }
    if (_autoQadaCatchUpDeferredCount != 0) {
      _autoQadaCatchUpDeferredCount = 0;
      _autoQadaCatchUpDeferredSince = null;
      await _preferences.saveAutoQadaCatchUpDeferred(count: 0, since: null);
    }
    await loadRecords();
    await loadQada();
    await loadWorship();
    await loadWird();
    await loadSunnah();
    if (!_onboardingCompleted) {
      _onboardingCompleted = true;
      _preferences.persistOnboardingCompleted();
    }
    await updateSettings(backup.settings);
    // إشعارات معروضة لصلوات صارت مسجلة في النسخة المستوردة.
    final now = DateTime.now();
    for (final day in [now, now.subtract(const Duration(days: 1))]) {
      for (final prayer in PrayerId.obligatory) {
        if (recordFor(day, prayer)?.prayed ?? false) {
          await notifications.cancelPrayer(dateKeyOf(day), prayer);
        }
      }
    }
  }

  /// هل المواقيت المعروضة حاليًا بديل محلي لتعذّر API؟
  bool get fellBackToLocal => _month?.fellBackToLocal ?? false;
}
