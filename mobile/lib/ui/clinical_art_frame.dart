import 'package:flutter/material.dart';

/// Decorative layer only. Never encodes a measurement or a patient status.
class ClinicalArtFrame extends StatelessWidget {
  const ClinicalArtFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: still ? Duration.zero : const Duration(milliseconds: 460),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, art) => CustomPaint(
        painter: _FramePainter(scheme.primary, t),
        child: Transform.scale(scale: .92 + .08 * t, child: art),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.color, this.t);
  final Color color;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .48;
    final paint = Paint()..color = color.withValues(alpha: .09);
    canvas.drawCircle(center, radius, paint);
    paint
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * .035;
    for (final side in [-1, 1]) {
      paint.color = side == 1
          ? const Color(0xff34bfae)
          : color.withValues(alpha: .52);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * 1.03),
        side == 1 ? -1.22 : 1.92,
        1.05 * t,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.t != t || old.color != color;
}
