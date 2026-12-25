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

/// نتيجة استيراد نسخة ناجح. الاستيراد نفسه التزام واحد:
/// إما تمّ كله أو لم يتم ورُمي [BackupException] برسالة تصف
/// ما حدث فعلًا. [postCommitWarning] يعني أن البيانات
/// والإعدادات استُبدلت وحُفظت، لكن أثرًا لاحقًا (إعادة
/// جدولة التذكيرات أو إلغاء إشعارات معروضة) تعذّر، فلا
/// يجوز عرض الاستيراد كأنه فشل.
class BackupRestoreOutcome {
  const BackupRestoreOutcome({this.postCommitWarning = false});

  final bool postCommitWarning;
}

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
    PreferencesStore? preferencesStore,
    this._onboardingCompleted = true,
  }) : _repository = repository ?? PrayerRepository(),
       _preferences = preferencesStore ?? const PreferencesStore(),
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
    notifications.onQadaAction = (action) => _serialized(() async {
      try {
        await _repositories.qada.deduct(action.prayer);
      } catch (_) {
        // الرصيد صفر: لا شيء يُخصم.
      }
      await loadQada();
      await rescheduleReminders();
    });
    notifications.onPrayerAction = (action) => _serialized(() async {
      await applyPrayerAction(_repositories.records, action);
      await loadRecords();
      // إلغاء إضافتها التلقائية فورًا إن كانت أُضيفت قبل
      // التسجيل، وتحديث المتبقي قبل إعادة الجدولة حتى لا
      // يبقى رصيد قديم ولا تذكير قضاء مبني عليه. (تسوية
      // syncAutoQada كانت تلتقطها لاحقًا فقط.)
      await cancelAutoQadaFor(dateFromKey(action.dateKey), action.prayer);
      await loadQada();
      await rescheduleReminders();
      // إخفاء أي إشعار آخر معروض لنفس الصلاة.
      await notifications.cancelPrayer(action.dateKey, action.prayer);
    });
  }

  final PrayerRepository _repository;
  final RepositoryBundle _repositories;
  final PreferencesStore _preferences;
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

  /// تغيّر إعداد مؤثر في المواقيت (مصدر/موقع/طريقة/تعديل
  /// دقائق) قد يقدّم نهاية نافذة صلاة إلى قبل آخر مزامنة،
  /// فلا يراها التخطيط منذ آخر مزامنة أبدًا. عندها تُعاد
  /// مسح الشهرين السابق والحالي منذ حدّ التفعيل في المزامنة
  /// التالية؛ مفاتيح المصدر تمنع أي ازدواج.
  bool _autoQadaSettingsRescanPending = false;

  /// بوابة تحوّلات واحدة: كل فعل يغيّر البيانات أو الحالة
  /// (استيراد نسخة، مزامنة قضاء، تسجيل صلاة، أفعال قضاء
  /// وعبادات، عودة للمقدمة، تحديث مواقيت) يمرّ بها متسلسلًا،
  /// فلا تتقاطع مزامنة أو تسجيل مع استيراد جارٍ فيمحو أحدهما
  /// أثر الآخر أو يدفع علامة المزامنة فوق بيانات مستبدَلة.
  /// الفعل المتداخل داخل فعل آخر (مزامنة داخل تحديث داخل
  /// استيراد) يعمل مباشرة لأنه محمي بموضع الخارجي في
  /// السلسلة، ويُعرف بعلامة المنطقة الزمنية في [_serialized].
  Future<void> _mutationQueue = Future.value();

  /// عدد رسالة فوائت فشل حفظه وينتظر إعادة الحفظ في
  /// المزامنة التالية؛ ما دام قائمًا لا تتقدم علامة
  /// المزامنة، حتى لا تضيع الرسالة بإغلاق التطبيق.
  int? _pendingNoticeCountPersist;

  /// مسح مؤجّل فوائت فشل حفظه وينتظر إعادة المسح؛ ما دام
  /// قائمًا لا تتقدم علامة المزامنة، حتى لا يبعث المؤجّل
  /// المحفوظ رسالة مكررة عند إعادة الفتح.
  bool _deferredClearPending = false;

  static const _mutationZoneKey = #iwanMutation;

  /// تنفيذ [action] في دوره من بوابة التحوّلات. إن كنا داخل
  /// فعل جارٍ أصلًا (منطقة موسومة) ننفّذ مباشرة: موضع
  /// الفعل الخارجي في السلسلة يحمي الداخلي، وانتظاره دوره
  /// وهو داخل الخارجي جمود لا ينتهي.
  Future<T> _serialized<T>(Future<T> Function() action) {
    if (Zone.current[_mutationZoneKey] == true) return action();
    final result = _mutationQueue.then(
      (_) => runZoned(action, zoneValues: {_mutationZoneKey: true}),
    );
    _mutationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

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

  /// مجالات فشل تحميلها من القاعدة (سجلات/قضاء/عبادات/ورد/
  /// سنن). فشلها لا يعرض فراغًا كاذبًا: تبقى البيانات السابقة
  /// كما هي وتظهر رسالة خطأ صريحة حتى ينجح تحميل لاحق.
  final _failedLoads = <String>{};

  String? get dataLoadError => _failedLoads.isEmpty
      ? null
      : 'تعذّر تحميل بعض بياناتك المحفوظة، فما تراه قد لا يكون '
            'كاملًا. أعد فتح التطبيق، وإن تكرر فاستورد نسختك '
            'الاحتياطية إن وُجدت.';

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
  Future<void> completeOnboarding([AppSettings? settings]) =>
      _serialized(() => _completeOnboarding(settings));

  Future<void> _completeOnboarding([AppSettings? settings]) async {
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
  Future<void> onResumed() => _serialized(_onResumed);

  Future<void> _onResumed() async {
    await drainPendingPrayerActions(_repositories.records);
    await _adoptBackgroundPreferences();
    // تسجيل من إشعار في الخلفية لا يمرّ بإبطال كاش التقويم
    // الذي يفعله التسجيل من الواجهة، فدونه تعرض نقاط الشهر
    // فراغًا حتى تعديل سجل من الواجهة أو إعادة التشغيل.
    _scheduleCache.invalidateCalendarRecords();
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

  /// تبنّي ما كتبته isolate الخلفية أثناء غياب الواجهة:
  /// إعادة جدولة تغيّر المنطقة الزمنية تشغّل التطبيق كاملًا
  /// في الخلفية فتضيف فوائت وتكتب عدد رسالتها ودوران
  /// الأحاديث وعلامة المزامنة. دون التبنّي تبقى نسخ الواجهة
  /// القديمة: الرسالة لا تظهر حتى إعادة التشغيل، وإعادة
  /// الجدولة التالية تحفظ دورانًا قديمًا فوق ما تقدّم.
  /// الإعدادات لا تُتبنّى: هذه الـisolate وحدها تكتبها
  /// وذاكرتها أحدث.
  Future<void> _adoptBackgroundPreferences() async {
    final stored = await _preferences.load(reloadFromDisk: true);
    if (stored.hadithRotation != null) {
      _hadithRotation = stored.hadithRotation!;
    }
    // الأكبر من العددين: رسالة محلية فشل حفظها تنتظر إعادة
    // الحفظ، ورسالة خلفية أحدث لا يجوز أن يمحوها تبنٍّ أعمى.
    if (stored.autoQadaCatchUpNoticeCount > _autoQadaCatchUpNoticeCount) {
      _autoQadaCatchUpNoticeCount = stored.autoQadaCatchUpNoticeCount;
    }
    if (_autoQadaCatchUpDeferredCount == 0 &&
        stored.autoQadaCatchUpDeferredCount > 0) {
      _autoQadaCatchUpDeferredCount = stored.autoQadaCatchUpDeferredCount;
      _autoQadaCatchUpDeferredSince = stored.autoQadaCatchUpDeferredSince;
    }
    final storedSync = stored.autoQadaLastSyncAt;
    if (storedSync != null &&
        (_autoQadaLastSyncAt == null ||
            storedSync.isAfter(_autoQadaLastSyncAt!))) {
      _autoQadaLastSyncAt = storedSync;
    }
    _autoQadaSince ??= stored.autoQadaSince;
  }

  /// عند منتصف الليل: مواقيت يوم جديد وإعادة جدولة التذكيرات.
  void _armMidnightTimer() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 1);
    _midnightTimer = Timer(nextMidnight.difference(now), () {
      // المؤقّت قد يولد داخل منطقة تحوّل جارٍ فيرث إذن
      // الدخول؛ إعادة التشغيل من المنطقة الجذر تجعله يمرّ
      // ببوابة التحوّلات فعلًا لا أن يتجاوزها.
      Zone.root.run(() async {
        await refresh();
        _armMidnightTimer();
      });
    });
  }

  /// يعيد تخطيط تذكيرات الأيام القادمة وجدولتها من المواقيت
  /// والسجلات والإعدادات الحالية. يُستدعى بعد كل تغيير مؤثر:
  /// تشغيل التطبيق، تسجيل صلاة أو إلغاؤه، تغيير المصدر/الموقع/
  /// النمط، ومنتصف الليل.
  Future<void> rescheduleReminders() async {
    await _reminderCoordinator.reschedule((
      // الشهر السابق داخل اللقطة: تذكيرات عشاء آخر يوم فيه
      // بعد منتصف الليل (أول الشهر الحالي) لا تضيع، وعشاء
      // أمس سابقة لفجر اليوم في قاعدة حديث ترك الصلاة.
      days: <DayPrayerTimes>[
        ...?_previousMonth?.days,
        ...?_month?.days,
        ...?_nextMonth?.days,
      ],
      records: _records,
      settings: _settings,
      hadithRotation: _hadithRotation,
      qadaBalances: qadaBalances,
      qadaMovements: _qadaMovements,
      worshipCheckIns: _worshipCheckIns,
      wirdEntries: _wirdEntries,
    ));
  }

  Future<void> refresh() => _serialized(_refresh);

  Future<void> _refresh() async {
    // مواقيت التاريخ القديمة قد لا تطابق الإعدادات الجديدة؛
    // تُعاد عند فتح الإحصائيات.
    _scheduleCache.invalidateHistory();
    _loading = true;
    _error = null;
    notifyListeners();
    final now = DateTime.now();
    // الأشهر الثلاثة بالتوازي: جلبها متسلسلًا بمهلة شبكة
    // لكل شهر كان يحجب التحديث وبوابة التحوّلات كلها،
    // فتتأخر أفعال المستخدم خلفه بلا سبب.
    Future<PrayerMonthResult?> tryMonth(DateTime month) async {
      try {
        return await _repository.month(month.year, month.month, _settings);
      } catch (_) {
        return null;
      }
    }

    final next = DateTime(now.year, now.month + 1);
    // الشهر السابق لعشاء أمس عند أول الشهر ولغياب طويل،
    // حتى تُضاف فوائته بتاريخها لا أن تضيع عند حدّ الشهر.
    final previous = DateTime(now.year, now.month - 1);
    final months = await Future.wait([
      tryMonth(now),
      tryMonth(next),
      tryMonth(previous),
    ]);
    if (months[0] != null) _month = months[0];
    if (months[1] != null) _nextMonth = months[1];
    if (months[0] == null || months[1] == null) {
      _error = 'تعذّر تحميل المواقيت الآن. حاول مرة أخرى بعد قليل.';
    }
    // الشهر السابق مساعد للإضافة التلقائية فقط؛ فشله لا
    // يكسر مواقيت الشهر الحالي المحمّلة.
    _previousMonth = months[2];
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

  Future<void> updateSettings(AppSettings settings) =>
      _serialized(() => _updateSettings(settings));

  Future<void> _updateSettings(AppSettings settings) async {
    final needsRefetch =
        settings.source != _settings.source ||
        settings.apiCacheSignature != _settings.apiCacheSignature ||
        settings.adjustments.toString() != _settings.adjustments.toString();
    // إعداد مؤثر في المواقيت: إعادة مسح الشهرين السابق
    // والحالي منذ حدّ التفعيل في مزامنة refresh التالية،
    // فنهاية نافذة قُدّمت قبل آخر مزامنة لا تضيع فائتتها.
    if (needsRefetch) _autoQadaSettingsRescanPending = true;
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
  ///
  /// تحقق ذاتي قبل التسليم: فكّ صورة النسخة المُصدَّرة
  /// نفسها، فلا تُحفظ نسخة يرفضها الاستيراد لاحقًا (قيد
  /// دلالي أضيق مما ينتجه التطبيق مثلًا) ويُكتشف ذلك عند
  /// الحاجة إليها. فشله يرمي [BackupException] قبل حفظ أي
  /// ملف، برسالة تقول إن شيئًا لم يُحفظ.
  Future<IwanBackup> buildBackup() => _serialized(() async {
    final backup = await _backupCoordinator.build(_settings);
    try {
      IwanBackup.decode(backup.encode());
    } catch (e, stack) {
      logAppError('التحقق الذاتي من النسخة قبل التصدير', e, stack);
      throw const BackupException(
        'تعذّر إنشاء نسخة صالحة للاستيراد، فلم يُحفظ شيء.',
      );
    }
    return backup;
  });

  /// استيراد نسخة: استبدال كامل لبيانات المستخدم الحالية
  /// وإعداداتها (لا دمج)، بذرية قدر الإمكان عبر مخزنين لا
  /// معاملة مشتركة بينهما (قاعدة Drift وتفضيلات المنصة):
  ///
  /// ١. تحقق كامل من النسخة قبل أي كتابة، بفكّ صورتها
  ///    المُصدَّرة نفسها حتى لو بُنيت برمجيًا لا من ملف.
  /// ٢. لقطات للتعويض: البيانات الحالية، وقيم التفضيلات
  ///    الخام، وقائمة إجراءات الإشعارات المنتظرة. لا تُطبَّق
  ///    الإجراءات المنتظرة على البيانات القديمة قبل استبدالها.
  /// ٣. كتابة التفضيلات أولًا (إعدادات النسخة وعلم الإعداد
  ///    ومسح قائمة الانتظار) مفحوصة بقراءة تحقق؛ فشلها قبل
  ///    لمس القاعدة أصلًا، ويُعوَّض باسترجاع اللقطات.
  /// ٤. استبدال البيانات في معاملة قاعدة واحدة؛ فشله تراجع
  ///    كامل، ثم تُعوَّض التفضيلات من لقطتها. مع مستودعات
  ///    محقونة لا معاملة، فيُسترجع لقطة البيانات أيضًا.
  /// ٥. بعد الالتزام فقط تتحدث الحالة في الذاكرة، وآثار ما
  ///    بعد الالتزام (إعادة الجدولة وإلغاء الإشعارات) فشلها
  ///    تحذير في النتيجة لا فشل استيراد.
  ///
  /// حدّ صريح: موت العملية بين كتابة التفضيلات والتزام
  /// معاملة القاعدة يترك إعدادات النسخة على بيانات قديمة
  /// (البيانات نفسها سليمة، وإعادة الاستيراد تصلح الحال)،
  /// وكتابة التفضيلات إلى القرص غير متزامنة في المنصة فلا
  /// ضمان بقائها إن ماتت العملية فور الالتزام. لا توجد
  /// معاملة واحدة عبر المخزنين في هذه المنصة.
  ///
  /// يرمي [BackupException] برسالة تصف ما حدث فعلًا: «لم
  /// تتغير بياناتك» لا تُقال إلا بعد تعويض مُتحقق منه.
  Future<BackupRestoreOutcome> restoreBackup(IwanBackup backup) =>
      _serialized(() => _restoreBackup(backup));

  Future<BackupRestoreOutcome> _restoreBackup(IwanBackup backup) async {
    const unchangedMessage = 'تعذّر استيراد النسخة، ولم تتغير بياناتك.';
    // ١. تحقق كامل قبل أي كتابة.
    final IwanBackup validated;
    try {
      validated = IwanBackup.decode(backup.encode());
    } on BackupException {
      rethrow;
    } catch (e, stack) {
      logAppError('التحقق من النسخة قبل الاستيراد', e, stack);
      throw const BackupException('ملف النسخة تالف، فلم نستورده.');
    }
    // ٢. لقطات التعويض (قراءات فقط).
    final IwanBackup snapshot;
    final PreferencesSnapshot preferencesSnapshot;
    final List<String>? pendingSnapshot;
    try {
      snapshot = await _backupCoordinator.build(_settings, drainPending: false);
      preferencesSnapshot = await _preferences.snapshotForRestore();
      pendingSnapshot = await snapshotPendingPrayerActions();
    } catch (e, stack) {
      logAppError('لقطة ما قبل استيراد النسخة', e, stack);
      throw const BackupException(unchangedMessage);
    }
    Future<bool> compensatePreferences() async {
      var restored = true;
      try {
        restored = await _preferences.restoreSnapshot(preferencesSnapshot);
      } catch (e, stack) {
        logAppError('تعويض التفضيلات بعد فشل الاستيراد', e, stack);
        restored = false;
      }
      try {
        restored =
            await restorePendingPrayerActions(pendingSnapshot) && restored;
      } catch (e, stack) {
        logAppError('تعويض إجراءات الإشعارات بعد فشل الاستيراد', e, stack);
        restored = false;
      }
      return restored;
    }

    // ٣. التفضيلات أولًا، مفحوصة؛ القاعدة لم تُلمس بعد.
    var preferencesWritten = false;
    try {
      preferencesWritten = await _preferences.writeRestorePreferences(
        validated.settings,
      );
      if (preferencesWritten) {
        preferencesWritten = await clearPendingPrayerActions();
      }
    } catch (e, stack) {
      logAppError('كتابة تفضيلات النسخة المستوردة', e, stack);
      preferencesWritten = false;
    }
    if (!preferencesWritten) {
      final restored = await compensatePreferences();
      throw BackupException(
        restored
            ? unchangedMessage
            : 'تعذّر استيراد النسخة. بياناتك كما هي، لكن قد '
                  'تكون بعض الإعدادات تغيّرت؛ راجع إعداداتك.',
      );
    }
    // ٤. البيانات في معاملة واحدة.
    try {
      await _backupCoordinator.replaceData(validated);
    } catch (e, stack) {
      logAppError('استبدال البيانات عند استيراد النسخة', e, stack);
      // المعاملة تراجعت كاملة؛ بلا معاملة نسترجع اللقطة.
      var dataRestored = _backupCoordinator.replacesAtomically;
      if (!dataRestored) {
        try {
          await _backupCoordinator.replaceData(snapshot);
          dataRestored = true;
        } catch (e2, stack2) {
          logAppError('استرجاع لقطة البيانات بعد فشل الاستيراد', e2, stack2);
        }
      }
      final preferencesRestored = await compensatePreferences();
      throw BackupException(
        dataRestored && preferencesRestored
            ? unchangedMessage
            : 'تعذّر إكمال الاستيراد، وقد تكون بعض البيانات أو '
                  'الإعدادات تغيّرت. تحقق منها، وإن كان لديك '
                  'نسخة سابقة فاستوردها.',
      );
    }
    // ٥. نقطة الالتزام: الحالة في الذاكرة تتبع المخزنين.
    final needsRefetch =
        validated.settings.source != _settings.source ||
        validated.settings.apiCacheSignature != _settings.apiCacheSignature ||
        validated.settings.adjustments.toString() !=
            _settings.adjustments.toString();
    if (needsRefetch) _autoQadaSettingsRescanPending = true;
    _settings = validated.settings;
    _onboardingCompleted = true;
    // رسالة فوائت معلّقة تخص البيانات المستبدَلة، فلا تظهر
    // بعد الاستيراد بعدد لا يطابق السجل الجديد.
    _autoQadaCatchUpNoticeCount = 0;
    _autoQadaCatchUpDeferredCount = 0;
    _autoQadaCatchUpDeferredSince = null;
    notifyListeners();
    var postCommitWarning = false;
    try {
      // مسح رسالة ومؤجّل البيانات المستبدَلة مفحوص: فشله
      // تحذير ما بعد التزام، ويُعاد في المزامنة التالية حتى
      // لا تبعث إعادة الفتح رسالة بعدد لا يطابق السجل الجديد.
      final noticeCleared = await _preferences.saveAutoQadaCatchUpNoticeCount(
        0,
      );
      final deferredCleared = await _preferences.saveAutoQadaCatchUpDeferred(
        count: 0,
        since: null,
      );
      _pendingNoticeCountPersist = noticeCleared ? null : 0;
      _deferredClearPending = !deferredCleared;
      if (!noticeCleared || !deferredCleared) postCommitWarning = true;
      await loadRecords();
      await loadQada();
      await loadWorship();
      await loadWird();
      await loadSunnah();
      if (needsRefetch) {
        await refresh();
      } else {
        await rescheduleReminders();
      }
      // إشعارات معروضة لصلوات صارت مسجلة في النسخة المستوردة.
      final now = DateTime.now();
      for (final day in [now, addCalendarDays(now, -1)]) {
        for (final prayer in PrayerId.obligatory) {
          if (recordFor(day, prayer)?.prayed ?? false) {
            await notifications.cancelPrayer(dateKeyOf(day), prayer);
          }
        }
      }
    } catch (e, stack) {
      // الاستيراد تمّ وحُفظ؛ فشل أثر لاحق لا ينقضه.
      logAppError('آثار ما بعد استيراد النسخة', e, stack);
      postCommitWarning = true;
    }
    return BackupRestoreOutcome(postCommitWarning: postCommitWarning);
  }

  /// هل المواقيت المعروضة حاليًا بديل محلي لتعذّر API؟
  bool get fellBackToLocal => _month?.fellBackToLocal ?? false;
}
