part of 'prayer_models.dart';

/// إعدادات المستخدم وتسلسلها إلى JSON.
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
      // تعديل يدوي معقول بالدقائق؛ ما جاوز ±١٢٠ من ملف معبث
      // به أو تفضيلات تالفة فيُقصّ بدل إزاحة الوقت ساعات.
      adjustments: {
        for (final prayer in PrayerId.values)
          if (rawAdjustments[prayer.name] is num)
            prayer: (rawAdjustments[prayer.name] as num).toInt().clamp(
              -120,
              120,
            ),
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
