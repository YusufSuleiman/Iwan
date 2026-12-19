import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// بطاقة على هيئة قوس الإيوان: قمة مقوّسة عالية وجوانب مستقيمة،
/// بتدرّج زمردي وإطار ذهبي داخلي رفيع.
class ArchCard extends StatelessWidget {
  const ArchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const _ArchClipper(),
      child: Container(
        decoration: const BoxDecoration(gradient: IwanColors.heroGradient),
        child: CustomPaint(
          painter: const _InnerFramePainter(),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

Path _archPath(Size size, double inset) {
  final width = size.width - inset * 2;
  final archHeight = width * 0.32;
  return Path()
    ..moveTo(inset, size.height - inset)
    ..lineTo(inset, inset + archHeight)
    ..quadraticBezierTo(
      size.width / 2,
      inset - archHeight * 0.35,
      size.width - inset,
      inset + archHeight,
    )
    ..lineTo(size.width - inset, size.height - inset);
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper();

  @override
  Path getClip(Size size) => _archPath(size, 0)..close();

  @override
  bool shouldReclip(_ArchClipper oldClipper) => false;
}

class _InnerFramePainter extends CustomPainter {
  const _InnerFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = IwanColors.gold.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(_archPath(size, 10), paint);
  }

  @override
  bool shouldRepaint(_InnerFramePainter oldDelegate) => false;
}
