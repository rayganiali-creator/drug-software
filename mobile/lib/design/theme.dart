import '../ui/medsmarter_ui_kit.dart';

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'tokens.g.dart';

/// Design tokens exposed to widgets through the theme (`context.colors`, `context.text`).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({required this.colors, required this.elevations});

  final AppColors colors;
  final Map<int, List<BoxShadow>> elevations;

  @override
  AppTokens copyWith({
    AppColors? colors,
    Map<int, List<BoxShadow>>? elevations,
  }) => AppTokens(
    colors: colors ?? this.colors,
    elevations: elevations ?? this.elevations,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) =>
      t < 0.5 ? this : (other as AppTokens? ?? this);
}

extension TokenContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
  AppColors get colors => tokens.colors;
  List<BoxShadow> elevation(int level) => tokens.elevations[level] ?? const [];

  /// True on window widths below the `medium` breakpoint.
  bool get isCompact => MediaQuery.sizeOf(this).width < Breakpoints.medium;
  bool get reducedMotion => MediaQuery.disableAnimationsOf(this);
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
  AppText get text => AppText._(this);
}

/// Type scale from tokens; display/h1-h3 shrink on compact widths (same rule as the web CSS).
class AppText {
  const AppText._(this._context);
  final BuildContext _context;

  TextStyle _s(TypeToken t, {Color? color}) => TextStyle(
    fontFamily: MedTheme.fontFamily,
    fontSize: t.size,
    height: t.height,
    fontWeight: t.weight == FontWeight.w800 ? FontWeight.w700 : t.weight,
    color: color ?? _context.colors.textPrimary,
  );

  TypeToken _pick(TypeToken normal, TypeToken? compact) =>
      _context.isCompact && compact != null ? compact : normal;

  TextStyle get display =>
      _s(_pick(TypeScale.display, TypeScaleCompact.display));
  TextStyle get h1 => _s(_pick(TypeScale.h1, TypeScaleCompact.h1));
  TextStyle get h2 => _s(_pick(TypeScale.h2, TypeScaleCompact.h2));
  TextStyle get h3 => _s(_pick(TypeScale.h3, TypeScaleCompact.h3));
  TextStyle get h4 => _s(TypeScale.h4);
  TextStyle get body => _s(TypeScale.body);
  TextStyle get bodySmall => _s(TypeScale.bodySmall);
  TextStyle get caption =>
      _s(TypeScale.caption, color: _context.colors.textSecondary);
  TextStyle get label => _s(TypeScale.label);
  TextStyle get button => _s(TypeScale.button);
}

enum AppPalette {
  teal,
  blue,
  sage,
  plum,
  mint,
  midnight,
  charcoal,
  honey,
  nude;

  static const numbered = [midnight, charcoal, honey, nude];

  int? get number => switch (this) {
    midnight => 1,
    charcoal => 2,
    honey => 3,
    nude => 4,
    _ => null,
  };

  String numberLabel(bool english) {
    final value = number!;
    return english ? '$value' : '۱۲۳۴'[value - 1];
  }
}

AppPalette paletteFromName(String name) => AppPalette.values.firstWhere(
  (palette) => palette.name == name,
  orElse: () => AppPalette.charcoal,
);

/// Canvas, supporting surfaces, action color, and high-signal detail.
(Color, Color, Color, Color) paletteColors(AppPalette palette, bool dark) {
  if (palette.number != null) {
    final colors = _numberedColors(palette, dark);
    return (
      colors.background,
      colors.secondary,
      colors.primary,
      colors.focusRing,
    );
  }
  final (canvas, support, action, detail) = switch ((palette, dark)) {
    (AppPalette.teal, false) => (
      0xFFFFFFFF,
      0xFFE5F3EF,
      0xFF087969,
      0xFFB9384A,
    ),
    (AppPalette.teal, true) => (0xFF111B19, 0xFF213B35, 0xFF83D8C7, 0xFFFFA6AE),
    (AppPalette.blue, false) => (
      0xFFF7FAFF,
      0xFFE4EDF6,
      0xFF245783,
      0xFF9A5A08,
    ),
    (AppPalette.blue, true) => (0xFF111A24, 0xFF223649, 0xFFA6CDF3, 0xFFFFC775),
    (AppPalette.sage, false) => (
      0xFFFCFAF4,
      0xFFEDF0E1,
      0xFF53652F,
      0xFFA74436,
    ),
    (AppPalette.sage, true) => (0xFF191C14, 0xFF313927, 0xFFC6D999, 0xFFF4AF9F),
    (AppPalette.plum, false) => (
      0xFFFAF8FD,
      0xFFECEAF7,
      0xFF4B4F88,
      0xFFA33E63,
    ),
    (AppPalette.plum, true) => (0xFF181826, 0xFF30304A, 0xFFC5C7FF, 0xFFFFADD0),
    (AppPalette.mint, _) => (
      (dark ? AppColors.dark : AppColors.light).background.toARGB32(),
      (dark ? AppColors.dark : AppColors.light).secondary.toARGB32(),
      (dark ? AppColors.dark : AppColors.light).primary.toARGB32(),
      (dark ? AppColors.dark : AppColors.light).focusRing.toARGB32(),
    ),
    _ => throw StateError('Unknown color palette'),
  };
  return (Color(canvas), Color(support), Color(action), Color(detail));
}

Color paletteSwatch(AppPalette palette) => paletteColors(palette, false).$3;

/// Shared edge and elevation for Android controls in every interaction state.
ButtonStyle tactileControlStyle(ColorScheme scheme, {double rest = 2.5}) =>
    ButtonStyle(
      elevation: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return 0;
        if (states.contains(WidgetState.pressed)) return 0;
        if (states.contains(WidgetState.hovered)) return rest + 1;
        return rest;
      }),
      shadowColor: WidgetStatePropertyAll(
        scheme.shadow.withValues(
          alpha: scheme.brightness == Brightness.dark ? 0.30 : 0.14,
        ),
      ),
      animationDuration: const Duration(milliseconds: 120),
    );

/// Screen accents from the reviewed Android design.
enum AppSection {
  entry,
  home,
  medication,
  assistant,
  conversations,
  account,
  profile,
  settings,
  clinical,
  safety,
  professional,
  owner,
}

AppColors _numberedColors(AppPalette palette, bool dark) {
  final base = dark ? AppColors.dark : AppColors.light;
  final (
    bg,
    surface,
    secondary,
    accent,
    ink,
    muted,
    border,
    onAccent,
    detail,
    focus,
  ) = switch ((palette, dark)) {
    (AppPalette.midnight, true) => (
      0xFF1A1B2F,
      0xFF162447,
      0xFF1F4068,
      0xFFF1667B,
      0xFFFFFFFF,
      0xFFBCC8DB,
      0xFF3A5378,
      0xFF151016,
      0xFFF1667B,
      0xFFF1667B,
    ),
    (AppPalette.charcoal, true) => (
      0xFF121212,
      0xFF1E1E1E,
      0xFF1E1E1E,
      0xFF2EA063,
      0xFFE0E0E0,
      0xFFABABAB,
      0xFF2C2C2C,
      0xFF0A1C12,
      0xFF2EA063,
      0xFF2EA063,
    ),
    (AppPalette.honey, false) => (
      0xFFFAF5EC,
      0xFFF3E6D5,
      0xFFF0E1CF,
      0xFFC16128,
      0xFF4D1C0B,
      0xFF795240,
      0xFFD6BDA7,
      0xFF160900,
      0xFFFFC62D,
      0xFFEC7700,
    ),
    (AppPalette.nude, false) => (
      0xFFF2EAE1,
      0xFFE4D5C7,
      0xFFE4D5C7,
      0xFFC28B7B,
      0xFF3D3835,
      0xFF7A6F68,
      0xFFC7B5A8,
      0xFF211613,
      0xFFC28B7B,
      0xFFC28B7B,
    ),
    (AppPalette.midnight, false) => (
      0xFFF7F8FC,
      0xFFE8EEF8,
      0xFFDEE8F7,
      0xFFF1667B,
      0xFF192644,
      0xFF4E5F7A,
      0xFFBDCBE0,
      0xFF23131B,
      0xFFF1667B,
      0xFFBE4059,
    ),
    (AppPalette.charcoal, false) => (
      0xFFF7F8F7,
      0xFFECF0EE,
      0xFFE1E8E4,
      0xFF2EA063,
      0xFF1C2923,
      0xFF516057,
      0xFFBCCAC2,
      0xFF102016,
      0xFF2EA063,
      0xFF207449,
    ),
    (AppPalette.honey, true) => (
      0xFF241913,
      0xFF302319,
      0xFF3C2A1E,
      0xFFF6A348,
      0xFFFBECDD,
      0xFFD9BEA6,
      0xFF5E4637,
      0xFF29190D,
      0xFFFFC62D,
      0xFFF6A348,
    ),
    (AppPalette.nude, true) => (
      0xFF25201E,
      0xFF302825,
      0xFF3D322E,
      0xFFDAA495,
      0xFFF5E8E2,
      0xFFCBB8AF,
      0xFF604E46,
      0xFF2A1B17,
      0xFFDAA495,
      0xFFDAA495,
    ),
    _ => throw StateError('Expected a numbered palette'),
  };
  final label = Color(ink);
  final action = Color(accent);
  final panel = Color(surface);
  final onAction = Color(onAccent);
  final selected = Color.lerp(panel, Color(detail), dark ? .15 : .21)!;
  return base.copyWith(
    background: Color(bg),
    surface: panel,
    surfaceElevated: panel,
    surfaceSunken: Color(secondary),
    secondary: Color(secondary),
    onSecondary: label,
    secondaryContainer: panel,
    onSecondaryContainer: label,
    textPrimary: label,
    textSecondary: Color(muted),
    textMuted: Color(muted),
    primary: action,
    primaryInk: dark ? action : Color.lerp(action, label, .55)!,
    onPrimary: onAction,
    primaryHover: action,
    accent: action,
    onAccent: onAction,
    primaryContainer: selected,
    onPrimaryContainer: label,
    accentContainer: selected,
    onAccentContainer: label,
    border: Color(border),
    borderControl: Color.lerp(Color(border), label, .45)!,
    focusRing: Color(focus),
    danger: palette == AppPalette.honey && !dark
        ? const Color(0xFFB73225)
        : base.danger,
  );
}

AppColors _themedColors(AppColors base, AppPalette palette, bool dark) {
  if (palette.number != null) return _numberedColors(palette, dark);
  if (palette == AppPalette.mint) return base;
  final (canvas, support, action, detail) = paletteColors(palette, dark);
  final ink = dark ? const Color(0xFFF2F6F4) : const Color(0xFF172923);
  final onAction = dark ? canvas : Colors.white;
  final surface = Color.lerp(canvas, support, 0.48)!;
  final danger = dark ? const Color(0xFFFFA6AE) : const Color(0xFFB9384A);
  return base.copyWith(
    background: canvas,
    surface: surface,
    surfaceElevated: surface,
    surfaceSunken: support,
    primary: action,
    primaryInk: action,
    onPrimary: onAction,
    primaryContainer: support,
    onPrimaryContainer: ink,
    accent: action,
    onAccent: onAction,
    accentContainer: support,
    onAccentContainer: ink,
    textPrimary: ink,
    textSecondary: Color.lerp(ink, canvas, 0.25),
    border: Color.lerp(support, ink, 0.18),
    borderControl: Color.lerp(surface, ink, 0.53),
    focusRing: palette == AppPalette.teal ? action : detail,
    danger: danger,
    dangerContainer: dark ? const Color(0xFF492932) : const Color(0xFFFBE9EB),
    onDanger: dark ? const Color(0xFF35141A) : Colors.white,
    onDangerContainer: dark ? const Color(0xFFFFD9DE) : const Color(0xFF712733),
  );
}

ThemeData buildTheme(
  Brightness brightness, {
  AppPalette palette = AppPalette.charcoal,
  bool androidAppearance = false,
  AppSection? section,
}) {
  final isDark = brightness == Brightness.dark;
  final base = isDark ? AppColors.dark : AppColors.light;
  final c = _themedColors(base, palette, isDark);
  final e = brightness == Brightness.dark ? Elevations.dark : Elevations.light;
  TextStyle t(TypeToken k, {Color? color}) => TextStyle(
    fontFamily: MedTheme.fontFamily,
    fontSize: k.size,
    height: k.height,
    fontWeight: k.weight == FontWeight.w800 ? FontWeight.w700 : k.weight,
    color: color ?? c.textPrimary,
  );
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primaryContainer,
    onPrimaryContainer: c.onPrimaryContainer,
    secondary: c.secondary,
    onSecondary: c.onSecondary,
    secondaryContainer: c.secondaryContainer,
    onSecondaryContainer: c.onSecondaryContainer,
    tertiary: c.accent,
    onTertiary: c.onAccent,
    tertiaryContainer: c.accentContainer,
    onTertiaryContainer: c.onAccentContainer,
    error: c.danger,
    onError: c.onDanger,
    errorContainer: c.dangerContainer,
    onErrorContainer: c.onDangerContainer,
    surface: c.surface,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerLow: c.background,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surfaceElevated,
    surfaceContainerHighest: c.surfaceSunken,
    outline: c.borderControl,
    outlineVariant: c.border,
    scrim: c.scrim,
  );
  final brand = palette == AppPalette.mint || palette.number != null;
  final headerText = brand
      ? c.onSecondary
      : androidAppearance
      ? c.textPrimary
      : Colors.white;
  final seed = palette == AppPalette.teal
      ? MedColors.primaryEmerald
      : paletteSwatch(palette);
  final medTheme = isDark
      ? MedTheme.dark(seed: seed)
      : MedTheme.light(seed: seed);
  return ThemeData(
    useMaterial3: medTheme.useMaterial3,
    brightness: medTheme.brightness,
    fontFamily: MedTheme.fontFamily,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: brand
          ? c.secondary
          : androidAppearance
          ? c.surface.withValues(alpha: .73)
          : isDark
          ? const Color(0xFF17292E)
          : Color.lerp(c.primary, const Color(0xFF023B39), 0.46),
      foregroundColor: headerText,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t(TypeScale.h3, color: headerText),
      iconTheme: IconThemeData(color: headerText, size: 22),
      actionsIconTheme: IconThemeData(color: headerText, size: 22),
    ),
    scaffoldBackgroundColor: androidAppearance
        ? Colors.transparent
        : c.background,
    disabledColor: c.disabled,
    navigationBarTheme: NavigationBarThemeData(
      elevation: 3,
      backgroundColor: brand ? c.secondary : c.surface,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primaryContainer,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceElevated,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
      elevation: 4,
      shadowColor: scheme.shadow.withValues(alpha: 0.20),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t(TypeScale.h3),
      contentTextStyle: t(TypeScale.bodySmall),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: androidAppearance
          ? c.surfaceElevated.withValues(alpha: 0.90)
          : c.surfaceElevated,
      elevation: 6,
      shadowColor: scheme.shadow.withValues(alpha: 0.26),
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.37),
      dragHandleColor: c.borderControl,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        disabledBackgroundColor: c.disabled,
        disabledForegroundColor: c.textMuted,
        textStyle: t(TypeScale.button),
        backgroundColor:
            section == null && androidAppearance && palette == AppPalette.sage
            ? const Color(0xFFB4432E)
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: c.onPrimary.withValues(alpha: 0.14)),
      ).merge(tactileControlStyle(scheme)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ).merge(tactileControlStyle(scheme)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: c.primaryContainer,
        foregroundColor: c.onPrimaryContainer,
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ).merge(tactileControlStyle(scheme, rest: 1.5)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.primaryInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primaryInk,
        textStyle: t(TypeScale.button),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primaryContainer,
      foregroundColor: c.onPrimaryContainer,
      elevation: 2,
      focusElevation: 3,
      hoverElevation: 3,
      highlightElevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: c.border),
      selectedColor: c.primaryContainer,
      showCheckmark: true,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surfaceElevated,
      elevation: 4,
      shadowColor: c.scrim.withValues(alpha: 0.18),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
      filled: true,
      fillColor: c.surfaceSunken,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: c.borderControl),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: c.focusRing, width: 1.5),
      ),
    ),
    textTheme: TextTheme(
      displayLarge: t(TypeScale.display),
      headlineLarge: t(TypeScale.h1),
      headlineMedium: t(TypeScale.h2),
      headlineSmall: t(TypeScale.h3),
      titleLarge: t(TypeScale.h3),
      titleMedium: t(TypeScale.h4),
      titleSmall: t(TypeScale.label),
      bodyLarge: t(TypeScale.body),
      bodyMedium: t(TypeScale.bodySmall),
      bodySmall: t(TypeScale.caption, color: c.textSecondary),
      labelLarge: t(TypeScale.button),
      labelMedium: t(TypeScale.label),
      labelSmall: t(TypeScale.caption),
    ),
    dividerColor: c.border,
    focusColor: c.focusRing,
    splashFactory: InkRipple.splashFactory,
    // Native feel per platform: Cupertino swipe-back on iOS, predictive back on Android.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.textPrimary,
      contentTextStyle: t(TypeScale.bodySmall, color: c.background),
      actionTextColor: c.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.textPrimary,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      textStyle: t(TypeScale.caption, color: c.background),
    ),
    extensions: [AppTokens(colors: c, elevations: e)],
  );
}
