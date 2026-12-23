part of 'app_state.dart';

/// هامش ساعة صغير: علامة مزامنة بعد الآن بهذا القدر انحراف
/// ساعة عابر لا علامة مستقبلية من ساعة مقدَّمة ثم صُحّحت.
const _futureMarkerSlack = Duration(minutes: 5);

/// نافذة إعادة التخطيط عند علامة مستقبلية: لا نعرف لحظة
/// آخر مزامنة حقيقية، فنعيد تخطيط آخر ٣٥ يومًا. مفاتيح
/// المصدر والسجلات المؤدّاة تمنع الازدواج والظلم، والنافذة
/// محدودة حتى لا تُبعث إضافات حذفها المستخدم قديمًا ولا
/// تُجلب شهور سنوات لجلسة تصحيح ساعة واحدة.
const _futureMarkerReplanDays = 35;

/// سقف جلب شهور الغياب بالتوازي: متسلسلًا كان كل شهر
/// بمهلة شبكة كاملة يحجب التحديث والجدولة وبوابة
/// التحوّلات، وبلا سقف يغرق الشبكة والمنصة بطلبات غياب
/// سنوات دفعة واحدة. أربعة توازن بينهما.
const _catchUpFetchConcurrency = 4;

/// نتيجة إلغاء إضافة تلقائية عند تسجيل صلاتها مؤدّاة، حتى
/// تقول الواجهة ما حدث فعلًا لا نجاحًا مفترضًا.
enum AutoQadaUndoOutcome {
  /// أُلغيت الإضافة وخُصمت من المتبقي عليك.
  undone,

  /// لا إضافة قائمة: تُراجع عنها من قبل أو لم توجد، فلم
  /// يتغيّر المتبقي عليك بهذا التسجيل.
  nothingPending,

  /// المتبقي صفر (قُضيت من قبل غالبًا) فرفض المستودع الخصم
  /// حتى لا يصير سالبًا؛ التسجيل مؤدّاة تمّ والمتبقي كما هو.
  balanceZero,
}

/// عمليات قضاء الفوائت في حالة التطبيق.
///
/// امتداد على [AppState] حتى تبقى الواجهة العامة واحدة، بينما
/// يعيش كل مجال في ملفه. لا حالة جديدة هنا؛ الحقول في الحالة.
extension AppStateQada on AppState {
  /// حركات القضاء، الأحدث أولًا.
  List<QadaMovement> get qadaMovements => _qadaMovements;

  /// أرصدة القضاء المشتقة من سجل الحركة.
  QadaBalances get qadaBalances => QadaBalances.fromMovements(_qadaMovements);

  Future<void> loadQada() async {
    try {
      _qadaMovements = await _repositories.qada.movements();
      _failedLoads.remove('qada');
    } catch (e, stack) {
      logAppError('تحميل سجل القضاء', e, stack);
      _failedLoads.add('qada');
    }
    _notifyListeners();
  }

  Future<void> addQadaBalances(Map<PrayerId, int> amounts, {String? note}) =>
      _serialized(() => _addQadaBalances(amounts, note: note));

  Future<void> _addQadaBalances(
    Map<PrayerId, int> amounts, {
    String? note,
  }) async {
    await _repositories.qada.addBalances(amounts, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  /// خصم صلاة قضاء؛ يعيد الحركة للتراجع.
  /// يرمي [QadaBalanceException] إن كان الرصيد صفرًا.
  Future<QadaMovement> deductQada(PrayerId prayer) =>
      _serialized(() => _deductQada(prayer));

  Future<QadaMovement> _deductQada(PrayerId prayer) async {
    final movement = await _repositories.qada.deduct(prayer);
    await loadQada();
    await rescheduleReminders();
    return movement;
  }

  Future<void> adjustQada(PrayerId prayer, int delta, {String? note}) =>
      _serialized(() => _adjustQada(prayer, delta, note: note));

  Future<void> _adjustQada(PrayerId prayer, int delta, {String? note}) async {
    await _repositories.qada.adjust(prayer, delta, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  Future<void> deleteQadaMovement(int id) =>
      _serialized(() => _deleteQadaMovement(id));

  Future<void> _deleteQadaMovement(int id) async {
    await _repositories.qada.deleteMovement(id);
    await loadQada();
    await rescheduleReminders();
  }

  /// عدد فوائت فترة غياب أُضيفت وتنتظر رسالتها للمستخدم؛
  /// صفر إن لا رسالة معلّقة. الواجهة تعرضها مرة واحدة مجمّعة
  /// ثم تنادي [acknowledgeAutoQadaCatchUpNotice].
  int get pendingAutoQadaCatchUpNoticeCount => _autoQadaCatchUpNoticeCount;

  /// إقرار المستخدم برسالة فوائت فترة الغياب بعد عرضها:
  /// يُخصم العدد المعروض فقط، فما أُضيف أثناء عرضها يبقى
  /// لرسالة تالية ولا يضيع ولا يتكرر المعروض.
  Future<void> acknowledgeAutoQadaCatchUpNotice(int count) =>
      _serialized(() async {
        if (count <= 0 || _autoQadaCatchUpNoticeCount == 0) return;
        _autoQadaCatchUpNoticeCount = count >= _autoQadaCatchUpNoticeCount
            ? 0
            : _autoQadaCatchUpNoticeCount - count;
        final saved = await _preferences.saveAutoQadaCatchUpNoticeCount(
          _autoQadaCatchUpNoticeCount,
        );
        // فشل الحفظ لا يبتلع الإقرار: يُعاد حفظه في المزامنة
        // التالية، ولا تتقدم علامة المزامنة ما دام معلّقًا.
        // وإن أُغلق التطبيق قبل إعادة الحفظ عادت الرسالة عند
        // الفتح؛ تكرار أهون من ضياع، والكتابة الدائمة هي
        // التي فشلت أصلًا فلا سبيل لضمان غير ذلك.
        _pendingNoticeCountPersist = saved ? null : _autoQadaCatchUpNoticeCount;
        _notifyListeners();
      });

  /// إعادة حفظ ما فشل من رسالة فوائت أو مسح مؤجّلها، في
  /// بداية كل مزامنة. نجاحه يحرّر تقدّم علامة المزامنة.
  Future<void> _retryPendingNoticePersistence() async {
    final pending = _pendingNoticeCountPersist;
    if (pending != null &&
        await _preferences.saveAutoQadaCatchUpNoticeCount(pending)) {
      _pendingNoticeCountPersist = null;
    }
    if (_deferredClearPending &&
        _autoQadaCatchUpDeferredCount == 0 &&
        await _preferences.saveAutoQadaCatchUpDeferred(count: 0, since: null)) {
      _deferredClearPending = false;
    }
  }

  /// مزامنة الإضافة التلقائية: كل صلاة خرج وقتها منذ حدّ
  /// التفعيل ولم تُسجَّل مؤدّاة تُضاف إلى القضاء بتاريخها
  /// الأصلي، مرة واحدة فقط. وإضافة قائمة لصلاة سُجّلت مؤدّاة
  /// بعدها (من إشعار في الخلفية مثلًا) يُتراجع عنها هنا.
  /// يعيد عدد ما أُضيف. بلا حدّ تفعيل لا شيء يحدث، فلا
  /// تُضاف فوائت في الاختبارات المحقونة ولا قبل الإعداد.
  ///
  /// الغياب الطويل: آخر مزامنة ناجحة محفوظة، وعند العودة
  /// تُجلب مواقيت كل الشهور من شهرها إلى الشهر الحالي بلا
  /// سقف، مع سجلات تلك الفترة كلها حتى لا تُضاف صلاة
  /// مسجّلة مؤدّاة قديمًا خارج نافذة السجلات المحمّلة.
  /// فشل جلب شهر أو نقصه لا يقدّم علامة آخر مزامنة فوق
  /// أول يوم ناقص فعليًا: تقف عنده لا عند بداية شهره،
  /// فشهر ناقص هو شهر العلامة لا يجمّدها ولا رسالة الغياب
  /// للأبد، ويُعاد جلب الناقص في المزامنة التالية دون
  /// ازدواج بفضل مفاتيح المصدر. ورسالة الغياب لا تُؤجَّل
  /// إلا مرة واحدة لفشل جلب عابر؛ فإن بقي النقص في
  /// المزامنة التالية ظهرت بما أُضيف فعلًا.
  /// وحدّ التفعيل محترم دائمًا: صلوات يوم الإعداد قبل
  /// لحظته لا تُضاف، كما قرر يوسف.
  ///
  /// مستخدم قائم من نسخة بلا علامة مزامنة: لا نعرف غيابه
  /// الماضي بثقة، فتبقى المزامنة الأولى على نافذة الشهر
  /// السابق والحالي كما كانت وتُنشئ العلامة؛ الغياب بعدها
  /// يُغطى كاملًا مهما طال.
  Future<int> syncAutoQada({DateTime? now}) =>
      // بوابة التحوّلات الواحدة: مزامنة عودة طويلة لا
      // تتداخل مع استيراد أو تسجيل أو مزامنة مؤقّت.
      _serialized(() => _syncAutoQadaOnce(now: now));

  Future<int> _syncAutoQadaOnce({DateTime? now}) async {
    final since = _autoQadaSince;
    if (since == null) return 0;
    await _retryPendingNoticePersistence();
    // نقطة التخطيط لا تتجاوز الآن الحقيقي إلا بهامش ساعة
    // صغير: مزامنة طُلبت قبل استيراد أو تصحيح ساعة وانتظرت
    // دورها لا تدفع العلامة إلى مستقبلها المفترض فوق
    // البيانات المستوردة أو الساعة المصححة.
    final realNow = DateTime.now();
    var at = now ?? realNow;
    if (at.isAfter(realNow.add(_futureMarkerSlack))) at = realNow;
    final previousLastSync = _autoQadaLastSyncAt;
    final previousMonthStart = DateTime(at.year, at.month - 1, 1);
    // حدّ التفعيل نفسه في المستقبل يعني إعدادًا بساعة
    // مقدَّمة؛ لحظته المسجلة حدّ لا نتجاوزه رجوعًا حتى لا
    // تُضاف فوائت قبل الإعداد، فلا إعادة تخطيط عندها.
    final markerInFuture =
        previousLastSync != null &&
        previousLastSync.isAfter(at.add(_futureMarkerSlack)) &&
        !since.isAfter(at);

    // نقطة بدء هذه المزامنة وحدّ التخطيط وشهر أول جلب لازم.
    // شهر ما قبل نقطة البدء بيوم لازم لعشاء آخر يوم فيه،
    // فوقتها يخرج بفجر اليوم التالي عبر حدّ الشهر.
    DateTime plannerSince;
    final DateTime noticeAnchor;
    final Duration noticeGap;
    DateTime firstRequiredMonth;
    if (previousLastSync == null && since.isBefore(previousMonthStart)) {
      // نسخة قديمة بلا علامة: النافذة السابقة نفسها فقط.
      plannerSince = since;
      noticeAnchor = previousMonthStart;
      noticeGap = Duration.zero;
      firstRequiredMonth = previousMonthStart;
    } else {
      var anchor = previousLastSync != null && previousLastSync.isAfter(since)
          ? previousLastSync
          : since;
      if (markerInFuture) {
        // علامة في المستقبل: ساعة قُدّمت ثم صُحّحت. تركها
        // يوقف القضاء التلقائي حتى يلحقها الزمن، فلا تُضاف
        // فوائت أمس. العلامة غير موثوقة، فنعيد تخطيط نافذة
        // محدودة قبل الآن (انظر _futureMarkerReplanDays)
        // وتُستبدل العلامة بنتيجة هذه المزامنة ولو رجعت.
        final replanStart = DateTime(
          at.year,
          at.month,
          at.day - (_futureMarkerReplanDays - 1),
        );
        anchor = replanStart.isAfter(since) ? replanStart : since;
      }
      plannerSince = anchor;
      noticeAnchor = anchor;
      noticeGap = at.isAfter(anchor) ? at.difference(anchor) : Duration.zero;
      final dayBeforeAnchor = DateTime(
        anchor.year,
        anchor.month,
        anchor.day - 1,
      );
      firstRequiredMonth = DateTime(
        dayBeforeAnchor.year,
        dayBeforeAnchor.month,
        1,
      );
    }

    // إعادة مسح بعد تغيير إعداد مؤثر في المواقيت: نهاية
    // نافذة قُدّمت إلى قبل آخر مزامنة لا يراها التخطيط منذ
    // آخر مزامنة أبدًا، فتُمسح الشهرين السابق والحالي منذ
    // حدّ التفعيل (لا قبله أبدًا) ومفاتيح المصدر تمنع
    // الازدواج. مرساة رسالة الغياب تبقى آخر مزامنة، فإضافة
    // قديمة اكتُشفت بالمسح لا تُحسب فوائت غياب.
    final settingsRescan = _autoQadaSettingsRescanPending;
    if (settingsRescan) {
      plannerSince = since;
      if (previousMonthStart.isBefore(firstRequiredMonth)) {
        firstRequiredMonth = previousMonthStart;
      }
    }

    final currentMonthStart = DateTime(at.year, at.month, 1);
    final requiredMonths = <DateTime>[];
    for (
      var month = firstRequiredMonth;
      !month.isAfter(currentMonthStart);
      month = DateTime(month.year, month.month + 1, 1)
    ) {
      requiredMonths.add(month);
    }

    String monthKey(DateTime month) => '${month.year}-${month.month}';
    final loadedByMonth = <String, PrayerMonthResult>{};
    for (final result in [
      ..._scheduleCache.historyMonths,
      ?_previousMonth,
      ?_month,
      ?_nextMonth,
    ]) {
      if (result.days.isNotEmpty) {
        loadedByMonth[monthKey(result.days.first.date)] = result;
      }
    }

    final daysByKey = <String, DayPrayerTimes>{};
    void includeDays(Iterable<DayPrayerTimes> days) {
      for (final day in days) {
        if (_hasAllPrayerTimes(day)) daysByKey[dateKeyOf(day.date)] = day;
      }
    }

    // الأشهر المحمّلة للواجهة كما كانت: السابق لعشاء أمس،
    // والحالي، والتالي لمؤقّت خروج الوقت وفجر الغد.
    includeDays([
      ...?_previousMonth?.days,
      ...?_month?.days,
      ...?_nextMonth?.days,
    ]);

    // جلب شهور الغياب كلها بلا سقف عددي، لكن بالتوازي
    // المحدود: متسلسلًا كان غياب سنة بمهلة شبكة لكل شهر
    // يحجب التحديث والجدولة دقائق. فشل شهر لا يوقف بقية
    // الشهور، لكنه يوقف تقدّم علامة المزامنة عند أول يوم
    // ناقص فعليًا (يُحسب بعد الجلب من الأيام المتوفرة).
    final toFetch = <DateTime>[];
    for (final month in requiredMonths) {
      final loaded = loadedByMonth[monthKey(month)];
      if (loaded != null) {
        includeDays(loaded.days);
        if (_isCompletePrayerMonth(loaded.days, month)) continue;
      }
      toFetch.add(month);
    }
    var fetchThrew = false;
    final fetchedMonths = <PrayerMonthResult>[];
    var nextFetchIndex = 0;
    Future<void> fetchWorker() async {
      while (nextFetchIndex < toFetch.length) {
        final month = toFetch[nextFetchIndex++];
        try {
          fetchedMonths.add(
            await _repository.month(month.year, month.month, _settings),
          );
        } catch (e, stack) {
          logAppError('جلب شهر لمزامنة القضاء التلقائي', e, stack);
          fetchThrew = true;
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < _catchUpFetchConcurrency && i < toFetch.length; i++)
        fetchWorker(),
    ]);
    for (final fetched in fetchedMonths) {
      includeDays(fetched.days);
    }

    // أول يوم ناقص يحجب تقدّم العلامة: يوم مضى (أو اليوم)
    // بلا مواقيت كاملة، ونوافذ صلواته لم تنتهِ كلها قبل
    // نقطة البدء. يوم ناقص قبل نقطة البدء عولج في مزامنة
    // سابقة فلا يجمّد العلامة، ويوم قادم ناقص لا يحجب ما
    // قبله. العلامة تتقدم إلى بداية هذا اليوم لا بداية
    // شهره، فلا يجمّد شهر ناقص هو شهر العلامة كل شيء.
    DateTime? firstBlockingMissingDay;
    for (final month in requiredMonths) {
      final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
      for (var day = 1; day <= daysInMonth; day++) {
        final date = DateTime(month.year, month.month, day);
        if (date.isAfter(at)) break;
        if (daysByKey.containsKey(dateKeyOf(date))) continue;
        final dayEnd = DateTime(date.year, date.month, date.day + 1);
        if (!dayEnd.isAfter(noticeAnchor)) continue;
        firstBlockingMissingDay = date;
        break;
      }
      if (firstBlockingMissingDay != null) break;
    }
    final candidateWatermark =
        firstBlockingMissingDay == null || firstBlockingMissingDay.isAfter(at)
        ? at
        : firstBlockingMissingDay;

    final days = daysByKey.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (days.isEmpty) return 0;

    // سجلات فترة الغياب كلها إن تجاوزت نافذة السجلات
    // المحمّلة، حتى لا تُضاف صلاة مؤدّاة مسجّلة قديمًا.
    // فشل قراءتها يوقف المزامنة دون تقدّم العلامة، فالإضافة
    // بلا سجلات قد تظلم صلاة صُلّيت فعلًا.
    var records = _records;
    if (firstRequiredMonth.isBefore(recordsWindowStart(at))) {
      try {
        final fetchedRecords = await _repositories.records.recordsBetween(
          dateKeyOf(firstRequiredMonth),
          dateKeyOf(at),
        );
        final byKey = <String, PrayerRecord>{
          for (final record in _records)
            '${record.dateKey}/${record.prayer.name}': record,
          for (final record in fetchedRecords)
            '${record.dateKey}/${record.prayer.name}': record,
        };
        records = byKey.values.toList();
      } catch (e, stack) {
        logAppError('قراءة سجلات فترة الغياب لمزامنة القضاء', e, stack);
        _armAutoQadaTimer(days, at);
        return 0;
      }
      // حركات القضاء محدّثة أيضًا قبل تخطيط فترة طويلة.
      await loadQada();
    }

    var changed = false;
    // تسوية: سُجّلت مؤدّاة بعد إضافتها التلقائية. لا نفحص إلا
    // إضافات قائمة فعلًا حتى لا تستعلم المزامنة عن كل سجل.
    final undoneSources = {
      for (final m in _qadaMovements)
        if (m.sourceKey != null && m.sourceKey!.contains(':undo:'))
          m.sourceKey!.split(':undo:').first,
    };
    final pendingAuto = {
      for (final m in _qadaMovements)
        if (m.isAutoAdd &&
            m.originDateKey != null &&
            !undoneSources.contains(m.sourceKey))
          '${m.originDateKey}/${m.prayer.name}',
    };
    for (final record in records) {
      if (!record.prayed ||
          !pendingAuto.contains('${record.dateKey}/${record.prayer.name}')) {
        continue;
      }
      try {
        final undone = await _repositories.qada.undoAutoMissed(
          prayer: record.prayer,
          originDateKey: record.dateKey,
          note: 'سُجّلت الصلاة مؤدّاة فأُلغيت إضافتها التلقائية',
        );
        if (undone != null) changed = true;
      } on QadaBalanceException {
        // قُضيت قبل تسجيلها مؤدّاة والمتبقي صفر: لا خصم ممكن
        // ولا خطأ؛ تبقى الإضافة في السجل شاهدة على ما حدث.
      } catch (e, stack) {
        logAppError('تسوية إضافة تلقائية بعد التسجيل', e, stack);
      }
    }
    if (changed) await loadQada();

    final candidates = planAutoQada(
      days: days,
      records: records,
      movements: _qadaMovements,
      now: at,
      since: plannerSince,
    );
    var addedMovements = const <QadaMovement>[];
    var batchFailed = false;
    try {
      addedMovements = await _repositories.qada.addAutoMissedBatch(candidates);
    } catch (e, stack) {
      // الدفعة ذرّية: فشلها يعني لا إضافة، والعلامة لا
      // تتقدم فتُعاد المحاولة كاملة في المزامنة التالية.
      logAppError('إضافة فوائت فترة الغياب إلى القضاء', e, stack);
      batchFailed = true;
    }
    final added = addedMovements.length;
    if (added > 0) await loadQada();

    // رسالة واحدة مجمّعة بعدد ما أُضيف من فترة الغياب،
    // بالعتبة الموثقة في auto_qada_planner.dart.
    //
    // التأجيل مرة واحدة فقط: فشل جلب شهر عابر يؤجّل الرسالة
    // للمزامنة التالية حتى تظهر مرة واحدة بالعدد الكلي،
    // فإن بقي النقص بعدها ظهرت بما أُضيف فعلًا بدل أن
    // تُحبس للأبد خلف شهر ناقص دائمًا. وشهر ناقص بلا فشل
    // جلب (أيام مفقودة من المصدر) والعلامة تتقدم إلى أول
    // يوم ناقص: ما عدا ذلك اليوم معروف، فتظهر الرسالة
    // الآن، وما يُضاف لاحقًا من اليوم الناقص وحده رسالة
    // أخرى إن بلغ العتبة.
    //
    // ترتيب الحفظ صارم: المؤجّل أولًا نسخة دائمة للعدد،
    // ثم الرسالة، ثم مسح المؤجّل، ثم العلامة أخيرًا. فشل
    // أي حفظ يمنع تقدّم العلامة ويبقي ما حُفظ قبله صالحًا
    // لإعادة الفتح: مؤجّل محفوظ يبعث الرسالة عند الفتح إن
    // فشل حفظها، ورسالة محفوظة لا تتكرر إن فشل مسح
    // مؤجّلها لأن المسح يُعاد قبل أي تقدّم. ابتلاع فشل
    // الحفظ مع تقدّم العلامة كان يضيع الرسالة نهائيًا.
    final candidateByKey = {
      for (final candidate in candidates)
        '${candidate.originDateKey}/${candidate.prayer.name}': candidate,
    };
    final noticeAdded = addedMovements.where((movement) {
      final candidate =
          candidateByKey['${movement.originDateKey}/${movement.prayer.name}'];
      return candidate != null && candidate.windowEnd.isAfter(noticeAnchor);
    }).length;
    final incomplete = firstBlockingMissingDay != null;
    var persistenceOk = true;
    if (!batchFailed) {
      var totalNoticeAdded = _autoQadaCatchUpDeferredCount + noticeAdded;
      final deferredSince = _autoQadaCatchUpDeferredSince;
      final totalGap =
          _autoQadaCatchUpDeferredCount > 0 &&
              deferredSince != null &&
              at.isAfter(deferredSince)
          ? at.difference(deferredSince)
          : noticeGap;
      // إعادة بناء عدد ضاعت رسالته ومؤجّله معًا بفشل حفظين
      // وإغلاق: مزامنة مكتملة بعد غياب طويل بلا إضافات
      // جديدة ولا مؤجّل ولا رسالة معلّقة، لكن في السجل
      // إضافات تلقائية أصلها بعد نقطة البدء. تلك أُضيفت في
      // مزامنة سابقة لم تتقدم علامتها لفشل الحفظ، فعددها
      // هو الرسالة الضائعة. لا تُستعمل إلا عند صفر الكل،
      // حتى لا تُحسب إضافات أُخبر بها من قبل مرة أخرى.
      if (!incomplete &&
          totalNoticeAdded == 0 &&
          totalGap >= autoQadaCatchUpNoticeMinGap &&
          _autoQadaCatchUpNoticeCount == 0 &&
          _pendingNoticeCountPersist == null) {
        totalNoticeAdded = _qadaMovements
            .where(
              (movement) =>
                  movement.isAutoAdd &&
                  movement.originDateKey != null &&
                  movement.originDateKey!.compareTo(dateKeyOf(noticeAnchor)) >
                      0,
            )
            .length;
      }
      final showNoticeNow =
          !incomplete ||
          _autoQadaCatchUpDeferredCount > 0 ||
          (!fetchThrew && candidateWatermark.isAfter(noticeAnchor));
      if (!showNoticeNow) {
        if (noticeAdded > 0) {
          if (_autoQadaCatchUpDeferredCount == 0) {
            _autoQadaCatchUpDeferredSince = noticeAnchor;
          }
          _autoQadaCatchUpDeferredCount += noticeAdded;
          final saved = await _preferences.saveAutoQadaCatchUpDeferred(
            count: _autoQadaCatchUpDeferredCount,
            since: _autoQadaCatchUpDeferredSince,
          );
          if (saved) {
            _deferredClearPending = false;
          } else {
            persistenceOk = false;
          }
        }
      } else if (!at.isBefore(noticeAnchor)) {
        if (shouldNotifyAutoQadaCatchUp(
          added: totalNoticeAdded,
          gap: totalGap,
        )) {
          // المؤجّل بالعدد الكلي أولًا: إن فشل حفظ الرسالة
          // بعده بعثه عند إعادة الفتح بالعدد نفسه.
          var deferredSaved = true;
          if (totalNoticeAdded > _autoQadaCatchUpDeferredCount) {
            deferredSaved = await _preferences.saveAutoQadaCatchUpDeferred(
              count: totalNoticeAdded,
              since: deferredSince ?? noticeAnchor,
            );
            // مؤجّل محفوظ الآن نسخة احتياطية: يُمسح بعد
            // نجاح حفظ الرسالة، ويبقى إن فشل ليبعثها عند
            // إعادة الفتح. تركه بعد النجاح يكرر الرسالة.
            if (deferredSaved) _deferredClearPending = true;
          }
          _autoQadaCatchUpNoticeCount += totalNoticeAdded;
          final noticeSaved = await _preferences.saveAutoQadaCatchUpNoticeCount(
            _autoQadaCatchUpNoticeCount,
          );
          _pendingNoticeCountPersist = noticeSaved
              ? null
              : _autoQadaCatchUpNoticeCount;
          _notifyListeners();
          if (!deferredSaved || !noticeSaved) {
            // مسح المؤجّل الآن يضيع النسخة الدائمة الوحيدة
            // للعدد إن فشل حفظ الرسالة، فالمسح مؤجل لنجاحه.
            persistenceOk = false;
          }
        }
        if (_autoQadaCatchUpDeferredCount != 0 || _deferredClearPending) {
          _autoQadaCatchUpDeferredCount = 0;
          _autoQadaCatchUpDeferredSince = null;
          if (persistenceOk) {
            final cleared = await _preferences.saveAutoQadaCatchUpDeferred(
              count: 0,
              since: null,
            );
            if (cleared) {
              _deferredClearPending = false;
            } else {
              persistenceOk = false;
              _deferredClearPending = true;
            }
          }
        }
      }
    }

    // تقدّم العلامة أخيرًا وبعد حفظ متحقق لكل ما قبلها:
    // إلى الآن إن اكتملت الأيام، أو إلى بداية أول يوم
    // ناقص فعليًا، ولا تراجع إلا استبدال علامة مستقبلية
    // غير موثوقة. فشل حفظها يبقي القديمة في الذاكرة
    // والقرص معًا فتُعاد المحاولة، والإضافات لا تتكرر
    // بمفاتيح مصدرها.
    if (!batchFailed &&
        persistenceOk &&
        !_deferredClearPending &&
        _pendingNoticeCountPersist == null) {
      final shouldAdvance =
          previousLastSync == null ||
          candidateWatermark.isAfter(previousLastSync) ||
          markerInFuture;
      if (shouldAdvance &&
          await _preferences.saveAutoQadaLastSyncAt(candidateWatermark)) {
        _autoQadaLastSyncAt = candidateWatermark;
      }
      // إعادة المسح اكتملت بشهورها كلها؛ فشل شهر يبقيها
      // للمزامنة التالية.
      if (settingsRescan && !fetchThrew && firstBlockingMissingDay == null) {
        _autoQadaSettingsRescanPending = false;
      }
    }
    _armAutoQadaTimer(days, at);
    return added;
  }

  bool _hasAllPrayerTimes(DayPrayerTimes day) =>
      PrayerId.values.every(day.times.containsKey);

  /// شهر مواقيت كامل: كل أيامه موجودة وبمواقيتها كلها.
  /// الناقص لا يُعدّ مزامنة ناجحة لشهره ولو أُضيف منه ما توفر.
  bool _isCompletePrayerMonth(List<DayPrayerTimes> days, DateTime month) {
    final present = {
      for (final day in days)
        if (day.date.year == month.year &&
            day.date.month == month.month &&
            _hasAllPrayerTimes(day))
          day.date.day,
    };
    return present.length == DateTime(month.year, month.month + 1, 0).day;
  }

  /// مؤقّت لأقرب خروج وقت أثناء بقاء التطبيق مفتوحًا، فتُضاف
  /// الفائتة في لحظتها لا عند إعادة الفتح فقط.
  void _armAutoQadaTimer(List<DayPrayerTimes> days, DateTime now) {
    _autoQadaTimer?.cancel();
    final nextEnd = nextPrayerWindowEnd(days, now);
    if (nextEnd == null) return;
    _autoQadaTimer = Timer(
      nextEnd.difference(now) + const Duration(seconds: 1),
      () {
        // المؤقّت يولد داخل منطقة تحوّل المزامنة التي
        // ضبطته فيرث إذن دخولها؛ التشغيل من المنطقة الجذر
        // يجعله يمرّ ببوابة التحوّلات فعلًا، فلا تتقاطع
        // مزامنته مع استيراد جارٍ.
        Zone.root.run(
          () => _serialized(() async {
            await loadRecords();
            final added = await syncAutoQada();
            if (added > 0) await rescheduleReminders();
          }),
        );
      },
    );
  }

  /// وقت أذان صلاة الإضافة التلقائية في تاريخها الأصلي:
  /// من سجل قائم، أو مواقيت اليوم المحمّلة، أو جلب شهره،
  /// واحتياطًا منتصف نهارها إن تعذّر كل ذلك.
  Future<DateTime> _originScheduledAt(DateTime date, PrayerId prayer) async {
    final existing = recordFor(date, prayer);
    if (existing != null) return existing.scheduledAt;
    final loaded = dayFor(date);
    if (loaded != null) return loaded[prayer];
    final fetched = await timesForDate(date);
    if (fetched != null) return fetched[prayer];
    return DateTime(date.year, date.month, date.day, 12);
  }

  /// التراجع عن إضافة تلقائية لأنه صلّاها ونسي التسجيل:
  /// تُسجَّل مؤدّاة في تاريخها الأصلي عبر مسار السجلات نفسه،
  /// فيلغي تسجيلُها الإضافةَ التلقائية مرة واحدة فقط، وتظهر
  /// مؤدّاة في اليوم والتقويم والإحصائيات. وقت الأداء وقت
  /// أذانها كما في تحرير يوم سابق، فلا تُصنَّف فائتة لمجرد
  /// تأخر التسجيل عن وقتها.
  Future<AutoQadaUndoOutcome> resolveAutoQadaAsPrayed(QadaMovement movement) =>
      _serialized(() => _resolveAutoQadaAsPrayed(movement));

  Future<AutoQadaUndoOutcome> _resolveAutoQadaAsPrayed(
    QadaMovement movement,
  ) async {
    final origin = movement.originDateKey;
    if (origin == null) return AutoQadaUndoOutcome.nothingPending;
    final date = dateFromKey(origin);
    final scheduledAt = await _originScheduledAt(date, movement.prayer);
    final outcome = await markPrayed(
      date,
      movement.prayer,
      scheduledAt,
      at: scheduledAt,
    );
    await loadQada();
    return outcome;
  }

  /// ضمان إضافة فائتة بعينها بعد فعل صريح (تسجيلها غير مؤدّاة
  /// أو إلغاء تسجيلها بعد خروج وقتها)، ولو قبل حدّ التفعيل في
  /// التسجيل الصريح. [explicit] يعيد الإضافة بعد تراجع سابق.
  Future<void> ensureAutoQadaFor(
    DateTime date,
    PrayerId prayer, {
    required bool explicit,
    bool respectSince = false,
  }) async {
    if (!explicit && _autoQadaSince == null) return;
    final day = dayFor(date);
    final windowEnd = day == null
        ? null
        : prayerWindowEnd(
            day,
            // الغد تقويميًا: ٢٤ ساعة في يوم الرجوع الشتوي
            // (٢٥ ساعة) تبقى في التاريخ نفسه.
            dayFor(addCalendarDays(date, 1)),
            prayer,
          );
    final now = DateTime.now();
    final expired = windowEnd != null
        ? !windowEnd.isAfter(now)
        : dateKeyOf(date).compareTo(dateKeyOf(now)) < 0;
    if (!expired) return;
    if ((!explicit || respectSince) &&
        _autoQadaSince != null &&
        ((windowEnd != null && !windowEnd.isAfter(_autoQadaSince!)) ||
            (windowEnd == null &&
                dateKeyOf(date).compareTo(dateKeyOf(_autoQadaSince!)) < 0))) {
      return;
    }
    final movement = await _repositories.qada.addAutoMissed(
      prayer: prayer,
      originDateKey: dateKeyOf(date),
      explicit: explicit,
    );
    if (movement != null) await loadQada();
  }

  /// إلغاء إضافة تلقائية عند تسجيل صلاتها مؤدّاة.
  ///
  /// يعيد ما حدث فعلًا: أُلغيت، أو لا قائمة أصلًا، أو المتبقي
  /// صفر فلا خصم. ابتلاع الرفض هنا دون إخبار المستدعي كان
  /// يجعل رسالة النجاح تدّعي إلغاءً لم يقع بعد قضاء الصلاة.
  Future<AutoQadaUndoOutcome> cancelAutoQadaFor(
    DateTime date,
    PrayerId prayer,
  ) async {
    try {
      final undone = await _repositories.qada.undoAutoMissed(
        prayer: prayer,
        originDateKey: dateKeyOf(date),
        note: 'سُجّلت الصلاة مؤدّاة فأُلغيت إضافتها التلقائية',
      );
      if (undone == null) return AutoQadaUndoOutcome.nothingPending;
      await loadQada();
      return AutoQadaUndoOutcome.undone;
    } on QadaBalanceException {
      // الحارس الوحيد في undoAutoMissed بعد وجود إضافة قائمة
      // هو المتبقي الصفري؛ لا خطأ برمجي يُبتلع هنا.
      return AutoQadaUndoOutcome.balanceZero;
    } catch (e, stack) {
      logAppError('إلغاء إضافة تلقائية بعد التسجيل', e, stack);
      return AutoQadaUndoOutcome.nothingPending;
    }
  }
}
