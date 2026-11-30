import 'package:flutter/material.dart';

class CapsuleBrandLogoPainter extends CustomPainter {
  CapsuleBrandLogoPainter({required this.primary, required this.mint});
  final Color primary;
  final Color mint;

  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()..color = mint;
    // برگ‌های پشت کپسول
    canvas.save();
    canvas.translate(size.width * 0.34, size.height * 0.56);
    canvas.rotate(-0.55);
    canvas.drawOval(const Rect.fromLTWH(-18, -10, 36, 20), leafPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width * 0.66, size.height * 0.56);
    canvas.rotate(0.55);
    canvas.drawOval(const Rect.fromLTWH(-18, -10, 36, 20), leafPaint);
    canvas.restore();

    // کپسول دو رنگ مورب
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.45);
    canvas.rotate(-0.78);
    final rect = const Rect.fromLTWH(-28, -14, 56, 28);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.clipRRect(rrect);
    canvas.drawRect(
      const Rect.fromLTWH(-28, -14, 28, 28),
      Paint()..color = primary,
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, -14, 28, 28),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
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
