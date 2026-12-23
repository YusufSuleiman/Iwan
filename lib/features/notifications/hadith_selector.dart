// اختيار أحاديث التنبيهات: عشوائي موزون لغير الظاهر.
//
// - سلتان منفصلتان: ترغيب وترهيب، لكل منهما عدّاد ظهوره.
// - داخل السلة يُختار عشوائيًا من الأقل ظهورًا (غير الظاهر
//   أولًا) حتى تنفد السلة، ثم تبدأ دورة جديدة تلقائيًا لأن
//   العدّادات تتساوى ويرتفع الحد الأدنى.
// - الترهيب باحتمال ثابت صغير (واحد من عشرة) لا يتغير
//   بنفاد الترغيب، ولا يظهر في أول حديث يُسلَّم فعلًا للصلاة
//   (ولو فاتت خانة +٥ قبل أول جدولة).
// - لا تكرار لحديث داخل الصلاة أو اليوم منعًا صلبًا، ولو
//   نفدت السلة بحجز الأسبوع؛ المحجوز لخانات قادمة يُحسب
//   في عدّ الظهور حتى لا يُختار الحديث نفسه مرارًا.
// - التعيينات محفوظة بمفتاح الخانة حتى لا تتغير إعادة
//   الجدولة حديثًا سبق تعيينه، ولا يُحسب الظهور إلا لخانة
//   بقيت في الخطة ومرّ موعدها؛ خانة خرجت من الخطة أو سُجّلت
//   صلاتها لا تُحسب ولا تحجز حديثها (انظر settle).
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
    Map<String, String>? shownHadithBySlot,
  }) : encouragementCounts = encouragementCounts ?? {},
       warningCounts = warningCounts ?? {},
       assignments = assignments ?? {},
       shownHadithBySlot = shownHadithBySlot ?? {};

  /// عدد مرات ظهور كل حديث ترغيب فعليًا (بعد موعده).
  final Map<String, int> encouragementCounts;

  /// عدد مرات ظهور كل حديث ترهيب فعليًا.
  final Map<String, int> warningCounts;

  /// تعيينات الخانات القادمة بمفتاح «اليوم/الصلاة/الخانة».
  final Map<String, HadithAssignment> assignments;

  /// أحاديث خانات ظهرت وسُوّيت، بمفتاح الخانة نفسه. التسوية
  /// تمسح التعيين بعد حساب ظهوره، فبدون هذا السجل لا يعرف
  /// التخطيط التالي أن حديثًا سُلّم في صلاة اليوم أصلًا:
  /// فيتكرر داخل الصلاة/اليوم، ويُعامل أول حديث قادم كأول
  /// حديث رغم تسليم سابق. يُقصّ الأقدم من ثلاثين يومًا في
  /// التسوية.
  final Map<String, String> shownHadithBySlot;

  Map<String, dynamic> toJson() => {
    'encouragementCounts': encouragementCounts,
    'warningCounts': warningCounts,
    'assignments': {
      for (final e in assignments.entries) e.key: e.value.toJson(),
    },
    'shownHadithBySlot': shownHadithBySlot,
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
    final rawShown = json['shownHadithBySlot'];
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
      // غائب في النسخ الأقدم: يبدأ فارغًا، وأول إعادة جدولة
      // بعد التحديث قد تعامل أول حديث قادم كأول (ترغيب فقط)،
      // وهو الاتجاه الآمن.
      shownHadithBySlot: {
        if (rawShown is Map)
          for (final e in rawShown.entries)
            if (e.value is String) e.key.toString(): e.value as String,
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

  /// يحسب التعيينات التي ظهرت فعلًا ويمسحها، ويمسح التعيينات
  /// القديمة جدًا حتى لا تنمو الحالة بلا حد.
  ///
  /// بلا [activeSlotKeys]/[shownSlotKeys] يُفترض أن كل تعيين مرّ
  /// موعده قد ظهر. وبتمريرهما من المخطط تُصالَح التعيينات مع
  /// الخطة الحالية: ما في [shownSlotKeys] وحده يُحسب ظاهرًا، وما
  /// في [activeSlotKeys] وحده يبقى حاجزًا لحديثه، وما عداهما
  /// (خانة لم تعد في الخطة أو صلاة سُجّلت) يُمسح دون حساب ولا
  /// حجز، فلا يُعاقَب حديث لم يظهر ولا يُحبس عن خانات قائمة.
  void settle(
    DateTime now, {
    Set<String>? activeSlotKeys,
    Set<String>? shownSlotKeys,
  }) {
    final reconciling = activeSlotKeys != null || shownSlotKeys != null;
    final staleBefore = now.subtract(const Duration(days: 30));
    final done = <String>[];
    for (final entry in state.assignments.entries) {
      final assignment = entry.value;
      if (assignment.fireAt.isBefore(staleBefore)) {
        done.add(entry.key);
        continue;
      }
      final shown = reconciling
          ? (shownSlotKeys?.contains(entry.key) ?? false)
          : !assignment.fireAt.isAfter(now);
      if (shown) {
        // سجل الظاهر يبقى بعد مسح التعيين لمنع التكرار داخل
        // الصلاة/اليوم ومعرفة أن حديثًا سُلّم قبل الخانة القادمة.
        state.shownHadithBySlot[entry.key] = assignment.hadithId;
        final hadith = hadithById(assignment.hadithId);
        if (hadith != null) {
          final counts = hadith.tone == HadithTone.warning
              ? state.warningCounts
              : state.encouragementCounts;
          counts[hadith.id] = (counts[hadith.id] ?? 0) + 1;
          // حديث مسجد/جماعة ظهر اليوم يستهلك سقف اليوم، ولو
          // مُسح تعيينه الآن بالتسوية.
          if (hadith.mosqueOrJamaah) {
            _mosqueJamaahDays.add(_assignmentDayKey(entry.key, assignment));
          }
        }
        done.add(entry.key);
      } else if (reconciling &&
          !(activeSlotKeys?.contains(entry.key) ?? false)) {
        // خانة خرجت من الخطة قبل موعدها: لم تظهر، فلا حساب،
        // ومسحها يحرّر حديثها من الحجز.
        done.add(entry.key);
      }
    }
    for (final key in done) {
      state.assignments.remove(key);
    }
    // قصّ سجل الظاهر: خانة يومها قبل ثلاثين يومًا لا تؤثر في
    // منع تكرار اليوم ولا في أول حديث قادم.
    final staleDayKey = _dayKey(staleBefore);
    state.shownHadithBySlot.removeWhere((slotKey, _) {
      final dayPart = slotKey.split('/').first;
      return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dayPart) &&
          dayPart.compareTo(staleDayKey) < 0;
    });
  }

  /// يوم تعيين من مفتاح خانته «اليوم/الصلاة/الخانة»؛ مفاتيح
  /// أخرى (اختبارات) ترجع ليوم موعدها.
  String _assignmentDayKey(String slotKey, HadithAssignment assignment) {
    final datePart = slotKey.split('/').first;
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(datePart)
        ? datePart
        : _dayKey(assignment.fireAt);
  }

  /// هل استُهلك سقف المسجد/الجماعة في [date]، بتعيين قائم
  /// لخانة أخرى في اليوم نفسه أو بظهور سُوّي في هذا التخطيط؟
  bool _mosqueJamaahUsedOn(DateTime date, {required String excludingSlotKey}) {
    final dayKey = _dayKey(date);
    if (_mosqueJamaahDays.contains(dayKey)) return true;
    // تعيين قائم لخانة لاحقة اليوم (لم يصلها التخطيط بعد) يستهلك
    // السقف أيضًا؛ دون هذا قد يُختار حديث مسجد ثانٍ لخانة أبكر.
    for (final entry in state.assignments.entries) {
      if (entry.key == excludingSlotKey) continue;
      if (_assignmentDayKey(entry.key, entry.value) != dayKey) continue;
      if (hadithById(entry.value.hadithId)?.mosqueOrJamaah ?? false) {
        return true;
      }
    }
    // ظهور سُوّي في تخطيط سابق (مثيل محدّد جديد) يستهلك
    // سقف اليوم كذلك.
    for (final entry in state.shownHadithBySlot.entries) {
      if (entry.key == excludingSlotKey) continue;
      if (entry.key.split('/').first != dayKey) continue;
      if (hadithById(entry.value)?.mosqueOrJamaah ?? false) return true;
    }
    return false;
  }

  /// أحاديث مستعملة في يوم هذه الخانة نفسه (تعيين قادم أو
  /// ظهور سُوّي)، عدا الخانة نفسها. يوم الخانة من مفتاحها
  /// «اليوم/الصلاة/الخانة» وهو تاريخ الصلاة لا موعد الإطلاق
  /// (عشاء بعد منتصف الليل تتبع يومها). منع التكرار داخل
  /// الصلاة واليوم صلب: لا يُكسر عند نفاد السلة بالحجز،
  /// بل يرجع الاختيار بلا حديث إن لم يبقَ بديل صالح.
  Set<String> _sameDayHadithIds(String slotKey) {
    final dayPart = slotKey.split('/').first;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dayPart)) return const {};
    return {
      for (final entry in state.assignments.entries)
        if (entry.key != slotKey && entry.key.split('/').first == dayPart)
          entry.value.hadithId,
      for (final entry in state.shownHadithBySlot.entries)
        if (entry.key != slotKey && entry.key.split('/').first == dayPart)
          entry.value,
    };
  }

  /// يختار حديث خانة تنبيه، أو يعيد تعيينها السابق كما هو.
  ///
  /// [hadithOrdinal] ترتيب هذا الحديث بين أحاديث الصلاة
  /// المُسلَّمة فعلًا (٠ = أول حديث يصل، ولو لم يكن خانة +٥).
  PrayerHadith? pick({
    required String slotKey,
    required PrayerId prayer,
    required DateTime date,
    required DateTime fireAt,
    required int hadithOrdinal,
    bool windowExpired = false,
    bool previousPrayerMissed = false,
  }) {
    final sameDayIds = _sameDayHadithIds(slotKey);
    bool eligible(PrayerHadith h) =>
        !sameDayIds.contains(h.id) &&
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
        // المواقيت قد تكون تحرّكت (موقع/مصدر/تعديل) منذ التعيين؛
        // التسوية وسقف المسجد يتبعان موعد الخانة الحالي لا القديم.
        if (existing.fireAt != fireAt) {
          state.assignments[slotKey] = HadithAssignment(
            hadithId: hadith.id,
            fireAt: fireAt,
          );
        }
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

    // المسجد والجماعة مرة واحدة يوميًا كحد أقصى إن وُجد بديل،
    // شاملًا تعيينات قائمة لخانات أخرى في اليوم نفسه.
    if (_mosqueJamaahUsedOn(date, excludingSlotKey: slotKey)) {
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

    // المحجوز لخانات قادمة يُحسب في العدّ كأنه ظهر: دون ذلك
    // يبقى حديث محجوز لعدة خانات في الأسبوع «الأقل ظهورًا»
    // فيُختار مرارًا، وعند نفاد السلة بالحجز يتكرر متتاليًا
    // داخل الصلاة الواحدة.
    final reservedCounts = <String, int>{};
    for (final entry in state.assignments.entries) {
      if (entry.key == slotKey) continue;
      reservedCounts[entry.value.hadithId] =
          (reservedCounts[entry.value.hadithId] ?? 0) + 1;
    }
    int effectiveCount(PrayerHadith h) =>
        (counts[h.id] ?? 0) + (reservedCounts[h.id] ?? 0);

    // الأقل ظهورًا وحجزًا أولًا (غير الظاهر قبل الظاهر)،
    // وعشوائي بين المتساوين: نفاد السلة يرفع الحد الأدنى
    // فتبدأ دورة جديدة دون إعادة ضبط صريحة.
    final minCount = candidates
        .map(effectiveCount)
        .reduce((a, b) => a < b ? a : b);
    final least = candidates
        .where((h) => effectiveCount(h) == minCount)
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
