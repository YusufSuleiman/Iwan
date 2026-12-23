import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:http/http.dart' as http;

import 'prayer_models.dart';

/// واجهة مصدر مواقيت واحد؛ تنفيذان: حساب على الجهاز وAlAdhan API،
/// بحيث يمكن إلغاء أيٍّ منهما مستقبلًا دون تغيير باقي التطبيق.
abstract interface class PrayerTimesSource {
  PrayerTimesSourceKind get kind;

  /// مواقيت شهر ميلادي كامل من يومه الأول لآخره.
  /// تُرجع مواقيت خام دون التعديلات اليدوية بالدقائق.
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  );
}

/// تطبيع ترتيب مواقيت يوم: وقت يسبق سابقه في ترتيب اليوم
/// (عشاء ٠٠:٣٠ بعد مغرب ٢٣:٠٠ مثلًا في خطوط العرض العالية)
/// يُنقل تقويميًا إلى اليوم التالي، فيبقى بعد سابقه وقبل
/// فجر الغد. يلزم لتحليل AlAdhan (أوقات بلا تاريخ) ولقراءة
/// الكاش (يُحفظ الوقت بساعته ودقيقته فقط).
DayPrayerTimes normalizePrayerDayOrder(DayPrayerTimes day) {
  final times = <PrayerId, DateTime>{};
  DateTime? previous;
  for (final prayer in PrayerId.values) {
    final raw = day.times[prayer];
    if (raw == null) continue;
    var time = raw;
    while (previous != null && time.isBefore(previous)) {
      time = DateTime(
        time.year,
        time.month,
        time.day + 1,
        time.hour,
        time.minute,
      );
    }
    times[prayer] = time;
    previous = time;
  }
  return DayPrayerTimes(
    date: day.date,
    hijriLabel: day.hijriLabel,
    times: times,
  );
}

/// حساب فلكي على الجهاز بمكتبة adhan_dart. لا يحتاج إنترنت
/// ولا يرسل الموقع لأي جهة.
class LocalCalculationSource implements PrayerTimesSource {
  const LocalCalculationSource({this.utcOffset, this.utcOffsetFor});

  /// إزاحة ثابتة للمنطقة الزمنية، تُمرَّر صراحة في الاختبارات
  /// والمقارنات. بلا إزاحة ولا [utcOffsetFor] تُستخدم منطقة
  /// الجهاز الزمنية بإزاحتها السارية لحظة كل وقت (توقيت صيفي
  /// وشتوي)، لا إزاحة اليوم الحالي.
  final Duration? utcOffset;

  /// إزاحة بحسب لحظة الوقت نفسه (UTC)، للاختبارات والمقارنات
  /// التي تحتاج إزاحة تتغير بتاريخ الوقت كالتوقيت الصيفي.
  /// تتقدم على [utcOffset] إن مُرّرت.
  final Duration Function(DateTime utc)? utcOffsetFor;

  @override
  PrayerTimesSourceKind get kind => PrayerTimesSourceKind.local;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return [
      for (var day = 1; day <= daysInMonth; day++)
        calculateDay(DateTime(year, month, day), settings),
    ];
  }

  DayPrayerTimes calculateDay(DateTime date, AppSettings settings) {
    final params = _parametersFor(settings.method)
      ..madhab = settings.madhab == AsrMadhab.hanafi
          ? adhan.Madhab.hanafi
          : adhan.Madhab.shafi;
    final coordinates = adhan.Coordinates(
      settings.effectiveLatitude,
      settings.effectiveLongitude,
    );
    final times = adhan.PrayerTimes(
      coordinates: coordinates,
      date: date,
      calculationParameters: params,
    );
    DateTime wall(DateTime instant) {
      final utc = instant.toUtc();
      // تاريخ الوقت المزاح نفسه يُحفظ: عشاء بعد منتصف الليل
      // تبقى في الغد قبل فجره، لا تُعاد إلى فجر يومها.
      // والإزاحة الافتراضية من تحويل اللحظة لمنطقة الجهاز،
      // فتسري إزاحة تاريخ الوقت لا إزاحة اليوم الحالي.
      final resolver = utcOffsetFor;
      final shifted = resolver != null
          ? utc.add(resolver(utc))
          : utcOffset != null
          ? utc.add(utcOffset!)
          : utc.toLocal();
      return DateTime(
        shifted.year,
        shifted.month,
        shifted.day,
        shifted.hour,
        shifted.minute,
      );
    }

    return DayPrayerTimes(
      date: DateTime(date.year, date.month, date.day),
      times: {
        PrayerId.fajr: wall(times.fajr),
        PrayerId.sunrise: wall(times.sunrise),
        PrayerId.dhuhr: wall(times.dhuhr),
        PrayerId.asr: wall(times.asr),
        PrayerId.maghrib: wall(times.maghrib),
        PrayerId.isha: wall(times.isha),
      },
    );
  }

  adhan.CalculationParameters _parametersFor(CalculationMethodOption method) {
    return switch (method.id) {
      'mwl' => adhan.CalculationMethodParameters.muslimWorldLeague(),
      'isna' => adhan.CalculationMethodParameters.northAmerica(),
      'umm_al_qura' => adhan.CalculationMethodParameters.ummAlQura(),
      'karachi' => adhan.CalculationMethodParameters.karachi(),
      'diyanet' => adhan.CalculationMethodParameters.turkiye(),
      _ => adhan.CalculationMethodParameters.egyptian(),
    };
  }
}

/// خدمة AlAdhan المجانية (دون حساب أو مفتاح).
/// يجلب شهرًا كاملًا دفعة واحدة؛ وإن تعذّر endpoint الشهر
/// (لوحظ ردّ 500 منه في 18 ديسمبر 2026 بينما endpoint اليوم يعمل)
/// يجلب الشهر كاملًا من يومه الأول يومًا بيوم ثم تُخزَّن
/// النتيجة كلها محليًا، فلا ينقص الكاش أول الشهر أبدًا.
class AlAdhanSource implements PrayerTimesSource {
  AlAdhanSource({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _base = 'https://api.aladhan.com/v1';

  @override
  PrayerTimesSourceKind get kind => PrayerTimesSourceKind.api;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    try {
      return await _fetchCalendarMonth(year, month, settings);
    } on AlAdhanException {
      // بديل: جلب يومي للشهر كاملًا من يومه الأول.
      return _fetchDaysIndividually(year, month, settings);
    }
  }

  /// تقريب الإحداثي لخانتين عشريتين (نحو كيلومتر) قبل إرساله
  /// للخدمة، حمايةً للخصوصية؛ أثره في المواقيت ثوانٍ لا دقائق.
  static String _roundedCoordinate(double value) {
    final rounded = (value * 100).round() / 100;
    return (rounded == 0 ? 0.0 : rounded).toStringAsFixed(2);
  }

  Uri _uri(String path, AppSettings settings) {
    // مدينة يدوية من القائمة تحمل إحداثياتها أيضًا، فتُطلب
    // بالإحداثيات كـGPS تمامًا؛ الاسم للإدخال الحر فقط.
    final useGps = settings.hasCoordinates;
    return Uri.parse('$_base$path').replace(
      queryParameters: {
        if (useGps) ...{
          'latitude': _roundedCoordinate(settings.latitude!),
          'longitude': _roundedCoordinate(settings.longitude!),
        } else ...{
          'city': settings.city,
          'country': settings.country,
        },
        'method': settings.method.aladhanMethod.toString(),
        'school': settings.madhab.aladhanSchool.toString(),
      },
    );
  }

  String get _calendarPath => '/calendar';
  String get _calendarByCityPath => '/calendarByCity';
  String get _timingsPath => '/timings';
  String get _timingsByCityPath => '/timingsByCity';

  bool _useGps(AppSettings settings) => settings.hasCoordinates;

  Future<List<DayPrayerTimes>> _fetchCalendarMonth(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final base = _useGps(settings) ? _calendarPath : _calendarByCityPath;
    final response = await _client
        .get(_uri('$base/$year/$month', settings))
        .timeout(const Duration(seconds: 20));
    final days = parseCalendarResponse(response.body, response.statusCode);
    if (days.isEmpty) {
      throw const AlAdhanException('ردّ فارغ من خدمة المواقيت');
    }
    return days;
  }

  Future<List<DayPrayerTimes>> _fetchDaysIndividually(
    int year,
    int month,
    AppSettings settings,
  ) async {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final base = _useGps(settings) ? _timingsPath : _timingsByCityPath;

    Future<DayPrayerTimes> fetchDay(int day) async {
      final date =
          '${day.toString().padLeft(2, '0')}-'
          '${month.toString().padLeft(2, '0')}-$year';
      final response = await _client
          .get(_uri('$base/$date', settings))
          .timeout(const Duration(seconds: 20));
      return parseTimingsResponse(response.body, response.statusCode);
    }

    // دفعات متوازية محدودة (٥ طلبات) بدل التسلسل الكامل؛
    // Future.wait يحفظ ترتيب الأيام، وأي فشل يرمي كما كان.
    final days = <DayPrayerTimes>[];
    for (var start = 1; start <= daysInMonth; start += 5) {
      final end = start + 4 > daysInMonth ? daysInMonth : start + 4;
      days.addAll(
        await Future.wait([
          for (var day = start; day <= end; day++) fetchDay(day),
        ]),
      );
    }
    return days;
  }

  /// تحليل ردّ الشهر: `data` قائمة أيام.
  static List<DayPrayerTimes> parseCalendarResponse(
    String body,
    int statusCode,
  ) {
    final decoded = _decode(body, statusCode);
    final data = decoded['data'];
    if (data is! List) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
    return [
      for (final day in data) _parseDay((day as Map).cast<String, dynamic>()),
    ];
  }

  /// تحليل ردّ اليوم الواحد: `data` كائن يوم.
  static DayPrayerTimes parseTimingsResponse(String body, int statusCode) {
    final decoded = _decode(body, statusCode);
    final data = decoded['data'];
    if (data is! Map) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
    return _parseDay(data.cast<String, dynamic>());
  }

  static Map<String, dynamic> _decode(String body, int statusCode) {
    if (statusCode != 200) {
      throw AlAdhanException('خدمة المواقيت ردّت بخطأ ($statusCode)');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic> || decoded['code'] != 200) {
      throw const AlAdhanException('خدمة المواقيت ردّت بخطأ');
    }
    return decoded;
  }

  static DayPrayerTimes _parseDay(Map<String, dynamic> day) {
    final gregorian = (day['date'] as Map)['gregorian'] as Map<String, dynamic>;
    final dateParts = (gregorian['date'] as String)
        .split('-')
        .map(int.parse)
        .toList(); // DD-MM-YYYY
    final date = DateTime(dateParts[2], dateParts[1], dateParts[0]);
    final timings = (day['timings'] as Map).cast<String, dynamic>();

    DateTime parse(String key) {
      // القيم مثل "05:12" وقد يلحقها "(EET)" أحيانًا.
      final match = RegExp(r'(\d{1,2}):(\d{2})')
          .firstMatch(timings[key] as String)!;
      return DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(match[1]!),
        int.parse(match[2]!),
      );
    }

    String? hijriLabel;
    final hijri = (day['date'] as Map)['hijri'];
    if (hijri is Map) {
      final month = hijri['month'];
      if (month is Map && hijri['day'] != null && hijri['year'] != null) {
        hijriLabel = '${hijri['day']} ${month['ar']} ${hijri['year']} هـ';
      }
    }

    // الأوقات بلا تاريخ: عشاء بعد منتصف الليل تصل «00:30»
    // فتُطبع بإضافة يوم حتى تبقى بعد المغرب وقبل فجر الغد.
    return normalizePrayerDayOrder(
      DayPrayerTimes(
        date: date,
        hijriLabel: hijriLabel,
        times: {
          PrayerId.fajr: parse('Fajr'),
          PrayerId.sunrise: parse('Sunrise'),
          PrayerId.dhuhr: parse('Dhuhr'),
          PrayerId.asr: parse('Asr'),
          PrayerId.maghrib: parse('Maghrib'),
          PrayerId.isha: parse('Isha'),
        },
      ),
    );
  }
}

class AlAdhanException implements Exception {
  const AlAdhanException(this.message);
  final String message;

  @override
  String toString() => message;
}
