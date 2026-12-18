import 'prayer_models.dart';

const _arabicIndicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// يحوّل أرقام نص إلى نظام الأرقام المختار.
String formatDigits(String input, NumeralSystem system) {
  if (system == NumeralSystem.western) return input;
  return input.replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => _arabicIndicDigits[int.parse(match[0]!)],
  );
}

String formatNumber(int value, NumeralSystem system, {int pad = 0}) =>
    formatDigits(value.toString().padLeft(pad, '0'), system);

/// وقت بصيغة ٢٤ ساعة: «١٤:٤٠» أو «14:40».
String formatTime(DateTime time, NumeralSystem system) {
  final hh = time.hour.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  return formatDigits('$hh:$mm', system);
}

/// عدّ تنازلي «٠١:٢٣:٤٥» (ساعات:دقائق:ثوانٍ).
String formatCountdown(Duration remaining, NumeralSystem system) {
  final total = remaining.isNegative ? Duration.zero : remaining;
  final h = total.inHours.toString().padLeft(2, '0');
  final m = (total.inMinutes % 60).toString().padLeft(2, '0');
  final s = (total.inSeconds % 60).toString().padLeft(2, '0');
  return formatDigits('$h:$m:$s', system);
}

/// نسبة مئوية «٨٥٪» أو «85%».
String formatPercent(double value, NumeralSystem system) {
  final rounded = value.round();
  return system == NumeralSystem.arabicIndic
      ? '${formatNumber(rounded, system)}٪'
      : '$rounded%';
}

/// وصف هادئ للتأخير عن الأذان: «بعد الأذان بـ٢٥ دقيقة».
String formatDelay(int minutes, NumeralSystem system) {
  if (minutes <= 0) return 'في أول وقتها';
  if (minutes < 60) {
    return 'بعد الأذان بـ${formatNumber(minutes, system)} دقيقة';
  }
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  final hourLabel = hours == 1
      ? 'ساعة'
      : hours == 2
      ? 'ساعتين'
      : '${formatNumber(hours, system)} ساعات';
  if (rest == 0) return 'بعد الأذان بـ$hourLabel';
  return 'بعد الأذان بـ$hourLabel و${formatNumber(rest, system)} دقيقة';
}

const _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _months = [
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

/// «الجمعة ١٨ ديسمبر» بنظام الأرقام المختار.
String formatDayLabel(DateTime date, NumeralSystem system) =>
    '${_weekdays[date.weekday - 1]} ${formatNumber(date.day, system)} '
    '${_months[date.month - 1]}';
