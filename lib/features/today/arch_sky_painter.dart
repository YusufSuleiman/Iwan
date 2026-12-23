part of 'arch_sky.dart';

/// رسّام سماء القوس؛ مواصفات الألوان في arch_sky.dart.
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
            const Color(0xFF040E24).withValues(alpha: 0.58),
            const Color(0xFF040E24).withValues(alpha: 0.22),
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
            const Color(0xFF030A1C).withValues(alpha: 0.50),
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
