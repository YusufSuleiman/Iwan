// نماذج مواقيت الصلاة وإعداداتها، مشتركة بين مصدرَي المواقيت
// (الحساب على الجهاز وAlAdhan API).

part 'app_settings.dart';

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

  /// التسلسل للكاش وحده: اللحظة كاملة بتاريخها لا الساعة
  /// والدقيقة فقط، لأن وقتًا محوَّلًا من منطقة مدينة مختلفة
  /// عن الجهاز قد يقع في يوم جهاز سابق أو لاحق ليوم المدينة،
  /// وحفظ الساعة وحدها يعيده إلى يوم المدينة فينزاح يومًا.
  Map<String, dynamic> toJson() => {
    'date': _dateKey(date),
    'hijri': hijriLabel,
    'times': {
      for (final entry in times.entries)
        entry.key.name: entry.value.toIso8601String(),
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

  static DateTime _parseTime(DateTime date, String raw) {
    // صيغة قديمة «HH:mm» من كاش سابق: تُفسَّر على يومها كما
    // كانت، والتطبيع في قارئ الكاش يعيد عشاء ما بعد منتصف
    // الليل إلى الغد. الصيغة الحالية لحظة ISO كاملة.
    if (!raw.contains('T')) {
      final parts = raw.split(':');
      return DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
    }
    final parsed = DateTime.parse(raw);
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
    );
  }
}
