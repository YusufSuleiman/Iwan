import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/backup/backup.dart';
import '../features/notifications/hadith_selector.dart';
import '../features/notifications/notification_actions.dart';
import '../features/notifications/qada_reminder_planner.dart';
import '../features/notifications/notification_service.dart';
import '../features/notifications/reminder_planner.dart';
import '../features/prayer_times/prayer_models.dart';
import '../features/prayer_times/prayer_repository.dart';
import '../features/qada/qada_models.dart';
import '../features/qada/qada_repository.dart';
import '../features/records/prayer_record.dart';
import '../features/records/records_database.dart';
import '../features/records/records_repository.dart';
import '../features/sunnah/sunnah_models.dart';
import '../features/sunnah/sunnah_repository.dart';
import '../features/notifications/worship_reminder_planner.dart';
import '../features/widget/home_widget_data.dart';
import '../features/worship/wird_models.dart';
import '../features/worship/wird_repository.dart';
import '../features/worship/worship_models.dart';
import '../features/worship/worship_repository.dart';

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
       notifications = notificationService ?? NotificationService() {
    // قاعدة بيانات واحدة مشتركة بين السجلات والقضاء والعبادات
    // في التشغيل الحقيقي.
    if (recordsRepository == null &&
        qadaRepository == null &&
        worshipRepository == null &&
        wirdRepository == null &&
        sunnahRepository == null) {
      final database = RecordsDatabase();
      _database = database;
      _recordsRepository = DriftRecordsRepository(database);
      _qadaRepository = DriftQadaRepository(database);
      _worshipRepository = DriftWorshipRepository(database);
      _wirdRepository = DriftWirdRepository(database);
      _sunnahRepository = DriftSunnahRepository(database);
    } else {
      // حقن جزئي (اختبارات ولقطات): غير المحقون ذاكرة، حتى لا
      // تفتح بيئة الاختبار قاعدة بيانات حقيقية على القرص.
      _recordsRepository = recordsRepository ?? InMemoryRecordsRepository();
      _qadaRepository = qadaRepository ?? InMemoryQadaRepository();
      _worshipRepository = worshipRepository ?? InMemoryWorshipRepository();
      _wirdRepository = wirdRepository ?? InMemoryWirdRepository();
      _sunnahRepository = sunnahRepository ?? InMemorySunnahRepository();
    }
    notifications.onNotificationTap = () => todayTabRequests.value++;
    notifications.onWorshipTap = () => worshipTabRequests.value++;
    notifications.onQadaAction = (action) async {
      try {
        await _qadaRepository.deduct(action.prayer);
      } catch (_) {
        // الرصيد صفر: لا شيء يُخصم.
      }
      await loadQada();
      await rescheduleReminders();
    };
    notifications.onPrayerAction = (action) async {
      await applyPrayerAction(_recordsRepository, action);
      await loadRecords();
      await rescheduleReminders();
      // إخفاء أي إشعار آخر معروض لنفس الصلاة.
      await notifications.cancelPrayer(action.dateKey, action.prayer);
    };
  }

  final PrayerRepository _repository;

  /// قاعدة البيانات المشتركة في التشغيل الحقيقي (لاستيراد ذري
  /// في معاملة واحدة)؛ null مع حقن المستودعات في الاختبارات.
  RecordsDatabase? _database;
  late final RecordsRepository _recordsRepository;
  late final QadaRepository _qadaRepository;
  late final WorshipRepository _worshipRepository;
  late final WirdRepository _wirdRepository;
  late final SunnahRepository _sunnahRepository;

  /// خدمة إشعارات الصلاة (تُحقن في الاختبارات عند الحاجة).
  final NotificationService notifications;

  /// يزداد عند لمس إشعار لتنتقل الواجهة إلى شاشة اليوم.
  final ValueNotifier<int> todayTabRequests = ValueNotifier(0);

  /// يزداد عند لمس إشعار عبادات لتنتقل الواجهة إلى شاشة العبادات.
  final ValueNotifier<int> worshipTabRequests = ValueNotifier(0);

  Timer? _midnightTimer;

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

  /// مواقيت شهرين سابقين تُجلب كسولًا عند فتح الإحصائيات،
  /// لاشتقاق حدود تصنيف سجلات آخر ٦٠ يومًا (شروق الفجر
  /// وثلث ليل العشاء وفجر غدها) بدل تقديرها.
  List<PrayerMonthResult> _historyMonths = const [];
  String? _historySignature;
  bool _loading = true;
  String? _error;

  AppSettings get settings => _settings;

  /// هل انتهى إعداد أول تشغيل (أو تخطّاه)؟ في التشغيل الحقيقي
  /// يُحسم في [load]؛ الافتراضي true حتى لا تظهر شاشة الإعداد
  /// في الاختبارات واللقطات المحقونة.
  bool get onboardingCompleted => _onboardingCompleted;

  static const _onboardingKey = 'onboarding_completed_v1';

  /// إنهاء إعداد أول تشغيل (إتمامًا أو تخطيًا) مع تطبيق
  /// الإعدادات المختارة إن وُجدت. لا يظهر بعدها أبدًا.
  Future<void> completeOnboarding([AppSettings? settings]) async {
    _onboardingCompleted = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
    } catch (_) {
      // الحفظ فشل؛ لن تظهر في هذه الجلسة على الأقل.
    }
    if (settings != null) await updateSettings(settings);
  }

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
    _calendarRecords.clear();
    try {
      final now = DateTime.now();
      final from = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 59));
      _records = await _recordsRepository.recordsBetween(
        dateKeyOf(from),
        dateKeyOf(now),
      );
    } catch (_) {
      _records = const [];
    }
    notifyListeners();
  }

  /// حركات القضاء، الأحدث أولًا.
  List<QadaMovement> get qadaMovements => _qadaMovements;

  /// أرصدة القضاء المشتقة من سجل الحركة.
  QadaBalances get qadaBalances => QadaBalances.fromMovements(_qadaMovements);

  Future<void> loadQada() async {
    try {
      _qadaMovements = await _qadaRepository.movements();
    } catch (_) {
      _qadaMovements = const [];
    }
    notifyListeners();
  }

  Future<void> addQadaBalances(
    Map<PrayerId, int> amounts, {
    String? note,
  }) async {
    await _qadaRepository.addBalances(amounts, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  /// خصم صلاة قضاء؛ يعيد الحركة للتراجع.
  /// يرمي [QadaBalanceException] إن كان الرصيد صفرًا.
  Future<QadaMovement> deductQada(PrayerId prayer) async {
    final movement = await _qadaRepository.deduct(prayer);
    await loadQada();
    await rescheduleReminders();
    return movement;
  }

  Future<void> adjustQada(PrayerId prayer, int delta, {String? note}) async {
    await _qadaRepository.adjust(prayer, delta, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  Future<void> deleteQadaMovement(int id) async {
    await _qadaRepository.deleteMovement(id);
    await loadQada();
    await rescheduleReminders();
  }

  /// تسجيلات العبادات المتكررة (صدقة وصيام)، الأحدث أولًا.
  List<WorshipCheckIn> get worshipCheckIns => _worshipCheckIns;

  Future<void> loadWorship() async {
    try {
      _worshipCheckIns = await _worshipRepository.checkIns();
    } catch (_) {
      _worshipCheckIns = const [];
    }
    notifyListeners();
  }

  bool charityDoneFor(DateTime date) => isDone(
    _worshipCheckIns,
    WorshipType.charity,
    charityPeriodKey(date, _settings),
  );

  bool fastingDoneFor(DateTime date) =>
      isDone(_worshipCheckIns, WorshipType.fasting, fastingDayKey(date));

  /// تسجيل صدقة فترة [date] أو التراجع عنها.
  Future<void> setCharityDone(DateTime date, bool done) async {
    await _worshipRepository.setDone(
      WorshipType.charity,
      charityPeriodKey(date, _settings),
      DateTime.now(),
      done,
    );
    await loadWorship();
    await rescheduleReminders();
  }

  /// تسجيل صيام يوم [date] أو التراجع عنه.
  Future<void> setFastingDone(DateTime date, bool done) async {
    await _worshipRepository.setDone(
      WorshipType.fasting,
      fastingDayKey(date),
      date,
      done,
    );
    await loadWorship();
    await rescheduleReminders();
  }

  /// حالة ورد القرآن وسجل أيامه.
  WirdState get wirdState => _wirdState;
  List<WirdDayEntry> get wirdEntries => _wirdEntries;

  Future<void> loadWird() async {
    try {
      _wirdState = await _wirdRepository.state();
      _wirdEntries = await _wirdRepository.entries();
    } catch (_) {
      _wirdState = const WirdState();
      _wirdEntries = const [];
    }
    notifyListeners();
  }

  /// إضافة صفحات لورد اليوم (أزرار سريعة).
  Future<void> logWirdPages(int pages) async {
    final today = DateTime.now();
    await _wirdRepository.setDayPages(
      today,
      wirdPagesOn(_wirdEntries, today) + pages,
    );
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط صفحات ورد اليوم إلى قيمة بعينها (تعديل/تراجع).
  Future<void> setWirdTodayPages(int pages) async {
    await _wirdRepository.setDayPages(DateTime.now(), pages);
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط موضع الورد يدويًا (صفحة/سورة/جزء أو عدد الختمات).
  Future<void> setWirdPosition({int? nextPage, int? completedKhatmas}) async {
    await _wirdRepository.setPosition(
      nextPage: nextPage,
      completedKhatmas: completedKhatmas,
    );
    await loadWird();
  }

  /// تسجيلات السنن اليومية، الأحدث أولًا. تُحمَّل دائمًا حتى
  /// لو كان التتبع مغلقًا، فلا تضيع عند إعادة تفعيله.
  List<SunnahCheckIn> get sunnahCheckIns => _sunnahCheckIns;

  Future<void> loadSunnah() async {
    try {
      _sunnahCheckIns = await _sunnahRepository.checkIns();
    } catch (_) {
      _sunnahCheckIns = const [];
    }
    notifyListeners();
  }

  bool sunnahDoneFor(DateTime date, SunnahItem item) =>
      sunnahDoneOn(_sunnahCheckIns, date, item);

  int sunnahDoneCountFor(DateTime date) =>
      sunnahDoneCountOn(_sunnahCheckIns, date);

  /// تسجيل سنة يوم [date] أو التراجع عنها.
  Future<void> setSunnahDone(DateTime date, SunnahItem item, bool done) async {
    await _sunnahRepository.setDone(date, item, done);
    await loadSunnah();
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
    await rescheduleReminders();
    // إخفاء إشعار الصلاة المعروض حاليًا إن وجد.
    await notifications.cancelPrayer(dateKeyOf(date), prayer);
  }

  Future<void> unmarkPrayed(DateTime date, PrayerId prayer) async {
    await _recordsRepository.delete(dateKeyOf(date), prayer);
    await loadRecords();
    await rescheduleReminders();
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

  /// حفظ سجل معدَّل كما هو (تحرير يوم سابق): حالة ومسجد ووقت أداء.
  Future<void> saveRecord(PrayerRecord record) async {
    await _recordsRepository.upsert(record);
    await loadRecords();
    await rescheduleReminders();
    if (record.prayed) {
      await notifications.cancelPrayer(record.dateKey, record.prayer);
    }
  }

  /// تسجيل صلاة «غير مؤدّاة» صراحة (يبقى سجل يميّزها عن
  /// غير المسجلة في الإحصائيات).
  Future<void> markNotPrayed(
    DateTime date,
    PrayerId prayer,
    DateTime scheduledAt,
  ) async {
    await _recordsRepository.upsert(
      PrayerRecord(
        dateKey: dateKeyOf(date),
        prayer: prayer,
        prayed: false,
        scheduledAt: scheduledAt,
      ),
    );
    await loadRecords();
    await rescheduleReminders();
  }

  /// حذف سجل صلاة نهائيًا (تعود «غير مسجلة»).
  Future<void> deleteRecord(DateTime date, PrayerId prayer) async {
    await _recordsRepository.delete(dateKeyOf(date), prayer);
    await loadRecords();
    await rescheduleReminders();
  }

  bool get loading => _loading;
  String? get error => _error;

  static const _settingsKey = 'app_settings_v1';
  static const _hadithRotationKey = 'hadith_rotation_v1';

  /// تحميل الإعدادات المحفوظة ثم مواقيت الشهر الحالي والتالي
  /// (التالي لازم لعدّ الفجر بعد العشاء ولأواخر الشهر).
  Future<void> load() async {
    var hadSavedSettings = false;
    bool? onboardingFlag;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsKey);
      if (raw != null) {
        hadSavedSettings = true;
        _settings = AppSettings.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
      onboardingFlag = prefs.getBool(_onboardingKey);
      final rawRotation = prefs.getString(_hadithRotationKey);
      if (rawRotation != null) {
        _hadithRotation = HadithRotationState.fromJson(
          jsonDecode(rawRotation) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      // إعدادات تالفة: نكمل بالافتراضيات.
    }
    if (onboardingFlag != null) {
      _onboardingCompleted = onboardingFlag;
    } else {
      // مستخدم قائم من قبل وجود الإعداد الأول (إعدادات محفوظة
      // أو بيانات موجودة) لا يُجبَر عليه أبدًا.
      final hasData = hadSavedSettings ? true : await _hasExistingData();
      _onboardingCompleted = !shouldShowOnboarding(
        completedFlag: onboardingFlag,
        hadSavedSettings: hadSavedSettings,
        hasExistingData: hasData,
      );
      if (_onboardingCompleted) _persistOnboardingFlag();
    }
    notifyListeners();
    await notifications.initialize();
    // إجراءات إشعارات لم تُطبَّق في الخلفية تُطبَّق الآن.
    await drainPendingPrayerActions(_recordsRepository);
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

  void _persistOnboardingFlag() {
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setBool(_onboardingKey, true))
        .catchError((_) => false);
  }

  Future<bool> _hasExistingData() async {
    try {
      final records = await _recordsRepository.recordsBetween(
        '0000-01-01',
        '9999-12-31',
      );
      if (records.isNotEmpty) return true;
      if ((await _qadaRepository.movements()).isNotEmpty) return true;
      if ((await _worshipRepository.checkIns()).isNotEmpty) return true;
      if ((await _wirdRepository.entries()).isNotEmpty) return true;
      if ((await _sunnahRepository.checkIns()).isNotEmpty) return true;
    } catch (_) {
      // تعذّر الفحص: الأقرب أنه تشغيل أول.
    }
    return false;
  }

  /// عند عودة التطبيق للمقدمة بعد بقائه في الخلفية.
  ///
  /// التسجيل من إشعار أثناء الخلفية يكتب في القاعدة من isolate
  /// أخرى، فدون هذا تظل الواجهة عارضة حالة قديمة. وتغيّر اليوم
  /// أو المنطقة الزمنية (سفر/توقيت صيفي) أثناء الخلفية يستلزم
  /// مواقيت وإعادة جدولة، لأن مؤقّت منتصف الليل لا يعمل معلَّقًا.
  Future<void> onResumed() async {
    final applied = await drainPendingPrayerActions(_recordsRepository);
    await loadRecords();
    final now = DateTime.now();
    final dayChanged = _lastSeenDateKey != dateKeyOf(now);
    final zoneChanged = _lastUtcOffset != now.timeZoneOffset;
    _lastSeenDateKey = dateKeyOf(now);
    _lastUtcOffset = now.timeZoneOffset;
    if (dayChanged || zoneChanged) {
      _armMidnightTimer();
      await refresh();
    } else if (applied > 0) {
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
    final days = <DayPrayerTimes>[...?_month?.days, ...?_nextMonth?.days];
    final now = DateTime.now();
    final planned = planReminders(
      days: days,
      records: _records,
      pattern: _settings.reminderPattern,
      enabled: _settings.remindersEnabled,
      now: now,
      numerals: _settings.numerals,
      hadithEnabled: _settings.hadithEnabled,
      hadithSelector: HadithSelector(
        _hadithRotation,
        mosqueJamaahHadithEnabled: _settings.mosqueJamaahHadithEnabled,
      ),
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _hadithRotationKey,
        jsonEncode(_hadithRotation.toJson()),
      );
    } catch (_) {
      // حفظ الدوران فشل؛ التعيينات تعمل في هذه الجلسة.
    }
    final qadaPlanned = planQadaReminders(
      enabled: _settings.qadaReminderEnabled,
      hour: _settings.qadaReminderHour,
      balances: qadaBalances,
      movements: _qadaMovements,
      now: now,
      numerals: _settings.numerals,
    );
    final worshipPlanned = planWorshipReminders(
      settings: _settings,
      checkIns: _worshipCheckIns,
      now: now,
      wirdEntries: _wirdEntries,
    );
    await notifications.scheduleAll(
      planned,
      worshipReminders: worshipPlanned,
      qadaReminders: qadaPlanned,
    );
    // ودجت الشاشة الرئيسية تتبع نفس لحظات التغيير: تسجيل صلاة،
    // تغيير موقع/مصدر/أرقام، ومنتصف الليل.
    await updateHomeWidgetData(
      days: days,
      records: _records,
      numerals: _settings.numerals,
      themeId: _settings.themeId,
    );
  }

  Future<void> refresh() async {
    // مواقيت التاريخ القديمة قد لا تطابق الإعدادات الجديدة؛
    // تُعاد عند فتح الإحصائيات.
    _historyMonths = const [];
    _historySignature = null;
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
    await loadQada();
    await loadWorship();
    await loadWird();
    await loadSunnah();
    _loading = false;
    notifyListeners();
    await rescheduleReminders();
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
    if (needsRefetch) {
      await refresh();
    } else {
      // تغيير النمط/المفتاح/الأرقام لا يحتاج جلبًا، لكنه يحتاج إعادة جدولة.
      await rescheduleReminders();
    }
  }

  /// مواقيت يوم بعينه إن كانت ضمن الأشهر المحمّلة.
  DayPrayerTimes? dayFor(DateTime date) {
    for (final result in [..._historyMonths, ?_month, ?_nextMonth]) {
      final day = result.dayFor(date);
      if (day != null) return day;
    }
    return null;
  }

  /// كل الأيام المحمّلة بمفتاح التاريخ، لتصنيف السجلات.
  Map<String, DayPrayerTimes> get loadedSchedules => {
    for (final result in [..._historyMonths, ?_month, ?_nextMonth])
      for (final day in result.days) dateKeyOf(day.date): day,
  };

  /// يجلب مواقيت الشهرين السابقين مرة واحدة لكل إعدادات،
  /// حتى تُصنَّف سجلات آخر ٦٠ يومًا بحدودها الفعلية.
  /// الفشل صامت: التصنيف يرجع لاحتياطه الموثّق.
  Future<void> ensureHistoryTimes() async {
    final signature =
        '${_settings.apiCacheSignature}|${_settings.source.name}'
        '|${_settings.adjustments}';
    if (_historySignature == signature) return;
    _historySignature = signature;
    final now = DateTime.now();
    final months = <PrayerMonthResult>[];
    for (final back in [2, 1]) {
      final target = DateTime(now.year, now.month - back);
      try {
        months.add(
          await _repository.month(target.year, target.month, _settings),
        );
      } catch (_) {
        // شهر بلا مواقيت: سجلاته تُصنَّف بالاحتياط.
      }
    }
    _historyMonths = months;
    notifyListeners();
  }

  PrayerMonthResult? get currentMonth => _month;

  /// كاش مواقيت أشهر التقويم وسجلاتها بمفتاح «سنة-شهر|بصمة».
  final _calendarMonths = <String, PrayerMonthResult>{};
  final _calendarRecords = <String, List<PrayerRecord>>{};

  /// مواقيت شهر بعينه من المصدر الحالي (API مخزّن أو حساب
  /// محلي) لأشهر التقويم الماضية والقادمة.
  Future<PrayerMonthResult?> monthTimes(int year, int month) async {
    final loaded =
        (year == DateTime.now().year && month == DateTime.now().month)
        ? _month
        : null;
    if (loaded != null) return loaded;
    final key =
        '$year-$month|${_settings.source.name}|'
        '${_settings.apiCacheSignature}|${_settings.adjustments}';
    final cached = _calendarMonths[key];
    if (cached != null) return cached;
    try {
      final result = await _repository.month(year, month, _settings);
      _calendarMonths[key] = result;
      return result;
    } catch (_) {
      return null;
    }
  }

  /// سجلات شهر بعينه لنقاط حالة التقويم (السجلات المحمّلة
  /// في الحالة آخر ٦٠ يومًا فقط).
  Future<List<PrayerRecord>> recordsForMonth(int year, int month) async {
    final key = '$year-$month';
    final cached = _calendarRecords[key];
    if (cached != null) return cached;
    try {
      final first = DateTime(year, month, 1);
      final last = DateTime(year, month + 1, 0);
      final records = await _recordsRepository.recordsBetween(
        dateKeyOf(first),
        dateKeyOf(last),
      );
      _calendarRecords[key] = records;
      return records;
    } catch (_) {
      return const [];
    }
  }

  /// إبطال كاش سجلات التقويم بعد تعديل سجل.
  void invalidateCalendarRecords() => _calendarRecords.clear();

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

  /// بناء نسخة احتياطية كاملة من كل بيانات المستخدم الحالية.
  /// إجراءات الإشعارات المنتظرة تُطبَّق أولًا حتى لا تضيع من النسخة.
  Future<IwanBackup> buildBackup() async {
    await drainPendingPrayerActions(_recordsRepository);
    final records = await _recordsRepository.recordsBetween(
      '0000-01-01',
      '9999-12-31',
    );
    return IwanBackup(
      exportedAt: DateTime.now(),
      settings: _settings,
      records: records,
      qadaMovements: await _qadaRepository.movements(),
      worshipCheckIns: await _worshipRepository.checkIns(),
      wirdState: await _wirdRepository.state(),
      wirdEntries: await _wirdRepository.entries(),
      sunnahCheckIns: await _sunnahRepository.checkIns(),
    );
  }

  /// استيراد نسخة مُتحقق منها: استبدال كامل لبيانات المستخدم
  /// الحالية (لا دمج). التحقق الكامل يحدث في [IwanBackup.decode]
  /// قبل الوصول هنا، والاستبدال في معاملة واحدة، فلا حالة
  /// نصف مستوردة. الإعدادات تُطبَّق بعد البيانات وتعيد الجدولة
  /// والودجت من الحالة الجديدة.
  Future<void> restoreBackup(IwanBackup backup) async {
    // إجراءات منتظرة من إشعارات قديمة لا يجب أن تُبعث فوق
    // البيانات المستوردة؛ تُطبَّق الآن على البيانات الحالية
    // التي وافق المستخدم على استبدالها ثم تُمسح.
    await drainPendingPrayerActions(_recordsRepository);
    final database = _database;
    if (database != null) {
      await database.replaceAllData(
        records: backup.records,
        qadaMovements: backup.qadaMovements,
        worshipCheckIns: backup.worshipCheckIns,
        wirdState: backup.wirdState,
        wirdEntries: backup.wirdEntries,
        sunnahCheckIns: backup.sunnahCheckIns,
      );
    } else {
      await _recordsRepository.replaceAll(backup.records);
      await _qadaRepository.replaceAll(backup.qadaMovements);
      await _worshipRepository.replaceAll(backup.worshipCheckIns);
      await _wirdRepository.replaceAll(backup.wirdState, backup.wirdEntries);
      await _sunnahRepository.replaceAll(backup.sunnahCheckIns);
    }
    await loadRecords();
    await loadQada();
    await loadWorship();
    await loadWird();
    await loadSunnah();
    if (!_onboardingCompleted) {
      _onboardingCompleted = true;
      _persistOnboardingFlag();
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
