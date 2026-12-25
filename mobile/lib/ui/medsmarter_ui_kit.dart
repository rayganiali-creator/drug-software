import 'package:flutter/material.dart';

import '../components/app_icon.dart';
import '../design/theme.dart';

/// ============================================================================
/// MedSmarter Unified UI Kit (Clean Clinical Minimalism)
/// Pure Flutter — Zero external dependencies — RTL & Light/Dark Ready
/// ============================================================================

class MedColors {
  static const Color primaryEmerald = Color(0xFF1758BC);
  static const Color deepMedicalGreen = Color(0xFF102951);
  static const Color secondaryGreen = Color(0xFF84CBFF);
  static const Color mint = Color(0xFFE2EFFD);
  static const Color paleMint = Color(0xFFE8F0FB);
  static const Color background = Color(0xFFF2F6FC);

  static const Color glassSurface = Color(0xFFFFFFFF);
  static const Color glassSurfaceStrong = Color(0xFFFFFFFF);
  static const Color glassBorder = Color(0xFFDCE6F4);

  static const Color darkBackground = Color(0xFF0B1527);
  static const Color darkBackgroundAlt = Color(0xFF14243C);
  static const Color darkGlassSurface = Color(0xFF14243C);
  static const Color darkGlassBorder = Color(0xFF2B415F);

  static const Color textPrimary = Color(0xFF102951);
  static const Color textSecondary = Color(0xFF516683);
  static const Color darkTextPrimary = Color(0xFFF1F7FF);
  static const Color darkTextSecondary = Color(0xFFB0C4DC);

  static const Color success = Color(0xFF16A36A);
  static const Color warning = Color(0xFFE5A000);
  static const Color danger = Color(0xFFD94848);
}

class MedTheme {
  static const String fontFamily = 'Vazirmatn';

  static ThemeData light({Color seed = MedColors.primaryEmerald}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      primary: seed,
      secondary: MedColors.secondaryGreen,
      surface: Colors.white,
      error: MedColors.danger,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: MedColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: MedColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: MedColors.textPrimary,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: MedColors.textPrimary,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MedColors.glassBorder,
        thickness: 1,
      ),
    );
  }

  static ThemeData dark({Color seed = MedColors.primaryEmerald}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      primary: MedColors.secondaryGreen,
      secondary: MedColors.primaryEmerald,
      surface: MedColors.darkBackgroundAlt,
      error: MedColors.danger,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: MedColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: MedColors.darkBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: MedColors.darkTextPrimary,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: MedColors.darkTextPrimary,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MedColors.darkGlassBorder,
        thickness: 1,
      ),
    );
  }
}

class MedScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool extendBody;
  final bool extendBodyBehindAppBar;
  final Color? backgroundColor;

  const MedScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.extendBody = true,
    this.extendBodyBehindAppBar = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      backgroundColor:
          backgroundColor ??
          Theme.of(context).extension<AppTokens>()?.colors.background ??
          (isDark ? MedColors.darkBackground : MedColors.background),
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        bottom: !extendBody,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > 760) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: body,
                ),
              );
            }
            return body;
          },
        ),
      ),
    );
  }
}

class MedGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final VoidCallback? onTap;
  final Color? tintColor;

  const MedGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 14,
    this.blurSigma = 0,
    this.onTap,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius.clamp(0.0, 20.0));
    final surface = tintColor ?? scheme.surface;

    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: radius,
        border: surface == scheme.surface || surface == Colors.transparent
            ? null
            : Border.all(color: scheme.outlineVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );

    final card = Padding(
      padding: margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: surface == scheme.surface && borderRadius >= 12
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: .065),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(borderRadius: radius, child: panel),
      ),
    );

    if (onTap == null) return card;
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: scheme.primary.withValues(alpha: 0.08),
          highlightColor: scheme.primary.withValues(alpha: 0.04),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class MedStateSwap extends StatelessWidget {
  const MedStateSwap({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}

class MedPrimaryButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool fullWidth;
  final bool isLoading;
  final Color? customColor;

  const MedPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.fullWidth = true,
    this.isLoading = false,
    this.customColor,
  });

  @override
  State<MedPrimaryButton> createState() => _MedPrimaryButtonState();
}

class _MedPrimaryButtonState extends State<MedPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final scheme = Theme.of(context).colorScheme;
    final base = widget.customColor ?? scheme.primary;
    final foreground = widget.customColor == null
        ? scheme.onPrimary
        : Colors.white;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 110);

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedOpacity(
        duration: duration,
        opacity: _pressed ? 0.86 : 1.0,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(0, _pressed ? 1.4 : 0, 0)
            ..scaleByDouble(_pressed ? .98 : 1, _pressed ? .98 : 1, 1, 1),
          width: widget.fullWidth ? double.infinity : null,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: enabled && !_pressed
                ? [
                    BoxShadow(
                      color: base.withValues(alpha: .16),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
            color: enabled ? base : Theme.of(context).disabledColor,
          ),
          child: Row(
            mainAxisSize: widget.fullWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              else ...[
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: foreground, size: 19),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: MedStateSwap(
                    child: Text(
                      widget.label,
                      key: ValueKey(widget.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: MedTheme.fontFamily,
                        color: foreground,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MedSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool fullWidth;
  final bool isDanger;

  const MedSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.fullWidth = false,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = isDanger ? scheme.onErrorContainer : scheme.onSurface;
    final bg = isDanger ? scheme.errorContainer : scheme.surface;

    return MedGlassCard(
      onTap: onPressed,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      tintColor: bg,
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: fg, size: 18),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: MedTheme.fontFamily,
              color: fg,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class MedIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final int badgeCount;
  final String? tooltip;

  const MedIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.badgeCount = 0,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final btn = Stack(
      clipBehavior: Clip.none,
      children: [
        MedGlassCard(
          onTap: onPressed,
          borderRadius: 10,
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: scheme.onSurface),
        ),
        if (badgeCount > 0)
          Positioned(
            top: -4,
            left: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: scheme.error,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: scheme.surface, width: 1.5),
              ),
              child: Text(
                badgeCount > 9 ? '+9' : '$badgeCount',
                style: TextStyle(
                  color: scheme.onError,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

class MedNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Key? touchKey;
  final String? artwork;
  const MedNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.touchKey,
    this.artwork,
  });
}

class MedBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<MedNavItem> items;

  const MedBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final violet = dark ? const Color(0xffbdb8ff) : const Color(0xff5543bc);
    final timing = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: dark ? .22 : .07),
            offset: const Offset(0, -3),
            blurRadius: 14,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Row(
              children: List.generate(items.length, (i) {
                final item = items[i];
                final active = i == currentIndex;
                final assistant = item.artwork == 'assistantChat';
                final ink = assistant
                    ? violet
                    : active
                    ? scheme.primary
                    : scheme.onSurfaceVariant;
                final face = assistant
                    ? (dark ? const Color(0xff272051) : Colors.white)
                    : ink;
                return Expanded(
                  flex: assistant ? 14 : 10,
                  child: Semantics(
                    selected: active,
                    button: true,
                    child: GestureDetector(
                      key: item.touchKey,
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(1, 4, 1, 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 42,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: timing,
                                  curve: Curves.easeOutCubic,
                                  transform: Matrix4.translationValues(
                                    0,
                                    assistant
                                        ? (active ? -8 : -5)
                                        : active
                                        ? -2
                                        : 0,
                                    0,
                                  ),
                                  width: assistant
                                      ? 50
                                      : active
                                      ? 48
                                      : 38,
                                  height: assistant ? 42 : 34,
                                  decoration: BoxDecoration(
                                    color: assistant
                                        ? violet
                                        : active
                                        ? scheme.primary.withValues(
                                            alpha: dark ? .18 : .10,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      assistant ? 16 : 13,
                                    ),
                                    boxShadow: assistant
                                        ? [
                                            BoxShadow(
                                              color: violet.withValues(
                                                alpha: dark ? .17 : .26,
                                              ),
                                              blurRadius: 9,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: AnimatedScale(
                                    duration: timing,
                                    curve: Curves.easeOutBack,
                                    scale: active ? 1.10 : 1,
                                    child: item.artwork != null
                                        ? AppIcon(
                                            item.artwork!,
                                            size: assistant ? 29 : 24,
                                            color: face,
                                          )
                                        : Icon(
                                            active
                                                ? item.activeIcon
                                                : item.icon,
                                            size: 24,
                                            color: ink,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: MedTheme.fontFamily,
                                  fontSize: 12,
                                  fontWeight: active || assistant
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: timing,
                              width: active ? 27 : 0,
                              height: 3,
                              decoration: BoxDecoration(
                                color: ink,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class MedTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffix;
  final int maxLines;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const MedTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixIcon,
    this.suffix,
    this.maxLines = 1,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6, right: 2),
            child: Text(
              label!,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
        TextField(
          controller: controller,
          maxLines: maxLines,
          obscureText: obscureText,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, color: scheme.onSurfaceVariant, size: 20)
                : null,
            suffixIcon: suffix,
            filled: true,
            fillColor: WidgetStateColor.resolveWith(
              (s) => Color.lerp(
                scheme.surface,
                scheme.primary,
                s.contains(WidgetState.focused) ? 0.075 : .025,
              )!,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

enum MedStatusType { success, warning, danger, info }

class MedStatusBadge extends StatelessWidget {
  final String text;
  final MedStatusType type;
  const MedStatusBadge({
    super.key,
    required this.text,
    this.type = MedStatusType.info,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final (fg, bg) = switch (type) {
      MedStatusType.success =>
        dark
            ? (const Color(0xFF7CE0B0), const Color(0xFF132E22))
            : (const Color(0xFF136843), const Color(0xFFE7F6EE)),
      MedStatusType.warning =>
        dark
            ? (const Color(0xFFFFD37A), const Color(0xFF332610))
            : (const Color(0xFF8A5A00), const Color(0xFFFFF4DC)),
      MedStatusType.danger =>
        dark
            ? (const Color(0xFFFFA8B0), const Color(0xFF381A20))
            : (const Color(0xFFA62B2B), const Color(0xFFFDECEC)),
      MedStatusType.info => (
        scheme.onSurfaceVariant,
        scheme.surfaceContainerHighest,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MedTheme.fontFamily,
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class MedSegmentedFilter extends StatelessWidget {
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const MedSegmentedFilter({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      child: Row(
        children: List.generate(options.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: selected ? scheme.primary : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Text(
                  options[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: MedTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class MedMedicationCard extends StatelessWidget {
  final String name;
  final String dosageAndSchedule;
  final String? timeLabel;
  final MedStatusBadge? statusBadge;
  final VoidCallback? onTap;
  final Widget? trailing;

  const MedMedicationCard({
    super.key,
    required this.name,
    required this.dosageAndSchedule,
    this.timeLabel,
    this.statusBadge,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MedGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: scheme.primaryContainer,
            ),
            child: Icon(
              Icons.medication_outlined,
              color: scheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (statusBadge != null) statusBadge!,
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  dosageAndSchedule,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                if (timeLabel != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_outlined,
                        size: 13.5,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        timeLabel!,
                        style: TextStyle(
                          fontFamily: MedTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class MedChatBubble extends StatelessWidget {
  final String text;
  final bool isMe;
  final String? timestamp;

  const MedChatBubble({
    super.key,
    required this.text,
    required this.isMe,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: isMe
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? scheme.primary : scheme.surface,
          border: isMe
              ? null
              : Border.all(color: scheme.outlineVariant, width: 1),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(14),
            topEnd: const Radius.circular(14),
            bottomEnd: Radius.circular(isMe ? 14 : 4),
            bottomStart: Radius.circular(isMe ? 4 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: TextStyle(
                fontFamily: MedTheme.fontFamily,
                color: isMe ? scheme.onPrimary : scheme.onSurface,
                fontSize: 15,
                height: 1.6,
              ),
            ),
            if (timestamp != null) ...[
              const SizedBox(height: 4),
              Text(
                timestamp!,
                style: TextStyle(
                  fontFamily: MedTheme.fontFamily,
                  color: isMe
                      ? scheme.onPrimary.withValues(alpha: 0.72)
                      : scheme.onSurfaceVariant,
                  fontSize: 10.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class MedEmptyOrErrorState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  const MedEmptyOrErrorState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = isError ? scheme.error : scheme.primary;
    return Center(
      child: MedGlassCard(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: accent),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              MedPrimaryButton(
                label: actionLabel!,
                onPressed: onAction,
                fullWidth: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<T?> showMedGlassModal<T>({
  required BuildContext context,
  required Widget child,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: child,
    ),
  );
}

/// Move only the new page. The previous page never stays mounted for a fade.
class MedTabEntrance extends StatefulWidget {
  const MedTabEntrance({super.key, required this.index, required this.child});
  final int index;
  final Widget child;
  @override
  State<MedTabEntrance> createState() => _MedTabEntranceState();
}

class _MedTabEntranceState extends State<MedTabEntrance>
    with SingleTickerProviderStateMixin {
  late final _entry = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 240),
  );
  @override
  void didUpdateWidget(MedTabEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _entry.forward(from: 0);
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _entry,
      child: widget.child,
      builder: (context, child) {
        final remaining = still
            ? 0.0
            : 1 - Curves.easeOutCubic.transform(_entry.value);
        return Transform.translate(
          offset: Offset(0, 10 * remaining),
          transformHitTests: false,
          child: Opacity(opacity: 1 - .24 * remaining, child: child),
        );
      },
    );
  }
}
