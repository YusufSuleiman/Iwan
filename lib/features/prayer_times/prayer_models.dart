// نماذج مواقيت الصلاة وإعداداتها، مشتركة بين مصدرَي المواقيت
// (الحساب على الجهاز وAlAdhan API).

enum PrayerId {
  fajr('الفجر'),
  sunrise('الشروق'),
  dhuhr('الظهر'),
  asr('العصر'),
  maghrib('المغرب'),
  isha('العشاء');

  const PrayerId(this.arabicName);
  final String arabicName;

  /// الصلوات الخمس المفروضة (الشروق حدّ لوقت الفجر، ليس صلاة سادسة).
  static const obligatory = [fajr, dhuhr, asr, maghrib, isha];
}

enum PrayerTimesSourceKind {
  api('AlAdhan API'),
  local('حساب على الجهاز');

  const PrayerTimesSourceKind(this.arabicName);
  final String arabicName;
}

enum AsrMadhab {
  majority('الجمهور', 0),
  hanafi('الحنفية', 1);

  const AsrMadhab(this.arabicName, this.aladhanSchool);
  final String arabicName;

  /// قيمة `school` في AlAdhan API.
  final int aladhanSchool;
}

enum NumeralSystem {
  arabicIndic('عربية مشرقية ٠١٢٣'),
  western('غربية 0123');

  const NumeralSystem(this.arabicName);
  final String arabicName;
}

enum LocationMode { gps, manual }

/// ثيم ألوان التطبيق. الزمردي هو الافتراضي وهوية إيوان الأصلية؛
/// سماء قوس اليوم مستقلة عن الثيم وتتبع وقت الصلاة.
enum IwanThemeId {
  emerald('الزمردي', 'الحالي — الافتراضي'),
  andalusi('الأندلسي', 'زليج وقرميد'),
  layli('الليلي', 'سماء وهلال'),
  manuscript('المخطوطة', 'ورق وحبر'),
  violet('البنفسجي', 'برقوقي ووردي');

  const IwanThemeId(this.arabicName, this.tagline);
  final String arabicName;
  final String tagline;
}

/// خط التطبيق: اختيار واحد يطبق على التطبيق كله حفاظًا
/// على التناسق. خط النظام هو الافتراضي حتى لا يتغير شكل
/// التطبيق على المستخدم فجأة؛ والمراعي هو الموصى به.
/// الخطوط المضمّنة كلها بترخيص OFL المفتوح (انظر
/// assets/fonts/LICENSES.md).
enum IwanFontId {
  system('خط النظام', 'الافتراضي', null),
  almarai('المراعي', 'عصري — موصى به', 'Almarai'),
  arefRuqaa('عارف رقعة', 'رقعة مزخرفة', 'ArefRuqaa'),
  amiri('أميري', 'نسخ كلاسيكي', 'Amiri'),
  readexPro('ريديكس برو', 'مقروئية عالية', 'ReadexPro'),
  cairo('القاهرة', 'هندسي حديث', 'Cairo'),
  tajawal('تجوّل', 'بسيط هادئ', 'Tajawal'),
  notoKufi('نوتو كوفي', 'كوفي عصري', 'NotoKufiArabic'),
  mirza('ميرزا', 'رقعة هادئة', 'Mirza');

  const IwanFontId(this.arabicName, this.tagline, this.fontFamily);
  final String arabicName;
  final String tagline;

  /// اسم عائلة الخط في pubspec؛ null لخط النظام.
  final String? fontFamily;
}

/// إيقاع الصدقة: أسبوعي في يوم مختار، أو شهري.
enum CharityCadence {
  weekly('أسبوعيًا'),
  monthly('شهريًا');

  const CharityCadence(this.arabicName);
  final String arabicName;
}

/// وحدة هدف الورد اليومي: صفحات أو أجزاء (الجزء ≈ ٢٠ صفحة).
enum WirdGoalUnit {
  pages('صفحات'),
  ajza('أجزاء');

  const WirdGoalUnit(this.arabicName);
  final String arabicName;
}

/// نمط تذكيرات الصلاة. المتوازن هو الافتراضي المحسوم في الخطة.
enum ReminderPattern {
  balanced('المتوازن'),
  gentle('الهادئ'),
  intensive('المكثّف');

  const ReminderPattern(this.arabicName);
  final String arabicName;

  String get description => switch (this) {
    ReminderPattern.balanced =>
      'عند الأذان، وبعد ٣٠ دقيقة، وقبل نهاية الوقت بـ٣٠ و١٥ دقيقة',
    ReminderPattern.gentle => 'عند الأذان، وقبل نهاية الوقت بـ٣٠ دقيقة',
    ReminderPattern.intensive => 'عند الأذان، ثم كل ٣٠ دقيقة حتى نهاية الوقت',
  };
}

/// طريقة حساب: رقمها في AlAdhan ومفتاحها في مكتبة الحساب المحلي.
class CalculationMethodOption {
  const CalculationMethodOption({
    required this.id,
    required this.arabicName,
    required this.aladhanMethod,
  });

  final String id;
  final String arabicName;
  final int aladhanMethod;

  static const egyptian = CalculationMethodOption(
    id: 'egyptian',
    arabicName: 'الهيئة المصرية العامة للمساحة',
    aladhanMethod: 5,
  );
  static const muslimWorldLeague = CalculationMethodOption(
    id: 'mwl',
    arabicName: 'رابطة العالم الإسلامي',
    aladhanMethod: 3,
  );
  static const isna = CalculationMethodOption(
    id: 'isna',
    arabicName: 'أمريكا الشمالية (ISNA)',
    aladhanMethod: 2,
  );
  static const ummAlQura = CalculationMethodOption(
    id: 'umm_al_qura',
    arabicName: 'أم القرى — مكة المكرمة',
    aladhanMethod: 4,
  );
  static const karachi = CalculationMethodOption(
    id: 'karachi',
    arabicName: 'جامعة العلوم الإسلامية — كراتشي',
    aladhanMethod: 1,
  );
  static const diyanet = CalculationMethodOption(
    id: 'diyanet',
    arabicName: 'الشؤون الدينية التركية (ديانت)',
    aladhanMethod: 13,
  );

  static const all = [
    egyptian,
    muslimWorldLeague,
    isna,
    ummAlQura,
    karachi,
    diyanet,
  ];

  static CalculationMethodOption byId(String? id) =>
      all.firstWhere((m) => m.id == id, orElse: () => egyptian);
}

/// مواقيت يوم واحد. الأوقات بالتوقيت المحلي للمكان المعروض.
class DayPrayerTimes {
  const DayPrayerTimes({
    required this.date,
    required this.times,
    this.hijriLabel,
  });

  /// تاريخ اليوم (السنة/الشهر/اليوم فقط ذات معنى).
  final DateTime date;
  final Map<PrayerId, DateTime> times;

  /// مثل «٩ رجب ١٤٤٨ هـ» إن توفّر من المصدر.
  final String? hijriLabel;

  DateTime operator [](PrayerId prayer) => times[prayer]!;

  DayPrayerTimes adjusted(Map<PrayerId, int> adjustments) {
    if (adjustments.values.every((v) => v == 0)) return this;
    return DayPrayerTimes(
      date: date,
      hijriLabel: hijriLabel,
      times: {
        for (final entry in times.entries)
          entry.key: entry.value.add(
            Duration(minutes: adjustments[entry.key] ?? 0),
          ),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'date': _dateKey(date),
    'hijri': hijriLabel,
    'times': {
      for (final entry in times.entries)
        entry.key.name:
            '${entry.value.hour.toString().padLeft(2, '0')}:'
            '${entry.value.minute.toString().padLeft(2, '0')}',
    },
  };

  static DayPrayerTimes fromJson(Map<String, dynamic> json) {
    final parts = (json['date'] as String).split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    final rawTimes = json['times'] as Map<String, dynamic>;
    return DayPrayerTimes(
      date: date,
      hijriLabel: json['hijri'] as String?,
      times: {
        for (final prayer in PrayerId.values)
          prayer: _parseTime(date, rawTimes[prayer.name] as String),
      },
    );
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseTime(DateTime date, String hhmm) {
    final parts = hhmm.split(':');
    return DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }
}

/// إعدادات المستخدم المؤثرة في المواقيت والعرض.
class AppSettings {
  const AppSettings({
    this.source = PrayerTimesSourceKind.api,
    this.method = CalculationMethodOption.egyptian,
    this.madhab = AsrMadhab.majority,
    this.numerals = NumeralSystem.arabicIndic,
    this.locationMode = LocationMode.gps,
    this.city = 'Cairo',
    this.country = 'Egypt',
    this.latitude,
    this.longitude,
    this.adjustments = const {},
    this.remindersEnabled = true,
    this.reminderPattern = ReminderPattern.balanced,
    this.hadithEnabled = true,
    this.mosqueJamaahHadithEnabled = true,
    this.qadaReminderEnabled = false,
    this.qadaReminderHour = 20,
    this.charityCadence = CharityCadence.weekly,
    this.charityWeekday = DateTime.friday,
    this.charityMonthDay = 1,
    this.fastingMonThu = true,
    this.fastingWhiteDays = true,
    this.fastingWeekly = false,
    this.fastingWeekday = DateTime.monday,
    this.fastingMonthly = false,
    this.fastingMonthlyTarget = 3,
    this.hijriAdjustment = 0,
    this.worshipRemindersEnabled = false,
    this.lateThresholdMinutes = defaultLateThresholdMinutes,
    this.themeId = IwanThemeId.emerald,
    this.wirdDailyGoalPages = 5,
    this.wirdGoalUnit = WirdGoalUnit.pages,
    this.wirdReminderEnabled = false,
    this.wirdReminderHour = 20,
    this.sunnahEnabled = false,
    this.sunnahDhuhrBeforeRakats = 4,
    this.fontId = IwanFontId.system,
  });

  final PrayerTimesSourceKind source;
  final CalculationMethodOption method;
  final AsrMadhab madhab;
  final NumeralSystem numerals;
  final LocationMode locationMode;
  final String city;
  final String country;

  /// إحداثيات GPS الأخيرة إن توفّرت؛ بدونها تُستخدم المدينة اليدوية
  /// (القاهرة افتراضيًا) حتى يعمل التطبيق من أول تشغيل.
  final double? latitude;
  final double? longitude;

  /// تعديل يدوي بالدقائق لكل صلاة، يُطبَّق على المصدرين.
  final Map<PrayerId, int> adjustments;

  /// تذكيرات الصلاة: مفتاح عام ونمط (المتوازن افتراضيًا).
  final bool remindersEnabled;
  final ReminderPattern reminderPattern;

  /// حديث مع تنبيهات الصلاة بعد الأذان؛ مفتوح افتراضيًا.
  final bool hadithEnabled;

  /// أحاديث المسجد والجماعة ضمن تنبيهات الحديث؛ إغلاقها
  /// لمن يصلي في بيته أو له عذر حتى لا تُقرأ لومًا.
  final bool mosqueJamaahHadithEnabled;

  /// تذكير قضاء اختياري مسائي ثلاث مرات أسبوعيًا؛
  /// مقفل افتراضيًا.
  final bool qadaReminderEnabled;
  final int qadaReminderHour;

  /// الصدقة: إيقاع أسبوعي (يوم مختار، الجمعة افتراضيًا) أو شهري
  /// (يوم من الشهر). لا تُسجَّل مبالغ إطلاقًا.
  final CharityCadence charityCadence;
  final int charityWeekday;
  final int charityMonthDay;

  /// أنماط الصيام المفعّلة؛ يمكن الجمع بينها.
  final bool fastingMonThu;
  final bool fastingWhiteDays;
  final bool fastingWeekly;
  final int fastingWeekday;

  /// هدف شهري: عدد أيام صيام في الشهر الميلادي.
  final bool fastingMonthly;
  final int fastingMonthlyTarget;

  /// تعديل التاريخ الهجري الحسابي ±١ يوم لمطابقة رؤية البلد.
  final int hijriAdjustment;

  /// تذكيرات العبادات (صباح يوم الصيام ويوم الصدقة).
  /// مغلقة افتراضيًا حتى لا تفاجئ المستخدم؛ تُفعَّل من شاشة العبادات.
  final bool worshipRemindersEnabled;

  /// بعد كم دقيقة من الأذان تُعدّ الظهر والعصر والمغرب
  /// «متأخرة في وقتها». الفجر والعشاء لهما قاعدتان تلقائيتان
  /// (الشروق وثلث الليل) لا يدخل فيهما هذا الحدّ.
  final int lateThresholdMinutes;

  /// ثيم الألوان المختار من الإعدادات.
  final IwanThemeId themeId;

  /// ورد القرآن: هدف يومي بالصفحات دائمًا (وحدة العرض
  /// صفحات/أجزاء)، وتذكير مسائي اختياري إن لم يكتمل الهدف.
  final int wirdDailyGoalPages;
  final WirdGoalUnit wirdGoalUnit;
  final bool wirdReminderEnabled;
  final int wirdReminderHour;

  /// تتبع السنن والنوافل اليومية (الرواتب والضحى والوتر).
  /// مغلق افتراضيًا: عند إغلاقه لا تظهر السنن في أي شاشة
  /// ولا تدخل أي نسبة؛ وإحصاؤها منفصل عن الفرائض دائمًا.
  final bool sunnahEnabled;

  /// ركعات راتبة الظهر القبلية: أربع (الافتراضي، فيكتمل
  /// مجموع الرواتب اثنتي عشرة ركعة) أو ركعتان.
  final int sunnahDhuhrBeforeRakats;

  /// خط التطبيق كله؛ خط النظام افتراضيًا.
  final IwanFontId fontId;

  static const defaultLateThresholdMinutes = 40;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// إحداثيات القاهرة كاحتياط للحساب المحلي عند غياب GPS
  /// واختيار مدينة لا نعرف إحداثياتها.
  static const fallbackLatitude = 30.0444;
  static const fallbackLongitude = 31.2357;

  double get effectiveLatitude => latitude ?? fallbackLatitude;
  double get effectiveLongitude => longitude ?? fallbackLongitude;

  int adjustmentFor(PrayerId prayer) => adjustments[prayer] ?? 0;

  AppSettings copyWith({
    PrayerTimesSourceKind? source,
    CalculationMethodOption? method,
    AsrMadhab? madhab,
    NumeralSystem? numerals,
    LocationMode? locationMode,
    String? city,
    String? country,
    double? latitude,
    double? longitude,
    Map<PrayerId, int>? adjustments,
    bool? remindersEnabled,
    ReminderPattern? reminderPattern,
    bool? hadithEnabled,
    bool? mosqueJamaahHadithEnabled,
    bool? qadaReminderEnabled,
    int? qadaReminderHour,
    CharityCadence? charityCadence,
    int? charityWeekday,
    int? charityMonthDay,
    bool? fastingMonThu,
    bool? fastingWhiteDays,
    bool? fastingWeekly,
    int? fastingWeekday,
    bool? fastingMonthly,
    int? fastingMonthlyTarget,
    int? hijriAdjustment,
    bool? worshipRemindersEnabled,
    int? lateThresholdMinutes,
    IwanThemeId? themeId,
    int? wirdDailyGoalPages,
    WirdGoalUnit? wirdGoalUnit,
    bool? wirdReminderEnabled,
    int? wirdReminderHour,
    bool? sunnahEnabled,
    int? sunnahDhuhrBeforeRakats,
    IwanFontId? fontId,
    bool clearCoordinates = false,
  }) {
    return AppSettings(
      source: source ?? this.source,
      method: method ?? this.method,
      madhab: madhab ?? this.madhab,
      numerals: numerals ?? this.numerals,
      locationMode: locationMode ?? this.locationMode,
      city: city ?? this.city,
      country: country ?? this.country,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      adjustments: adjustments ?? this.adjustments,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderPattern: reminderPattern ?? this.reminderPattern,
      hadithEnabled: hadithEnabled ?? this.hadithEnabled,
      mosqueJamaahHadithEnabled:
          mosqueJamaahHadithEnabled ?? this.mosqueJamaahHadithEnabled,
      qadaReminderEnabled: qadaReminderEnabled ?? this.qadaReminderEnabled,
      qadaReminderHour: qadaReminderHour ?? this.qadaReminderHour,
      charityCadence: charityCadence ?? this.charityCadence,
      charityWeekday: charityWeekday ?? this.charityWeekday,
      charityMonthDay: charityMonthDay ?? this.charityMonthDay,
      fastingMonThu: fastingMonThu ?? this.fastingMonThu,
      fastingWhiteDays: fastingWhiteDays ?? this.fastingWhiteDays,
      fastingWeekly: fastingWeekly ?? this.fastingWeekly,
      fastingWeekday: fastingWeekday ?? this.fastingWeekday,
      fastingMonthly: fastingMonthly ?? this.fastingMonthly,
      fastingMonthlyTarget: fastingMonthlyTarget ?? this.fastingMonthlyTarget,
      hijriAdjustment: hijriAdjustment ?? this.hijriAdjustment,
      worshipRemindersEnabled:
          worshipRemindersEnabled ?? this.worshipRemindersEnabled,
      lateThresholdMinutes: lateThresholdMinutes ?? this.lateThresholdMinutes,
      themeId: themeId ?? this.themeId,
      wirdDailyGoalPages: wirdDailyGoalPages ?? this.wirdDailyGoalPages,
      wirdGoalUnit: wirdGoalUnit ?? this.wirdGoalUnit,
      wirdReminderEnabled: wirdReminderEnabled ?? this.wirdReminderEnabled,
      wirdReminderHour: wirdReminderHour ?? this.wirdReminderHour,
      sunnahEnabled: sunnahEnabled ?? this.sunnahEnabled,
      sunnahDhuhrBeforeRakats:
          sunnahDhuhrBeforeRakats ?? this.sunnahDhuhrBeforeRakats,
      fontId: fontId ?? this.fontId,
    );
  }

  /// بصمة الإعدادات المؤثرة في جلب API، لتحديد صلاحية النسخة المخزّنة.
  /// التعديلات بالدقائق والأرقام لا تدخل فيها لأنها تُطبَّق عند العرض.
  String get apiCacheSignature {
    // إحداثيات معروفة (GPS أو مدينة من القائمة) تتقدم على الاسم،
    // فتتطابق بصمة الكاش مع ما يُطلب فعلًا من الخدمة.
    final location = hasCoordinates
        ? 'coords:${latitude!.toStringAsFixed(3)},'
              '${longitude!.toStringAsFixed(3)}'
        : 'city:${city.trim().toLowerCase()},'
              '${country.trim().toLowerCase()}';
    return '$location|method:${method.aladhanMethod}'
        '|school:${madhab.aladhanSchool}';
  }

  Map<String, dynamic> toJson() => {
    'source': source.name,
    'method': method.id,
    'madhab': madhab.name,
    'numerals': numerals.name,
    'locationMode': locationMode.name,
    'city': city,
    'country': country,
    'latitude': latitude,
    'longitude': longitude,
    'adjustments': {
      for (final entry in adjustments.entries) entry.key.name: entry.value,
    },
    'remindersEnabled': remindersEnabled,
    'reminderPattern': reminderPattern.name,
    'hadithEnabled': hadithEnabled,
    'mosqueJamaahHadithEnabled': mosqueJamaahHadithEnabled,
    'qadaReminderEnabled': qadaReminderEnabled,
    'qadaReminderHour': qadaReminderHour,
    'charityCadence': charityCadence.name,
    'charityWeekday': charityWeekday,
    'charityMonthDay': charityMonthDay,
    'fastingMonThu': fastingMonThu,
    'fastingWhiteDays': fastingWhiteDays,
    'fastingWeekly': fastingWeekly,
    'fastingWeekday': fastingWeekday,
    'fastingMonthly': fastingMonthly,
    'fastingMonthlyTarget': fastingMonthlyTarget,
    'hijriAdjustment': hijriAdjustment,
    'worshipRemindersEnabled': worshipRemindersEnabled,
    'lateThresholdMinutes': lateThresholdMinutes,
    'themeId': themeId.name,
    'wirdDailyGoalPages': wirdDailyGoalPages,
    'wirdGoalUnit': wirdGoalUnit.name,
    'wirdReminderEnabled': wirdReminderEnabled,
    'wirdReminderHour': wirdReminderHour,
    'sunnahEnabled': sunnahEnabled,
    'sunnahDhuhrBeforeRakats': sunnahDhuhrBeforeRakats,
    'fontId': fontId.name,
  };

  static AppSettings fromJson(Map<String, dynamic> json) {
    T enumByName<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.firstWhere((v) => v.name == name, orElse: () => fallback);
    final rawAdjustments =
        (json['adjustments'] as Map<String, dynamic>?) ?? const {};
    return AppSettings(
      source: enumByName(
        PrayerTimesSourceKind.values,
        json['source'] as String?,
        PrayerTimesSourceKind.api,
      ),
      method: CalculationMethodOption.byId(json['method'] as String?),
      madhab: enumByName(
        AsrMadhab.values,
        json['madhab'] as String?,
        AsrMadhab.majority,
      ),
      numerals: enumByName(
        NumeralSystem.values,
        json['numerals'] as String?,
        NumeralSystem.arabicIndic,
      ),
      locationMode: enumByName(
        LocationMode.values,
        json['locationMode'] as String?,
        LocationMode.gps,
      ),
      city: (json['city'] as String?)?.trim().isNotEmpty == true
          ? json['city'] as String
          : 'Cairo',
      country: (json['country'] as String?)?.trim().isNotEmpty == true
          ? json['country'] as String
          : 'Egypt',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      adjustments: {
        for (final prayer in PrayerId.values)
          if (rawAdjustments[prayer.name] is num)
            prayer: (rawAdjustments[prayer.name] as num).toInt(),
      },
      remindersEnabled: json['remindersEnabled'] as bool? ?? true,
      reminderPattern: enumByName(
        ReminderPattern.values,
        json['reminderPattern'] as String?,
        ReminderPattern.balanced,
      ),
      hadithEnabled: json['hadithEnabled'] as bool? ?? true,
      mosqueJamaahHadithEnabled:
          json['mosqueJamaahHadithEnabled'] as bool? ?? true,
      qadaReminderEnabled: json['qadaReminderEnabled'] as bool? ?? false,
      qadaReminderHour: _clampInt(json['qadaReminderHour'], 0, 23, 20),
      charityCadence: enumByName(
        CharityCadence.values,
        json['charityCadence'] as String?,
        CharityCadence.weekly,
      ),
      charityWeekday: _clampInt(json['charityWeekday'], 1, 7, DateTime.friday),
      charityMonthDay: _clampInt(json['charityMonthDay'], 1, 31, 1),
      fastingMonThu: json['fastingMonThu'] as bool? ?? true,
      fastingWhiteDays: json['fastingWhiteDays'] as bool? ?? true,
      fastingWeekly: json['fastingWeekly'] as bool? ?? false,
      fastingWeekday: _clampInt(json['fastingWeekday'], 1, 7, DateTime.monday),
      fastingMonthly: json['fastingMonthly'] as bool? ?? false,
      fastingMonthlyTarget: _clampInt(json['fastingMonthlyTarget'], 1, 30, 3),
      hijriAdjustment: _clampInt(json['hijriAdjustment'], -1, 1, 0),
      worshipRemindersEnabled:
          json['worshipRemindersEnabled'] as bool? ?? false,
      // غائب في النسخ الأقدم: الافتراضي ٤٠ دقيقة.
      lateThresholdMinutes: _clampInt(
        json['lateThresholdMinutes'],
        5,
        180,
        defaultLateThresholdMinutes,
      ),
      // غائب في النسخ الأقدم: الزمردي الافتراضي.
      themeId: enumByName(
        IwanThemeId.values,
        json['themeId'] as String?,
        IwanThemeId.emerald,
      ),
      // غائبة في النسخ الأقدم: هدف ٥ صفحات بلا تذكير.
      wirdDailyGoalPages: _clampInt(json['wirdDailyGoalPages'], 1, 604, 5),
      wirdGoalUnit: enumByName(
        WirdGoalUnit.values,
        json['wirdGoalUnit'] as String?,
        WirdGoalUnit.pages,
      ),
      wirdReminderEnabled: json['wirdReminderEnabled'] as bool? ?? false,
      wirdReminderHour: _clampInt(json['wirdReminderHour'], 0, 23, 20),
      // غائبة في النسخ الأقدم (والنسخ الاحتياطية القديمة):
      // السنن مغلقة، وقبل الظهر أربع ركعات عند تفعيلها.
      sunnahEnabled: json['sunnahEnabled'] as bool? ?? false,
      sunnahDhuhrBeforeRakats: json['sunnahDhuhrBeforeRakats'] == 2 ? 2 : 4,
      // غائب في النسخ الأقدم: خط النظام الافتراضي.
      fontId: enumByName(
        IwanFontId.values,
        json['fontId'] as String?,
        IwanFontId.system,
      ),
    );
  }
}

int _clampInt(Object? value, int min, int max, int fallback) {
  if (value is! num) return fallback;
  return value.toInt().clamp(min, max);
}
