import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';

/// The one interactive surface used across the app.
///
/// It stays crisp and quiet: a solid fill, a hairline edge and a tight shadow.
/// On touch it moves down a couple of pixels, which gives the tactile feedback
/// without any glow or heavy depth. [neon] is not a glow; it only picks the
/// accent colour for the hairline edge of the active element.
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
    final base = widget.baseColor ?? c.surface;
    final pressed = _pressed && _active;
    final travel = widget.depth.clamp(0, 4) * 0.55;

    final edge = widget.neon == null
        ? c.border
        : Color.alphaBlend(
            widget.neon!.withValues(
              alpha: widget.neonStrength.clamp(0.25, 0.9),
            ),
            c.border,
          );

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
              : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          padding: widget.padding,
          transform: Matrix4.identity()
            ..translate(0.0, pressed ? travel : 0.0)
            ..scale(pressed ? 0.992 : 1.0),
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: widget.flat
                ? null
                : [
                    BoxShadow(
                      color: dark
                          ? Colors.black.withValues(alpha: 0.34)
                          : c.textPrimary.withValues(alpha: 0.10),
                      offset: Offset(0, pressed ? 1 : 4),
                      blurRadius: pressed ? 3 : 9,
                      spreadRadius: -2,
                    ),
                  ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: widget.flat && widget.neon == null
                  ? Colors.transparent
                  : edge,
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
