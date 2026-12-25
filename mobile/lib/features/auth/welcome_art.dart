import 'package:flutter/material.dart';

class CapsuleBrandLogoPainter extends CustomPainter {
  CapsuleBrandLogoPainter({required this.primary, required this.mint});
  final Color primary;
  final Color mint;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 142;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    final pill = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-48, -19, 96, 38),
      const Radius.circular(19),
    );
    canvas.save();
    canvas.translate(27, 21);
    canvas.rotate(-0.7);
    canvas.drawRRect(pill, Paint()..color = const Color(0xFFDDD1EE));
    canvas.restore();

    canvas.translate(-20, -14);
    canvas.rotate(-0.7);
    canvas.drawRRect(
      pill.shift(const Offset(0, 3)),
      Paint()
        ..color = primary.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(pill, Paint()..color = primary);
    canvas.clipRRect(pill);
    canvas.drawRect(
      const Rect.fromLTWH(-49, -20, 50, 40),
      Paint()..color = Color.lerp(primary, mint, 0.42)!,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CapsuleBrandLogoPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.mint != mint;
}

class WelcomeClipboardIllustrationPainter extends CustomPainter {
  WelcomeClipboardIllustrationPainter({
    required this.primary,
    required this.mintFill,
    required this.mintBorder,
    required this.cardColor,
  });

  final Color primary;
  final Color mintFill;
  final Color mintBorder;
  final Color cardColor;

  @override
  void paint(Canvas canvas, Size size) {
    // هاله پس‌زمینه نعنایی
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.52),
      size.height * 0.44,
      Paint()..color = mintFill,
    );

    final stroke = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // تخته یادداشت دارو
    final boardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.22, size.height * 0.16, 86, 112),
      const Radius.circular(12),
    );
    canvas.drawRRect(boardRect, Paint()..color = cardColor);
    canvas.drawRRect(boardRect, stroke);

    // گیره بالای تخته
    final clipRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.22 + 25, size.height * 0.16 - 7, 36, 14),
      const Radius.circular(5),
    );
    canvas.drawRRect(clipRect, Paint()..color = mintBorder);
    canvas.drawRRect(clipRect, stroke);

    // سه ردیف تیک و خط برنامه
    for (int i = 0; i < 3; i++) {
      final y = size.height * 0.34 + i * 26;
      final cx = size.width * 0.22 + 20;
      canvas.drawCircle(Offset(cx, y), 7, Paint()..color = mintFill);
      canvas.drawLine(Offset(cx - 3, y), Offset(cx - 1, y + 3), stroke);
      canvas.drawLine(Offset(cx - 1, y + 3), Offset(cx + 4, y - 3), stroke);
      canvas.drawLine(Offset(cx + 15, y), Offset(cx + 52, y), stroke);
    }

    // قوطی دارو در کنار تخته
    final bottleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.54, size.height * 0.42, 48, 70),
      const Radius.circular(8),
    );
    canvas.drawRRect(bottleRect, Paint()..color = primary);
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.54 - 3, size.height * 0.42 - 12, 54, 13),
      const Radius.circular(4),
    );
    canvas.drawRRect(capRect, Paint()..color = mintBorder);
    canvas.drawRRect(capRect, stroke);

    // برچسب سفید و علامت + روی قوطی
    final labelRect = Rect.fromLTWH(
      size.width * 0.54 + 6,
      size.height * 0.53,
      36,
      36,
    );
    canvas.drawRect(labelRect, Paint()..color = cardColor);
    final midX = labelRect.center.dx;
    final midY = labelRect.center.dy;
    canvas.drawLine(Offset(midX - 7, midY), Offset(midX + 7, midY), stroke);
    canvas.drawLine(Offset(midX, midY - 7), Offset(midX, midY + 7), stroke);
  }

  @override
  bool shouldRepaint(
    covariant WelcomeClipboardIllustrationPainter oldDelegate,
  ) => false;
}
