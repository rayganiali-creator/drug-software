import 'package:flutter/material.dart';

import '../design/theme.dart';
import '../design/tokens.g.dart';
import 'app_icon.dart';
import 'surface3d.dart';

enum ButtonVariant { primary, secondary, tonal, ai, ghost, danger }

enum ButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.md,
    this.iconStart,
    this.iconEnd,
    this.loading = false,
    this.block = false,
    this.haptic = false,
    this.raised = false,
    this.compactLabel = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final ButtonSize size;
  final String? iconStart;
  final String? iconEnd;
  final bool loading;
  final bool block;
  final bool haptic;
  final bool raised;
  final bool compactLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (variant) {
      ButtonVariant.primary => (c.primary, c.onPrimary),
      ButtonVariant.secondary => (c.surface, c.textPrimary),
      ButtonVariant.tonal => (c.primaryContainer, c.onPrimaryContainer),
      ButtonVariant.ai => (c.accent, c.onAccent),
      ButtonVariant.ghost => (c.surface, c.primaryInk),
      ButtonVariant.danger => (c.danger, c.onDanger),
    };
    final neon = switch (variant) {
      ButtonVariant.primary => c.primary,
      ButtonVariant.ai => c.accent,
      ButtonVariant.danger => c.danger,
      _ => null,
    };
    final height = switch (size) {
      ButtonSize.sm => ControlHeights.sm,
      ButtonSize.md => ControlHeights.md,
      ButtonSize.lg => ControlHeights.lg,
    };
    final enabled = onPressed != null && !loading;
    final style = context.text.button.copyWith(
      color: fg,
      fontSize: compactLabel
          ? 12
          : size == ButtonSize.sm
          ? 13
          : null,
    );
    final content = Row(
      mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (iconStart != null)
          AppIcon(iconStart!, size: IconSizes.sm, color: fg),
        if (loading || iconStart != null) const SizedBox(width: Space.s2),
        Flexible(
          child: Text(
            label,
            style: style,
            textAlign: TextAlign.center,
            softWrap: true,
          ),
        ),
        if (iconEnd != null && !loading) ...[
          const SizedBox(width: Space.s2),
          AppIcon(iconEnd!, size: IconSizes.sm, color: fg),
        ],
      ],
    );
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        elevation: raised && enabled ? 2 : 0,
        shadowColor: c.scrim.withValues(alpha: .13),
        child: Press3D(
          onTap: enabled ? onPressed : null,
          baseColor: bg,
          radius: size == ButtonSize.sm ? 10 : 12,
          depth: variant == ButtonVariant.ghost ? 2 : 4,
          neon: neon,
          neonStrength: 0.26,
          flat: variant == ButtonVariant.ghost,
          haptic: haptic,
          semanticLabel: label,
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: compactLabel
                ? Space.s2
                : size == ButtonSize.sm
                ? Space.s3
                : size == ButtonSize.lg
                ? Space.s6
                : Space.s5,
            vertical: 0,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: height < ControlHeights.touchTargetMin
                  ? ControlHeights.touchTargetMin
                  : height,
              minWidth: ControlHeights.touchTargetMin,
            ),
            // widthFactor keeps a non-block button as wide as its label, so
            // buttons inside a Wrap stay side by side.
            child: block
                ? content
                : Align(
                    alignment: Alignment.center,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: content,
                  ),
          ),
        ),
      ),
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.pressed = false,
    this.color,
  });
  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool pressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = filled || pressed;
    final bg = filled
        ? c.primary
        : pressed
        ? c.primaryContainer
        : c.surface;
    final fg =
        color ??
        (filled
            ? c.onPrimary
            : pressed
            ? c.onPrimaryContainer
            : c.textSecondary);
    return Tooltip(
      message: label,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Press3D(
          onTap: onPressed,
          baseColor: bg,
          radius: Radii.md,
          depth: active ? 4 : 3,
          neon: active ? c.primary : null,
          neonStrength: 0.20,
          semanticLabel: label,
          child: SizedBox(
            width: ControlHeights.md,
            height: ControlHeights.md,
            child: Center(child: AppIcon(icon, color: fg)),
          ),
        ),
      ),
    );
  }
}
