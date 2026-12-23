// ورد القرآن والختمة: نماذج ومنطق نقي على المصحف المدني
// (٦٠٤ صفحات، ٣٠ جزءًا). الموضع هو «الصفحة التالية للقراءة»
// ١..٦٠٤؛ قراءة صفحة ٦٠٤ تُتمّ ختمة وتعود بالموضع إلى ١.
// سجل الأيام صفحات مقروءة في كل يوم، ومنه الإيقاع والسلسلة
// وتقدير الإتمام. لا نص قرآني في التطبيق: تتبّع فقط.
import '../records/prayer_record.dart'
    show dateKeyOf, tryDateFromKey, addCalendarDays, calendarDaysBetween;

/// صفحات المصحف المدني.
const mushafPages = 604;

/// أقصى صفحات تُسجَّل في يوم واحد (عشر ختمات). يوافق حدّ
/// استيراد النسخة الاحتياطية، فلا ينتج عدد مخصص نسخة لا
/// تُستورد.
const maxWirdDayPages = mushafPages * 10;

/// صفحات الجزء تقريبًا عند تحويل هدف بالأجزاء (٦٠٤/٣٠).
const pagesPerJuz = 20;

/// سورة وصفحة بدايتها في المصحف المدني.
class SurahInfo {
  const SurahInfo(this.number, this.name, this.startPage);

  final int number;
  final String name;
  final int startPage;
}

/// السور الـ١١٤ وصفحات بدايتها (المصحف المدني ٦٠٤ صفحات).
const surahs = <SurahInfo>[
  SurahInfo(1, 'الفاتحة', 1),
  SurahInfo(2, 'البقرة', 2),
  SurahInfo(3, 'آل عمران', 50),
  SurahInfo(4, 'النساء', 77),
  SurahInfo(5, 'المائدة', 106),
  SurahInfo(6, 'الأنعام', 128),
  SurahInfo(7, 'الأعراف', 151),
  SurahInfo(8, 'الأنفال', 177),
  SurahInfo(9, 'التوبة', 187),
  SurahInfo(10, 'يونس', 208),
  SurahInfo(11, 'هود', 221),
  SurahInfo(12, 'يوسف', 235),
  SurahInfo(13, 'الرعد', 249),
  SurahInfo(14, 'إبراهيم', 255),
  SurahInfo(15, 'الحجر', 262),
  SurahInfo(16, 'النحل', 267),
  SurahInfo(17, 'الإسراء', 282),
  SurahInfo(18, 'الكهف', 293),
  SurahInfo(19, 'مريم', 305),
  SurahInfo(20, 'طه', 312),
  SurahInfo(21, 'الأنبياء', 322),
  SurahInfo(22, 'الحج', 332),
  SurahInfo(23, 'المؤمنون', 342),
  SurahInfo(24, 'النور', 350),
  SurahInfo(25, 'الفرقان', 359),
  SurahInfo(26, 'الشعراء', 367),
  SurahInfo(27, 'النمل', 377),
  SurahInfo(28, 'القصص', 385),
  SurahInfo(29, 'العنكبوت', 396),
  SurahInfo(30, 'الروم', 404),
  SurahInfo(31, 'لقمان', 411),
  SurahInfo(32, 'السجدة', 415),
  SurahInfo(33, 'الأحزاب', 418),
  SurahInfo(34, 'سبأ', 428),
  SurahInfo(35, 'فاطر', 434),
  SurahInfo(36, 'يس', 440),
  SurahInfo(37, 'الصافات', 446),
  SurahInfo(38, 'ص', 453),
  SurahInfo(39, 'الزمر', 458),
  SurahInfo(40, 'غافر', 467),
  SurahInfo(41, 'فصلت', 477),
  SurahInfo(42, 'الشورى', 483),
  SurahInfo(43, 'الزخرف', 489),
  SurahInfo(44, 'الدخان', 496),
  SurahInfo(45, 'الجاثية', 499),
  SurahInfo(46, 'الأحقاف', 502),
  SurahInfo(47, 'محمد', 507),
  SurahInfo(48, 'الفتح', 511),
  SurahInfo(49, 'الحجرات', 515),
  SurahInfo(50, 'ق', 518),
  SurahInfo(51, 'الذاريات', 520),
  SurahInfo(52, 'الطور', 523),
  SurahInfo(53, 'النجم', 526),
  SurahInfo(54, 'القمر', 528),
  SurahInfo(55, 'الرحمن', 531),
  SurahInfo(56, 'الواقعة', 534),
  SurahInfo(57, 'الحديد', 537),
  SurahInfo(58, 'المجادلة', 542),
  SurahInfo(59, 'الحشر', 545),
  SurahInfo(60, 'الممتحنة', 549),
  SurahInfo(61, 'الصف', 551),
  SurahInfo(62, 'الجمعة', 553),
  SurahInfo(63, 'المنافقون', 554),
  SurahInfo(64, 'التغابن', 556),
  SurahInfo(65, 'الطلاق', 558),
  SurahInfo(66, 'التحريم', 560),
  SurahInfo(67, 'الملك', 562),
  SurahInfo(68, 'القلم', 564),
  SurahInfo(69, 'الحاقة', 566),
  SurahInfo(70, 'المعارج', 568),
  SurahInfo(71, 'نوح', 570),
  SurahInfo(72, 'الجن', 572),
  SurahInfo(73, 'المزمل', 574),
  SurahInfo(74, 'المدثر', 575),
  SurahInfo(75, 'القيامة', 577),
  SurahInfo(76, 'الإنسان', 578),
  SurahInfo(77, 'المرسلات', 580),
  SurahInfo(78, 'النبأ', 582),
  SurahInfo(79, 'النازعات', 583),
  SurahInfo(80, 'عبس', 585),
  SurahInfo(81, 'التكوير', 586),
  SurahInfo(82, 'الانفطار', 587),
  SurahInfo(83, 'المطففين', 587),
  SurahInfo(84, 'الانشقاق', 589),
  SurahInfo(85, 'البروج', 590),
  SurahInfo(86, 'الطارق', 591),
  SurahInfo(87, 'الأعلى', 591),
  SurahInfo(88, 'الغاشية', 592),
  SurahInfo(89, 'الفجر', 593),
  SurahInfo(90, 'البلد', 594),
  SurahInfo(91, 'الشمس', 595),
  SurahInfo(92, 'الليل', 595),
  SurahInfo(93, 'الضحى', 596),
  SurahInfo(94, 'الشرح', 596),
  SurahInfo(95, 'التين', 597),
  SurahInfo(96, 'العلق', 597),
  SurahInfo(97, 'القدر', 598),
  SurahInfo(98, 'البينة', 598),
  SurahInfo(99, 'الزلزلة', 599),
  SurahInfo(100, 'العاديات', 599),
  SurahInfo(101, 'القارعة', 600),
  SurahInfo(102, 'التكاثر', 600),
  SurahInfo(103, 'العصر', 601),
  SurahInfo(104, 'الهمزة', 601),
  SurahInfo(105, 'الفيل', 601),
  SurahInfo(106, 'قريش', 602),
  SurahInfo(107, 'الماعون', 602),
  SurahInfo(108, 'الكوثر', 602),
  SurahInfo(109, 'الكافرون', 603),
  SurahInfo(110, 'النصر', 603),
  SurahInfo(111, 'المسد', 603),
  SurahInfo(112, 'الإخلاص', 604),
  SurahInfo(113, 'الفلق', 604),
  SurahInfo(114, 'الناس', 604),
];

/// صفحة بداية كل جزء (الجزء ١ يبدأ صفحة ١).
const juzStartPages = <int>[
  1, 22, 42, 62, 82, 102, 121, 142, 162, 182, //
  201, 222, 242, 262, 282, 302, 322, 342, 362, 382, //
  402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
];

int _clampPage(int page) => page.clamp(1, mushafPages);

/// السورة التي تقع فيها [page] (آخر سورة بدأت عندها أو قبلها).
SurahInfo surahForPage(int page) {
  final p = _clampPage(page);
  var result = surahs.first;
  for (final surah in surahs) {
    if (surah.startPage > p) break;
    result = surah;
  }
  return result;
}

/// الجزء الذي تقع فيه [page] (١..٣٠).
int juzForPage(int page) {
  final p = _clampPage(page);
  var juz = 1;
  for (var i = 0; i < juzStartPages.length; i++) {
    if (juzStartPages[i] > p) break;
    juz = i + 1;
  }
  return juz;
}

/// صفحة بداية جزء [juz] (١..٣٠).
int juzStartPage(int juz) => juzStartPages[juz.clamp(1, 30) - 1];

/// حالة الورد: الموضع التالي للقراءة وعدد الختمات المتمة
/// وبداية الختمة الحالية (للعرض فقط).
class WirdState {
  const WirdState({
    this.nextPage = 1,
    this.completedKhatmas = 0,
    this.khatmaStartedAt,
  });

  /// الصفحة التالية للقراءة (١..٦٠٤).
  final int nextPage;

  /// ختمات أُتمّت منذ بدء التتبع (أو كما ضبطها المستخدم).
  final int completedKhatmas;

  /// متى بدأت الختمة الحالية إن عُرف.
  final DateTime? khatmaStartedAt;

  /// صفحات أُنجزت من الختمة الحالية.
  int get pagesDoneInKhatma => nextPage - 1;

  /// صفحات باقية لإتمام الختمة الحالية.
  int get pagesRemaining => mushafPages - pagesDoneInKhatma;

  /// نسبة إنجاز الختمة الحالية (٠..١).
  double get khatmaProgress => pagesDoneInKhatma / mushafPages;

  SurahInfo get surah => surahForPage(nextPage);
  int get juz => juzForPage(nextPage);

  WirdState copyWith({
    int? nextPage,
    int? completedKhatmas,
    DateTime? khatmaStartedAt,
    bool clearStartedAt = false,
  }) {
    return WirdState(
      nextPage: nextPage ?? this.nextPage,
      completedKhatmas: completedKhatmas ?? this.completedKhatmas,
      khatmaStartedAt: clearStartedAt
          ? null
          : (khatmaStartedAt ?? this.khatmaStartedAt),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WirdState &&
      other.nextPage == nextPage &&
      other.completedKhatmas == completedKhatmas &&
      other.khatmaStartedAt == khatmaStartedAt;

  @override
  int get hashCode => Object.hash(nextPage, completedKhatmas, khatmaStartedAt);
}

/// تقدّم بالموضع [pages] صفحة (موجب قراءة، سالب تراجع)،
/// مع التفاف الختمة عند ٦٠٤ وعدّها، وفكّ الالتفاف عند
/// التراجع عبر بداية ختمة (لا ينقص العدّ عن صفر).
WirdState advanceWird(WirdState state, int pages, {DateTime? now}) {
  if (pages == 0) return state;
  // موضع مطلق: ختمات متمة × ٦٠٤ + منجز الحالية.
  var absolute =
      state.completedKhatmas * mushafPages + state.pagesDoneInKhatma + pages;
  if (absolute < 0) absolute = 0;
  final completed = absolute ~/ mushafPages;
  final doneInKhatma = absolute % mushafPages;
  final startedAt = completed != state.completedKhatmas
      ? (pages > 0 ? now : state.khatmaStartedAt)
      : state.khatmaStartedAt;
  return WirdState(
    nextPage: doneInKhatma + 1,
    completedKhatmas: completed,
    khatmaStartedAt: startedAt,
  );
}

/// سجل يوم واحد: صفحات قُرئت فيه.
class WirdDayEntry {
  const WirdDayEntry({
    required this.dateKey,
    required this.pages,
    required this.recordedAt,
  });

  final String dateKey;
  final int pages;
  final DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      other is WirdDayEntry &&
      other.dateKey == dateKey &&
      other.pages == pages &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(dateKey, pages, recordedAt);
}

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// صفحات يوم بعينه من السجل (٠ إن غاب).
int wirdPagesOn(List<WirdDayEntry> entries, DateTime date) {
  final key = dateKeyOf(date);
  for (final entry in entries) {
    if (entry.dateKey == key) return entry.pages < 0 ? 0 : entry.pages;
  }
  return 0;
}

/// هدف صفحات يوم بعد قصّه لما يمكن تطبيقه فعلًا: بين صفر
/// و[maxWirdDayPages]، وتراجع لا يتجاوز ما بلغه الموضع
/// المطلق. دون القصّ الأخير يصفّر تعديلُ يومٍ سابق الموضعَ
/// عند صفر فيضيع جزء من التراجع، ثم تعيد إعادةُ اليوم
/// كاملةً صفحاتٍ وهمية لم تُقرأ.
int wirdDayPagesTarget({
  required WirdState state,
  required int existingPages,
  required int requestedPages,
}) {
  final existing = existingPages < 0 ? 0 : existingPages;
  var target = requestedPages.clamp(0, maxWirdDayPages);
  final absolute =
      state.completedKhatmas * mushafPages + state.pagesDoneInKhatma;
  final minTarget = existing - absolute;
  if (target < minTarget) target = minTarget;
  return target;
}

/// مجموع صفحات آخر [days] يومًا شاملًا [today].
int wirdPagesInLastDays(
  List<WirdDayEntry> entries,
  DateTime today, {
  int days = 30,
}) {
  final startKey = dateKeyOf(addCalendarDays(_dayOnly(today), -(days - 1)));
  final todayKey = dateKeyOf(today);
  return entries
      .where(
        (e) =>
            e.dateKey.compareTo(startKey) >= 0 &&
            e.dateKey.compareTo(todayKey) <= 0,
      )
      .fold(0, (sum, e) => sum + (e.pages < 0 ? 0 : e.pages));
}

/// أيام آخر [days] يومًا (الأقدم أولًا) بصفحات كل يوم،
/// للرسم التاريخي؛ الأيام بلا سجل صفر.
List<({DateTime date, int pages})> wirdHistory(
  List<WirdDayEntry> entries,
  DateTime today, {
  int days = 30,
}) {
  final byKey = {for (final e in entries) e.dateKey: e.pages < 0 ? 0 : e.pages};
  final start = addCalendarDays(_dayOnly(today), -(days - 1));
  return [
    for (var i = 0; i < days; i++)
      (
        date: addCalendarDays(start, i),
        pages: byKey[dateKeyOf(addCalendarDays(start, i))] ?? 0,
      ),
  ];
}

/// سلسلة أيام متتالية فيها قراءة، منتهية اليوم أو أمس
/// (اليوم لم ينتهِ بعد فلا يكسر السلسلة قبل القراءة).
int wirdStreak(List<WirdDayEntry> entries, DateTime today) {
  final byKey = {for (final e in entries) e.dateKey: e.pages < 0 ? 0 : e.pages};
  var cursor = _dayOnly(today);
  if ((byKey[dateKeyOf(cursor)] ?? 0) <= 0) {
    cursor = addCalendarDays(cursor, -1);
  }
  var streak = 0;
  while ((byKey[dateKeyOf(cursor)] ?? 0) > 0) {
    streak++;
    cursor = addCalendarDays(cursor, -1);
  }
  return streak;
}

/// إيقاع القراءة: متوسط صفحات اليوم في آخر [days] يومًا،
/// مقسومًا على الأيام منذ أول سجل داخل النافذة (لا على
/// النافذة كلها إن بدأ التتبع حديثًا). null بلا سجل.
double? wirdPacePerDay(
  List<WirdDayEntry> entries,
  DateTime today, {
  int days = 14,
}) {
  final start = addCalendarDays(_dayOnly(today), -(days - 1));
  DateTime? first;
  var total = 0;
  for (final entry in entries) {
    if (entry.pages <= 0) continue;
    final date = tryDateFromKey(entry.dateKey);
    if (date == null) continue;
    if (date.isBefore(start) || date.isAfter(_dayOnly(today))) continue;
    total += entry.pages;
    if (first == null || date.isBefore(first)) first = date;
  }
  if (first == null || total == 0) return null;
  final spanDays = calendarDaysBetween(first, _dayOnly(today)) + 1;
  return total / spanDays;
}

/// تاريخ إتمام الختمة المتوقع بالإيقاع الحالي، أو بالهدف
/// اليومي إن غاب الإيقاع. null إن تعذّر التقدير.
DateTime? wirdExpectedFinish(
  WirdState state,
  List<WirdDayEntry> entries,
  DateTime today, {
  required int dailyGoalPages,
}) {
  final pace = wirdPacePerDay(entries, today);
  final rate = (pace != null && pace > 0)
      ? pace
      : (dailyGoalPages > 0 ? dailyGoalPages.toDouble() : null);
  if (rate == null) return null;
  // قراءة اليوم إن تمّت تُحسب ضمن الإيقاع؛ الأيام الباقية
  // بعد اليوم الحالي.
  final daysNeeded = (state.pagesRemaining / rate).ceil();
  return addCalendarDays(_dayOnly(today), daysNeeded);
}
