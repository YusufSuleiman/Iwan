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
