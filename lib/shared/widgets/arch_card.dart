import 'package:material_ui/material_ui.dart';

/// بطاقة على هيئة قوس الإيوان: قمة مقوّسة عالية وجوانب مستقيمة.
class ArchCard extends StatelessWidget {
  const ArchCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipPath(
      clipper: const _ArchClipper(),
      child: Container(
        color: color ?? scheme.primaryContainer,
        padding: padding,
        child: child,
      ),
    );
  }
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper();

  @override
  Path getClip(Size size) {
    final archHeight = size.width * 0.32;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, archHeight)
      ..quadraticBezierTo(
        size.width / 2,
        -archHeight * 0.35,
        size.width,
        archHeight,
      )
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_ArchClipper oldClipper) => false;
}
