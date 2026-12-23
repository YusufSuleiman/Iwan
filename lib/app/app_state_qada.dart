part of 'app_state.dart';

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
    } catch (_) {
      _qadaMovements = const [];
    }
    _notifyListeners();
  }

  Future<void> addQadaBalances(
    Map<PrayerId, int> amounts, {
    String? note,
  }) async {
    await _repositories.qada.addBalances(amounts, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  /// خصم صلاة قضاء؛ يعيد الحركة للتراجع.
  /// يرمي [QadaBalanceException] إن كان الرصيد صفرًا.
  Future<QadaMovement> deductQada(PrayerId prayer) async {
    final movement = await _repositories.qada.deduct(prayer);
    await loadQada();
    await rescheduleReminders();
    return movement;
  }

  Future<void> adjustQada(PrayerId prayer, int delta, {String? note}) async {
    await _repositories.qada.adjust(prayer, delta, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  Future<void> deleteQadaMovement(int id) async {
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
  Future<void> acknowledgeAutoQadaCatchUpNotice(int count) async {
    if (count <= 0 || _autoQadaCatchUpNoticeCount == 0) return;
    _autoQadaCatchUpNoticeCount = count >= _autoQadaCatchUpNoticeCount
        ? 0
        : _autoQadaCatchUpNoticeCount - count;
    await _preferences.saveAutoQadaCatchUpNoticeCount(
      _autoQadaCatchUpNoticeCount,
    );
    _notifyListeners();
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
  /// فشل جلب شهر أو نقصه لا يقدّم علامة آخر مزامنة فوقه:
  /// تقف عند بداية أول شهر فاشل، فتُعاد محاولته وما بعده
  /// في المزامنة التالية دون ازدواج بفضل مفاتيح المصدر.
  /// وحدّ التفعيل محترم دائمًا: صلوات يوم الإعداد قبل
  /// لحظته لا تُضاف، كما قرر يوسف.
  ///
  /// مستخدم قائم من نسخة بلا علامة مزامنة: لا نعرف غيابه
  /// الماضي بثقة، فتبقى المزامنة الأولى على نافذة الشهر
  /// السابق والحالي كما كانت وتُنشئ العلامة؛ الغياب بعدها
  /// يُغطى كاملًا مهما طال.
  Future<int> syncAutoQada({DateTime? now}) {
    // تسلسل المزامنات: عودة بعد غياب قد تجلب شهورًا كثيرة،
    // فلا تتداخل مع مزامنة مؤقّت أو عودة للمقدمة أثناءها.
    final result = _autoQadaSyncQueue.then((_) => _syncAutoQadaOnce(now: now));
    _autoQadaSyncQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  Future<int> _syncAutoQadaOnce({DateTime? now}) async {
    final since = _autoQadaSince;
    if (since == null) return 0;
    final at = now ?? DateTime.now();
    final previousLastSync = _autoQadaLastSyncAt;
    final previousMonthStart = DateTime(at.year, at.month - 1, 1);

    // نقطة بدء هذه المزامنة وحدّ التخطيط وشهر أول جلب لازم.
    // شهر ما قبل نقطة البدء بيوم لازم لعشاء آخر يوم فيه،
    // فوقتها يخرج بفجر اليوم التالي عبر حدّ الشهر.
    final DateTime plannerSince;
    final DateTime noticeAnchor;
    final Duration noticeGap;
    final DateTime firstRequiredMonth;
    if (previousLastSync == null && since.isBefore(previousMonthStart)) {
      // نسخة قديمة بلا علامة: النافذة السابقة نفسها فقط.
      plannerSince = since;
      noticeAnchor = previousMonthStart;
      noticeGap = Duration.zero;
      firstRequiredMonth = previousMonthStart;
    } else {
      final anchor = previousLastSync != null && previousLastSync.isAfter(since)
          ? previousLastSync
          : since;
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

    // جلب شهور الغياب كلها بلا سقف، بالترتيب. فشل شهر لا
    // يوقف بقية الشهور، لكنه يوقف تقدّم علامة المزامنة عنده.
    DateTime? firstFailedMonth;
    for (final month in requiredMonths) {
      final loaded = loadedByMonth[monthKey(month)];
      if (loaded != null) {
        includeDays(loaded.days);
        if (_isCompletePrayerMonth(loaded.days, month)) continue;
      }
      try {
        final fetched = await _repository.month(
          month.year,
          month.month,
          _settings,
        );
        includeDays(fetched.days);
        if (!_isCompletePrayerMonth(fetched.days, month)) {
          firstFailedMonth ??= month;
        }
      } catch (e, stack) {
        logAppError('جلب شهر لمزامنة القضاء التلقائي', e, stack);
        firstFailedMonth ??= month;
      }
    }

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
    // بالعتبة الموثقة في auto_qada_planner.dart. إن لم
    // تكتمل المزامنة لفشل شهر، تُحفظ إضافاتها مؤجلة حتى
    // تكتمل فتظهر الرسالة مرة واحدة بالعدد الكلي، لا
    // رسالة جزئية ثم أخرى. وتُحفظ الرسالة قبل تقدّم
    // العلامة حتى لا تضيع بينهما.
    final candidateByKey = {
      for (final candidate in candidates)
        '${candidate.originDateKey}/${candidate.prayer.name}': candidate,
    };
    final noticeAdded = addedMovements.where((movement) {
      final candidate =
          candidateByKey['${movement.originDateKey}/${movement.prayer.name}'];
      return candidate != null && candidate.windowEnd.isAfter(noticeAnchor);
    }).length;
    if (!batchFailed && firstFailedMonth != null) {
      if (noticeAdded > 0) {
        if (_autoQadaCatchUpDeferredCount == 0) {
          _autoQadaCatchUpDeferredSince = noticeAnchor;
        }
        _autoQadaCatchUpDeferredCount += noticeAdded;
        await _preferences.saveAutoQadaCatchUpDeferred(
          count: _autoQadaCatchUpDeferredCount,
          since: _autoQadaCatchUpDeferredSince,
        );
      }
    } else if (!batchFailed && !at.isBefore(noticeAnchor)) {
      final totalNoticeAdded = _autoQadaCatchUpDeferredCount + noticeAdded;
      final deferredSince = _autoQadaCatchUpDeferredSince;
      final totalGap =
          _autoQadaCatchUpDeferredCount > 0 &&
              deferredSince != null &&
              at.isAfter(deferredSince)
          ? at.difference(deferredSince)
          : noticeGap;
      if (shouldNotifyAutoQadaCatchUp(added: totalNoticeAdded, gap: totalGap)) {
        _autoQadaCatchUpNoticeCount += totalNoticeAdded;
        await _preferences.saveAutoQadaCatchUpNoticeCount(
          _autoQadaCatchUpNoticeCount,
        );
        _notifyListeners();
      }
      if (_autoQadaCatchUpDeferredCount != 0) {
        _autoQadaCatchUpDeferredCount = 0;
        _autoQadaCatchUpDeferredSince = null;
        await _preferences.saveAutoQadaCatchUpDeferred(count: 0, since: null);
      }
    }

    // تقدّم العلامة: إلى الآن إن نجحت الشهور كلها، أو إلى
    // بداية أول شهر فاشل إن فشل شهر، ولا تراجع أبدًا.
    if (!batchFailed) {
      final candidateWatermark = firstFailedMonth ?? at;
      if (previousLastSync == null ||
          candidateWatermark.isAfter(previousLastSync)) {
        _autoQadaLastSyncAt = candidateWatermark;
        await _preferences.saveAutoQadaLastSyncAt(candidateWatermark);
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
      () async {
        await loadRecords();
        final added = await syncAutoQada();
        if (added > 0) await rescheduleReminders();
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
  Future<AutoQadaUndoOutcome> resolveAutoQadaAsPrayed(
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
            dayFor(date.add(const Duration(days: 1))),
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
