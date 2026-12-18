// مقارنة حية بين AlAdhan API والحساب المحلي لليوم الحالي (القاهرة،
// الطريقة المصرية، مذهب الجمهور). التشغيل من جذر المشروع:
//   dart run tool/compare_prayer_sources.dart
import 'package:http/http.dart' as http;
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_times_source.dart';

Future<void> main() async {
  const settings = AppSettings();
  final now = DateTime.now();
  final date =
      '${now.day.toString().padLeft(2, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-${now.year}';
  final uri = Uri.parse(
    'https://api.aladhan.com/v1/timingsByCity/$date'
    '?city=Cairo&country=Egypt&method=5&school=0',
  );
  final response = await http.get(uri);
  final api = AlAdhanSource.parseTimingsResponse(
    response.body,
    response.statusCode,
  );
  const local = LocalCalculationSource(utcOffset: Duration(hours: 2));
  final calc = local.calculateDay(now, settings);

  String hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  // ignore: avoid_print
  print('Cairo $date  hijri=${api.hijriLabel}');
  for (final prayer in PrayerId.values) {
    final diff = calc[prayer].difference(api[prayer]).inMinutes;
    // ignore: avoid_print
    print(
      '${prayer.name.padRight(8)} api=${hhmm(api[prayer])} '
      'local=${hhmm(calc[prayer])} diff=${diff >= 0 ? '+' : ''}$diff min',
    );
  }
}
