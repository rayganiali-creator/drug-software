import 'package:flutter/material.dart';

/// Outlined speech bubble with the sparkle mark from the supplied designs.
class SmartAssistantIcon extends StatelessWidget {
  const SmartAssistantIcon({super.key, this.size = 23, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _AssistantPainter(color));
}

class _AssistantPainter extends CustomPainter {
  const _AssistantPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.8;
    final bubble = Path()
      ..moveTo(13.6, 5.1)
      ..lineTo(7.5, 5.1)
      ..quadraticBezierTo(3, 5.1, 3, 9.5)
      ..lineTo(3, 13)
      ..quadraticBezierTo(3, 17.5, 7.3, 17.5)
      ..lineTo(6.3, 21)
      ..lineTo(11, 17.5)
      ..lineTo(14.2, 17.5)
      ..quadraticBezierTo(18.5, 17.5, 18.5, 13)
      ..lineTo(18.5, 10.8);
    canvas.drawPath(bubble, stroke);
    final fill = Paint()..color = color;
    canvas.drawCircle(const Offset(8, 11.5), 1, fill);
    canvas.drawCircle(const Offset(13, 11.5), 1, fill);
    final sparkle = Path()
      ..moveTo(18.7, 1)
      ..lineTo(19.9, 4.4)
      ..lineTo(23, 5.6)
      ..lineTo(19.9, 6.8)
      ..lineTo(18.7, 10.1)
      ..lineTo(17.5, 6.8)
      ..lineTo(14.4, 5.6)
      ..lineTo(17.5, 4.4)
      ..close();
    canvas.drawPath(sparkle, fill);
  }

  @override
  bool shouldRepaint(covariant _AssistantPainter oldDelegate) =>
      oldDelegate.color != color;
}
