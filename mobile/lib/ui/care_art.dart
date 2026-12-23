import 'package:flutter/material.dart';

import 'clinical_art_frame.dart';

enum Motif {
  journal,
  planner,
  history,
  identity,
  shield,
  team,
  message,
  support,
  robot,
  search,
  record,
  parcel,
  safety,
  report,
  controls,
  medicine,
  offline,
  key,
}

/// Decorative, resolution-independent artwork. The surrounding controls supply
/// semantics and state. No patient information is drawn into the pictures.
class CareArt extends StatelessWidget {
  const CareArt(this.motif, {super.key, this.width = 100});
  final Motif motif;
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: SizedBox(
        width: width,
        height: width * .8,
        child: ClinicalArtFrame(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Duration(milliseconds: motif == Motif.robot ? 660 : 330),
            builder: (context, t, child) {
              final lift =
                  1 - Curves.easeOutBack.transform((t * 1.5).clamp(0.0, 1.0));
              final blink = motif == Motif.robot
                  ? (1 - (t - .72).abs() * 6).clamp(0.0, 1.0)
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, width * .09 * lift),
                child: Transform.rotate(
                  angle: -.07 * lift,
                  child: CustomPaint(
                    size: Size(width, width * .8),
                    painter: _Art(
                      motif,
                      Theme.of(context).colorScheme.primary,
                      blink,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Art extends CustomPainter {
  const _Art(this.motif, this.accent, this.blink);
  final double blink;
  final Motif motif;
  final Color accent;
  @override
  bool shouldRepaint(_Art oldDelegate) =>
      oldDelegate.blink != blink ||
      oldDelegate.motif != motif ||
      oldDelegate.accent != accent;
  @override
  void paint(Canvas c, Size size) {
    const ink = Color(0xff12315d),
        white = Color(0xfffbfeff),
        ice = Color(0xffc1e1fa),
        sea = Color(0xff34c6ba),
        foam = Color(0xff99f3dd),
        mist = Color(0xff85b6e8);
    final blue = Color.lerp(accent, ink, .26)!;
    final sky = Color.lerp(accent, ice, .48)!;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void fill(Color a) {
      p
        ..style = PaintingStyle.fill
        ..color = a;
    }

    void box(double x, double y, double w, double h, double r, Color a) {
      fill(a);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        p,
      );
    }

    void dot(double x, double y, double r, Color a) {
      fill(a);
      c.drawCircle(Offset(x, y), r, p);
    }

    void line(double x, double y, double u, double v, double w, Color a) {
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = a;
      c.drawLine(Offset(x, y), Offset(u, v), p);
    }

    void place(
      double x,
      double y,
      double angle,
      double scale,
      VoidCallback draw,
    ) {
      c.save();
      c.translate(x, y);
      c.rotate(angle);
      c.scale(scale);
      draw();
      c.restore();
    }

    void cross(double x, double y, double r, Color a) {
      box(x - r, y - r * .34, r * 2, r * .68, r * .16, a);
      box(x - r * .34, y - r, r * .68, r * 2, r * .16, a);
    }

    void clock() {
      dot(0, 2, 26, ink);
      dot(0, 0, 26, sea);
      dot(0, 0, 20, white);
      line(0, 0, 0, -12, 3.8, ink);
      line(0, 0, 10, 4, 3.8, ink);
      dot(0, 0, 3, blue);
    }

    void lens() {
      line(12, 12, 31, 31, 11, ink);
      dot(0, 0, 25, blue);
      dot(0, 0, 19, foam);
      line(-10, -3, -5, -10, 4, white);
    }

    void face(Color color) {
      dot(0, -6, 9, color);
      box(-15, 6, 30, 13, 6, color);
    }

    void padlock() {
      box(-14, -25, 28, 36, 14, ink);
      box(-8, -18, 16, 22, 8, ice);
      box(-22, -8, 44, 34, 8, sea);
      dot(0, 5, 5, ink);
      box(-2, 6, 4, 11, 2, ink);
    }

    void capsule() {
      box(-30, -12, 60, 26, 13, ink);
      box(-30, -13, 60, 24, 12, foam);
      c.save();
      c.clipRect(const Rect.fromLTWH(0, -14, 32, 26));
      box(-30, -13, 60, 24, 12, blue);
      c.restore();
      line(6, -7, 16, -7, 3, ice);
    }

    void paper() {
      box(-39, -42, 78, 88, 11, blue);
      box(-32, -35, 64, 74, 6, white);
      box(-17, -46, 34, 15, 5, ink);
      box(-9, -42, 18, 4, 2, sky);
      cross(-13, -12, 9, sea);
      line(3, -15, 19, -15, 4, blue);
      line(3, -7, 13, -7, 4, mist);
      for (final y in [7.0, 17.0, 27.0]) {
        line(-21, y, y == 27 ? 3 : 19, y, 4, ice);
      }
    }

    void pencil() {
      box(-6, -29, 12, 58, 3, sea);
      box(-6, -28, 12, 8, 2, ink);
      box(-6, -19, 12, 4, 0, foam);
      fill(ink);
      c.drawPath(
        Path()
          ..moveTo(-6, 27)
          ..lineTo(0, 40)
          ..lineTo(6, 27)
          ..close(),
        p,
      );
    }

    void chat(Color a, Color b) {
      box(-42, -28, 84, 53, 16, a);
      fill(a);
      c.drawPath(
        Path()
          ..moveTo(-24, 18)
          ..lineTo(-24, 37)
          ..lineTo(-4, 19)
          ..close(),
        p,
      );
      for (final x in [-16.0, 0.0, 16.0]) {
        dot(x, -1, 4, b);
      }
    }

    c.scale(size.width / 160, size.height / 128);
    fill(blue.withValues(alpha: .13));
    c.drawOval(const Rect.fromLTWH(16, 105, 128, 13), p);
    switch (motif) {
      case Motif.identity:
      case Motif.team:
      case Motif.search:
        place(73, 63, -.16, 1, () {
          box(-55, -33, 109, 73, 11, ink);
          box(-55, -36, 109, 72, 11, white);
          box(-55, -36, 109, 15, 7, blue);
          place(-28, 3, 0, 1, () => face(blue));
          line(-1, -4, 32, -4, 5, mist);
          line(-1, 7, 23, 7, 5, ice);
          box(-1, 18, 16, 5, 2, sea);
          box(-12, -44, 24, 14, 5, ink);
          box(-6, -40, 12, 4, 2, ice);
        });
        if (motif == Motif.search) {
          place(114, 79, .08, 1, lens);
        } else if (motif == Motif.team) {
          dot(119, 82, 26, sea);
          place(119, 80, 0, 1, () => face(white));
        } else {
          place(121, 76, .6, 1, pencil);
        }
      case Motif.journal:
      case Motif.report:
      case Motif.record:
      case Motif.history:
        if (motif == Motif.record) {
          box(14, 32, 116, 74, 10, ink);
          box(16, 23, 56, 25, 8, ink);
        }
        place(74, 62, motif == Motif.journal ? -.2 : .08, 1, paper);
        if (motif == Motif.record) {
          box(12, 63, 121, 47, 10, blue);
          cross(73, 86, 14, foam);
        } else if (motif == Motif.history) {
          place(113, 87, .2, 1, clock);
        } else if (motif == Motif.report) {
          dot(112, 83, 24, sea);
          line(112, 70, 112, 84, 5, ink);
          dot(112, 94, 3, ink);
        } else {
          place(117, 70, .46, 1.28, pencil);
        }
      case Motif.planner:
        place(71, 63, -.12, 1, () {
          box(-50, -34, 100, 79, 12, ink);
          box(-50, -38, 100, 79, 12, white);
          box(-50, -38, 100, 24, 8, blue);
          for (final x in [-26.0, 26.0]) {
            box(x - 4, -47, 8, 19, 4, ink);
          }
          for (var i = 0; i < 8; i++) {
            box(-37 + (i % 4) * 20, -4 + (i ~/ 4) * 20, 13, 12, 3, ice);
          }
        });
        place(114, 84, -.14, 1.13, clock);
      case Motif.shield:
      case Motif.safety:
      case Motif.key:
        place(74, 65, -.13, 1, () {
          final shield = Path()
            ..moveTo(0, -50)
            ..quadraticBezierTo(24, -35, 47, -34)
            ..quadraticBezierTo(52, 28, 0, 49)
            ..quadraticBezierTo(-52, 28, -47, -34)
            ..quadraticBezierTo(-24, -35, 0, -50);
          fill(ink);
          c.drawPath(shield, p);
          c.scale(.88);
          fill(blue);
          c.drawPath(shield, p);
          cross(0, -4, 21, white);
        });
        if (motif == Motif.safety) {
          place(115, 90, -.6, 1, capsule);
        } else {
          place(116, 85, .1, 1, padlock);
        }
      case Motif.message:
      case Motif.support:
      case Motif.robot:
      case Motif.offline:
        if (motif == Motif.message) {
          place(62, 51, -.12, 1.1, () => chat(blue, white));
          place(107, 81, .16, .86, () => chat(foam, ink));
          break;
        }
        if (motif == Motif.offline) {
          dot(51, 63, 24, ice);
          dot(78, 47, 30, ice);
          dot(107, 63, 24, ice);
          box(30, 60, 96, 26, 12, ice);
          place(80, 73, 0, 1.15, padlock);
          break;
        }
        line(80, 39, 80, 20, 6, ink);
        dot(80, 17, 7, sea);
        box(51, 88, 58, 25, 12, blue);
        cross(80, 103, 7, foam);
        box(26, 46, 108, 33, 12, blue);
        box(34, 32, 92, 62, 24, mist);
        box(34, 29, 92, 61, 24, white);
        box(44, 41, 72, 39, 17, ink);
        for (final x in [63.0, 97.0]) {
          box(x - 4, 52 + 5 * blink, 8, 12 - 10 * blink, 4, foam);
        }
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = foam;
        c.drawPath(
          Path()
            ..moveTo(74, 66)
            ..quadraticBezierTo(80, 73, 86, 66),
          p,
        );
        if (motif == Motif.support) {
          line(129, 70, 118, 90, 5, sea);
          line(118, 90, 100, 90, 5, sea);
          dot(100, 90, 5, ink);
        }
      case Motif.parcel:
        place(70, 63, -.11, 1, () {
          box(-48, -38, 98, 83, 9, ink);
          box(-48, -38, 82, 83, 9, sky);
          box(-48, -20, 82, 23, 0, white);
          cross(-29, -9, 9, blue);
          for (var i = 0; i < 10; i++) {
            box(-37 + i * 5, 14, i % 3 == 0 ? 4 : 2, 20, 0, ink);
          }
        });
        place(111, 75, .08, .96, lens);
      case Motif.controls:
        place(76, 65, -.14, 1, () {
          box(-48, -37, 96, 82, 16, ink);
          box(-48, -41, 96, 81, 16, blue);
          for (final y in [-21.0, 0.0, 21.0]) {
            line(-32, y, 32, y, 5, ice);
            dot(y == 0 ? 16 : -12, y, 9, white);
            dot(y == 0 ? 16 : -12, y, 5, sea);
          }
        });
        dot(121, 90, 20, foam);
        dot(125, 85, 16, ink);
        dot(132, 80, 13, foam);
      case Motif.medicine:
        place(63, 60, -.21, 1, () {
          box(-30, -30, 60, 79, 11, ice);
          box(-30, -12, 60, 43, 0, blue);
          cross(0, 10, 13, white);
          box(-26, -44, 52, 18, 5, ink);
        });
        place(109, 85, -.72, 1.25, capsule);
    }
  }
}
