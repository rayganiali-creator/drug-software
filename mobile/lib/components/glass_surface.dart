import 'package:flutter/material.dart';

import '../ui/medsmarter_ui_kit.dart';

/// Clean flat surface panel with a crisp 1px hairline border (replaces frosted glass).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.color,
    this.radius = 14,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.blur = false,
  });
  final Widget child;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding, margin;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    return MedGlassCard(
      borderRadius: radius,
      padding: padding,
      margin: margin,
      blurSigma: 0,
      tintColor: color,
      child: child,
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
    radius: 14,
    margin: margin ?? const EdgeInsets.all(4),
    child: child ?? const SizedBox.shrink(),
  );
}
