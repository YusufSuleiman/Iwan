part of 'app_state.dart';

/// عمليات العبادات والورد والسنن في حالة التطبيق.
///
/// امتداد على [AppState] حتى تبقى الواجهة العامة واحدة، بينما
/// يعيش كل مجال في ملفه. لا حالة جديدة هنا؛ الحقول في الحالة.
extension AppStateWorship on AppState {
  /// تسجيلات العبادات المتكررة (صدقة وصيام)، الأحدث أولًا.
  List<WorshipCheckIn> get worshipCheckIns => _worshipCheckIns;

  Future<void> loadWorship() async {
    try {
      _worshipCheckIns = await _repositories.worship.checkIns();
    } catch (_) {
      _worshipCheckIns = const [];
    }
    _notifyListeners();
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
    await _repositories.worship.setDone(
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
    await _repositories.worship.setDone(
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
      _wirdState = await _repositories.wird.state();
      _wirdEntries = await _repositories.wird.entries();
    } catch (_) {
      _wirdState = const WirdState();
      _wirdEntries = const [];
    }
    _notifyListeners();
  }

  /// إضافة صفحات لورد اليوم (أزرار سريعة).
  Future<void> logWirdPages(int pages) async {
    final today = DateTime.now();
    await _repositories.wird.setDayPages(
      today,
      wirdPagesOn(_wirdEntries, today) + pages,
    );
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط صفحات ورد اليوم إلى قيمة بعينها (تعديل/تراجع).
  Future<void> setWirdTodayPages(int pages) async {
    await _repositories.wird.setDayPages(DateTime.now(), pages);
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط موضع الورد يدويًا (صفحة/سورة/جزء أو عدد الختمات).
  Future<void> setWirdPosition({int? nextPage, int? completedKhatmas}) async {
    await _repositories.wird.setPosition(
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
      _sunnahCheckIns = await _repositories.sunnah.checkIns();
    } catch (_) {
      _sunnahCheckIns = const [];
    }
    _notifyListeners();
  }

  bool sunnahDoneFor(DateTime date, SunnahItem item) =>
      sunnahDoneOn(_sunnahCheckIns, date, item);

  int sunnahDoneCountFor(DateTime date) =>
      sunnahDoneCountOn(_sunnahCheckIns, date);

  /// تسجيل سنة يوم [date] أو التراجع عنها.
  Future<void> setSunnahDone(DateTime date, SunnahItem item, bool done) async {
    await _repositories.sunnah.setDone(date, item, done);
    await loadSunnah();
  }

  /// تسجيل صلاة مؤدّاة الآن (أو في [at] عند تعديل يوم سابق).
}
