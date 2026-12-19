import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../features/today/arch_sky.dart';

/// بطاقة على هيئة قوس الإيوان: قمة مقوّسة عالية وجوانب مستقيمة
/// وزوايا سفلية مستديرة وإطار داخلي رفيع يتبع الشكل. خلفيتها
/// تدرّج قوس الثيم، أو سماء الصلاة إن مُرّرت [sky] (قوس اليوم).
class ArchCard extends StatelessWidget {
  const ArchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.sky,
    this.tall = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// سماء وقت الصلاة؛ null لباقي البطاقات (تدرّج الثيم).
  final ArchSkyState? sky;

  /// قوس إيوان طويل بقبة نصف دائرية تقريبًا (نصف قطرها نصف
  /// العرض) كما في تصور سماء القوس؛ لبطاقة اليوم الرئيسية.
  /// باقي البطاقات قوسها أهدأ حتى لا تتضخم.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final palette = IwanPalette.of(context);
    return ClipPath(
      clipper: _ArchClipper(tall: tall),
      child: Container(
        decoration: sky == null
            ? BoxDecoration(gradient: palette.archGradient)
            : null,
        child: CustomPaint(
          painter: sky == null ? null : ArchSkyPainter(sky!),
          // الإطار الذهبي كامل دائمًا، يتبع القوس حتى زاويتيه
          // السفليتين ويُرسم فوق السماء والأفق كما في التصور.
          foregroundPainter: _InnerFramePainter(
            sky == null
                ? palette.accentSoft.withValues(alpha: 0.55)
                : const Color(0xFFF0DEAA).withValues(alpha: 0.5),
            tall: tall,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

Path _archPath(Size size, double inset, {required bool tall}) {
  final left = inset;
  final right = size.width - inset;
  final top = inset;
  final bottom = size.height - inset;
  final width = right - left;
  // زوايا سفلية مستديرة متوازنة كالتصور (١٩). الإطار الداخلي
  // متحد المركز مع الخارجي: نصف قطره ١٩ ناقص الإزاحة بالضبط.
  final corner = math.max(0.0, 19 - inset);
  final path = Path()..moveTo(left, bottom - corner);
  if (tall) {
    // قبة نصف دائرية: نصف قطرها نصف العرض، وجوانب مستقيمة تحتها.
    final radius = width / 2;
    path
      ..lineTo(left, top + radius)
      ..arcToPoint(
        Offset(right, top + radius),
        radius: Radius.circular(radius),
        clockwise: true,
      );
  } else {
    final archHeight = width * 0.40;
    path
      ..lineTo(left, top + archHeight)
      ..quadraticBezierTo(
        size.width / 2,
        top - archHeight * 0.35,
        right,
        top + archHeight,
      );
  }
  // أقواس دائرية حقيقية للزوايا السفلية بنفس مركز الخارجي،
  // فيكتمل الإطار من تحت فوق شريط الأفق.
  return path
    ..lineTo(right, bottom - corner)
    ..arcToPoint(
      Offset(right - corner, bottom),
      radius: Radius.circular(corner),
      clockwise: true,
    )
    ..lineTo(left + corner, bottom)
    ..arcToPoint(
      Offset(left, bottom - corner),
      radius: Radius.circular(corner),
      clockwise: true,
    );
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper({required this.tall});

  final bool tall;

  @override
  Path getClip(Size size) => _archPath(size, 0, tall: tall)..close();

  @override
  bool shouldReclip(_ArchClipper oldClipper) => oldClipper.tall != tall;
}

class _InnerFramePainter extends CustomPainter {
  const _InnerFramePainter(this.color, {required this.tall});

  final Color color;
  final bool tall;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_archPath(size, 10, tall: tall), paint);
  }

  @override
  bool shouldRepaint(_InnerFramePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.tall != tall;
}
