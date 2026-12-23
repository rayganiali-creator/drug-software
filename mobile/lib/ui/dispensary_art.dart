import 'package:flutter/material.dart';

import 'clinical_art_frame.dart';

/// Decorative pharmacy still life. Never used as a dosage or form identifier.
class DispensaryArt extends StatelessWidget {
  const DispensaryArt({super.key, required this.width});
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * .9),
      painter: _StillLife(Theme.of(context).colorScheme.primary),
    ),
  );
}

class _StillLife extends CustomPainter {
  const _StillLife(this.primary);
  final Color primary;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 200);
    const white = Color(0xfffcffff),
        mint = Color(0xff62dbc3),
        navy = Color(0xff12335c);
    final blue = Color.lerp(primary, navy, .28)!;
    final p = Paint();
    void box(double x, double y, double w, double h, double r, Color color) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        p..color = color,
      );
    }

    c.drawOval(
      const Rect.fromLTWH(15, 147, 176, 19),
      p..color = navy.withValues(alpha: .12),
    );
    c.save();
    c.translate(114, 88);
    c.rotate(.19);
    box(-32, -47, 64, 38, 7, white);
    box(-44, -38, 88, 105, 20, const Color(0xffbad7ec));
    box(-44, -38, 78, 103, 19, white);
    box(-35, -67, 70, 26, 6, blue);
    for (int i = 0; i < 10; i++) {
      box(-29 + i * 6.25, -64, 2, 19, 1, white.withValues(alpha: .26));
    }
    box(-44, -17, 88, 66, 1, blue);
    box(32, -17, 12, 66, 0, navy.withValues(alpha: .19));
    box(-12, -6, 13, 37, 3, mint);
    box(-24, 6, 37, 13, 3, mint);
    box(-24, 37, 37, 3, 1, white.withValues(alpha: .7));
    c.restore();
    c.save();
    c.translate(56, 105);
    c.rotate(-.35);
    box(-31, -49, 62, 101, 10, const Color(0xff86b4d1));
    box(-31, -51, 62, 99, 10, const Color(0xffd5ecfa));
    for (final x in [-14.0, 14.0]) {
      for (final y in [-32.0, -2.0, 28.0]) {
        c.drawCircle(Offset(x, y + 2), 11, p..color = const Color(0xff9fbfd8));
        c.drawCircle(Offset(x, y), 10, p..color = white);
        box(x - 7, y - 1, 14, 2, 1, const Color(0xffcae1ee));
      }
    }
    c.restore();
    c.save();
    c.translate(148, 142);
    c.rotate(-.55);
    box(-31, -13, 62, 28, 14, navy);
    box(-31, -15, 62, 28, 14, mint);
    c.clipRect(const Rect.fromLTWH(0, -16, 33, 30));
    box(-31, -15, 62, 28, 14, blue);
    box(4, -10, 16, 3, 1.5, white.withValues(alpha: .52));
    c.restore();
  }

  @override
  bool shouldRepaint(_StillLife oldDelegate) => primary != oldDelegate.primary;
}

class MedicineCase extends StatelessWidget {
  const MedicineCase({super.key, required this.width});
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClinicalArtFrame(
      child: CustomPaint(
        size: Size(width, width * .9),
        painter: _CasePainter(Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _CasePainter extends CustomPainter {
  const _CasePainter(this.primary);
  final Color primary;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 120);
    c.translate(58, 53);
    c.rotate(-.13);
    final p = Paint();
    const navy = Color(0xff14365a);
    void rect(double x, double y, double w, double h, double r, Color color) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        p..color = color,
      );
    }

    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-17, -40, 34, 22),
        const Radius.circular(7),
      ),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = navy,
    );
    p.style = PaintingStyle.fill;
    rect(-46, -28, 97, 69, 14, navy);
    rect(-48, -30, 90, 68, 14, Color.lerp(primary, navy, .18)!);
    rect(-48, -12, 90, 5, 0, const Color(0xff68dec7));
    rect(17, -13, 7, 14, 2, Colors.white);
    rect(-9, -1, 10, 32, 2, Colors.white);
    rect(-20, 10, 32, 10, 2, Colors.white);
  }

  @override
  bool shouldRepaint(_CasePainter oldDelegate) =>
      primary != oldDelegate.primary;
}
