part of 'app_state.dart';

/// بداية نافذة السجلات المحمّلة: الأبكر من بداية الشهر
/// السابق وبداية آخر ٦٠ يومًا، بحساب تقويمي لا بطرح مدة
/// (طرح مدة من منتصف الليل يعبر التوقيت الصيفي فينقص يومًا).
/// بداية الشهر السابق تغطي نافذة مزامنة القضاء التلقائي
/// (الشهر السابق والحالي والتالي) حتى في آخر الشهر حين
/// يبعد أول الشهر السابق أكثر من ٦٠ يومًا، و٦٠ يومًا تغطي
/// الإحصائيات أول الشهر حين يقصر الشهر السابق عنها.
DateTime recordsWindowStart(DateTime now) {
  final previousMonthStart = DateTime(now.year, now.month - 1, 1);
  final sixtyDayStart = DateTime(now.year, now.month, now.day - 59);
  return previousMonthStart.isBefore(sixtyDayStart)
      ? previousMonthStart
      : sixtyDayStart;
}

/// عمليات سجلات الصلاة في حالة التطبيق.
///
/// امتداد على [AppState] حتى تبقى الواجهة العامة واحدة، بينما
/// يعيش كل مجال في ملفه. لا حالة جديدة هنا؛ الحقول في الحالة.
extension AppStateRecords on AppState {
  /// السجلات المحمّلة من [recordsWindowStart] لليوم
  /// (لليوم والتاريخ والإحصائيات ومزامنة القضاء).
  List<PrayerRecord> get records => _records;

  PrayerRecord? recordFor(DateTime date, PrayerId prayer) {
    final key = dateKeyOf(date);
    for (final record in _records) {
      if (record.dateKey == key && record.prayer == prayer) return record;
    }
    return null;
  }

  Future<void> loadRecords() async {
    _scheduleCache.invalidateCalendarRecords();
    try {
      final now = DateTime.now();
      final from = recordsWindowStart(now);
      _records = await _repositories.records.recordsBetween(
        dateKeyOf(from),
        dateKeyOf(now),
      );
      _failedLoads.remove('records');
    } catch (e, stack) {
      logAppError('تحميل سجلات الصلاة', e, stack);
      _failedLoads.add('records');
    }
    _notifyListeners();
  }

  /// يسجّل الصلاة مؤدّاة، ويعيد نتيجة إلغاء إضافتها التلقائية
  /// إن كانت أُضيفت للقضاء من قبل (لرسالة صادقة في الواجهة).
  Future<AutoQadaUndoOutcome> markPrayed(
    DateTime date,
    PrayerId prayer,
    DateTime scheduledAt, {
    DateTime? at,
    bool mosque = false,
  }) => _serialized(
    () => _markPrayed(date, prayer, scheduledAt, at: at, mosque: mosque),
  );

  Future<AutoQadaUndoOutcome> _markPrayed(
    DateTime date,
    PrayerId prayer,
    DateTime scheduledAt, {
    DateTime? at,
    bool mosque = false,
  }) async {
    final existing = recordFor(date, prayer);
    await _repositories.records.upsert(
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
    // كانت أُضيفت تلقائيًا للقضاء؟ تسجيلها مؤدّاة يلغي الإضافة.
    final outcome = await cancelAutoQadaFor(date, prayer);
    await rescheduleReminders();
    // إخفاء إشعار الصلاة المعروض حاليًا إن وجد.
    await notifications.cancelPrayer(dateKeyOf(date), prayer);
    return outcome;
  }

  Future<void> unmarkPrayed(DateTime date, PrayerId prayer) =>
      _serialized(() => _unmarkPrayed(date, prayer));

  Future<void> _unmarkPrayed(DateTime date, PrayerId prayer) async {
    await _repositories.records.delete(dateKeyOf(date), prayer);
    await loadRecords();
    // إلغاء التسجيل بعد خروج الوقت يعيدها فائتة في القضاء.
    if (_autoQadaSince != null) {
      await ensureAutoQadaFor(date, prayer, explicit: true, respectSince: true);
    }
    await rescheduleReminders();
  }

  Future<void> setMosque(DateTime date, PrayerId prayer, bool mosque) =>
      _serialized(() => _setMosque(date, prayer, mosque));

  Future<void> _setMosque(DateTime date, PrayerId prayer, bool mosque) async {
    final existing = recordFor(date, prayer);
    if (existing == null) return;
    await _repositories.records.upsert(existing.copyWith(mosque: mosque));
    await loadRecords();
  }

  Future<void> setPrayedAt(DateTime date, PrayerId prayer, DateTime prayedAt) =>
      _serialized(() => _setPrayedAt(date, prayer, prayedAt));

  Future<void> _setPrayedAt(
    DateTime date,
    PrayerId prayer,
    DateTime prayedAt,
  ) async {
    final existing = recordFor(date, prayer);
    if (existing == null) return;
    await _repositories.records.upsert(
      existing.copyWith(prayed: true, prayedAt: prayedAt),
    );
    await loadRecords();
  }

  /// حفظ سجل معدَّل كما هو (تحرير يوم سابق): حالة ومسجد ووقت أداء.
  Future<void> saveRecord(PrayerRecord record) =>
      _serialized(() => _saveRecord(record));

  Future<void> _saveRecord(PrayerRecord record) async {
    await _repositories.records.upsert(record);
    await loadRecords();
    final date = dateFromKey(record.dateKey);
    if (record.prayed) {
      await cancelAutoQadaFor(date, record.prayer);
    } else {
      // تسجيل صريح بأنها غير مؤدّاة: تُضاف لقضائها بتاريخها.
      await ensureAutoQadaFor(date, record.prayer, explicit: true);
    }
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
  ) => _serialized(() => _markNotPrayed(date, prayer, scheduledAt));

  Future<void> _markNotPrayed(
    DateTime date,
    PrayerId prayer,
    DateTime scheduledAt,
  ) async {
    await _repositories.records.upsert(
      PrayerRecord(
        dateKey: dateKeyOf(date),
        prayer: prayer,
        prayed: false,
        scheduledAt: scheduledAt,
      ),
    );
    await loadRecords();
    await ensureAutoQadaFor(date, prayer, explicit: true);
    await rescheduleReminders();
  }

  /// حذف سجل صلاة نهائيًا (تعود «غير مسجلة»).
  Future<void> deleteRecord(DateTime date, PrayerId prayer) =>
      _serialized(() => _deleteRecord(date, prayer));

  Future<void> _deleteRecord(DateTime date, PrayerId prayer) async {
    await _repositories.records.delete(dateKeyOf(date), prayer);
    await loadRecords();
    if (_autoQadaSince != null) {
      await ensureAutoQadaFor(date, prayer, explicit: true, respectSince: true);
    }
    await rescheduleReminders();
  }
}
