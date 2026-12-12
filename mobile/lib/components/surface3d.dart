import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';

/// The shared interactive surface.
///
/// A quiet top-to-bottom tint, a hairline edge and one soft shadow. On touch it
/// settles a couple of pixels under the finger. [neon] tints the edge of an
/// active element; it never paints a glow. Set [glass] for a frosted panel that
/// keeps the page tint visible behind the content.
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
    this.glass = false,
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
  final bool glass;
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
    final radius = BorderRadius.circular(widget.radius);

    // The vertical tint is the only "depth" paint: light from the top edge.
    final top = Color.lerp(base, Colors.white, dark ? 0.06 : 0.10)!;
    final bottom = Color.lerp(base, Colors.black, dark ? 0.14 : 0.04)!;
    final fill = widget.glass
        ? base.withValues(alpha: dark ? 0.62 : 0.72)
        : base;

    final edge = widget.neon == null
        ? (dark ? Colors.white.withValues(alpha: 0.10) : c.border)
        : Color.alphaBlend(
            widget.neon!.withValues(
              alpha: widget.neonStrength.clamp(0.25, 0.9),
            ),
            dark ? Colors.white.withValues(alpha: 0.12) : c.border,
          );

    final body = AnimatedContainer(
      duration: context.reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      padding: widget.padding,
      transform: Matrix4.identity()
        ..translate(0.0, pressed ? travel : 0.0)
        ..scale(pressed ? 0.994 : 1.0),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            widget.glass
                ? Color.alphaBlend(top.withValues(alpha: 0.60), fill)
                : top,
            widget.glass
                ? Color.alphaBlend(bottom.withValues(alpha: 0.30), fill)
                : bottom,
          ],
        ),
        border: Border.all(
          color: widget.flat && widget.neon == null
              ? Colors.transparent
              : widget.glass
              ? Colors.white.withValues(alpha: dark ? 0.12 : 0.72)
              : edge,
        ),
        boxShadow: widget.flat
            ? null
            : [
                BoxShadow(
                  color: dark
                      ? Colors.black.withValues(alpha: 0.34)
                      : const Color(0xFF0B3D2F).withValues(alpha: 0.07),
                  offset: Offset(0, pressed ? 1 : 5),
                  blurRadius: pressed ? 4 : 14,
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: dark
                      ? Colors.black.withValues(alpha: 0.22)
                      : const Color(0xFF0B3D2F).withValues(alpha: 0.05),
                  offset: Offset(0, pressed ? 0 : 1),
                  blurRadius: 3,
                  spreadRadius: 0,
                ),
              ],
      ),
      child: ClipRRect(borderRadius: radius, child: widget.child),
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
        child: widget.glass
            ? ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: body,
                ),
              )
            : body,
      ),
    );
  }
}
