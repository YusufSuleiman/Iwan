// سماء قوس شاشة اليوم: تعكس حالة السماء الحقيقية وتتدرّج داخل
// نافذة الصلاة نفسها بنسبة تقدّمها، من التصور المعتمد. مستقلة
// تمامًا عن ثيم الألوان، وتُرسم بـCustomPainter بلا أي صور.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../prayer_times/prayer_models.dart';
import '../records/prayer_classification.dart';

/// حالة سماء لحظية مُستوفاة بين أول النافذة وآخرها.
@immutable
class ArchSkyState {
  const ArchSkyState({
    required this.prayer,
    required this.progress,
    required this.isPreview,
    required this.phaseLabel,
    required this.top,
    required this.mid,
    required this.horizon,
    required this.sunX,
    required this.sunY,
    required this.sunSize,
    required this.sunOpacity,
    required this.sunCore,
    required this.sunGlow,
    required this.rays,
    required this.moonX,
    required this.moonY,
    required this.moonOpacity,
    required this.stars,
    required this.clouds,
    required this.threadHeight,
    required this.threadOpacity,
    required this.skyline,
  });

  final PrayerId prayer;

  /// نسبة تقدّم نافذة الصلاة ٠..١ (أو تقدّم المعاينة قبلها).
  final double progress;

  /// قبل دخول الصلاة (قبل الفجر، أو بين الشروق والظهر):
  /// السماء معاينة للصلاة التالية تقترب من حالتها الأولى.
  final bool isPreview;

  /// وصف قصير للحالة مثل «خيط الفجر الأول» أو «الأصيل».
  final String phaseLabel;

  final Color top;
  final Color mid;
  final Color horizon;

  /// موقع الشمس نسبةً من عرض القوس/ارتفاعه (٠..١).
  final double sunX;
  final double sunY;
  final double sunSize;
  final double sunOpacity;
  final Color sunCore;
  final Color sunGlow;
  final double rays;

  final double moonX;
  final double moonY;
  final double moonOpacity;

  /// شفافيات ٠..١.
  final double stars;
  final double clouds;
  final double threadHeight;
  final double threadOpacity;
  final Color skyline;
}

class _Keyframe {
  const _Keyframe({
    required this.top,
    required this.mid,
    required this.horizon,
    required this.sunX,
    required this.sunY,
    required this.sunSize,
    required this.sunOpacity,
    required this.sunCore,
    required this.sunGlow,
    required this.rays,
    required this.moonX,
    required this.moonY,
    required this.moonOpacity,
    required this.stars,
    required this.clouds,
    required this.threadHeight,
    required this.threadOpacity,
    required this.skyline,
  });

  final Color top;
  final Color mid;
  final Color horizon;
  final double sunX;
  final double sunY;
  final double sunSize;
  final double sunOpacity;
  final Color sunCore;
  final Color sunGlow;
  final double rays;
  final double moonX;
  final double moonY;
  final double moonOpacity;
  final double stars;
  final double clouds;
  final double threadHeight;
  final double threadOpacity;
  final Color skyline;
}

class _SkySpec {
  const _SkySpec(this.start, this.end, this.phases);
  final _Keyframe start;
  final _Keyframe end;

  /// (من نسبة التقدّم، الوصف) مرتبة تصاعديًا.
  final List<(double, String)> phases;
}

const _specs = <PrayerId, _SkySpec>{
  PrayerId.fajr: _SkySpec(
    _Keyframe(
      top: Color(0xFF060D2B),
      mid: Color(0xFF14245A),
      horizon: Color(0xFF43306B),
      sunX: 0.76,
      sunY: 0.99,
      sunSize: 64,
      sunOpacity: 0,
      sunCore: Color(0xFFFFD98A),
      sunGlow: Color(0x00FFAA6E),
      rays: 0,
      moonX: 0.30,
      moonY: 0.20,
      moonOpacity: 0.55,
      stars: 0.95,
      clouds: 0,
      threadHeight: 0.07,
      threadOpacity: 0.85,
      skyline: Color(0xFF0A1230),
    ),
    _Keyframe(
      top: Color(0xFF2C4F96),
      mid: Color(0xFF8D7BB4),
      horizon: Color(0xFFFFB37A),
      sunX: 0.72,
      sunY: 0.76,
      sunSize: 72,
      sunOpacity: 1,
      sunCore: Color(0xFFFFE9B0),
      sunGlow: Color(0xD9FFB469),
      rays: 0.25,
      moonX: 0.26,
      moonY: 0.14,
      moonOpacity: 0,
      stars: 0.04,
      clouds: 0.25,
      threadHeight: 0.34,
      threadOpacity: 0.9,
      skyline: Color(0xFF2A2A52),
    ),
    [(0.0, 'خيط الفجر الأول'), (0.4, 'الفجر ينتشر'), (0.75, 'الإسفار')],
  ),
  PrayerId.dhuhr: _SkySpec(
    _Keyframe(
      top: Color(0xFF1F6FD0),
      mid: Color(0xFF55B2F2),
      horizon: Color(0xFFCFEEFF),
      sunX: 0.56,
      sunY: 0.17,
      sunSize: 66,
      sunOpacity: 1,
      sunCore: Color(0xFFFFFBE8),
      sunGlow: Color(0xF2FFF4BE),
      rays: 1,
      moonX: 0.30,
      moonY: 0.20,
      moonOpacity: 0,
      stars: 0,
      clouds: 0.85,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF3D6B8F),
    ),
    _Keyframe(
      top: Color(0xFF2A63B8),
      mid: Color(0xFF5EA4E6),
      horizon: Color(0xFFFFE9BB),
      sunX: 0.40,
      sunY: 0.27,
      sunSize: 70,
      sunOpacity: 1,
      sunCore: Color(0xFFFFF6D8),
      sunGlow: Color(0xF2FFE8AA),
      rays: 0.85,
      moonX: 0.30,
      moonY: 0.20,
      moonOpacity: 0,
      stars: 0,
      clouds: 0.7,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF45648A),
    ),
    [
      (0.0, 'الشمس في كبد السماء'),
      (0.5, 'النهار في أوجه'),
      (0.8, 'الميل نحو العصر'),
    ],
  ),
  PrayerId.asr: _SkySpec(
    _Keyframe(
      top: Color(0xFF3568B4),
      mid: Color(0xFF8FC3E8),
      horizon: Color(0xFFFFE3A3),
      sunX: 0.36,
      sunY: 0.36,
      sunSize: 72,
      sunOpacity: 1,
      sunCore: Color(0xFFFFF2C4),
      sunGlow: Color(0xF2FFDC96),
      rays: 0.55,
      moonX: 0.30,
      moonY: 0.20,
      moonOpacity: 0,
      stars: 0,
      clouds: 0.6,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF4A5D84),
    ),
    _Keyframe(
      top: Color(0xFF4A55A4),
      mid: Color(0xFFD98A63),
      horizon: Color(0xFFFFB347),
      sunX: 0.22,
      sunY: 0.66,
      sunSize: 88,
      sunOpacity: 1,
      sunCore: Color(0xFFFFD27A),
      sunGlow: Color(0xF2FFAA50),
      rays: 0.2,
      moonX: 0.30,
      moonY: 0.20,
      moonOpacity: 0,
      stars: 0.02,
      clouds: 0.35,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF3C3464),
    ),
    [(0.0, 'شمس هادئة'), (0.5, 'الأصيل'), (0.8, 'الاصفرار يقترب')],
  ),
  PrayerId.maghrib: _SkySpec(
    _Keyframe(
      top: Color(0xFF232C63),
      mid: Color(0xFF8A3F70),
      horizon: Color(0xFFFF7A3C),
      sunX: 0.21,
      sunY: 0.74,
      sunSize: 96,
      sunOpacity: 1,
      sunCore: Color(0xFFFFB35C),
      sunGlow: Color(0xF2FF823C),
      rays: 0.1,
      moonX: 0.72,
      moonY: 0.22,
      moonOpacity: 0.25,
      stars: 0.06,
      clouds: 0.3,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF241A44),
    ),
    _Keyframe(
      top: Color(0xFF060D2B),
      mid: Color(0xFF1A2350),
      horizon: Color(0xFF7C3550),
      sunX: 0.18,
      sunY: 0.99,
      sunSize: 96,
      sunOpacity: 0.12,
      sunCore: Color(0xFFFF9A5C),
      sunGlow: Color(0x80FF6E46),
      rays: 0,
      moonX: 0.68,
      moonY: 0.18,
      moonOpacity: 0.8,
      stars: 0.72,
      clouds: 0.06,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF0A1230),
    ),
    [(0.0, 'لحظة الغروب'), (0.45, 'الشفق الأحمر'), (0.8, 'الشفق يخبو')],
  ),
  PrayerId.isha: _SkySpec(
    _Keyframe(
      top: Color(0xFF0A1436),
      mid: Color(0xFF16265C),
      horizon: Color(0xFF2C3D74),
      sunX: 0.18,
      sunY: 1.10,
      sunSize: 96,
      sunOpacity: 0,
      sunCore: Color(0xFFFF9A5C),
      sunGlow: Color(0x00FF6E46),
      rays: 0,
      moonX: 0.66,
      moonY: 0.26,
      moonOpacity: 0.9,
      stars: 0.8,
      clouds: 0.05,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF070F2A),
    ),
    _Keyframe(
      top: Color(0xFF02051A),
      mid: Color(0xFF080F2C),
      horizon: Color(0xFF121C40),
      sunX: 0.18,
      sunY: 1.10,
      sunSize: 96,
      sunOpacity: 0,
      sunCore: Color(0xFFFF9A5C),
      sunGlow: Color(0x00FF6E46),
      rays: 0,
      moonX: 0.34,
      moonY: 0.16,
      moonOpacity: 1,
      stars: 1,
      clouds: 0,
      threadHeight: 0,
      threadOpacity: 0,
      skyline: Color(0xFF04081E),
    ),
    [(0.0, 'أول الليل'), (0.45, 'الليل يستقر'), (0.8, 'آخر الليل')],
  ),
};

double _lerp(double a, double b, double t) => a + (b - a) * t;
Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

/// سماء صلاة عند نسبة تقدّم [progress] داخل نافذتها.
ArchSkyState archSkyFor(
  PrayerId prayer,
  double progress, {
  bool isPreview = false,
}) {
  final spec = _specs[prayer] ?? _specs[PrayerId.isha]!;
  final t = progress.clamp(0.0, 1.0);
  final a = spec.start;
  final b = spec.end;
  var phase = spec.phases.first.$2;
  for (final (from, label) in spec.phases) {
    if (t >= from) phase = label;
  }
  return ArchSkyState(
    prayer: prayer,
    progress: t,
    isPreview: isPreview,
    phaseLabel: phase,
    top: _mix(a.top, b.top, t),
    mid: _mix(a.mid, b.mid, t),
    horizon: _mix(a.horizon, b.horizon, t),
    sunX: _lerp(a.sunX, b.sunX, t),
    sunY: _lerp(a.sunY, b.sunY, t),
    sunSize: _lerp(a.sunSize, b.sunSize, t),
    sunOpacity: _lerp(a.sunOpacity, b.sunOpacity, t),
    sunCore: _mix(a.sunCore, b.sunCore, t),
    sunGlow: _mix(a.sunGlow, b.sunGlow, t),
    rays: _lerp(a.rays, b.rays, t),
    moonX: _lerp(a.moonX, b.moonX, t),
    moonY: _lerp(a.moonY, b.moonY, t),
    moonOpacity: _lerp(a.moonOpacity, b.moonOpacity, t),
    stars: _lerp(a.stars, b.stars, t),
    clouds: _lerp(a.clouds, b.clouds, t),
    threadHeight: _lerp(a.threadHeight, b.threadHeight, t),
    threadOpacity: _lerp(a.threadOpacity, b.threadOpacity, t),
    skyline: _mix(a.skyline, b.skyline, t),
  );
}

/// يحسم سماء اللحظة: الصلاة الحالية بتقدّم نافذتها الفعلي، وقبل
/// الفجر معاينة فجر يقترب خيطه، وبين الشروق والظهر معاينة نهار
/// الظهر، وبعد العشاء ليلها حتى فجر الغد.
ArchSkyState resolveArchSky({
  required DayPrayerTimes today,
  required DayPrayerTimes? tomorrow,
  required DateTime now,
}) {
  for (final prayer in PrayerId.obligatory) {
    final start = today[prayer];
    final end = prayerWindowEnd(today, tomorrow, prayer);
    if (!now.isBefore(start) && now.isBefore(end)) {
      final total = end.difference(start).inSeconds;
      final elapsed = now.difference(start).inSeconds;
      return archSkyFor(prayer, total <= 0 ? 0 : elapsed / total);
    }
  }
  if (now.isBefore(today[PrayerId.fajr])) {
    // ليل يوشك أن ينتهي: خيط الفجر يظهر كلما اقترب الأذان
    // (آخر ساعتين)، وقبلهما عتمة آخر الليل.
    final remaining = today[PrayerId.fajr].difference(now);
    final approach = (1 - remaining.inMinutes / 120).clamp(0.0, 1.0);
    return archSkyFor(PrayerId.fajr, approach * 0.18, isPreview: true);
  }
  if (now.isBefore(today[PrayerId.dhuhr])) {
    // بين الشروق والظهر: نهار يصعد نحو شمس الظهر.
    final start = today[PrayerId.sunrise];
    final total = today[PrayerId.dhuhr].difference(start).inSeconds;
    final elapsed = now.difference(start).inSeconds;
    final t = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    return archSkyFor(PrayerId.dhuhr, t * 0.22, isPreview: true);
  }
  // لا يحدث عمليًا (العشاء تغطي حتى فجر الغد)، احتياط آمن.
  return archSkyFor(PrayerId.isha, 0.5);
}

/// ارتفاع شريط الأفق الداكن المتصل أسفل القوس، يملأ حتى القاع
/// فلا فجوات بين المباني؛ والإطار الذهبي الكامل يُرسم فوقه.
const double archSkylineBaseHeight = 24;

/// رسّام السماء: تدرّج وتوهّج ونجوم وغيوم وخيط فجر وشمس/هلال
/// وأفق مآذن، ثم حجاب تعتيم يبقي النص مقروءًا.
class ArchSkyPainter extends CustomPainter {
  const ArchSkyPainter(this.sky);

  final ArchSkyState sky;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.top, sky.mid, sky.horizon],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // توهّج الشمس حول موقعها حتى قبل ظهور قرصها.
    if (sky.sunGlow.a > 0.01) {
      final center = Offset(sky.sunX * size.width, sky.sunY * size.height);
      final radius = size.width * 0.62;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [sky.sunGlow, sky.sunGlow.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    if (sky.stars > 0.01) _paintStars(canvas, size);
    if (sky.clouds > 0.01) _paintClouds(canvas, size);
    if (sky.threadOpacity > 0.01 && sky.threadHeight > 0) {
      _paintDawnThread(canvas, size);
    }
    if (sky.sunOpacity > 0.01) _paintSun(canvas, size);
    if (sky.moonOpacity > 0.01) _paintMoon(canvas, size);
    _paintSkyline(canvas, size);
    _paintScrim(canvas, size);
  }

  void _paintStars(Canvas canvas, Size size) {
    // حقل نجوم حتمي (نفس المواضع كل رسم) ببذرة ثابتة.
    var seed = 1234567;
    double rnd() {
      seed = (seed * 16807) % 2147483647;
      return seed / 2147483647;
    }

    for (var i = 0; i < 90; i++) {
      final x = (rnd() * 0.96 + 0.02) * size.width;
      final y = (rnd() * 0.62 + 0.03) * size.height;
      final r = 0.7 + rnd() * 1.5;
      final twinkle = 0.45 + rnd() * 0.55;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (sky.stars * twinkle).clamp(0.0, 1.0),
          ),
      );
    }
  }

  void _paintClouds(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55 * sky.clouds)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    for (final (x, y, w, h) in const [
      (0.30, 0.20, 0.46, 34.0),
      (0.78, 0.33, 0.38, 26.0),
      (0.45, 0.13, 0.30, 20.0),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x * size.width, y * size.height),
          width: w * size.width,
          height: h,
        ),
        paint,
      );
    }
  }

  void _paintDawnThread(Canvas canvas, Size size) {
    final height = sky.threadHeight * size.height;
    final rect = Rect.fromLTWH(0, size.height - height, size.width, height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFFFF966E).withValues(alpha: 0.95 * sky.threadOpacity),
            const Color(0xFFFF7896).withValues(alpha: 0.55 * sky.threadOpacity),
            const Color(0x00FF7896),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  void _paintSun(Canvas canvas, Size size) {
    final center = Offset(sky.sunX * size.width, sky.sunY * size.height);
    final radius = sky.sunSize / 2;
    if (sky.rays > 0.01) {
      final rayPaint = Paint()
        ..color = const Color(0xFFFFECAA).withValues(alpha: 0.30 * sky.rays)
        ..strokeWidth = radius * 0.16
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6;
        final dir = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          center + dir * radius * 1.25,
          center + dir * radius * 1.85,
          rayPaint,
        );
      }
    }
    canvas.drawCircle(
      center,
      radius * 1.7,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sky.sunGlow.withValues(alpha: sky.sunGlow.a * sky.sunOpacity),
            sky.sunGlow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.7)),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Colors.white.withValues(alpha: sky.sunOpacity),
            sky.sunCore.withValues(alpha: sky.sunOpacity),
          ],
          stops: const [0, 0.72],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _paintMoon(Canvas canvas, Size size) {
    final center = Offset(sky.moonX * size.width, sky.moonY * size.height);
    const radius = 17.0;
    canvas.drawCircle(
      center,
      radius * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF6E3AC).withValues(alpha: 0.35 * sky.moonOpacity),
            const Color(0x00F6E3AC),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 2.1)),
    );
    // هلال: قرص مضيء يُقتطع منه قرص مزاح بلون السماء العلوي.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFF6E3AC).withValues(alpha: sky.moonOpacity),
    );
    canvas.drawCircle(
      center + const Offset(8, -5),
      radius * 0.88,
      Paint()..color = sky.top.withValues(alpha: sky.moonOpacity),
    );
  }

  void _paintSkyline(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h;
    final paint = Paint()..color = sky.skyline;
    // شريط أفق متصل بعرض القوس كله يملأ حتى القاع، فلا فجوات
    // وردية بين المباني ولا زوايا فارغة؛ قصّ القوس الخارجي
    // يدوّر طرفيه مع الزاويتين السفليتين.
    canvas.drawRect(
      Rect.fromLTWH(0, base - archSkylineBaseHeight, w, archSkylineBaseHeight),
      paint,
    );
    final path = Path()..moveTo(0, base);
    // مبانٍ وقباب ومئذنتان كظلال عند الأفق (نسب من التصور).
    void block(double x0, double x1, double top) {
      path
        ..lineTo(x0 * w, base)
        ..lineTo(x0 * w, top)
        ..lineTo(x1 * w, top)
        ..lineTo(x1 * w, base);
    }

    void dome(double cx, double halfWidth, double top, double springY) {
      path
        ..lineTo((cx - halfWidth) * w, base)
        ..lineTo((cx - halfWidth) * w, springY)
        ..quadraticBezierTo(cx * w, top, (cx + halfWidth) * w, springY)
        ..lineTo((cx + halfWidth) * w, base);
    }

    void minaret(double cx, double top) {
      final half = 0.012 * w;
      path
        ..lineTo(cx * w - half, base)
        ..lineTo(cx * w - half, top + 16)
        ..lineTo(cx * w, top)
        ..lineTo(cx * w + half, top + 16)
        ..lineTo(cx * w + half, base);
    }

    block(0, 0.10, base - 38);
    dome(0.17, 0.07, base - 52, base - 24);
    block(0.24, 0.34, base - 20);
    minaret(0.40, base - 78);
    dome(0.52, 0.10, base - 64, base - 26);
    block(0.62, 0.70, base - 22);
    minaret(0.76, base - 78);
    dome(0.86, 0.065, base - 48, base - 22);
    block(0.93, 1, base - 37);
    path
      ..lineTo(w, base)
      ..close();
    canvas.drawPath(path, paint);
    // هلال صغير فوق القبة الكبيرة.
    canvas.drawCircle(
      Offset(0.52 * w, base - 70),
      4,
      Paint()..color = sky.skyline,
    );
  }

  void _paintScrim(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.08),
          radius: 0.85,
          colors: [
            const Color(0xFF040E24).withValues(alpha: 0.46),
            const Color(0xFF040E24).withValues(alpha: 0.12),
            const Color(0x00040E24),
          ],
          stops: const [0, 0.62, 0.85],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFF030A1C).withValues(alpha: 0.42),
            const Color(0x00030A1C),
          ],
          stops: const [0, 0.38],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(ArchSkyPainter old) =>
      old.sky.prayer != sky.prayer ||
      (old.sky.progress - sky.progress).abs() > 0.0005 ||
      old.sky.isPreview != sky.isPreview;
}
