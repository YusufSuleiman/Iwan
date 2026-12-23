// اختبارات انحدار لباجز أثبتها تدقيق خارجي باختبارات
// إثبات: تداخل الاستيراد مع المزامنة، شهر ناقص يجمّد
// العلامة والرسالة، جلب شهور الغياب المتسلسل، رفض نسخة
// أنشأها التطبيق، ضياع الرسالة بفشل حفظها، علامة مزامنة
// مستقبلية، سباقات قفل إعادة الجدولة، وتربيعية شاشة
// القضاء. كل اختبار هنا كان يفشل قبل الإصلاح.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/app/reschedule_lock.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/notifications/notification_actions.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/worship/wird_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

String _monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';

void _seed({required DateTime since, DateTime? lastSyncAt}) {
  SharedPreferences.setMockInitialValues({
    'onboarding_completed_v1': true,
    'auto_qada_since_v1': since.millisecondsSinceEpoch,
    if (lastSyncAt != null)
      'auto_qada_last_sync_v1': lastSyncAt.millisecondsSinceEpoch,
  });
}

AppState _state({
  PrayerTimesSource? source,
  RecordsRepository? records,
  QadaRepository? qada,
  PreferencesStore? prefs,
}) {
  return AppState(
    repository: PrayerRepository(apiSource: source ?? FakePrayerSource()),
    recordsRepository: records ?? InMemoryRecordsRepository(),
    qadaRepository: qada ?? InMemoryQadaRepository(),
    preferencesStore: prefs,
    initialSettings: const AppSettings(numerals: NumeralSystem.western),
  );
}

/// مصدر يُسقط يومًا واحدًا من شهر محدد: شهر ناقص دائمًا.
class _IncompleteMonthSource extends FakePrayerSource {
  _IncompleteMonthSource(this.incompleteMonthKey, this.dropDay);
  final String incompleteMonthKey;
  final int dropDay;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final days = await super.fetchMonth(year, month, settings);
    if (_monthKey(DateTime(year, month)) != incompleteMonthKey) return days;
    return days.where((d) => d.date.day != dropDay).toList();
  }
}

/// مصدر بطيء يقيس توازي الجلب.
class _SlowSource extends FakePrayerSource {
  var active = 0;
  var maxActive = 0;
  var calls = 0;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    calls++;
    active++;
    if (active > maxActive) maxActive = active;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    active--;
    return super.fetchMonth(year, month, settings);
  }
}

class _FailingNoticeStore extends PreferencesStore {
  @override
  Future<bool> saveAutoQadaCatchUpNoticeCount(int count) async => false;
}

class _FailingDeferredStore extends PreferencesStore {
  @override
  Future<bool> saveAutoQadaCatchUpDeferred({
    required int count,
    required DateTime? since,
  }) async => false;
}

/// حفظ رسالة يفشل مرة ثم ينجح، لاختبار إعادة الحفظ.
class _FlakyNoticeStore extends PreferencesStore {
  var failuresLeft = 0;

  @override
  Future<bool> saveAutoQadaCatchUpNoticeCount(int count) async {
    if (failuresLeft > 0) {
      failuresLeft--;
      return false;
    }
    return super.saveAutoQadaCatchUpNoticeCount(count);
  }
}

class _DelayedRecords extends InMemoryRecordsRepository {
  final gate = Completer<void>();
  var replaceStarted = false;

  @override
  Future<void> replaceAll(List<PrayerRecord> records) async {
    replaceStarted = true;
    await gate.future;
    await super.replaceAll(records);
  }
}

void main() {
  test('قفل متقادم ومتنافسون كثر: لا يدخل حاملان معًا', () async {
    final dir = await Directory.systemTemp.createTemp('lock-audit');
    addTearDown(() => dir.delete(recursive: true));
    var worst = 0;
    for (var round = 0; round < 6; round++) {
      final file = File('${dir.path}/lock$round');
      await file.create();
      await file.setLastModified(
        DateTime.now().subtract(const Duration(seconds: 60)),
      );
      var active = 0;
      var maxActive = 0;
      Future<void> body() async {
        active++;
        if (active > maxActive) maxActive = active;
        await Future<void>.delayed(const Duration(milliseconds: 25));
        active--;
      }

      final locks = [
        for (var i = 0; i < 16; i++)
          RescheduleLock(
            fileProvider: () async => file,
            acquireTimeout: const Duration(seconds: 10),
            staleAfter: const Duration(milliseconds: 400),
            retryInterval: const Duration(milliseconds: 2),
            heartbeatInterval: const Duration(milliseconds: 50),
          ),
      ];
      await Future.wait([for (final l in locks) l.run(body)]);
      if (maxActive > worst) worst = maxActive;
    }
    expect(worst, 1, reason: 'دخل حاملان معًا في سباق التقادم');
  });

  test('حامل مات للتو: المنتظرون لا يكملون بلا قفل معًا', () async {
    final dir = await Directory.systemTemp.createTemp('lock-audit2');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lock');
    await file.create(); // حامل مات للتو: وقت تعديل حديث
    var active = 0;
    var maxActive = 0;
    Future<void> body() async {
      active++;
      if (active > maxActive) maxActive = active;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      active--;
    }

    // نفس نسبة الإنتاج: مهلة أقصر من التقادم.
    RescheduleLock mk() => RescheduleLock(
      fileProvider: () async => file,
      acquireTimeout: const Duration(milliseconds: 200),
      staleAfter: const Duration(milliseconds: 300),
      retryInterval: const Duration(milliseconds: 10),
      heartbeatInterval: const Duration(milliseconds: 50),
    );
    await Future.wait([mk().run(body), mk().run(body), mk().run(body)]);
    expect(maxActive, 1);
  });

  test('نسخة فيها تسجيل متأخر أيامًا عن يومه تُستورد', () async {
    final now = DateTime.now();
    final fiveDaysAgo = DateTime(now.year, now.month, now.day - 5);
    final records = InMemoryRecordsRepository();
    // لمس «صلّيت» على إشعار باقٍ في الدرج بعد خمسة أيام.
    await applyPrayerAction(
      records,
      NotificationPrayerAction(
        dateKey: dateKeyOf(fiveDaysAgo),
        prayer: PrayerId.fajr,
        scheduledAt: DateTime(
          fiveDaysAgo.year,
          fiveDaysAgo.month,
          fiveDaysAgo.day,
          5,
          12,
        ),
        mosque: false,
        at: now,
      ),
    );
    final stored = await records.recordsBetween('0000-01-01', '9999-12-31');
    final backup = IwanBackup(
      exportedAt: now,
      settings: const AppSettings(),
      records: stored,
      qadaMovements: const [],
      worshipCheckIns: const [],
      // تسجيل ورد رجعي بعد عشرة أيام من يومه أيضًا.
      wirdEntries: [
        WirdDayEntry(
          dateKey: dateKeyOf(DateTime(now.year, now.month, now.day - 10)),
          pages: 5,
          recordedAt: now,
        ),
      ],
    );
    final decoded = IwanBackup.decode(backup.encode());
    expect(decoded.records, hasLength(1));
    expect(decoded.wirdEntries, hasLength(1));
  });

  test('علامة مزامنة مستقبلية لا توقف القضاء بعد تصحيح الساعة', () async {
    final now = DateTime.now();
    _seed(
      since: DateTime(now.year, now.month - 2, 1),
      lastSyncAt: now.add(const Duration(days: 30)),
    );
    final qada = InMemoryQadaRepository();
    final state = _state(qada: qada);
    addTearDown(state.dispose);
    await state.load();
    final adds = (await qada.movements()).where((m) => m.isAutoAdd);
    expect(adds, isNotEmpty, reason: 'فوائت أمس لم تُضف');
    final prefs = await SharedPreferences.getInstance();
    final marker = DateTime.fromMillisecondsSinceEpoch(
      prefs.getInt('auto_qada_last_sync_v1')!,
    );
    expect(marker.isAfter(now.add(const Duration(days: 1))), isFalse);
  });

  test('شهر ناقص هو شهر العلامة لا يجمّد العلامة ولا الرسالة', () async {
    final now = DateTime.now();
    final prevMonth = DateTime(now.year, now.month - 1, 1);
    final lastSync = DateTime(prevMonth.year, prevMonth.month, 15, 12);
    _seed(since: DateTime(now.year, now.month - 3, 1), lastSyncAt: lastSync);
    final source = _IncompleteMonthSource(_monthKey(prevMonth), 20);
    final qada = InMemoryQadaRepository();
    final state = _state(source: source, qada: qada);
    addTearDown(state.dispose);
    await state.load();
    // العلامة تقدمت إلى أول يوم ناقص فعليًا لا بداية الشهر.
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt('auto_qada_last_sync_v1'),
      DateTime(prevMonth.year, prevMonth.month, 20).millisecondsSinceEpoch,
    );
    expect(
      state.pendingAutoQadaCatchUpNoticeCount,
      greaterThan(0),
      reason: 'رسالة الغياب لم تظهر رغم أن الناقص يوم واحد',
    );
    // مزامنة أخرى والشهر ما زال ناقصًا: لا تجميد ولا ضياع.
    await state.syncAutoQada();
    expect(state.pendingAutoQadaCatchUpNoticeCount, greaterThan(0));
  });

  test('فشل حفظ الرسالة لا يقدّم العلامة ولا يضيعها عند إعادة الفتح', () async {
    final now = DateTime.now();
    final lastSync = DateTime(now.year, now.month - 4, 15, 12);
    _seed(since: DateTime(now.year, now.month - 5, 1), lastSyncAt: lastSync);
    final qada = InMemoryQadaRepository();
    final state = _state(qada: qada, prefs: _FailingNoticeStore());
    addTearDown(state.dispose);
    await state.load();
    final noticeInMemory = state.pendingAutoQadaCatchUpNoticeCount;
    expect(noticeInMemory, greaterThan(0));
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt('auto_qada_last_sync_v1'),
      lastSync.millisecondsSinceEpoch,
      reason: 'تقدمت العلامة رغم فشل حفظ الرسالة',
    );
    final reopened = _state(qada: qada);
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(reopened.pendingAutoQadaCatchUpNoticeCount, noticeInMemory);
  });

  test('فشل حفظ المؤجّل لا يقدّم العلامة', () async {
    final now = DateTime.now();
    final prevMonth = DateTime(now.year, now.month - 1, 1);
    final lastSync = DateTime(prevMonth.year, prevMonth.month, 15, 12);
    _seed(since: DateTime(now.year, now.month - 3, 1), lastSyncAt: lastSync);
    // شهر ناقص بعد العلامة بيومها نفسه: الرسالة تُؤجَّل،
    // وفشل حفظ المؤجّل يجب ألا يقدّم العلامة فوقه.
    final source = _IncompleteMonthSource(_monthKey(prevMonth), 15);
    final state = _state(
      source: source,
      qada: InMemoryQadaRepository(),
      prefs: _FailingDeferredStore(),
    );
    addTearDown(state.dispose);
    await state.load();
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt('auto_qada_last_sync_v1'),
      lastSync.millisecondsSinceEpoch,
    );
  });

  test('فشل حفظ إقرار الرسالة يُعاد في المزامنة التالية', () async {
    final now = DateTime.now();
    _seed(
      since: DateTime(now.year, now.month - 5, 1),
      lastSyncAt: DateTime(now.year, now.month - 4, 15, 12),
    );
    final store = _FlakyNoticeStore();
    final state = _state(qada: InMemoryQadaRepository(), prefs: store);
    addTearDown(state.dispose);
    await state.load();
    expect(state.pendingAutoQadaCatchUpNoticeCount, greaterThan(0));
    store.failuresLeft = 1;
    await state.acknowledgeAutoQadaCatchUpNotice(
      state.pendingAutoQadaCatchUpNoticeCount,
    );
    expect(state.pendingAutoQadaCatchUpNoticeCount, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt('auto_qada_catch_up_notice_count_v1'),
      greaterThan(0),
      reason: 'حفظ الإقرار فشل فبقي العدد القديم محفوظًا',
    );
    await state.syncAutoQada();
    expect(prefs.getInt('auto_qada_catch_up_notice_count_v1'), 0);
  });

  test('مزامنة أثناء الاستيراد لا تدفع العلامة للمستقبل', () async {
    final now = DateTime.now();
    _seed(since: DateTime(now.year, now.month - 2, 1), lastSyncAt: now);
    final records = _DelayedRecords();
    final qada = InMemoryQadaRepository();
    final state = _state(records: records, qada: qada);
    addTearDown(state.dispose);
    await state.load();

    final backup = IwanBackup(
      exportedAt: now,
      settings: const AppSettings(numerals: NumeralSystem.western),
      records: const [],
      qadaMovements: const [],
      worshipCheckIns: const [],
    );
    final restoreFuture = state.restoreBackup(backup);
    while (!records.replaceStarted) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    // مزامنة وتسجيل يتقاطعان مع الاستيراد: ينتظرانه ثم
    // يعملان على البيانات المستوردة لا قبلها.
    final syncFuture = state.syncAutoQada(
      now: now.add(const Duration(days: 10)),
    );
    final markFuture = state.markPrayed(
      now,
      PrayerId.fajr,
      DateTime(now.year, now.month, now.day, 5, 12),
    );
    records.gate.complete();
    await restoreFuture;
    await syncFuture;
    await markFuture;
    final prefs = await SharedPreferences.getInstance();
    final marker = DateTime.fromMillisecondsSinceEpoch(
      prefs.getInt('auto_qada_last_sync_v1')!,
    );
    expect(
      marker.isAfter(now.add(const Duration(days: 1))),
      isFalse,
      reason: 'دفعت مزامنة متقاطعة مع الاستيراد العلامة للمستقبل',
    );
    // التسجيل المنتظر طُبّق بعد الاستيراد فلم يمحه.
    expect(state.recordFor(now, PrayerId.fajr)?.prayed, isTrue);
  });

  test('جلب شهور غياب سنة متوازٍ محدود لا متسلسل', () async {
    final now = DateTime.now();
    _seed(
      since: DateTime(now.year - 1, now.month - 1, 1),
      lastSyncAt: DateTime(now.year - 1, now.month, 15, 12),
    );
    final source = _SlowSource();
    final state = _state(source: source);
    addTearDown(state.dispose);
    await state.load();
    expect(source.calls, greaterThanOrEqualTo(12));
    expect(source.maxActive, greaterThan(1), reason: 'الجلب ما زال متسلسلًا');
    expect(source.maxActive, lessThanOrEqualTo(4), reason: 'توازٍ بلا سقف');
  });

  test('توفّر التراجع دفعة واحدة يطابق الحساب المفرد', () {
    QadaMovement auto(int id, PrayerId prayer, String key) => QadaMovement(
      id: id,
      type: QadaMovementType.autoAdd,
      prayer: prayer,
      delta: 1,
      createdAt: DateTime(2026, 1, 1),
      originDateKey: '2026-01-01',
      sourceKey: key,
    );
    final movements = <QadaMovement>[
      auto(1, PrayerId.fajr, 'auto:2026-01-01:fajr'),
      auto(2, PrayerId.dhuhr, 'auto:2026-01-01:dhuhr'),
      auto(3, PrayerId.asr, 'auto:2026-01-01:asr'),
      QadaMovement(
        id: 4,
        type: QadaMovementType.adjust,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 1, 2),
        originDateKey: '2026-01-01',
        sourceKey: 'auto:2026-01-01:fajr:undo:1',
      ),
      QadaMovement(
        id: 5,
        type: QadaMovementType.deduct,
        prayer: PrayerId.asr,
        delta: -1,
        createdAt: DateTime(2026, 1, 2),
      ),
    ];
    final batch = autoAddUndoAvailabilities(movements);
    for (final movement in movements) {
      expect(batch[movement], autoAddUndoAvailability(movements, movement));
    }
    expect(batch[movements[0]], AutoAddUndoAvailability.alreadyUndone);
    expect(batch[movements[1]], AutoAddUndoAvailability.available);
    expect(batch[movements[2]], AutoAddUndoAvailability.balanceZero);

    // خمسة آلاف حركة بمسح واحد لا تربيعيًا.
    final many = <QadaMovement>[
      for (var i = 0; i < 5000; i++)
        auto(i + 1, PrayerId.values[i % 5], 'auto:2026-01-01:fajr:$i'),
    ];
    final sw = Stopwatch()..start();
    final availabilities = autoAddUndoAvailabilities(many);
    sw.stop();
    expect(
      availabilities.values
          .where((a) => a == AutoAddUndoAvailability.available)
          .length,
      5000,
    );
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
