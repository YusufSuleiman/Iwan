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
    this.gpsLatitude,
    this.gpsLongitude,
    this.cityLatitude,
    this.cityLongitude,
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

  /// إحداثيات قديمة مشتركة من نسخ سابقة، قبل فصل GPS عن
  /// المدينة. لا تُقرأ مباشرة في أي حساب جديد؛ تُهاجَر عند
  /// القراءة من JSON إلى الحقل المناسب لوضعها (انظر fromJson)
  /// وتبقى في الكتابة لتوافق النسخ الاحتياطية القديمة.
  final double? latitude;
  final double? longitude;

  /// آخر إحداثيات GPS محددة فعلًا، مستقلة عن المدينة
  /// اليدوية: التبديل للمدينة لا يمسحها، والعودة لـGPS
  /// تستعملها حتى يُحدَّث الموقع.
  final double? gpsLatitude;
  final double? gpsLongitude;

  /// إحداثيات المدينة اليدوية المختارة من القائمة، مستقلة
  /// عن GPS: التبديل لـGPS لا يمسحها. مدينة حرة بلا
  /// إحداثيات معروفة تتركها فارغة فيُطلب اسمها من الخدمة
  /// ويُحسب محليًا باحتياط القاهرة الموثق.
  final double? cityLatitude;
  final double? cityLongitude;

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

  /// هل حُدّد موقع GPS فعلًا (أو هُوجر من الصيغة القديمة
  /// في وضع GPS)؟
  bool get hasGpsCoordinates =>
      (gpsLatitude != null && gpsLongitude != null) ||
      (locationMode == LocationMode.gps &&
          latitude != null &&
          longitude != null);

  /// هل للمدينة اليدوية إحداثيات معروفة من القائمة؟
  bool get hasCityCoordinates => cityLatitude != null && cityLongitude != null;

  /// إحداثيات الوضع الحالي وحده، أو null إن لم تُعرف
  /// (GPS بلا تحديد بعد، أو مدينة حرة بالاسم فقط) فتُطلب
  /// المدينة باسمها من الخدمة. إحداثيات الوضع الآخر لا
  /// تتسرب أبدًا: عرض مدينة بينما المواقيت لموقع GPS قديم
  /// كان هو الخلل.
  (double, double)? get activeCoordinates => switch (locationMode) {
    LocationMode.gps =>
      gpsLatitude != null && gpsLongitude != null
          ? (gpsLatitude!, gpsLongitude!)
          : latitude != null && longitude != null
          ? (latitude!, longitude!)
          : null,
    LocationMode.manual =>
      cityLatitude != null && cityLongitude != null
          ? (cityLatitude!, cityLongitude!)
          : null,
  };

  bool get hasCoordinates => activeCoordinates != null;

  /// إحداثيات القاهرة كاحتياط للحساب المحلي عند غياب إحداثيات
  /// الوضع الحالي (GPS لم يُحدَّد بعد أو مدينة حرة).
  static const fallbackLatitude = 30.0444;
  static const fallbackLongitude = 31.2357;

  double get effectiveLatitude => activeCoordinates?.$1 ?? fallbackLatitude;
  double get effectiveLongitude => activeCoordinates?.$2 ?? fallbackLongitude;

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
    double? gpsLatitude,
    double? gpsLongitude,
    double? cityLatitude,
    double? cityLongitude,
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

    /// مسح إحداثيات المدينة اليدوية والقديمة المشتركة (مدينة
    /// حرة بالاسم فقط)؛ إحداثيات GPS تبقى للعودة لوضعها.
    bool clearCoordinates = false,
    bool clearGpsCoordinates = false,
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
      gpsLatitude: clearGpsCoordinates
          ? null
          : (gpsLatitude ?? this.gpsLatitude),
      gpsLongitude: clearGpsCoordinates
          ? null
          : (gpsLongitude ?? this.gpsLongitude),
      cityLatitude: clearCoordinates
          ? null
          : (cityLatitude ?? this.cityLatitude),
      cityLongitude: clearCoordinates
          ? null
          : (cityLongitude ?? this.cityLongitude),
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
    // البصمة تتبع الوضع الحالي وإحداثياته وحدها، فتتطابق مع
    // ما يُطلب فعلًا من الخدمة: تبديل GPS/مدينة يغيّرها ولو
    // بقيت إحداثيات الوضع الآخر محفوظة للعودة إليه.
    final active = activeCoordinates;
    final location = active != null
        ? 'coords:${active.$1.toStringAsFixed(3)},'
              '${active.$2.toStringAsFixed(3)}'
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
    'gpsLatitude': gpsLatitude,
    'gpsLongitude': gpsLongitude,
    'cityLatitude': cityLatitude,
    'cityLongitude': cityLongitude,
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

  /// فكّ متسامح حقلًا حقلًا: قيمة تالفة أو من نوع خاطئ في
  /// حقل واحد ترجع باحتياطيها وحدها ولا ترمي، فلا يمسح تلف
  /// حقلٍ كلَّ الإعدادات ولا تدمّر أول كتابة لاحقة الأصل.
  static AppSettings fromJson(Map<String, dynamic> json) {
    T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.firstWhere((v) => v.name == name, orElse: () => fallback);
    bool boolField(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    String textField(String key, String fallback) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value : fallback;
    }

    // إحداثيات خارج نطاق الأرض مرفوضة لا مقصوصة: قصّ ٩٩٩
    // إلى ٩٠ يضع المستخدم في مكان آخر بصمت، والغياب يرجع
    // لاحتياط المدينة المعلن.
    double? coordinate(String key, double limit) {
      final value = json[key];
      if (value is! num || !value.isFinite) return null;
      final result = value.toDouble();
      return result.abs() <= limit ? result : null;
    }

    final rawAdjustments = json['adjustments'];
    final adjustments = rawAdjustments is Map ? rawAdjustments : const {};
    final locationMode = enumByName(
      LocationMode.values,
      json['locationMode'],
      LocationMode.gps,
    );
    final city = textField('city', 'Cairo');
    final country = textField('country', 'Egypt');
    final legacyLatitude = coordinate('latitude', 90);
    final legacyLongitude = coordinate('longitude', 180);
    var gpsLatitude = coordinate('gpsLatitude', 90);
    var gpsLongitude = coordinate('gpsLongitude', 180);
    var cityLatitude = coordinate('cityLatitude', 90);
    var cityLongitude = coordinate('cityLongitude', 180);
    // هجرة الصيغة القديمة المشتركة: الإحداثيات الواحدة كانت
    // تخدم الوضعين، فتُنسب لوضعها المحفوظ. استثناء واحد
    // قابل للتمييز: وضع يدوي بمدينة القاهرة الافتراضية
    // وإحداثيات بعيدة عنها — تلك بقايا GPS بعد تبديل الوضع
    // دون اختيار مدينة (اختيار القاهرة من القائمة كان سيحفظ
    // إحداثياتها نفسها)، فتعود لـGPS وتبقى القاهرة مدينته.
    if (gpsLatitude == null &&
        cityLatitude == null &&
        legacyLatitude != null &&
        legacyLongitude != null) {
      final staleGpsUnderDefaultCairo =
          locationMode == LocationMode.manual &&
          city.trim().toLowerCase() == 'cairo' &&
          country.trim().toLowerCase() == 'egypt' &&
          ((legacyLatitude - fallbackLatitude).abs() > 0.5 ||
              (legacyLongitude - fallbackLongitude).abs() > 0.5);
      if (locationMode == LocationMode.gps || staleGpsUnderDefaultCairo) {
        gpsLatitude = legacyLatitude;
        gpsLongitude = legacyLongitude;
      } else {
        cityLatitude = legacyLatitude;
        cityLongitude = legacyLongitude;
      }
    }
    return AppSettings(
      source: enumByName(
        PrayerTimesSourceKind.values,
        json['source'],
        PrayerTimesSourceKind.api,
      ),
      method: CalculationMethodOption.byId(
        json['method'] is String ? json['method'] as String : null,
      ),
      madhab: enumByName(AsrMadhab.values, json['madhab'], AsrMadhab.majority),
      numerals: enumByName(
        NumeralSystem.values,
        json['numerals'],
        NumeralSystem.arabicIndic,
      ),
      locationMode: locationMode,
      city: city,
      country: country,
      latitude: legacyLatitude,
      longitude: legacyLongitude,
      gpsLatitude: gpsLatitude,
      gpsLongitude: gpsLongitude,
      cityLatitude: cityLatitude,
      cityLongitude: cityLongitude,
      // تعديل يدوي معقول بالدقائق؛ ما جاوز ±١٢٠ من ملف معبث
      // به أو تفضيلات تالفة فيُقصّ بدل إزاحة الوقت ساعات.
      adjustments: {
        for (final prayer in PrayerId.values)
          if (adjustments[prayer.name] is num &&
              (adjustments[prayer.name] as num).isFinite)
            prayer: (adjustments[prayer.name] as num).toInt().clamp(-120, 120),
      },
      remindersEnabled: boolField('remindersEnabled', true),
      reminderPattern: enumByName(
        ReminderPattern.values,
        json['reminderPattern'],
        ReminderPattern.balanced,
      ),
      hadithEnabled: boolField('hadithEnabled', true),
      mosqueJamaahHadithEnabled: boolField('mosqueJamaahHadithEnabled', true),
      qadaReminderEnabled: boolField('qadaReminderEnabled', false),
      qadaReminderHour: _clampInt(json['qadaReminderHour'], 0, 23, 20),
      charityCadence: enumByName(
        CharityCadence.values,
        json['charityCadence'],
        CharityCadence.weekly,
      ),
      charityWeekday: _clampInt(json['charityWeekday'], 1, 7, DateTime.friday),
      charityMonthDay: _clampInt(json['charityMonthDay'], 1, 31, 1),
      fastingMonThu: boolField('fastingMonThu', true),
      fastingWhiteDays: boolField('fastingWhiteDays', true),
      fastingWeekly: boolField('fastingWeekly', false),
      fastingWeekday: _clampInt(json['fastingWeekday'], 1, 7, DateTime.monday),
      fastingMonthly: boolField('fastingMonthly', false),
      fastingMonthlyTarget: _clampInt(json['fastingMonthlyTarget'], 1, 30, 3),
      hijriAdjustment: _clampInt(json['hijriAdjustment'], -1, 1, 0),
      worshipRemindersEnabled: boolField('worshipRemindersEnabled', false),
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
        json['themeId'],
        IwanThemeId.emerald,
      ),
      // غائبة في النسخ الأقدم: هدف ٥ صفحات بلا تذكير.
      wirdDailyGoalPages: _clampInt(json['wirdDailyGoalPages'], 1, 604, 5),
      wirdGoalUnit: enumByName(
        WirdGoalUnit.values,
        json['wirdGoalUnit'],
        WirdGoalUnit.pages,
      ),
      wirdReminderEnabled: boolField('wirdReminderEnabled', false),
      wirdReminderHour: _clampInt(json['wirdReminderHour'], 0, 23, 20),
      // غائبة في النسخ الأقدم (والنسخ الاحتياطية القديمة):
      // السنن مغلقة، وقبل الظهر أربع ركعات عند تفعيلها.
      sunnahEnabled: boolField('sunnahEnabled', false),
      sunnahDhuhrBeforeRakats: json['sunnahDhuhrBeforeRakats'] == 2 ? 2 : 4,
      // غائب في النسخ الأقدم: خط النظام الافتراضي.
      fontId: enumByName(IwanFontId.values, json['fontId'], IwanFontId.system),
    );
  }
}

int _clampInt(Object? value, int min, int max, int fallback) {
  if (value is! num || !value.isFinite) return fallback;
  return value.toInt().clamp(min, max);
}
