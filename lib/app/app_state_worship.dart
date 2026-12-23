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
      _failedLoads.remove('worship');
    } catch (e, stack) {
      logAppError('تحميل تسجيلات العبادات', e, stack);
      _failedLoads.add('worship');
    }
    _notifyListeners();
  }

  /// تمّت صدقة فترة [date] بأي إيقاع: تبديل الإيقاع لا
  /// يمحو تسجيل الفترة الحالية.
  bool charityDoneFor(DateTime date) =>
      charityDoneForDate(_worshipCheckIns, date);

  bool fastingDoneFor(DateTime date) =>
      isDone(_worshipCheckIns, WorshipType.fasting, fastingDayKey(date));

  /// تسجيل صدقة فترة [date] أو التراجع عنها. التراجع يمسح
  /// مفتاحي الإيقاعين، فلا يبقى تسجيل الإيقاع الآخر ظاهرًا
  /// بعد التراجع عنه.
  Future<void> setCharityDone(DateTime date, bool done) =>
      _serialized(() => _setCharityDone(date, done));

  Future<void> _setCharityDone(DateTime date, bool done) async {
    if (done) {
      await _repositories.worship.setDone(
        WorshipType.charity,
        charityPeriodKey(date, _settings),
        DateTime.now(),
        true,
      );
    } else {
      for (final key in [charityWeekKey(date), charityMonthKey(date)]) {
        await _repositories.worship.setDone(
          WorshipType.charity,
          key,
          DateTime.now(),
          false,
        );
      }
    }
    await loadWorship();
    await rescheduleReminders();
  }

  /// تسجيل صيام يوم [date] أو التراجع عنه.
  Future<void> setFastingDone(DateTime date, bool done) =>
      _serialized(() => _setFastingDone(date, done));

  Future<void> _setFastingDone(DateTime date, bool done) async {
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
      _failedLoads.remove('wird');
    } catch (e, stack) {
      logAppError('تحميل ورد القرآن', e, stack);
      _failedLoads.add('wird');
    }
    _notifyListeners();
  }

  /// إضافة صفحات لورد اليوم (أزرار سريعة).
  Future<void> logWirdPages(int pages) =>
      _serialized(() => _logWirdPages(pages));

  Future<void> _logWirdPages(int pages) async {
    final today = DateTime.now();
    await _repositories.wird.setDayPages(
      today,
      wirdPagesOn(_wirdEntries, today) + pages,
    );
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط صفحات ورد اليوم إلى قيمة بعينها (تعديل/تراجع).
  Future<void> setWirdTodayPages(int pages) =>
      _serialized(() => _setWirdTodayPages(pages));

  Future<void> _setWirdTodayPages(int pages) async {
    await _repositories.wird.setDayPages(DateTime.now(), pages);
    await loadWird();
    await rescheduleReminders();
  }

  /// ضبط موضع الورد يدويًا (صفحة/سورة/جزء أو عدد الختمات).
  Future<void> setWirdPosition({int? nextPage, int? completedKhatmas}) =>
      _serialized(
        () => _setWirdPosition(
          nextPage: nextPage,
          completedKhatmas: completedKhatmas,
        ),
      );

  Future<void> _setWirdPosition({int? nextPage, int? completedKhatmas}) async {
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
      _failedLoads.remove('sunnah');
    } catch (e, stack) {
      logAppError('تحميل تسجيلات السنن', e, stack);
      _failedLoads.add('sunnah');
    }
    _notifyListeners();
  }

  bool sunnahDoneFor(DateTime date, SunnahItem item) =>
      sunnahDoneOn(_sunnahCheckIns, date, item);

  int sunnahDoneCountFor(DateTime date) =>
      sunnahDoneCountOn(_sunnahCheckIns, date);

  /// تسجيل سنة يوم [date] أو التراجع عنها.
  Future<void> setSunnahDone(DateTime date, SunnahItem item, bool done) =>
      _serialized(() => _setSunnahDone(date, item, done));

  Future<void> _setSunnahDone(DateTime date, SunnahItem item, bool done) async {
    await _repositories.sunnah.setDone(date, item, done);
    await loadSunnah();
  }

  /// تسجيل صلاة مؤدّاة الآن (أو في [at] عند تعديل يوم سابق).
}
