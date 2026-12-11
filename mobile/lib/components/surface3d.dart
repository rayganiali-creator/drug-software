import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';

/// A lightly raised surface that settles under the finger when pressed.
class Press3D extends StatefulWidget {
  const Press3D({
    super.key,
    required this.child,
    this.onTap,
    this.baseColor,
    this.radius = Radii.lg,
    this.padding = EdgeInsets.zero,
    this.depth = 4,
    this.neon,
    this.neonStrength = 0.32,
    this.enabled = true,
    this.flat = false,
    this.haptic = false,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? baseColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double depth;
  final Color? neon;
  final double neonStrength;
  final bool enabled;
  final bool flat;
  final bool haptic;
  final String? semanticLabel;

  @override
  State<Press3D> createState() => _Press3DState();
}

class _Press3DState extends State<Press3D> {
  bool _pressed = false;

  bool get _active => widget.enabled && widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = widget.baseColor ?? c.surface.withValues(alpha: 0.88);
    final top = Color.lerp(base, Colors.white, dark ? 0.045 : 0.14)!;
    final bottom = Color.lerp(base, Colors.black, dark ? 0.075 : 0.025)!;
    final lip = Color.lerp(base, Colors.black, dark ? 0.22 : 0.12)!;
    final depth = widget.depth * 0.45;
    final flat = widget.flat;
    final neon = widget.neon;

    return Semantics(
      container: true,
      button: widget.onTap != null,
      enabled: _active,
      label: widget.semanticLabel,
      onTap: _active ? widget.onTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _active ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: _active
            ? (_) {
                setState(() => _pressed = false);
                if (widget.haptic) HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: AnimatedContainer(
          duration: context.reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          padding: widget.padding,
          transform: Matrix4.identity()
            ..translate(0.0, _pressed ? depth * 0.8 : 0.0)
            ..scale(_pressed ? 0.993 : 1.0),
          decoration: flat
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                )
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [top, base, bottom],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(widget.radius),
                  boxShadow: [
                    // a narrow lower edge
                    BoxShadow(
                      color: lip,
                      offset: Offset(0, _pressed ? 1 : depth),
                      blurRadius: 0,
                    ),
                    // ambient shadow on the page
                    BoxShadow(
                      color: dark
                          ? Colors.black.withValues(alpha: 0.24)
                          : c.textPrimary.withValues(alpha: 0.085),
                      offset: Offset(0, _pressed ? depth + 2 : depth + 3),
                      blurRadius: _pressed ? 4 : 10,
                      spreadRadius: -2,
                    ),
                    if (neon != null)
                      BoxShadow(
                        color: neon.withValues(
                          alpha: widget.neonStrength * (_pressed ? 0.12 : 0.2),
                        ),
                        offset: const Offset(0, 2),
                        blurRadius: _pressed ? 5 : 9,
                        spreadRadius: -3,
                      ),
                  ],
                ),
          // Painted above the child so the lit rim costs no layout space.
          foregroundDecoration: flat
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.white.withValues(alpha: 0.43),
                  ),
                ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
