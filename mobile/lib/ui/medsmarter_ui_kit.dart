import 'dart:ui';

import 'package:flutter/material.dart';

/// ============================================================================
/// MedSmarter Unified UI Kit (Glassmorphism + Soft 3D Medical Green)
/// Pure Flutter — Zero external dependencies — RTL & Light/Dark Ready
/// ============================================================================

class MedColors {
  // Primary Medical Green Tokens
  static const Color primaryEmerald = Color(0xFF009B78);
  static const Color deepMedicalGreen = Color(0xFF006B58);
  static const Color secondaryGreen = Color(0xFF24B99A);
  static const Color mint = Color(0xFFDDF5EC);
  static const Color paleMint = Color(0xFFEFFAF5);
  static const Color background = Color(0xFFE8F5EF);

  // Glass Surface & Border (Light)
  static const Color glassSurface = Color.fromRGBO(255, 255, 255, 0.72);
  static const Color glassSurfaceStrong = Color.fromRGBO(255, 255, 255, 0.86);
  static const Color glassBorder = Color.fromRGBO(255, 255, 255, 0.85);

  // Dark Mode Medical Green Surfaces
  static const Color darkBackground = Color(0xFF0B1C19);
  static const Color darkBackgroundAlt = Color(0xFF102823);
  static const Color darkGlassSurface = Color.fromRGBO(20, 48, 42, 0.72);
  static const Color darkGlassBorder = Color.fromRGBO(110, 220, 195, 0.22);

  // Text Tokens
  static const Color textPrimary = Color(0xFF153B35);
  static const Color textSecondary = Color(0xFF648078);
  static const Color darkTextPrimary = Color(0xFFEAF7F3);
  static const Color darkTextSecondary = Color(0xFF9AB8B0);

  // Semantic Status Tokens
  static const Color success = Color(0xFF42A879);
  static const Color warning = Color(0xFFE6B85C);
  static const Color danger = Color(0xFFD96C72);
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
          (isDark ? MedColors.darkBackground : MedColors.background),
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: Stack(
        children: [
          // Soft Ambient Gradient Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark
                    ? [
                        const Color(0xFF0E2924),
                        MedColors.darkBackground,
                        const Color(0xFF081613),
                      ]
                    : [
                        MedColors.paleMint,
                        MedColors.background,
                        MedColors.mint,
                      ],
              ),
            ),
          ),
          // Subtle Ambient Light Orbs
          Positioned(
            top: -80,
            right: -60,
            child: _AmbientOrb(
              size: 260,
              color:
                  (isDark ? MedColors.primaryEmerald : MedColors.secondaryGreen)
                      .withAlpha(isDark ? 36 : 42),
            ),
          ),
          Positioned(
            bottom: 80,
            left: -70,
            child: _AmbientOrb(
              size: 240,
              color:
                  (isDark
                          ? MedColors.deepMedicalGreen
                          : MedColors.primaryEmerald)
                      .withAlpha(isDark ? 32 : 28),
            ),
          ),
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

class _AmbientOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _AmbientOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withAlpha(0)]),
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
/// 2. Glassmorphic Elevated Card (کارت شیشه‌ای سه‌بعدی نرم)
/// ----------------------------------------------------------------------------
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
    this.blurSigma = 16,
    this.onTap,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface =
        tintColor ??
        (isDark ? MedColors.darkGlassSurface : MedColors.glassSurface);
    final border = isDark ? MedColors.darkGlassBorder : MedColors.glassBorder;

    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : MedColors.deepMedicalGreen)
                .withAlpha(isDark ? 70 : 22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: (isDark ? MedColors.secondaryGreen : Colors.white).withAlpha(
              isDark ? 12 : 140,
            ),
            blurRadius: 2,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: border, width: 1.2),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  surface,
                  surface.withAlpha(
                    (surface.a * 255 * 0.85).round().clamp(0, 255),
                  ),
                ],
              ),
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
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
    final base = widget.customColor ?? MedColors.primaryEmerald;
    final deep = widget.customColor != null
        ? Color.lerp(widget.customColor, Colors.black, 0.25)!
        : MedColors.deepMedicalGreen;
    final light = widget.customColor != null
        ? Color.lerp(widget.customColor, Colors.white, 0.18)!
        : MedColors.secondaryGreen;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: enabled
                  ? [light, base, deep]
                  : [Colors.grey.shade400, Colors.grey.shade500],
            ),
            border: Border.all(
              color: Colors.white.withAlpha(enabled ? 95 : 40),
              width: 1.1,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: deep.withAlpha(_pressed ? 60 : 105),
                      blurRadius: _pressed ? 8 : 18,
                      offset: Offset(0, _pressed ? 3 : 8),
                    ),
                    BoxShadow(
                      color: Colors.white.withAlpha(70),
                      blurRadius: 1,
                      offset: const Offset(0, -1),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: widget.fullWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              else ...[
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: MedTheme.fontFamily,
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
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
        ? MedColors.danger
        : (isDark ? MedColors.secondaryGreen : MedColors.deepMedicalGreen);

    return MedGlassCard(
      onTap: onPressed,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      tintColor: isDanger
          ? MedColors.danger.withAlpha(24)
          : (isDark
                ? MedColors.darkGlassSurface
                : MedColors.paleMint.withAlpha(220)),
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
  const MedNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.touchKey,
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF142826) : const Color(0xFFFCFEFD);
    final divider = dark ? const Color(0xFF35514C) : const Color(0xFFD8E6E1);
    final activeInk = dark ? const Color(0xFF9AE6CE) : const Color(0xFF086456);
    final inactiveInk = dark
        ? const Color(0xFFB1C6C1)
        : const Color(0xFF4C6560);
    final activeTile = dark ? const Color(0xFF25463F) : const Color(0xFFE1F1EA);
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
                final ink = active ? activeInk : inactiveInk;
                final label = Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: MedTheme.fontFamily,
                    fontSize: 11,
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
                              height: 2,
                              width: active ? 20 : 0,
                              decoration: BoxDecoration(
                                color: activeInk,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                            const SizedBox(height: 5),
                            AnimatedContainer(
                              duration: duration,
                              width: 36,
                              height: 28,
                              decoration: BoxDecoration(
                                color: active ? activeTile : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                active ? item.activeIcon : item.icon,
                                size: 21,
                                color: ink,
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
    final Color color = switch (type) {
      MedStatusType.success => MedColors.success,
      MedStatusType.warning => MedColors.warning,
      MedStatusType.danger => MedColors.danger,
      MedStatusType.info => MedColors.primaryEmerald,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(90)),
      ),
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
                duration: const Duration(milliseconds: 180),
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
        blurSigma: 22,
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    ),
  );
}
