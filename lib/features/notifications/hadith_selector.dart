// اختيار أحاديث التنبيهات: عشوائي موزون لغير الظاهر.
//
// - سلتان منفصلتان: ترغيب وترهيب، لكل منهما عدّاد ظهوره.
// - داخل السلة يُختار عشوائيًا من الأقل ظهورًا (غير الظاهر
//   أولًا) حتى تنفد السلة، ثم تبدأ دورة جديدة تلقائيًا لأن
//   العدّادات تتساوى ويرتفع الحد الأدنى.
// - الترهيب باحتمال ثابت صغير (واحد من عشرة) لا يتغير
//   بنفاد الترغيب، ولا يظهر في أول تنبيه حديث للصلاة.
// - التعيينات محفوظة بمفتاح الخانة حتى لا تتغير إعادة
//   الجدولة حديثًا سبق تعيينه، ولا يُحسب الظهور إلا بعد
//   مرور موعد الإشعار فعلًا.
import 'dart:math';

import '../prayer_times/prayer_models.dart';
import 'hadith_data.dart';

class HadithAssignment {
  const HadithAssignment({required this.hadithId, required this.fireAt});

  final String hadithId;
  final DateTime fireAt;

  Map<String, dynamic> toJson() => {
    'id': hadithId,
    'fireAtMs': fireAt.millisecondsSinceEpoch,
  };

  static HadithAssignment? fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String || json['fireAtMs'] is! num) return null;
    return HadithAssignment(
      hadithId: json['id'] as String,
      fireAt: DateTime.fromMillisecondsSinceEpoch(
        (json['fireAtMs'] as num).toInt(),
      ),
    );
  }
}

/// حالة دوران الأحاديث القابلة للحفظ في الإعدادات المحلية.
class HadithRotationState {
  HadithRotationState({
    Map<String, int>? encouragementCounts,
    Map<String, int>? warningCounts,
    Map<String, HadithAssignment>? assignments,
  }) : encouragementCounts = encouragementCounts ?? {},
       warningCounts = warningCounts ?? {},
       assignments = assignments ?? {};

  /// عدد مرات ظهور كل حديث ترغيب فعليًا (بعد موعده).
  final Map<String, int> encouragementCounts;

  /// عدد مرات ظهور كل حديث ترهيب فعليًا.
  final Map<String, int> warningCounts;

  /// تعيينات الخانات القادمة بمفتاح «اليوم/الصلاة/الخانة».
  final Map<String, HadithAssignment> assignments;

  Map<String, dynamic> toJson() => {
    'encouragementCounts': encouragementCounts,
    'warningCounts': warningCounts,
    'assignments': {
      for (final e in assignments.entries) e.key: e.value.toJson(),
    },
  };

  static HadithRotationState fromJson(Map<String, dynamic> json) {
    Map<String, int> counts(String key) {
      final raw = json[key];
      if (raw is! Map) return {};
      return {
        for (final e in raw.entries)
          if (e.value is num) e.key.toString(): (e.value as num).toInt(),
      };
    }

    final rawAssignments = json['assignments'];
    return HadithRotationState(
      encouragementCounts: counts('encouragementCounts'),
      warningCounts: counts('warningCounts'),
      assignments: {
        if (rawAssignments is Map)
          for (final e in rawAssignments.entries)
            if (e.value is Map)
              e.key.toString(): ?HadithAssignment.fromJson(
                Map<String, dynamic>.from(e.value as Map),
              ),
      },
    );
  }
}

/// نسبة الترهيب الثابتة: نحو واحد من عشرة تنبيهات حديث
/// بعد الأول.
const warningHadithProbability = 0.1;

class HadithSelector {
  HadithSelector(
    this.state, {
    Random? random,
    this.mosqueJamaahHadithEnabled = true,
  }) : _random = random ?? Random();

  final HadithRotationState state;

  /// إعداد المستخدم لأحاديث المسجد والجماعة؛ إغلاقه يمنعها
  /// كلها (ترغيبًا وترهيبًا) لمن يصلي في بيته أو له عذر.
  final bool mosqueJamaahHadithEnabled;
  final Random _random;

  /// أحاديث مسجد/جماعة استُعملت في كل يوم أثناء التخطيط
  /// الحالي، حتى لا تتجاوز مرة يوميًا.
  final Set<String> _mosqueJamaahDays = {};

  /// يحسب التعيينات التي مرّ موعدها ظهورًا فعليًا ويمسحها،
  /// ويمسح التعيينات القديمة جدًا حتى لا تنمو الحالة بلا حد.
  void settle(DateTime now) {
    final staleBefore = now.subtract(const Duration(days: 30));
    final done = <String>[];
    for (final entry in state.assignments.entries) {
      if (entry.value.fireAt.isBefore(staleBefore)) {
        done.add(entry.key);
      } else if (!entry.value.fireAt.isAfter(now)) {
        final hadith = hadithById(entry.value.hadithId);
        if (hadith != null) {
          final counts = hadith.tone == HadithTone.warning
              ? state.warningCounts
              : state.encouragementCounts;
          counts[hadith.id] = (counts[hadith.id] ?? 0) + 1;
        }
        done.add(entry.key);
      }
    }
    for (final key in done) {
      state.assignments.remove(key);
    }
  }

  /// يختار حديث خانة تنبيه، أو يعيد تعيينها السابق كما هو.
  ///
  /// [hadithOrdinal] ترتيب تنبيه الحديث داخل الصلاة (٠ = +٥).
  PrayerHadith? pick({
    required String slotKey,
    required PrayerId prayer,
    required DateTime date,
    required DateTime fireAt,
    required int hadithOrdinal,
    bool windowExpired = false,
    bool previousPrayerMissed = false,
  }) {
    bool eligible(PrayerHadith h) =>
        h.appliesTo(prayer, date) &&
        (hadithOrdinal <= 1 || !h.sunnah) &&
        (!h.firstHadithOnly || hadithOrdinal == 0) &&
        (mosqueJamaahHadithEnabled || !(h.mosqueOrJamaah || h.contextGated)) &&
        (!windowExpired || !h.severeWarning) &&
        // حديث ترك الصلاة لا يظهر بعد فوات صلاة سابقة كحكم
        // على المستخدم؛ الترهيب قبل خروج الوقت فقط.
        (!previousPrayerMissed || h.id != 'w1') &&
        (hadithOrdinal > 0 || h.tone == HadithTone.encouragement);

    final existing = state.assignments[slotKey];
    if (existing != null) {
      final hadith = hadithById(existing.hadithId);
      // تعيين قديم لم يعد صالحًا للسياق (حُذف حديثه أو تغيّر
      // الإعداد أو فات الوقت) يُستبدل ولا يُعاد كما هو.
      if (hadith != null && eligible(hadith)) {
        if (hadith.mosqueOrJamaah) {
          _mosqueJamaahDays.add(_dayKey(date));
        }
        return hadith;
      }
      state.assignments.remove(slotKey);
    }

    var useWarning =
        hadithOrdinal > 0 && _random.nextDouble() < warningHadithProbability;
    var pool = useWarning ? warningHadiths : encouragementHadiths;
    var candidates = pool.where(eligible).toList();
    if (useWarning && candidates.isEmpty) {
      // لا ترهيب صالح لهذا السياق: ترغيب بدل فراغ أو كسر القاعدة.
      useWarning = false;
      pool = encouragementHadiths;
      candidates = pool.where(eligible).toList();
    }
    final counts = useWarning ? state.warningCounts : state.encouragementCounts;
    if (candidates.isEmpty) return null;

    // أول تنبيه (+٥): أحاديث الأذان أو الخاصة بالصلاة أولًا.
    if (hadithOrdinal == 0) {
      final preferred = candidates
          .where(
            (h) =>
                h.category == HadithCategory.adhan ||
                (h.category != HadithCategory.general &&
                    h.category != HadithCategory.mosque &&
                    h.category != HadithCategory.jamaah),
          )
          .toList();
      if (preferred.isNotEmpty) candidates = preferred;
    }

    // المسجد والجماعة مرة واحدة يوميًا كحد أقصى إن وُجد بديل.
    if (_mosqueJamaahDays.contains(_dayKey(date))) {
      final without = candidates.where((h) => !h.mosqueOrJamaah).toList();
      if (without.isNotEmpty) candidates = without;
    }

    // لا تكرار لحديث معيّن لخانة قادمة أخرى ما وُجد بديل،
    // فالظهور لا يُحسب إلا بعد الموعد.
    final pendingIds = {for (final a in state.assignments.values) a.hadithId};
    final notPending = candidates
        .where((h) => !pendingIds.contains(h.id))
        .toList();
    if (notPending.isNotEmpty) candidates = notPending;

    // الأقل ظهورًا أولًا (غير الظاهر قبل الظاهر)، وعشوائي
    // بين المتساوين: نفاد السلة يرفع الحد الأدنى فتبدأ دورة
    // جديدة دون إعادة ضبط صريحة.
    final minCount = candidates
        .map((h) => counts[h.id] ?? 0)
        .reduce((a, b) => a < b ? a : b);
    final least = candidates
        .where((h) => (counts[h.id] ?? 0) == minCount)
        .toList();
    final chosen = least[_random.nextInt(least.length)];

    state.assignments[slotKey] = HadithAssignment(
      hadithId: chosen.id,
      fireAt: fireAt,
    );
    if (chosen.mosqueOrJamaah) _mosqueJamaahDays.add(_dayKey(date));
    return chosen;
  }

  String _dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
