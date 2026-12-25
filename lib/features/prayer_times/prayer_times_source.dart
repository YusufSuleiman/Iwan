import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:http/http.dart' as http;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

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
    // خطوط العرض العالية: فوق ٤٨° لا يبلغ الشمس زاوية الفجر/
    // العشاء صيفًا، فالقاعدة الافتراضية (نصف الليل) تضع
    // العشاء بعد نصف الليل الشرعي فتضيع تذكيراتها وتصنيفها.
    // سُبع الليل هي الموصى بها فوق ٤٨° (وما دونها يبقى نصف
    // الليل كما كان). وداخل الدائرة القطبية حيث لا شروق أو
    // لا غروب أصلًا: «أقرب بلد» — يُقرَّب خط العرض نحو خط
    // الاستواء حتى يوجد شروق وغروب في التاريخ نفسه، فتبقى
    // المواقيت مرتبة ومعقولة بدل قيم عبثية بلا حلّ. الاختيار
    // موثق هنا لأنه اجتهاد فقهي لا حقيقة فلكية؛ البديل
    // «أقرب يوم» يقفز بالمواقيت أسابيع عن تاريخها.
    final params = _parametersFor(settings.method)
      ..madhab = settings.madhab == AsrMadhab.hanafi
          ? adhan.Madhab.hanafi
          : adhan.Madhab.shafi
      ..highLatitudeRule = settings.effectiveLatitude.abs() > 48
          ? adhan.HighLatitudeRule.seventhOfTheNight
          : adhan.HighLatitudeRule.middleOfTheNight
      ..polarCircleResolution = adhan.PolarCircleResolution.aqrabBalad;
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

    return _validatedDay(
      DayPrayerTimes(
        date: DateTime(date.year, date.month, date.day),
        times: {
          PrayerId.fajr: wall(times.fajr),
          PrayerId.sunrise: wall(times.sunrise),
          PrayerId.dhuhr: wall(times.dhuhr),
          PrayerId.asr: wall(times.asr),
          PrayerId.maghrib: wall(times.maghrib),
          PrayerId.isha: wall(times.isha),
        },
      ),
    );
  }

  /// تحقق ترتيب ومدى يوم محسوب، مع إصلاح موثق لاضطراب
  /// العصر القطبي: شتاءً داخل الدائرة القطبية قد لا يبلغ
  /// ظلّ العصر حدّه قبل الغروب أصلًا، فتخرج قيمة المكتبة
  /// قبل الظهر أو بعد المغرب. عندها يوضع العصر منتصف ما
  /// بين الظهر والمغرب (تقدير معلن في الكود، لا وقت فلكي
  /// مدّعى). وما بقي مضطربًا بعد ذلك يُدفع دقيقة بعد سابقه
  /// حتى يبقى الترتيب صارمًا، فلا تصل مواقيت عبثية للعرض
  /// أو التذكير أو القضاء. مدى خارج [اليوم-١، اليوم+٢)
  /// يرمي بدل عرض عبثي.
  DayPrayerTimes _validatedDay(DayPrayerTimes day) {
    final times = {...day.times};
    final earliest = DateTime(day.date.year, day.date.month, day.date.day - 1);
    final latest = DateTime(day.date.year, day.date.month, day.date.day + 2);
    for (final prayer in PrayerId.values) {
      final time = times[prayer]!;
      if (time.isBefore(earliest) || !time.isBefore(latest)) {
        throw StateError('مواقيت خارج مدى معقول في ${day.date}: $prayer=$time');
      }
    }
    final dhuhr = times[PrayerId.dhuhr]!;
    final maghrib = times[PrayerId.maghrib]!;
    final asr = times[PrayerId.asr]!;
    if ((!asr.isAfter(dhuhr) || !asr.isBefore(maghrib)) &&
        maghrib.difference(dhuhr) >= const Duration(minutes: 2)) {
      times[PrayerId.asr] = dhuhr.add(
        Duration(milliseconds: maghrib.difference(dhuhr).inMilliseconds ~/ 2),
      );
    }
    DateTime? previous;
    for (final prayer in PrayerId.values) {
      var time = times[prayer]!;
      if (previous != null && !time.isAfter(previous)) {
        time = previous.add(const Duration(minutes: 1));
        times[prayer] = time;
      }
      previous = time;
    }
    return DayPrayerTimes(
      date: day.date,
      hijriLabel: day.hijriLabel,
      times: times,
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
/// بأي صورة (لوحظ ردّ 500 منه في 18 ديسمبر 2026 بينما
/// endpoint اليوم يعمل؛ وردّ تالف أو مهلة أو خطأ شبكة كذلك)
/// يجلب الشهر كاملًا من يومه الأول يومًا بيوم ثم تُخزَّن
/// النتيجة كلها محليًا، فلا ينقص الكاش أول الشهر أبدًا.
/// فشل أيام بعينها في البديل اليومي لا يهدر الشهر: ترجع
/// الأيام الناجحة لتُدمج مع الكاش، ولا يرمي إلا إن فشلت
/// كلها. كل الأخطاء تخرج [AlAdhanException] لا أنواعًا خام.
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
    } catch (_) {
      // أي تعذّر في endpoint الشهر — خطأ HTTP أو ردّ تالف أو
      // مهلة أو شبكة — يجرّب البديل اليومي، لا HTTP الصريح
      // وحده. فشل البديل نفسه يخرج AlAdhanException منه.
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
    // إحداثيات الوضع الحالي وحده (GPS محدد أو مدينة من
    // القائمة) تتقدم على الاسم؛ الاسم لمدينة حرة أو GPS لم
    // يُحدَّد بعد (القاهرة الافتراضية باسمها).
    final active = settings.activeCoordinates;
    return Uri.parse('$_base$path').replace(
      queryParameters: {
        if (active != null) ...{
          'latitude': _roundedCoordinate(active.$1),
          'longitude': _roundedCoordinate(active.$2),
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

  bool _useGps(AppSettings settings) => settings.activeCoordinates != null;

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

    Future<DayPrayerTimes?> fetchDay(int day) async {
      final date =
          '${day.toString().padLeft(2, '0')}-'
          '${month.toString().padLeft(2, '0')}-$year';
      try {
        final response = await _client
            .get(_uri('$base/$date', settings))
            .timeout(const Duration(seconds: 20));
        return parseTimingsResponse(response.body, response.statusCode);
      } catch (_) {
        // فشل يوم واحد (HTTP/تالف/مهلة/شبكة) لا يهدر الشهر:
        // يُترك مكانه للدمج مع الكاش وإعادة المحاولة لاحقًا.
        return null;
      }
    }

    // دفعات متوازية محدودة (٥ طلبات) بدل التسلسل الكامل؛
    // Future.wait يحفظ ترتيب الأيام الناجحة.
    final days = <DayPrayerTimes>[];
    for (var start = 1; start <= daysInMonth; start += 5) {
      final end = start + 4 > daysInMonth ? daysInMonth : start + 4;
      final batch = await Future.wait([
        for (var day = start; day <= end; day++) fetchDay(day),
      ]);
      days.addAll(batch.whereType<DayPrayerTimes>());
    }
    if (days.isEmpty) {
      throw const AlAdhanException('تعذّر جلب مواقيت الشهر من الخدمة');
    }
    return days;
  }

  /// تحليل ردّ الشهر: `data` قائمة أيام. يوم تالف داخل
  /// القائمة يُتخطى وترجع بقية الأيام للدمج، ولا يرمي إلا
  /// إن لم يصلح أي يوم.
  static List<DayPrayerTimes> parseCalendarResponse(
    String body,
    int statusCode,
  ) {
    final decoded = _decode(body, statusCode);
    final data = decoded['data'];
    if (data is! List) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
    final days = <DayPrayerTimes>[];
    for (final day in data) {
      try {
        days.add(_parseDay((day as Map).cast<String, dynamic>()));
      } catch (_) {
        // يوم واحد تالف لا يهدر الشهر كله.
      }
    }
    if (days.isEmpty) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
    return days;
  }

  /// تحليل ردّ اليوم الواحد: `data` كائن يوم.
  static DayPrayerTimes parseTimingsResponse(String body, int statusCode) {
    final decoded = _decode(body, statusCode);
    final data = decoded['data'];
    if (data is! Map) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
    try {
      return _parseDay(data.cast<String, dynamic>());
    } on AlAdhanException {
      rethrow;
    } catch (_) {
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
  }

  static Map<String, dynamic> _decode(String body, int statusCode) {
    if (statusCode != 200) {
      throw AlAdhanException('خدمة المواقيت ردّت بخطأ ($statusCode)');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      // ردّ ليس JSON أصلًا (صفحة HTML من وسيط مثلًا).
      throw const AlAdhanException('صيغة ردّ غير متوقعة من خدمة المواقيت');
    }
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
    final normalized = normalizePrayerDayOrder(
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
    return _toDeviceWallClock(normalized, day['meta']);
  }

  /// مواقيت الخدمة بساعة جدار المدينة المطلوبة (meta.timezone)،
  /// لا بساعة الجهاز. مدينة يدوية في منطقة مختلفة عن الجهاز
  /// (أو سفر لم تُحدَّث معه منطقة الجهاز) كانت تُفسَّر بساعة
  /// الجهاز فتنزاح لحظة التذكير والعدّاد بفرق المنطقتين
  /// كاملًا، بينما الحساب المحلي يحوّل اللحظة لمنطقة الجهاز
  /// فيختلف المصدران بساعات للمدينة نفسها. التحويل هنا يجعل
  /// اللحظة صحيحة في المصدرين والعرض بساعة الجهاز دائمًا؛
  /// متى طابقت منطقة الجهاز المدينة لم يتغير شيء. غياب
  /// المنطقة أو جهلها يبقي الأوقات كما وصلت.
  static DayPrayerTimes _toDeviceWallClock(DayPrayerTimes day, Object? meta) {
    final zoneName = meta is Map ? meta['timezone'] : null;
    if (zoneName is! String || zoneName.isEmpty) return day;
    final tz.Location location;
    try {
      tz_data.initializeTimeZones();
      location = tz.getLocation(zoneName);
    } catch (_) {
      return day;
    }
    DateTime convert(DateTime wall) {
      final instant = tz.TZDateTime(
        location,
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
      ).toLocal();
      return DateTime(
        instant.year,
        instant.month,
        instant.day,
        instant.hour,
        instant.minute,
      );
    }

    return DayPrayerTimes(
      date: day.date,
      hijriLabel: day.hijriLabel,
      times: {
        for (final entry in day.times.entries) entry.key: convert(entry.value),
      },
    );
  }
}

class AlAdhanException implements Exception {
  const AlAdhanException(this.message);
  final String message;

  @override
  String toString() => message;
}
