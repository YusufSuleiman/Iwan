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

/// يقرأ عددًا صحيحًا من إدخال المستخدم بأي نظام أرقام
/// (عربية مشرقية ٠١٢٣ أو غربية 0123)، ويتجاهل ما عداها.
/// يعيد null إن لم يحتوِ النص على رقم، أو احتوى إشارة أو
/// نقطة عشرية: «-5» ليست ٥ و«1.5» ليست ١٥، فرفضهما أصدق
/// من تحويلهما صامتًا لعدد آخر.
int? parseLocalizedInt(String input) {
  for (final rune in input.runes) {
    // - + − . ٫ (نقطة عشرية عربية)
    if (rune == 0x2D ||
        rune == 0x2B ||
        rune == 0x2212 ||
        rune == 0x2E ||
        rune == 0x66B) {
      return null;
    }
  }
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x30 && rune <= 0x39) {
      buffer.writeCharCode(rune);
    } else if (rune >= 0x660 && rune <= 0x669) {
      buffer.write(rune - 0x660);
    } else if (rune >= 0x6F0 && rune <= 0x6F9) {
      buffer.write(rune - 0x6F0);
    }
  }
  if (buffer.isEmpty) return null;
  return int.tryParse(buffer.toString());
}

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

/// عدد أيام مع وحدته بصياغة عربية سليمة: «٠ يوم» / «١ يوم» /
/// «٢ يومان» / «٥ أيام» / «١٥ يومًا». الوحدة مهمة بصريًا أيضًا:
/// الصفر المشرقي «٠» وحده يظهر كنقطة صغيرة في الخط العريض،
/// فتبدو القيمة مفقودة من غير كلمة بجانبها.
String formatDays(int days, NumeralSystem system) {
  final unit = switch (days) {
    0 || 1 => 'يوم',
    2 => 'يومان',
    >= 3 && <= 10 => 'أيام',
    _ => 'يومًا',
  };
  return '${formatNumber(days, system)} $unit';
}

/// عدد دقائق مع وحدته: «٠ دقيقة» / «١ دقيقة» / «٢ دقيقتان» /
/// «١٠ دقائق» / «٢٥ دقيقة».
String formatMinutes(int minutes, NumeralSystem system) {
  final unit = switch (minutes) {
    0 || 1 => 'دقيقة',
    2 => 'دقيقتان',
    >= 3 && <= 10 => 'دقائق',
    _ => 'دقيقة',
  };
  return '${formatNumber(minutes, system)} $unit';
}

/// وصف محايد للفرق عن الأذان: «بعد الأذان بـ٢٥ دقيقة».
/// لا يعني تأخرًا؛ حكم التوقيت من تصنيف الصلاة.
String formatDelay(int minutes, NumeralSystem system) {
  if (minutes <= 0) return 'في أول وقتها';
  if (minutes < 60) {
    return 'بعد الأذان بـ${formatMinutes(minutes, system)}';
  }
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  final hourLabel = hours == 1
      ? 'ساعة'
      : hours == 2
      ? 'ساعتين'
      : '${formatNumber(hours, system)} ساعات';
  if (rest == 0) return 'بعد الأذان بـ$hourLabel';
  return 'بعد الأذان بـ$hourLabel و${formatMinutes(rest, system)}';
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

/// التاريخ الميلادي كاملًا: «السبت ١٩ ديسمبر ٢٠٢٦ م» بنظام
/// الأرقام المختار، ليُعرض بجانب التاريخ الهجري. دون
/// [includeWeekday] يصير «١٩ ديسمبر ٢٠٢٦ م» للأماكن الضيقة
/// كالودجت.
String formatGregorianLabel(
  DateTime date,
  NumeralSystem system, {
  bool includeWeekday = true,
}) {
  final core =
      '${formatNumber(date.day, system)} ${_months[date.month - 1]} '
      '${formatNumber(date.year, system)} م';
  return includeWeekday ? '${_weekdays[date.weekday - 1]} $core' : core;
}

/// اسم يوم الأسبوع بالعربية (الاثنين = ١ كما في DateTime.weekday).
String weekdayName(int weekday) => _weekdays[weekday - 1];

/// اسم الشهر الميلادي بالعربية.
String monthName(int month) => _months[month - 1];
