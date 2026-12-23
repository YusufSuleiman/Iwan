// مستودع ورد القرآن: حالة الموضع/الختمات وسجل صفحات الأيام
// في drift. تسجيل اليوم وتقدّم الموضع في معاملة واحدة، فلا
// يختلف السجل عن الموضع أبدًا عند أي فشل.
import 'package:drift/drift.dart';

import '../records/prayer_record.dart' show dateKeyOf, tryDateFromKey;
import '../records/records_database.dart';
import 'wird_models.dart';

abstract interface class WirdRepository {
  Future<WirdState> state();

  /// كل سجل الأيام، الأحدث أولًا.
  Future<List<WirdDayEntry>> entries();

  /// ضبط صفحات يوم [date] إلى [pages] مع تحريك الموضع
  /// بالفرق عن المسجل سابقًا (قراءة/تراجع/تعديل).
  Future<void> setDayPages(DateTime date, int pages);

  /// ضبط الموضع يدويًا (بداية من صفحة/سورة/جزء، أو تصحيح
  /// عدد الختمات) دون لمس سجل الأيام.
  Future<void> setPosition({int? nextPage, int? completedKhatmas});

  /// استبدال الحالة والسجل دفعة واحدة (استيراد نسخة).
  Future<void> replaceAll(WirdState state, List<WirdDayEntry> entries);
}

WirdState _stateFromRow(WirdStateRow row) => WirdState(
  nextPage: row.nextPage.clamp(1, mushafPages),
  completedKhatmas: row.completedKhatmas < 0 ? 0 : row.completedKhatmas,
  khatmaStartedAt: row.khatmaStartedAtMs == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(row.khatmaStartedAtMs!),
);

/// صف تالف (مفتاح تاريخ غير صالح) يُتخطى عند القراءة،
/// وصفحات سالبة تُقصّ عند صفر، فلا تسقط الحسابات بسببه.
WirdDayEntry? _entryFromRow(WirdDayRow row) {
  if (tryDateFromKey(row.dateKey) == null) return null;
  return WirdDayEntry(
    dateKey: row.dateKey,
    pages: row.pages < 0 ? 0 : row.pages,
    recordedAt: DateTime.fromMillisecondsSinceEpoch(row.recordedAtMs),
  );
}

class DriftWirdRepository implements WirdRepository {
  DriftWirdRepository([RecordsDatabase? database])
    : _db = database ?? RecordsDatabase();

  final RecordsDatabase _db;

  @override
  Future<WirdState> state() async {
    final row = await (_db.select(
      _db.wirdStateRows,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    return row == null ? const WirdState() : _stateFromRow(row);
  }

  @override
  Future<List<WirdDayEntry>> entries() async {
    final query = _db.select(_db.wirdDayRows)
      ..orderBy([(t) => OrderingTerm.desc(t.dateKey)]);
    return (await query.get())
        .map(_entryFromRow)
        .whereType<WirdDayEntry>()
        .toList();
  }

  Future<void> _saveState(WirdState state) {
    return _db
        .into(_db.wirdStateRows)
        .insertOnConflictUpdate(
          WirdStateRowsCompanion.insert(
            id: const Value(1),
            nextPage: Value(state.nextPage),
            completedKhatmas: Value(state.completedKhatmas),
            khatmaStartedAtMs: Value(
              state.khatmaStartedAt?.millisecondsSinceEpoch,
            ),
          ),
        );
  }

  @override
  Future<void> setDayPages(DateTime date, int pages) {
    return _db.transaction(() async {
      final key = dateKeyOf(date);
      final existing = await (_db.select(
        _db.wirdDayRows,
      )..where((t) => t.dateKey.equals(key))).getSingleOrNull();
      final existingPages = existing == null || existing.pages < 0
          ? 0
          : existing.pages;
      final target = wirdDayPagesTarget(
        state: await state(),
        existingPages: existingPages,
        requestedPages: pages,
      );
      final delta = target - existingPages;
      if (delta == 0) return;
      final now = DateTime.now();
      await _db
          .into(_db.wirdDayRows)
          .insertOnConflictUpdate(
            WirdDayRowsCompanion.insert(
              dateKey: key,
              pages: Value(target),
              recordedAtMs: now.millisecondsSinceEpoch,
            ),
          );
      await _saveState(advanceWird(await state(), delta, now: now));
    });
  }

  @override
  Future<void> setPosition({int? nextPage, int? completedKhatmas}) async {
    final current = await state();
    await _saveState(
      current.copyWith(
        nextPage: nextPage?.clamp(1, mushafPages),
        completedKhatmas: completedKhatmas == null
            ? null
            : (completedKhatmas < 0 ? 0 : completedKhatmas),
        khatmaStartedAt: nextPage == 1 ? DateTime.now() : null,
      ),
    );
  }

  @override
  Future<void> replaceAll(WirdState state, List<WirdDayEntry> entries) {
    return _db.transaction(() async {
      await _db.delete(_db.wirdStateRows).go();
      await _db.delete(_db.wirdDayRows).go();
      await _saveState(state);
      await _db.batch((batch) {
        batch.insertAll(_db.wirdDayRows, [
          for (final e in entries)
            WirdDayRowsCompanion.insert(
              dateKey: e.dateKey,
              pages: Value(e.pages),
              recordedAtMs: e.recordedAt.millisecondsSinceEpoch,
            ),
        ]);
      });
    });
  }
}

/// تنفيذ ذاكرة للاختبارات ولقطات الشاشة فقط.
class InMemoryWirdRepository implements WirdRepository {
  InMemoryWirdRepository({
    this._state = const WirdState(),
    Iterable<WirdDayEntry> entries = const [],
  }) : _entries = [...entries];

  WirdState _state;
  final List<WirdDayEntry> _entries;

  @override
  Future<WirdState> state() async => _state;

  @override
  Future<List<WirdDayEntry>> entries() async {
    final sorted = [..._entries]
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return sorted;
  }

  @override
  Future<void> setDayPages(DateTime date, int pages) async {
    final key = dateKeyOf(date);
    final index = _entries.indexWhere((e) => e.dateKey == key);
    final existingPages = index >= 0 && _entries[index].pages > 0
        ? _entries[index].pages
        : 0;
    final target = wirdDayPagesTarget(
      state: _state,
      existingPages: existingPages,
      requestedPages: pages,
    );
    final delta = target - existingPages;
    if (delta == 0) return;
    final entry = WirdDayEntry(
      dateKey: key,
      pages: target,
      recordedAt: DateTime.now(),
    );
    if (index >= 0) {
      _entries[index] = entry;
    } else {
      _entries.add(entry);
    }
    _state = advanceWird(_state, delta, now: DateTime.now());
  }

  @override
  Future<void> setPosition({int? nextPage, int? completedKhatmas}) async {
    _state = _state.copyWith(
      nextPage: nextPage?.clamp(1, mushafPages),
      completedKhatmas: completedKhatmas == null
          ? null
          : (completedKhatmas < 0 ? 0 : completedKhatmas),
      khatmaStartedAt: nextPage == 1 ? DateTime.now() : null,
    );
  }

  @override
  Future<void> replaceAll(WirdState state, List<WirdDayEntry> entries) async {
    _state = state;
    _entries
      ..clear()
      ..addAll(entries);
  }
}
