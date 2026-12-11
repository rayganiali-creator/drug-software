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

enum AppPalette { teal, blue, sage, plum }

AppPalette paletteFromName(String name) => switch (name) {
  'blue' => AppPalette.blue,
  'sage' => AppPalette.sage,
  'plum' => AppPalette.plum,
  _ => AppPalette.teal,
};

Color paletteSwatch(AppPalette palette) => switch (palette) {
  AppPalette.teal => const Color(0xFF0F615D),
  AppPalette.blue => const Color(0xFF2864B0),
  AppPalette.sage => const Color(0xFF3D715A),
  AppPalette.plum => const Color(0xFF6541A5),
};

AppColors _paletteColors(AppColors base, AppPalette palette, bool dark) {
  if (palette == AppPalette.teal) return base;
  final colors = switch ((palette, dark)) {
    (AppPalette.blue, false) => (
      const Color(0xFF2864B0),
      const Color(0xFFFFFFFF),
      const Color(0xFF1E4E8A),
      const Color(0xFFE8F1FD),
      const Color(0xFF163B68),
      const Color(0xFF263B5B),
      const Color(0xFFFFFFFF),
      const Color(0xFFE9EEF5),
      const Color(0xFF263B5B),
      const Color(0xFF6752B8),
      const Color(0xFFFFFFFF),
      const Color(0xFFF0EDFC),
      const Color(0xFF3D306F),
    ),
    (AppPalette.blue, true) => (
      const Color(0xFF93B9F3),
      const Color(0xFF0A1112),
      const Color(0xFFB3CDF5),
      const Color(0xFF17365F),
      const Color(0xFFD7E6FD),
      const Color(0xFFA6B4CD),
      const Color(0xFF0A1112),
      const Color(0xFF202B3E),
      const Color(0xFFE1E8F3),
      const Color(0xFFB5AAFF),
      const Color(0xFF0A1112),
      const Color(0xFF332966),
      const Color(0xFFE5DDFF),
    ),
    (AppPalette.sage, false) => (
      const Color(0xFF3D715A),
      const Color(0xFFFFFFFF),
      const Color(0xFF315E49),
      const Color(0xFFE7F3EC),
      const Color(0xFF1C4733),
      const Color(0xFF6D5850),
      const Color(0xFFFFFFFF),
      const Color(0xFFF4ECE8),
      const Color(0xFF533C34),
      const Color(0xFFB34C37),
      const Color(0xFFFFFFFF),
      const Color(0xFFFBEDE8),
      const Color(0xFF6C2C1D),
    ),
    (AppPalette.sage, true) => (
      const Color(0xFFA1D0B2),
      const Color(0xFF0A1112),
      const Color(0xFFBEE1C9),
      const Color(0xFF1B3D2D),
      const Color(0xFFD8F2E0),
      const Color(0xFFD7BDB1),
      const Color(0xFF0A1112),
      const Color(0xFF392925),
      const Color(0xFFF7DDD2),
      const Color(0xFFFFAA94),
      const Color(0xFF0A1112),
      const Color(0xFF51271D),
      const Color(0xFFFFE0D7),
    ),
    (AppPalette.plum, false) => (
      const Color(0xFF6541A5),
      const Color(0xFFFFFFFF),
      const Color(0xFF4D3180),
      const Color(0xFFEFEAF8),
      const Color(0xFF37235E),
      const Color(0xFF355B72),
      const Color(0xFFFFFFFF),
      const Color(0xFFE7EFF4),
      const Color(0xFF254354),
      const Color(0xFFA8422B),
      const Color(0xFFFFFFFF),
      const Color(0xFFFCEDE8),
      const Color(0xFF5D2F21),
    ),
    (AppPalette.plum, true) => (
      const Color(0xFFC6A9FF),
      const Color(0xFF0A1112),
      const Color(0xFFDAC8FF),
      const Color(0xFF362557),
      const Color(0xFFEADFFF),
      const Color(0xFFA9C5D8),
      const Color(0xFF0A1112),
      const Color(0xFF1F3441),
      const Color(0xFFE1EFF8),
      const Color(0xFFFFB49D),
      const Color(0xFF0A1112),
      const Color(0xFF51271D),
      const Color(0xFFFFE0D7),
    ),
    _ => throw StateError('Unsupported palette'),
  };
  return base.copyWith(
    primary: colors.$1,
    onPrimary: colors.$2,
    primaryHover: colors.$3,
    primaryContainer: colors.$4,
    onPrimaryContainer: colors.$5,
    secondary: colors.$6,
    onSecondary: colors.$7,
    secondaryContainer: colors.$8,
    onSecondaryContainer: colors.$9,
    accent: colors.$10,
    onAccent: colors.$11,
    accentContainer: colors.$12,
    onAccentContainer: colors.$13,
    focusRing: colors.$10,
    chart1: colors.$1,
    chart2: colors.$10,
  );
}

AppColors _androidColors(AppColors base, AppPalette palette, bool dark) {
  final (
    background,
    surface,
    card,
    text,
    primary,
    selection,
    accent,
    iconTile,
  ) = switch ((palette, dark)) {
    (AppPalette.teal, false) => (
      0xFFE2EFEA,
      0xFFF5FFFB,
      0xFFDDECE6,
      0xFF132B2D,
      0xFF136758,
      0xFFD6EBE2,
      0xFF136758,
      0xFFC6DFD6,
    ),
    (AppPalette.teal, true) => (
      0xFF101D26,
      0xFF1C323C,
      0xFF162831,
      0xFFEEF9F5,
      0xFFA7EED5,
      0xFF294A49,
      0xFFA7EED5,
      0xFF2D4B4C,
    ),
    (AppPalette.blue, false) => (
      0xFFE6ECF6,
      0xFFF8FAFF,
      0xFFDCE5F3,
      0xFF102449,
      0xFF0865DC,
      0xFFE0EDFF,
      0xFF0068E9,
      0xFFC4E2FF,
    ),
    (AppPalette.blue, true) => (
      0xFF070C18,
      0xFF111C31,
      0xFF0E182B,
      0xFFF0F5FF,
      0xFF0865DC,
      0xFF173C77,
      0xFF70CCFF,
      0xFF154A9E,
    ),
    (AppPalette.sage, false) => (
      0xFFF0EAE1,
      0xFFFBF7F0,
      0xFFE6E5D6,
      0xFF173127,
      0xFF4E6D41,
      0xFFE9EDD9,
      0xFFB4432E,
      0xFFF9DED1,
    ),
    (AppPalette.sage, true) => (
      0xFF080F0B,
      0xFF12241B,
      0xFF0F1F17,
      0xFFF3FAF4,
      0xFF547446,
      0xFF335241,
      0xFFFF9B83,
      0xFF793D30,
    ),
    (AppPalette.plum, false) => (
      0xFFECE7F4,
      0xFFFAF7FF,
      0xFFE3D9EE,
      0xFF302140,
      0xFF713DA9,
      0xFFEFE0FA,
      0xFF713DA9,
      0xFFEBD6FA,
    ),
    (AppPalette.plum, true) => (
      0xFF0B0710,
      0xFF181022,
      0xFF140D1D,
      0xFFF8F1FF,
      0xFF7846B2,
      0xFF4A3165,
      0xFFDCBDFF,
      0xFF543774,
    ),
  };
  return base.copyWith(
    background: Color(background),
    surface: Color(surface),
    surfaceElevated: Color(surface),
    surfaceSunken: Color(card),
    textPrimary: Color(text),
    textSecondary: Color.lerp(Color(text), Color(surface), 0.25),
    border: Color.lerp(Color(card), Color(text), 0.2),
    borderControl: Color.lerp(Color(surface), Color(text), 0.52),
    primary: Color(primary),
    onPrimary: dark && palette == AppPalette.teal
        ? const Color(0xFF112C2A)
        : Colors.white,
    primaryContainer: Color(selection),
    onPrimaryContainer: Color(text),
    accent: Color(accent),
    accentContainer: Color(iconTile),
    focusRing: Color(accent),
  );
}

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

AppColors _sectionColors(
  AppColors base,
  AppSection section,
  bool dark,
  AppPalette palette,
) {
  final (accent, tint) = switch (section) {
    AppSection.assistant => (0xFF23677A, 0xFFE1F0F4),
    AppSection.conversations => (0xFF35647A, 0xFFE6F1F5),
    AppSection.account || AppSection.profile => (0xFF245A66, 0xFFE2F1EF),
    AppSection.safety => (0xFF963D49, 0xFFFBE9EB),
    _ => (0xFF08796F, 0xFFD9F3ED),
  };
  final chosenAccent = Color.lerp(
    Color(accent),
    base.accent,
    palette == AppPalette.teal ? 0 : 0.18,
  )!;
  final background = dark
      ? Color.alphaBlend(
          chosenAccent.withValues(alpha: 0.14),
          const Color(0xFF101F30),
        )
      : const Color(0xFFF3F8F8);
  final surface = dark
      ? Color.alphaBlend(
          chosenAccent.withValues(alpha: 0.13),
          const Color(0xFF1B3245),
        )
      : const Color(0xFFFFFFFF);
  final highlight = dark
      ? Color.lerp(Color(tint), const Color(0xFFD9F3ED), 0.35)!
      : chosenAccent;
  final container = dark
      ? Color.alphaBlend(chosenAccent.withValues(alpha: 0.36), surface)
      : Color(tint);
  return base.copyWith(
    background: background,
    surface: surface,
    surfaceElevated: surface,
    surfaceSunken: Color.lerp(surface, background, 0.72),
    primary: dark ? const Color(0xFF83D8C7) : const Color(0xFF08796F),
    accent: highlight,
    onPrimary: dark ? const Color(0xFF1C241F) : Colors.white,
    primaryContainer: container,
    onPrimaryContainer: dark
        ? const Color(0xFFEAF7F7)
        : const Color(0xFF123B4A),
    accentContainer: container,
    onAccentContainer: dark ? const Color(0xFFEAF7F7) : const Color(0xFF123B4A),
    textPrimary: dark ? const Color(0xFFEAF7F7) : const Color(0xFF123B4A),
    textSecondary: dark ? const Color(0xFFB9D1D5) : const Color(0xFF45616C),
    border: Color.lerp(surface, highlight, dark ? 0.25 : 0.2),
    borderControl: Color.lerp(surface, highlight, dark ? 0.6 : 0.5),
    focusRing: highlight,
    danger: dark ? const Color(0xFFFFA6AE) : const Color(0xFF963D49),
    dangerContainer: dark ? const Color(0xFF492932) : const Color(0xFFFBE9EB),
    onDanger: dark ? const Color(0xFF35141A) : Colors.white,
    onDangerContainer: dark ? const Color(0xFFFFD9DE) : const Color(0xFF712733),
  );
}

ThemeData buildTheme(
  Brightness brightness, {
  AppPalette palette = AppPalette.teal,
  bool androidAppearance = false,
  AppSection? section,
}) {
  final isDark = brightness == Brightness.dark;
  final base = isDark ? AppColors.dark : AppColors.light;
  final paletteColors = _paletteColors(base, palette, isDark);
  final androidColors = androidAppearance
      ? _androidColors(paletteColors, palette, isDark)
      : paletteColors;
  final c = section == null
      ? androidColors
      : _sectionColors(androidColors, section, isDark, palette);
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
  final headerText = androidAppearance
      ? c.textPrimary
      : const Color(0xFFFFFFFF);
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
      backgroundColor: androidAppearance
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
        : Color.alphaBlend(
            c.primary.withValues(alpha: isDark ? 0.08 : 0.04),
            c.background,
          ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 3,
      backgroundColor: c.surface,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primaryContainer,
    ),
    cardTheme: CardThemeData(
      color: androidAppearance ? c.surface.withValues(alpha: 0.86) : c.surface,
      elevation: 1,
      shadowColor: scheme.shadow.withValues(alpha: isDark ? 0.38 : 0.13),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: c.border.withValues(alpha: 0.65)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: androidAppearance
          ? c.surfaceElevated.withValues(alpha: 0.90)
          : c.surfaceElevated,
      constraints: const BoxConstraints(minWidth: 300, maxWidth: 520),
      elevation: 6,
      shadowColor: scheme.shadow.withValues(alpha: 0.26),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t(TypeScale.h3),
      contentTextStyle: t(TypeScale.bodySmall),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: Colors.white.withValues(alpha: isDark ? .18 : .70),
        ),
      ),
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
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ).merge(tactileControlStyle(scheme, rest: 1.5)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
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
      fillColor: c.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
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
