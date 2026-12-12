import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';

/// The shared interactive surface.
///
/// A solid fill, a hairline edge and one small shadow. On touch it settles a
/// couple of pixels under the finger. [neon] only sets the accent colour of the
/// edge for active elements; it never paints a glow.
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
    final travel = widget.depth.clamp(0, 4).toDouble() * 0.5;

    final edge = widget.neon == null
        ? (dark ? Colors.white.withValues(alpha: 0.12) : c.border)
        : Color.alphaBlend(
            widget.neon!.withValues(
              alpha: widget.neonStrength.clamp(0.25, 0.9),
            ),
            dark ? Colors.white.withValues(alpha: 0.12) : c.border,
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
            ..scale(pressed ? 0.993 : 1.0),
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: widget.flat && widget.neon == null
                  ? Colors.transparent
                  : edge,
            ),
            boxShadow: widget.flat
                ? null
                : [
                    BoxShadow(
                      color: dark
                          ? Colors.black.withValues(alpha: 0.30)
                          : c.textPrimary.withValues(alpha: 0.09),
                      offset: Offset(0, pressed ? 1 : 4),
                      blurRadius: pressed ? 3 : 9,
                      spreadRadius: -2,
                    ),
                  ],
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
