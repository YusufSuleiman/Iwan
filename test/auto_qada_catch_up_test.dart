// اختبارات انحدار غياب أكثر من شهرين في القضاء التلقائي:
// آخر مزامنة ناجحة محفوظة، جلب شهور الغياب كلها بلا سقف،
// لا ازدواج عند إعادة الفتح، فشل شهر لا يقدّم العلامة فوقه،
// ورسالة واحدة بعدد ما أُضيف من فترة الغياب.
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/iwan_app.dart';
import 'package:iwan/app/preferences_store.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:iwan/features/qada/auto_qada_planner.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

String _monthKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}';

DateTime _monthOffset(DateTime now, int offset, [int day = 1]) =>
    DateTime(now.year, now.month + offset, day);

/// مصدر مواقيت عدّاد يفشل في شهور مختارة، لإثبات أن شهور
/// الغياب تُجلب فعلًا وأن فشل شهر يُحترم.
class _CountingSource extends FakePrayerSource {
  _CountingSource(this.failingMonths);

  final Set<String> failingMonths;
  final List<String> requestedMonths = [];

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final key = _monthKey(DateTime(year, month));
    requestedMonths.add(key);
    if (failingMonths.contains(key)) {
      throw StateError('فشل جلب شهر $key');
    }
    return super.fetchMonth(year, month, settings);
  }
}

/// البديل المحلي يفشل في الشهور نفسها، حتى يصل فشل الجلب
/// إلى المزامنة بدل أن يخفيه سقوط المستودع للحساب المحلي.
class _FailingLocalSource extends LocalCalculationSource {
  const _FailingLocalSource(this.failingMonths);

  final Set<String> failingMonths;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) {
    if (failingMonths.contains(_monthKey(DateTime(year, month)))) {
      throw StateError('فشل حساب شهر $year-$month');
    }
    return super.fetchMonth(year, month, settings);
  }
}

void _seedPreferences({
  required DateTime since,
  DateTime? lastSyncAt,
  int noticeCount = 0,
}) {
  SharedPreferences.setMockInitialValues({
    'onboarding_completed_v1': true,
    'auto_qada_since_v1': since.millisecondsSinceEpoch,
    if (lastSyncAt != null)
      'auto_qada_last_sync_v1': lastSyncAt.millisecondsSinceEpoch,
    if (noticeCount > 0) 'auto_qada_catch_up_notice_count_v1': noticeCount,
  });
}

AppState _state({
  required _CountingSource source,
  required Set<String> failingMonths,
  required InMemoryRecordsRepository records,
  required InMemoryQadaRepository qada,
}) {
  return AppState(
    repository: PrayerRepository(
      apiSource: source,
      localSource: _FailingLocalSource(failingMonths),
    ),
    recordsRepository: records,
    qadaRepository: qada,
    initialSettings: const AppSettings(numerals: NumeralSystem.western),
  );
}

void main() {
  group('عتبة رسالة فترة الغياب', () {
    test('لا رسالة للإضافات اليومية الصغيرة', () {
      expect(
        shouldNotifyAutoQadaCatchUp(added: 5, gap: const Duration(days: 1)),
        isFalse,
      );
      expect(
        shouldNotifyAutoQadaCatchUp(added: 14, gap: const Duration(days: 6)),
        isFalse,
      );
      expect(
        shouldNotifyAutoQadaCatchUp(added: 0, gap: const Duration(days: 120)),
        isFalse,
      );
    });

    test('رسالة عند أسبوع غياب أو ١٥ صلاة', () {
      expect(
        shouldNotifyAutoQadaCatchUp(added: 1, gap: const Duration(days: 7)),
        isTrue,
      );
      expect(
        shouldNotifyAutoQadaCatchUp(added: 15, gap: Duration.zero),
        isTrue,
      );
    });
  });

  group('تخزين آخر مزامنة ورسالة الغياب', () {
    test('round-trips last sync and pending notice count', () async {
      SharedPreferences.setMockInitialValues({});
      const store = PreferencesStore();
      final lastSync = DateTime(2026, 8, 15, 12);

      await store.saveAutoQadaLastSyncAt(lastSync);
      await store.saveAutoQadaCatchUpNoticeCount(42);
      await store.saveAutoQadaCatchUpDeferred(count: 7, since: lastSync);
      final loaded = await store.load();

      expect(loaded.autoQadaLastSyncAt, lastSync);
      expect(loaded.autoQadaCatchUpNoticeCount, 42);
      expect(loaded.autoQadaCatchUpDeferredCount, 7);
      expect(loaded.autoQadaCatchUpDeferredSince, lastSync);
    });

    test('corrupt last sync and notice fall alone, cutoff survives', () async {
      final since = DateTime(2026, 8, 1, 9);
      SharedPreferences.setMockInitialValues({
        'auto_qada_since_v1': since.millisecondsSinceEpoch,
        'auto_qada_last_sync_v1': 'bad',
        'auto_qada_catch_up_notice_count_v1': 'bad',
      });

      final loaded = await const PreferencesStore().load();

      expect(loaded.autoQadaSince, since);
      expect(loaded.autoQadaLastSyncAt, isNull);
      expect(loaded.autoQadaCatchUpNoticeCount, 0);
    });
  });

  test('batch auto add is idempotent within and across batches', () async {
    final repo = InMemoryQadaRepository();
    await repo.addAutoMissed(
      prayer: PrayerId.fajr,
      originDateKey: '2026-08-10',
    );
    AutoQadaCandidate candidate(String date, PrayerId prayer) =>
        AutoQadaCandidate(
          originDateKey: date,
          prayer: prayer,
          windowEnd: DateTime(2026, 8, 11),
        );
    final candidates = [
      candidate('2026-08-10', PrayerId.fajr), // مضافة من قبل
      candidate('2026-08-10', PrayerId.dhuhr),
      candidate('2026-08-10', PrayerId.dhuhr), // مكررة في الدفعة
      candidate('2026-08-11', PrayerId.fajr),
    ];

    final added = await repo.addAutoMissedBatch(candidates);

    expect(added, hasLength(2));
    expect(await repo.addAutoMissedBatch(candidates), isEmpty);
    expect(await repo.movements(), hasLength(3));
  });

  test('غياب أربعة شهور يضيف الكل مرة واحدة بتواريخه الأصلية', () async {
    final now = DateTime.now();
    final since = _monthOffset(now, -5);
    final lastSync = DateTime(now.year, now.month - 4, 15, 12);
    _seedPreferences(since: since, lastSyncAt: lastSync);

    final failing = <String>{};
    final source = _CountingSource(failing);
    // صلاة مؤدّاة مسجّلة قبل أكثر من شهرين: خارج نافذة
    // السجلات المحمّلة، فلا تُضاف رغم قدمها.
    final prayedDay = _monthOffset(now, -3, 10);
    final records = InMemoryRecordsRepository([
      PrayerRecord(
        dateKey: dateKeyOf(prayedDay),
        prayer: PrayerId.fajr,
        prayed: true,
        scheduledAt: DateTime(prayedDay.year, prayedDay.month, 10, 5, 12),
        prayedAt: DateTime(prayedDay.year, prayedDay.month, 10, 5, 30),
      ),
    ]);
    final qada = InMemoryQadaRepository();
    // إضافة تلقائية قائمة من قبل الغياب: لا ازدواج لها.
    final existingDay = _monthOffset(now, -2, 10);
    await qada.addAutoMissed(
      prayer: PrayerId.dhuhr,
      originDateKey: dateKeyOf(existingDay),
    );

    final state = _state(
      source: source,
      failingMonths: failing,
      records: records,
      qada: qada,
    );
    await state.load();

    // شهور الغياب الأقدم من الشهر السابق جُلبت فعلًا.
    for (final offset in [-4, -3, -2]) {
      expect(
        source.requestedMonths,
        contains(_monthKey(_monthOffset(now, offset))),
        reason: 'شهر الغياب $offset لم يُجلب',
      );
    }

    final movements = await qada.movements();
    final autoAdds = movements.where((m) => m.isAutoAdd).toList();
    // لا ازدواج: مفتاح مصدر واحد لكل صلاة وتاريخ.
    expect(
      autoAdds.map((m) => m.sourceKey).toSet(),
      hasLength(autoAdds.length),
    );
    // كل شهر غياب ممثّل بتواريخه الأصلية.
    for (final offset in [-4, -3, -2, -1]) {
      final prefix = _monthKey(_monthOffset(now, offset));
      expect(
        autoAdds.any((m) => m.originDateKey!.startsWith(prefix)),
        isTrue,
        reason: 'لا فوائت من شهر $prefix',
      );
    }
    // المؤدّاة المسجّلة قديمًا لم تُضف، والقائمة لم تتكرر.
    expect(
      autoAdds.where(
        (m) =>
            m.originDateKey == dateKeyOf(prayedDay) &&
            m.prayer == PrayerId.fajr,
      ),
      isEmpty,
    );
    expect(
      autoAdds.where(
        (m) =>
            m.originDateKey == dateKeyOf(existingDay) &&
            m.prayer == PrayerId.dhuhr,
      ),
      hasLength(1),
    );
    // لا شيء قبل آخر مزامنة ناجحة: يومها نفسه بعد ظهره فقط.
    final lastSyncDayKey = dateKeyOf(lastSync);
    expect(
      autoAdds.where((m) => m.originDateKey!.compareTo(lastSyncDayKey) < 0),
      isEmpty,
    );
    // ظهر ذلك اليوم كان وقته مفتوحًا عند آخر مزامنة (يخرج
    // بالعصر) فيُضاف، وفجره خرج قبلها فلا يُضاف.
    expect(
      autoAdds
          .where((m) => m.originDateKey == lastSyncDayKey)
          .map((m) => m.prayer),
      containsAll([
        PrayerId.dhuhr,
        PrayerId.asr,
        PrayerId.maghrib,
        PrayerId.isha,
      ]),
    );
    expect(
      autoAdds.where(
        (m) => m.originDateKey == lastSyncDayKey && m.prayer == PrayerId.fajr,
      ),
      isEmpty,
    );

    // الرسالة المعلّقة بعدد ما أُضيف في هذه العودة فقط،
    // لا الإضافة القائمة من قبل الغياب.
    expect(state.pendingAutoQadaCatchUpNoticeCount, autoAdds.length - 1);
    expect(state.qadaBalances.totalRemaining, autoAdds.length);

    // علامة آخر مزامنة تقدّمت إلى لحظة العودة تقريبًا.
    final prefs = await SharedPreferences.getInstance();
    final watermark = DateTime.fromMillisecondsSinceEpoch(
      prefs.getInt('auto_qada_last_sync_v1')!,
    );
    expect(watermark.isAfter(lastSync), isTrue);
    expect(DateTime.now().difference(watermark).inMinutes, lessThan(5));

    await state.acknowledgeAutoQadaCatchUpNotice(
      state.pendingAutoQadaCatchUpNoticeCount,
    );
    final movementsBeforeReopen = movements.length;
    final requestsBeforeReopen = source.requestedMonths.length;
    state.dispose();

    // إعادة الفتح: لا ازدواج، لا رسالة ثانية، ولا إعادة
    // جلب لشهور الغياب القديمة.
    final reopened = _state(
      source: source,
      failingMonths: failing,
      records: records,
      qada: qada,
    );
    await reopened.load();
    expect(await qada.movements(), hasLength(movementsBeforeReopen));
    expect(reopened.pendingAutoQadaCatchUpNoticeCount, 0);
    expect(
      source.requestedMonths.skip(requestsBeforeReopen),
      isNot(contains(_monthKey(_monthOffset(now, -4)))),
    );
    reopened.dispose();
  });

  test('فشل جلب شهر لا يقدّم علامة آخر مزامنة فوقه', () async {
    final now = DateTime.now();
    final since = _monthOffset(now, -5);
    final lastSync = DateTime(now.year, now.month - 4, 15, 12);
    _seedPreferences(since: since, lastSyncAt: lastSync);

    final failedMonth = _monthOffset(now, -2);
    final failing = {_monthKey(failedMonth)};
    final source = _CountingSource(failing);
    final records = InMemoryRecordsRepository();
    final qada = InMemoryQadaRepository();
    final state = _state(
      source: source,
      failingMonths: failing,
      records: records,
      qada: qada,
    );
    await state.load();

    // العلامة وقفت عند بداية الشهر الفاشل، لا فوقه.
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt('auto_qada_last_sync_v1'),
      failedMonth.millisecondsSinceEpoch,
    );
    var autoAdds = (await qada.movements()).where((m) => m.isAutoAdd).toList();
    // ما قبل الشهر الفاشل وما بعده أُضيف، وهو وحده غائب.
    expect(
      autoAdds.any(
        (m) => m.originDateKey!.startsWith(_monthKey(_monthOffset(now, -3))),
      ),
      isTrue,
    );
    expect(
      autoAdds.any((m) => m.originDateKey!.startsWith(_monthKey(failedMonth))),
      isFalse,
    );
    expect(
      autoAdds.any(
        (m) => m.originDateKey!.startsWith(_monthKey(_monthOffset(now, -1))),
      ),
      isTrue,
    );
    final firstCount = autoAdds.length;
    // لا رسالة جزئية قبل اكتمال المزامنة.
    expect(state.pendingAutoQadaCatchUpNoticeCount, 0);

    // نجاح الجلب لاحقًا يملأ الشهر الفاشل وحده دون ازدواج،
    // وتتقدم العلامة إلى الآن، وتظهر رسالة واحدة بالعدد الكلي.
    failing.clear();
    final addedOnRetry = await state.syncAutoQada();
    expect(addedOnRetry, greaterThan(0));
    autoAdds = (await qada.movements()).where((m) => m.isAutoAdd).toList();
    expect(autoAdds, hasLength(firstCount + addedOnRetry));
    expect(
      autoAdds.map((m) => m.sourceKey).toSet(),
      hasLength(autoAdds.length),
    );
    expect(
      autoAdds.any((m) => m.originDateKey!.startsWith(_monthKey(failedMonth))),
      isTrue,
    );
    expect(state.pendingAutoQadaCatchUpNoticeCount, firstCount + addedOnRetry);
    final watermark = DateTime.fromMillisecondsSinceEpoch(
      prefs.getInt('auto_qada_last_sync_v1')!,
    );
    expect(watermark.isAfter(failedMonth), isTrue);
    expect(DateTime.now().difference(watermark).inMinutes, lessThan(5));
    state.dispose();
  });

  test('نسخة قديمة بلا علامة تبقى على نافذة الشهر السابق', () async {
    final now = DateTime.now();
    // حدّ تفعيل قديم ولا علامة مزامنة: لا نعرف الغياب الماضي
    // بثقة، فلا تعويض رجعي لما قبل الشهر السابق (قد يكون
    // أُدخل يدويًا)، وتُنشأ العلامة من هذه المزامنة.
    _seedPreferences(since: _monthOffset(now, -5));
    final failing = <String>{};
    final source = _CountingSource(failing);
    final qada = InMemoryQadaRepository();
    final state = _state(
      source: source,
      failingMonths: failing,
      records: InMemoryRecordsRepository(),
      qada: qada,
    );

    await state.load();

    final autoAdds = (await qada.movements())
        .where((m) => m.isAutoAdd)
        .toList();
    expect(autoAdds, isNotEmpty);
    final previousMonthPrefix = _monthKey(_monthOffset(now, -1));
    expect(
      autoAdds.every(
        (m) => m.originDateKey!.compareTo('$previousMonthPrefix-01') >= 0,
      ),
      isTrue,
    );
    expect(
      source.requestedMonths,
      isNot(contains(_monthKey(_monthOffset(now, -4)))),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('auto_qada_last_sync_v1'), isNotNull);
    state.dispose();
  });

  test('إضافة يومية صغيرة بلا رسالة', () async {
    final now = DateTime.now();
    _seedPreferences(
      since: _monthOffset(now, -2),
      lastSyncAt: now.subtract(const Duration(days: 1)),
    );
    final failing = <String>{};
    final state = _state(
      source: _CountingSource(failing),
      failingMonths: failing,
      records: InMemoryRecordsRepository(),
      qada: InMemoryQadaRepository(),
    );

    await state.load();

    expect(state.qadaBalances.totalRemaining, lessThanOrEqualTo(5));
    expect(state.pendingAutoQadaCatchUpNoticeCount, 0);
    state.dispose();
  });

  testWidgets('رسالة الغياب تظهر مرة واحدة بالعدد الصحيح', (tester) async {
    final now = DateTime.now();
    _seedPreferences(
      since: _monthOffset(now, -5),
      lastSyncAt: DateTime(now.year, now.month - 4, 15, 12),
    );
    final failing = <String>{};
    final source = _CountingSource(failing);
    final records = InMemoryRecordsRepository();
    final qada = InMemoryQadaRepository();
    final state = _state(
      source: source,
      failingMonths: failing,
      records: records,
      qada: qada,
    );
    await state.load();
    final count = state.pendingAutoQadaCatchUpNoticeCount;
    expect(count, greaterThan(0));
    expect(count, state.qadaBalances.totalRemaining);

    await tester.pumpWidget(IwanApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('فوائت فترة الغياب'), findsOneWidget);
    expect(find.textContaining('$count صلاة فائتة'), findsOneWidget);

    await tester.tap(find.text('حسنًا'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('فوائت فترة الغياب'), findsNothing);
    expect(state.pendingAutoQadaCatchUpNoticeCount, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('auto_qada_catch_up_notice_count_v1'), 0);

    // إعادة الفتح بعد الإقرار: لا رسالة ثانية ولا ازدواج.
    final movementsBeforeReopen = (await qada.movements()).length;
    await tester.pumpWidget(const SizedBox());
    state.dispose();
    final reopened = _state(
      source: source,
      failingMonths: failing,
      records: records,
      qada: qada,
    );
    await reopened.load();
    await tester.pumpWidget(IwanApp(state: reopened));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('فوائت فترة الغياب'), findsNothing);
    expect(await qada.movements(), hasLength(movementsBeforeReopen));

    await tester.pumpWidget(const SizedBox());
    reopened.dispose();
  });
}
