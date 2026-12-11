import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// One optical treatment for account, clinical and primary application surfaces.
/// Blur is clipped to the panel; text is never blurred or faded.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.color,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.blur = true,
  });
  final Widget child;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding, margin;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final fill = color ?? scheme.surface;
    final border = BorderRadius.circular(radius);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            fill.withValues(alpha: dark ? .82 : .76),
            fill.withValues(alpha: dark ? .66 : .48),
          ],
        ),
        borderRadius: border,
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? .16 : .82),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: border,
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: dark ? .18 : .065),
              blurRadius: 22,
              offset: const Offset(0, 8),
              spreadRadius: -7,
            ),
            BoxShadow(
              color: scheme.primary.withValues(alpha: .04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: border,
          child: blur
              ? BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: panel,
                )
              : panel,
        ),
      ),
    );
  }
}

/// Drop-in card used by local account and reminder forms.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    this.child,
    this.color,
    this.margin,
    this.shape,
    this.elevation,
    this.clipBehavior,
  });
  final Widget? child;
  final Color? color;
  final EdgeInsetsGeometry? margin;
  final ShapeBorder? shape;
  final double? elevation;
  final Clip? clipBehavior;
  @override
  Widget build(BuildContext context) => GlassSurface(
    color: color,
    margin: margin ?? const EdgeInsets.all(4),
    child: child ?? const SizedBox.shrink(),
  );
}
