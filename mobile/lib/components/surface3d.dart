import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';
import 'glass_surface.dart';

/// Clean tactile surface with subtle press feedback (no 3D drop or neon glow).
class Press3D extends StatefulWidget {
  const Press3D({
    super.key,
    required this.child,
    this.onTap,
    this.baseColor,
    this.radius = Radii.md,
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
    final duration = context.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 110);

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
        child: AnimatedOpacity(
          duration: duration,
          opacity: _pressed ? 0.84 : 1.0,
          child: AnimatedScale(
            duration: duration,
            scale: _pressed ? 0.985 : 1.0,
            curve: Curves.easeOutCubic,
            child: widget.flat
                ? Padding(padding: widget.padding, child: widget.child)
                : GlassSurface(
                    color: widget.baseColor,
                    radius: widget.radius,
                    padding: widget.padding,
                    child: widget.child,
                  ),
          ),
        ),
      ),
    );
  }
}
