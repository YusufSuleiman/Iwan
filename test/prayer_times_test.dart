import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/prayer_times/numerals.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';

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
  });
}
