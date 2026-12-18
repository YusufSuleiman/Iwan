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
  }) {
    return AppSettings(
      source: source ?? this.source,
      method: method ?? this.method,
      madhab: madhab ?? this.madhab,
      numerals: numerals ?? this.numerals,
      locationMode: locationMode ?? this.locationMode,
      city: city ?? this.city,
      country: country ?? this.country,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      adjustments: adjustments ?? this.adjustments,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderPattern: reminderPattern ?? this.reminderPattern,
    );
  }

  /// بصمة الإعدادات المؤثرة في جلب API، لتحديد صلاحية النسخة المخزّنة.
  /// التعديلات بالدقائق والأرقام لا تدخل فيها لأنها تُطبَّق عند العرض.
  String get apiCacheSignature {
    final location = locationMode == LocationMode.gps && hasCoordinates
        ? 'gps:${latitude!.toStringAsFixed(3)},'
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
    );
  }
}
