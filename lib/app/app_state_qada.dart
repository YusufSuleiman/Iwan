part of 'app_state.dart';

/// عمليات قضاء الفوائت في حالة التطبيق.
///
/// امتداد على [AppState] حتى تبقى الواجهة العامة واحدة، بينما
/// يعيش كل مجال في ملفه. لا حالة جديدة هنا؛ الحقول في الحالة.
extension AppStateQada on AppState {
  /// حركات القضاء، الأحدث أولًا.
  List<QadaMovement> get qadaMovements => _qadaMovements;

  /// أرصدة القضاء المشتقة من سجل الحركة.
  QadaBalances get qadaBalances => QadaBalances.fromMovements(_qadaMovements);

  /// هل صلاة يوم بعينه أُضيفت إلى القضاء تلقائيًا وما زالت
  /// قائمة (لم يُتراجع عنها لأنه صلّاها ونسي التسجيل)؟
  bool isAutoAddedToQada(DateTime date, PrayerId prayer) {
    final origin = dateKeyOf(date);
    final undoneSources = {
      for (final m in _qadaMovements)
        if (m.sourceKey != null && m.sourceKey!.contains(':undo:'))
          m.sourceKey!.split(':undo:').first,
    };
    return _qadaMovements.any(
      (m) =>
          m.isAutoAdd &&
          m.originDateKey == origin &&
          m.prayer == prayer &&
          !undoneSources.contains(m.sourceKey),
    );
  }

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

  /// مزامنة الإضافة التلقائية: كل صلاة خرج وقتها منذ حدّ
  /// التفعيل ولم تُسجَّل مؤدّاة تُضاف إلى القضاء بتاريخها
  /// الأصلي، مرة واحدة فقط. وإضافة قائمة لصلاة سُجّلت مؤدّاة
  /// بعدها (من إشعار في الخلفية مثلًا) يُتراجع عنها هنا.
  /// يعيد عدد ما أُضيف. بلا حدّ تفعيل أو مواقيت لا شيء يحدث،
  /// فلا تُضاف فوائت في الاختبارات المحقونة ولا قبل الإعداد.
  Future<int> syncAutoQada({DateTime? now}) async {
    final since = _autoQadaSince;
    if (since == null) return 0;
    final days = <DayPrayerTimes>[
      ...?_previousMonth?.days,
      ...?_month?.days,
      ...?_nextMonth?.days,
    ];
    if (days.isEmpty) return 0;
    final at = now ?? DateTime.now();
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
    for (final record in _records) {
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
      } catch (e, stack) {
        logAppError('تسوية إضافة تلقائية بعد التسجيل', e, stack);
      }
    }
    if (changed) await loadQada();
    final candidates = planAutoQada(
      days: days,
      records: _records,
      movements: _qadaMovements,
      now: at,
      since: since,
    );
    var added = 0;
    for (final candidate in candidates) {
      final movement = await _repositories.qada.addAutoMissed(
        prayer: candidate.prayer,
        originDateKey: candidate.originDateKey,
      );
      if (movement != null) added++;
    }
    if (added > 0) await loadQada();
    _armAutoQadaTimer(days, at);
    return added;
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
  Future<void> resolveAutoQadaAsPrayed(QadaMovement movement) async {
    final origin = movement.originDateKey;
    if (origin == null) return;
    final date = dateFromKey(origin);
    final scheduledAt = await _originScheduledAt(date, movement.prayer);
    await markPrayed(date, movement.prayer, scheduledAt, at: scheduledAt);
    await loadQada();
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
  Future<void> cancelAutoQadaFor(DateTime date, PrayerId prayer) async {
    try {
      final undone = await _repositories.qada.undoAutoMissed(
        prayer: prayer,
        originDateKey: dateKeyOf(date),
        note: 'سُجّلت الصلاة مؤدّاة فأُلغيت إضافتها التلقائية',
      );
      if (undone != null) await loadQada();
    } catch (e, stack) {
      logAppError('إلغاء إضافة تلقائية بعد التسجيل', e, stack);
    }
  }
}
