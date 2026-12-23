import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('الأرقام', () {
    test('عربية مشرقية افتراضيًا في الوقت والعدّ التنازلي', () {
      expect(
        formatTime(DateTime(2026, 12, 18, 14, 40), NumeralSystem.arabicIndic),
        '١٤:٤٠',
      );
      expect(
        formatCountdown(
          const Duration(hours: 1, minutes: 23, seconds: 45),
          NumeralSystem.arabicIndic,
        ),
        '٠١:٢٣:٤٥',
      );
      expect(
        formatDigits('9 رجب 1448 هـ', NumeralSystem.arabicIndic),
        '٩ رجب ١٤٤٨ هـ',
      );
    });

    test('التاريخ الميلادي كاملًا بالعربية وبنظامي الأرقام', () {
      // ١٩ ديسمبر ٢٠٢٦ يوم سبت.
      expect(
        formatGregorianLabel(DateTime(2026, 12, 19), NumeralSystem.arabicIndic),
        'السبت ١٩ ديسمبر ٢٠٢٦ م',
      );
      expect(
        formatGregorianLabel(DateTime(2026, 12, 19), NumeralSystem.western),
        'السبت 19 ديسمبر 2026 م',
      );
      // دون اسم اليوم للأماكن الضيقة كالودجت.
      expect(
        formatGregorianLabel(
          DateTime(2026, 12, 19),
          NumeralSystem.arabicIndic,
          includeWeekday: false,
        ),
        '١٩ ديسمبر ٢٠٢٦ م',
      );
      // أول السنة ويوم كبيس: أسماء الشهور والأيام صحيحة.
      expect(
        formatGregorianLabel(DateTime(2026, 1, 1), NumeralSystem.arabicIndic),
        'الخميس ١ يناير ٢٠٢٦ م',
      );
      expect(
        formatGregorianLabel(DateTime(2024, 2, 29), NumeralSystem.western),
        'الخميس 29 فبراير 2024 م',
      );
      // كل الشهور الاثنا عشر بأسمائها العربية.
      const months = [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ];
      for (var month = 1; month <= 12; month++) {
        expect(
          formatGregorianLabel(
            DateTime(2026, month, 15),
            NumeralSystem.western,
            includeWeekday: false,
          ),
          '15 ${months[month - 1]} 2026 م',
        );
      }
    });

    test('غربية عند اختيارها', () {
      expect(
        formatTime(DateTime(2026, 12, 18, 5, 12), NumeralSystem.western),
        '05:12',
      );
      expect(
        formatCountdown(
          const Duration(minutes: 5, seconds: 3),
          NumeralSystem.western,
        ),
        '00:05:03',
      );
    });
  });

  group('الافتراضيات', () {
    test('API افتراضيًا، طريقة مصرية، جمهور، أرقام عربية، القاهرة', () {
      const settings = AppSettings();
      expect(settings.source, PrayerTimesSourceKind.api);
      expect(settings.method, CalculationMethodOption.egyptian);
      expect(settings.method.aladhanMethod, 5);
      expect(settings.madhab, AsrMadhab.majority);
      expect(settings.madhab.aladhanSchool, 0);
      expect(settings.numerals, NumeralSystem.arabicIndic);
      expect(settings.city, 'Cairo');
      expect(settings.country, 'Egypt');
    });

    test('الإعدادات تُحفظ وتُسترجع', () {
      const settings = AppSettings(
        source: PrayerTimesSourceKind.local,
        numerals: NumeralSystem.western,
        adjustments: {PrayerId.fajr: 2, PrayerId.maghrib: -1},
      );
      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored.source, PrayerTimesSourceKind.local);
      expect(restored.numerals, NumeralSystem.western);
      expect(restored.adjustmentFor(PrayerId.fajr), 2);
      expect(restored.adjustmentFor(PrayerId.maghrib), -1);
    });
  });

  group('تحليل رد AlAdhan', () {
    // مقتطف بصيغة ردّ calendarByCity الفعلية (قيم القاهرة 18-12-2026).
    const calendarFixture = '''
{"code":200,"status":"OK","data":[
 {"timings":{"Fajr":"05:12","Sunrise":"06:45","Dhuhr":"11:52","Asr":"14:40","Sunset":"16:58","Maghrib":"16:58","Isha":"18:21"},
  "date":{"gregorian":{"date":"18-12-2026"},
          "hijri":{"day":"9","month":{"ar":"رَجَب"},"year":"1448"}}},
 {"timings":{"Fajr":"05:13 (EET)","Sunrise":"06:46","Dhuhr":"11:52","Asr":"14:40","Maghrib":"16:59","Isha":"18:22"},
  "date":{"gregorian":{"date":"19-12-2026"},
          "hijri":{"day":"10","month":{"ar":"رَجَب"},"year":"1448"}}}
]}''';

    test('شهر: أيام ومواقيت وتاريخ هجري', () {
      final days = AlAdhanSource.parseCalendarResponse(calendarFixture, 200);
      expect(days, hasLength(2));
      expect(days.first.date, DateTime(2026, 12, 18));
      expect(days.first[PrayerId.fajr], DateTime(2026, 12, 18, 5, 12));
      expect(days.first[PrayerId.isha], DateTime(2026, 12, 18, 18, 21));
      expect(days.first.hijriLabel, '9 رَجَب 1448 هـ');
      // لاحقة المنطقة الزمنية تُتجاهل.
      expect(days[1][PrayerId.fajr], DateTime(2026, 12, 19, 5, 13));
    });

    test('عشاء بعد منتصف الليل تُنقل للغد قبل فجره', () {
      // خط عرض عالٍ صيفًا: مغرب ٢١:٢٢ وعشاء ٠٠:٤٩ وفجر الغد ٠١:١٦.
      const fixture = '''
{"code":200,"status":"OK","data":[
 {"timings":{"Fajr":"01:16","Sunrise":"04:43","Dhuhr":"13:02","Asr":"17:25","Maghrib":"21:22","Isha":"00:49"},
  "date":{"gregorian":{"date":"21-06-2026"}}},
 {"timings":{"Fajr":"01:16","Sunrise":"04:43","Dhuhr":"13:02","Asr":"17:25","Maghrib":"21:22","Isha":"00:50"},
  "date":{"gregorian":{"date":"22-06-2026"}}}
]}''';
      final days = AlAdhanSource.parseCalendarResponse(fixture, 200);
      expect(days.first[PrayerId.isha], DateTime(2026, 6, 22, 0, 49));
      expect(
        days.first[PrayerId.isha].isAfter(days.first[PrayerId.maghrib]),
        isTrue,
      );
      expect(
        days.first[PrayerId.isha].isBefore(days[1][PrayerId.fajr]),
        isTrue,
      );
      // تاريخ اليوم نفسه لا يتغير، العشاء وحدها في الغد.
      expect(days.first.date, DateTime(2026, 6, 21));
    });

    test('خطأ الخادم يرمي استثناء واضحًا', () {
      expect(
        () => AlAdhanSource.parseCalendarResponse(
          '{"code":500,"status":"SERVER_ERROR","data":"An unexpected error occurred."}',
          500,
        ),
        throwsA(isA<AlAdhanException>()),
      );
    });
  });

  group('الحساب المحلي', () {
    test('القاهرة 18 ديسمبر 2026: ترتيب ومدًى معقولة', () {
      const source = LocalCalculationSource(utcOffset: Duration(hours: 2));
      final day = source.calculateDay(
        DateTime(2026, 12, 18),
        const AppSettings(),
      );
      final ordered = [
        day[PrayerId.fajr],
        day[PrayerId.sunrise],
        day[PrayerId.dhuhr],
        day[PrayerId.asr],
        day[PrayerId.maghrib],
        day[PrayerId.isha],
      ];
      for (var i = 1; i < ordered.length; i++) {
        expect(
          ordered[i].isAfter(ordered[i - 1]),
          isTrue,
          reason: 'الترتيب عند ${PrayerId.values[i]}',
        );
      }
      // حول قيم AlAdhan المرجعية بهامش دقائق.
      expect(day[PrayerId.fajr].hour, 5);
      expect(day[PrayerId.sunrise].hour, 6);
      expect(day[PrayerId.dhuhr].hour, 11);
      expect(day[PrayerId.asr].hour, 14);
      expect(day[PrayerId.maghrib].hour, 16);
      expect(day[PrayerId.isha].hour, 18);
    });

    test('عصر الحنفية متأخر عن عصر الجمهور', () {
      const source = LocalCalculationSource(utcOffset: Duration(hours: 2));
      final majority = source.calculateDay(
        DateTime(2026, 12, 18),
        const AppSettings(),
      );
      final hanafi = source.calculateDay(
        DateTime(2026, 12, 18),
        const AppSettings(madhab: AsrMadhab.hanafi),
      );
      expect(hanafi[PrayerId.asr].isAfter(majority[PrayerId.asr]), isTrue);
    });

    test('لندن صيفًا: سُبع الليل يبقي العشاء قبل نصف الليل', () {
      // لندن ٢١ يونيو بطريقة ISNA وإزاحة صيفية +١: بالزاوية
      // وحدها العشاء ٠٠:٤٩ من الغد بعد نصف الليل الشرعي،
      // فتضيع تذكيراتها. فوق ٤٨° تسري قاعدة سُبع الليل:
      // العشاء ٢٢:٢٥ والفجر ٠٣:٤٠.
      const source = LocalCalculationSource(utcOffset: Duration(hours: 1));
      const settings = AppSettings(
        method: CalculationMethodOption.isna,
        latitude: 51.5074,
        longitude: -0.1278,
      );
      final day = source.calculateDay(DateTime(2026, 6, 21), settings);
      final next = source.calculateDay(DateTime(2026, 6, 22), settings);
      expect(day[PrayerId.isha], DateTime(2026, 6, 21, 22, 25));
      expect(day[PrayerId.fajr], DateTime(2026, 6, 21, 3, 40));
      expect(day[PrayerId.isha].isAfter(day[PrayerId.maghrib]), isTrue);
      expect(day[PrayerId.isha].isBefore(next[PrayerId.fajr]), isTrue);
    });

    test('الإزاحة بحسب تاريخ الوقت لا اليوم الحالي (DST)', () {
      // إزاحة تتغير بالموسم: +٣ صيفًا و+٢ شتاءً، بحسب لحظة
      // الوقت نفسه. مواقيت يوليو يجب أن تتقدم ساعة عن حسابها
      // بإزاحة الشتاء الثابتة، ويناير يطابقها.
      final source = LocalCalculationSource(
        utcOffsetFor: (utc) =>
            Duration(hours: utc.month >= 4 && utc.month <= 10 ? 3 : 2),
      );
      const winter = LocalCalculationSource(utcOffset: Duration(hours: 2));
      final july = source.calculateDay(
        DateTime(2026, 7, 15),
        const AppSettings(),
      );
      final julyWinterOffset = winter.calculateDay(
        DateTime(2026, 7, 15),
        const AppSettings(),
      );
      expect(
        july[PrayerId.dhuhr].difference(julyWinterOffset[PrayerId.dhuhr]),
        const Duration(hours: 1),
      );
      final january = source.calculateDay(
        DateTime(2026, 1, 15),
        const AppSettings(),
      );
      final januaryWinterOffset = winter.calculateDay(
        DateTime(2026, 1, 15),
        const AppSettings(),
      );
      expect(january[PrayerId.dhuhr], januaryWinterOffset[PrayerId.dhuhr]);
    });
  });

  group('AlAdhan: خصوصية الإحداثيات والجلب اليومي البديل', () {
    Map<String, dynamic> dayData(String date) => {
      'timings': {
        'Fajr': '05:12',
        'Sunrise': '06:45',
        'Dhuhr': '11:52',
        'Asr': '14:40',
        'Maghrib': '16:58',
        'Isha': '18:21',
      },
      'date': {
        'gregorian': {'date': date},
      },
    };

    String okBody(Object data) =>
        jsonEncode({'code': 200, 'status': 'OK', 'data': data});

    const precise = AppSettings(latitude: 30.04442, longitude: 31.235712);

    test('الإحداثيات في رابط الطلب مقرَّبة لخانتين عشريتين', () async {
      Uri? requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response(okBody([dayData('18-12-2026')]), 200);
      });
      final source = AlAdhanSource(client: client);

      await source.fetchMonth(2026, 12, precise);

      expect(requested!.queryParameters['latitude'], '30.04');
      expect(requested!.queryParameters['longitude'], '31.24');
      expect(requested.toString(), isNot(contains('30.04442')));
      expect(requested.toString(), isNot(contains('31.235712')));
    });

    test('البديل اليومي: توازٍ محدود بخمسة وترتيب الأيام محفوظ', () async {
      var inFlight = 0;
      var maxInFlight = 0;
      final requested = <Uri>[];
      final client = MockClient((request) async {
        requested.add(request.url);
        if (request.url.path.contains('/calendar')) {
          return http.Response('{"code":500}', 500);
        }
        inFlight++;
        if (inFlight > maxInFlight) maxInFlight = inFlight;
        // اليوم الأسبق في الدفعة ينتهي أخيرًا عمدًا،
        // ليثبت أن الترتيب لا يعتمد على ترتيب الاكتمال.
        final day = int.parse(request.url.pathSegments.last.split('-').first);
        await Future<void>.delayed(Duration(milliseconds: 40 - (day % 5) * 5));
        inFlight--;
        return http.Response(
          okBody(dayData('${day.toString().padLeft(2, '0')}-12-2026')),
          200,
        );
      });
      final source = AlAdhanSource(client: client);

      final days = await source.fetchMonth(2026, 12, precise);

      expect(days, hasLength(31));
      expect(
        [for (final day in days) day.date.day],
        [for (var day = 1; day <= 31; day++) day],
      );
      // البديل اليومي يجلب الشهر كاملًا من يومه الأول مهما
      // كان يوم الجلب، فلا ينقص أول الشهر من الكاش.
      final dailyRequests = requested
          .where((uri) => uri.path.contains('/timings'))
          .map((uri) => uri.pathSegments.last)
          .toSet();
      expect(dailyRequests, {
        for (var day = 1; day <= 31; day++)
          '${day.toString().padLeft(2, '0')}-12-2026',
      });
      expect(maxInFlight, 5);
      // التقريب يسري على طلبات البديل اليومي أيضًا.
      for (final uri in requested) {
        expect(uri.queryParameters['latitude'], '30.04');
        expect(uri.queryParameters['longitude'], '31.24');
      }
    });

    test('فشل يوم في البديل اليومي يرجع بقية الأيام للدمج', () async {
      final client = MockClient((request) async {
        if (request.url.path.contains('/calendar')) {
          return http.Response('{"code":500}', 500);
        }
        final day = int.parse(request.url.pathSegments.last.split('-').first);
        if (day == 3) return http.Response('{"code":500}', 500);
        return http.Response(
          okBody(dayData('${day.toString().padLeft(2, '0')}-12-2026')),
          200,
        );
      });
      final source = AlAdhanSource(client: client);

      final days = await source.fetchMonth(2026, 12, precise);
      expect(days, hasLength(30));
      expect(days.any((d) => d.date.day == 3), isFalse);
    });
  });

  group('PrayerRepository: دمج جزئي مع الكاش', () {
    DayPrayerTimes dayAt(int day, int fajrHour, {int ishaHour = 18}) =>
        DayPrayerTimes(
          date: DateTime(2026, 12, day),
          times: {
            PrayerId.fajr: DateTime(2026, 12, day, fajrHour),
            PrayerId.sunrise: DateTime(2026, 12, day, 6, 45),
            PrayerId.dhuhr: DateTime(2026, 12, day, 11, 52),
            PrayerId.asr: DateTime(2026, 12, day, 14, 40),
            PrayerId.maghrib: DateTime(2026, 12, day, 16, 58),
            // عشاء بعد منتصف الليل في الكاش: تُحفظ ٠٠:٣٠ فقط.
            PrayerId.isha: ishaHour == 0
                ? DateTime(2026, 12, day + 1, 0, 30)
                : DateTime(2026, 12, day, ishaHour, 21),
          },
        );

    test('كاش حديث ناقص يُستكمل بجلب جزئي ويُخزَّن مدمجًا', () async {
      const cacheKey =
          'prayer_cache_2026_12|city:cairo,egypt|method:5|school:0';
      // كاش حديث لكنه ناقص: أول ١٠ أيام فقط، فجرها ٤.
      SharedPreferences.setMockInitialValues({
        cacheKey: jsonEncode({
          'fetchedAt': DateTime(2026, 12, 20).toIso8601String(),
          'days': [
            for (var day = 1; day <= 10; day++)
              dayAt(day, 4, ishaHour: day == 1 ? 0 : 18).toJson(),
          ],
        }),
      });
      var fetches = 0;
      final repository = PrayerRepository(
        apiSource: _PartialSource(() {
          fetches++;
          // جلب جزئي: من ١١ لآخر الشهر، فجره ٥.
          return [for (var day = 11; day <= 31; day++) dayAt(day, 5)];
        }),
        now: () => DateTime(2026, 12, 20, 12),
      );

      final result = await repository.month(2026, 12, const AppSettings());

      // الكاش الناقص لم يُعرض كما هو رغم حداثته.
      expect(fetches, 1);
      expect(result.fromCache, isFalse);
      expect(result.days, hasLength(31));
      expect(result.dayFor(DateTime(2026, 12, 1))![PrayerId.fajr].hour, 4);
      expect(result.dayFor(DateTime(2026, 12, 31))![PrayerId.fajr].hour, 5);
      // عشاء الكاش بعد منتصف الليل عادت للغد عند القراءة.
      expect(
        result.dayFor(DateTime(2026, 12, 1))![PrayerId.isha],
        DateTime(2026, 12, 2, 0, 30),
      );
      // المخزَّن بعد الدمج شهر كامل.
      final prefs = await SharedPreferences.getInstance();
      final stored =
          jsonDecode(prefs.getString(cacheKey)!) as Map<String, dynamic>;
      expect(stored['days'] as List, hasLength(31));
    });
  });
}

/// مصدر API جزئي للاختبار: يعيد ما يبنيه المُنشئ فقط.
class _PartialSource implements PrayerTimesSource {
  _PartialSource(this._build);

  final List<DayPrayerTimes> Function() _build;

  @override
  PrayerTimesSourceKind get kind => PrayerTimesSourceKind.api;

  @override
  Future<List<DayPrayerTimes>> fetchMonth(
    int year,
    int month,
    AppSettings settings,
  ) async => _build();
}
