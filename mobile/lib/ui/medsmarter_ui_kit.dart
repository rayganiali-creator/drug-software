import 'dart:ui';

import 'package:flutter/material.dart';

import '../components/app_icon.dart';
import '../design/theme.dart';

/// ============================================================================
/// MedSmarter Unified UI Kit (Glassmorphism + Soft 3D Medical Green)
/// Pure Flutter — Zero external dependencies — RTL & Light/Dark Ready
/// ============================================================================

class MedColors {
  // Primary Medical Green Tokens
  static const Color primaryEmerald = Color(0xFF385B6B);
  static const Color deepMedicalGreen = Color(0xFF243832);
  static const Color secondaryGreen = Color(0xFF9BBAC6);
  static const Color mint = Color(0xFFE8F0EC);
  static const Color paleMint = Color(0xFFEAF0EA);
  static const Color background = Color(0xFFF8F5EE);

  // Glass Surface & Border (Light)
  static const Color glassSurface = Color.fromRGBO(255, 255, 255, 0.72);
  static const Color glassSurfaceStrong = Color.fromRGBO(255, 255, 255, 0.86);
  static const Color glassBorder = Color.fromRGBO(255, 255, 255, 0.85);

  // Dark Mode Medical Green Surfaces
  static const Color darkBackground = Color(0xFF1C2728);
  static const Color darkBackgroundAlt = Color(0xFF263A34);
  static const Color darkGlassSurface = Color.fromRGBO(38, 58, 52, 0.92);
  static const Color darkGlassBorder = Color.fromRGBO(64, 83, 74, 0.85);

  // Text Tokens
  static const Color textPrimary = Color(0xFF243832);
  static const Color textSecondary = Color(0xFF526660);
  static const Color darkTextPrimary = Color(0xFFEEF3EF);
  static const Color darkTextSecondary = Color(0xFFB3C4BD);

  // Semantic Status Tokens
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
      surface: MedColors.paleMint,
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
        backgroundColor: Colors.transparent,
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
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: MedColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: MedColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: MedColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: MedColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: MedColors.textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: MedColors.deepMedicalGreen.withAlpha(24),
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
        backgroundColor: Colors.transparent,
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
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: MedColors.darkTextPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: MedColors.darkTextPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: MedColors.darkTextPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: MedColors.darkTextPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: MedColors.darkTextSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
/// 1. Ambient Medical Green Scaffold (پس‌زمینه با نور محیطی برای جلوه شیشه‌ای)
/// ----------------------------------------------------------------------------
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
      body: Stack(
        children: [
          SafeArea(
            bottom: !extendBody,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Responsive centering on Tablet / Desktop without stretching mobile UI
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
        ],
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
    this.borderRadius = 22,
    this.blurSigma = 0,
    this.onTap,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(borderRadius.clamp(0.0, 14.0));
    final surface = tintColor ?? theme.colorScheme.surface;
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: tintColor == null && blurSigma > 0
            ? surface.withValues(alpha: .94)
            : surface,
        borderRadius: radius,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    final card = Padding(
      padding: margin ?? EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: radius,
        child: blurSigma > 0
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: panel,
              )
            : panel,
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        splashColor: MedColors.primaryEmerald.withAlpha(24),
        highlightColor: MedColors.mint.withAlpha(32),
        child: card,
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
/// 3. Soft 3D Tactile Buttons (دکمه اصلی سه‌بعدی برجسته و دکمه ثانویه شیشه‌ای)
/// ----------------------------------------------------------------------------
/// A short state transition with a stable layout slot and a static reduced-motion path.
class MedStateSwap extends StatelessWidget {
  const MedStateSwap({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .12),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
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
        : const Duration(milliseconds: 160);

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: duration,
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: enabled ? base : Theme.of(context).disabledColor,
            boxShadow: enabled && !_pressed
                ? [
                    BoxShadow(
                      color: base.withValues(alpha: .22),
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ]
                : const [],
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
                    strokeWidth: 2.2,
                    color: foreground,
                  ),
                )
              else ...[
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: foreground, size: 20),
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
                        fontWeight: FontWeight.w700,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDanger
        ? (isDark ? const Color(0xFFFFADB5) : const Color(0xFF923642))
        : (Theme.of(context).colorScheme.onSurface);

    return MedGlassCard(
      onTap: onPressed,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      tintColor: isDanger
          ? (isDark ? const Color(0xFF492932) : const Color(0xFFFBE9EB))
          : (isDark ? MedColors.darkGlassSurface : const Color(0xFFE5F2EF)),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: fg, size: 19),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: MedTheme.fontFamily,
              color: fg,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btn = Stack(
      clipBehavior: Clip.none,
      children: [
        MedGlassCard(
          onTap: onPressed,
          borderRadius: 14,
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 21,
            color: isDark
                ? MedColors.darkTextPrimary
                : MedColors.deepMedicalGreen,
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            top: -4,
            left: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
              decoration: BoxDecoration(
                color: MedColors.danger,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                badgeCount > 9 ? '+9' : '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

/// ----------------------------------------------------------------------------
/// 4. Compact bottom navigation
/// ----------------------------------------------------------------------------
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
    final surface = scheme.secondary;
    final divider = scheme.onSecondary.withValues(alpha: .14);
    final activeInk = scheme.primary;
    final activeText =
        Theme.of(context).extension<AppTokens>()?.colors.primaryInk ??
        scheme.onSecondary;
    final inactiveInk = scheme.onSecondary.withValues(alpha: .82);
    final activeTile = activeInk.withValues(alpha: .22);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: divider)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(items.length, (i) {
                final active = i == currentIndex;
                final item = items[i];
                final ink = active ? activeText : inactiveInk;
                final label = Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: MedTheme.fontFamily,
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: ink,
                  ),
                );
                return Expanded(
                  child: GestureDetector(
                    key: item.touchKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 62),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: duration,
                              height: 3,
                              width: active ? 30 : 0,
                              decoration: BoxDecoration(
                                color: activeInk,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                            const SizedBox(height: 5),
                            AnimatedContainer(
                              duration: duration,
                              width: 44,
                              height: 30,
                              decoration: BoxDecoration(
                                color: active ? activeTile : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: item.artwork != null
                                    ? AppIcon(
                                        item.artwork!,
                                        size: 23,
                                        color: ink,
                                      )
                                    : Icon(
                                        active ? item.activeIcon : item.icon,
                                        size: 21,
                                        color: ink,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            if (Directionality.of(context) ==
                                    TextDirection.ltr &&
                                !item.label.contains(' ') &&
                                MediaQuery.textScalerOf(context).scale(11) <=
                                    11)
                              FittedBox(fit: BoxFit.scaleDown, child: label)
                            else
                              label,
                            const SizedBox(height: 6),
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

/// ----------------------------------------------------------------------------
/// 5. Glass Form Fields & Search Bar
/// ----------------------------------------------------------------------------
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6, right: 4),
            child: Text(
              label!,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? MedColors.darkGlassSurface
                : MedColors.glassSurfaceStrong,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? MedColors.darkGlassBorder : MedColors.glassBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: MedColors.deepMedicalGreen.withAlpha(isDark ? 35 : 14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: onChanged,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: Theme.of(context).textTheme.bodyMedium,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: MedColors.primaryEmerald, size: 20)
                  : null,
              suffixIcon: suffix,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ----------------------------------------------------------------------------
/// 6. Status Badge, Filter Tabs, Medication Card, Chat Bubble & States
/// ----------------------------------------------------------------------------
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
    final Color color = switch (type) {
      MedStatusType.success =>
        dark ? const Color(0xFF8DE0BD) : const Color(0xFF176747),
      MedStatusType.warning =>
        dark ? const Color(0xFFFFD38A) : const Color(0xFF785019),
      MedStatusType.danger =>
        dark ? const Color(0xFFFFABB2) : const Color(0xFF923642),
      MedStatusType.info => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MedTheme.fontFamily,
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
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
    return MedGlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: List.generate(options.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: selected
                      ? const LinearGradient(
                          colors: [
                            MedColors.secondaryGreen,
                            MedColors.primaryEmerald,
                          ],
                        )
                      : null,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: MedColors.deepMedicalGreen.withAlpha(60),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [],
                ),
                alignment: Alignment.center,
                child: Text(
                  options[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: MedTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : Theme.of(context).textTheme.bodyMedium?.color,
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
    return MedGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [MedColors.secondaryGreen, MedColors.primaryEmerald],
              ),
              boxShadow: [
                BoxShadow(
                  color: MedColors.primaryEmerald.withAlpha(65),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.medication_outlined,
              color: Colors.white,
              size: 24,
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
                const SizedBox(height: 4),
                Text(
                  dosageAndSchedule,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (timeLabel != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: 14,
                        color: MedColors.primaryEmerald,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        timeLabel!,
                        style: const TextStyle(
                          fontFamily: MedTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: MedColors.primaryEmerald,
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
    return Align(
      alignment: isMe
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        margin: const EdgeInsets.symmetric(vertical: 5),
        child: isMe
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      MedColors.secondaryGreen,
                      MedColors.primaryEmerald,
                    ],
                  ),
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(18),
                    topEnd: Radius.circular(18),
                    bottomEnd: Radius.circular(18),
                    bottomStart: Radius.circular(4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: MedColors.deepMedicalGreen.withAlpha(55),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                    if (timestamp != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        timestamp!,
                        style: TextStyle(
                          color: Colors.white.withAlpha(190),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            : MedGlassCard(
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(height: 1.5),
                    ),
                    if (timestamp != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        timestamp!,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontSize: 10.5),
                      ),
                    ],
                  ],
                ),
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
    final accent = isError ? MedColors.danger : MedColors.primaryEmerald;
    return Center(
      child: MedGlassCard(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withAlpha(28),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: accent),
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
              style: Theme.of(context).textTheme.bodyMedium,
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
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
        left: 12,
        right: 12,
      ),
      child: MedGlassCard(
        borderRadius: 26,
        blurSigma: 8,
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    ),
  );
}
