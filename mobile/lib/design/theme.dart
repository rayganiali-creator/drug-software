import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../ui/medsmarter_ui_kit.dart';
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

  bool get isCompact => MediaQuery.sizeOf(this).width < Breakpoints.medium;
  bool get reducedMotion => MediaQuery.disableAnimationsOf(this);
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
  AppText get text => AppText._(this);
}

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
      0xFFFAFBFB,
      0xFFE8F1EE,
      0xFF0E745E,
      0xFFB9384A,
    ),
    (AppPalette.teal, true) => (0xFF111817, 0xFF1B2926, 0xFF5FC4AE, 0xFFFFA6AE),
    (AppPalette.blue, false) => (
      0xFFF8FAFC,
      0xFFE7EEF5,
      0xFF23527C,
      0xFF9A5A08,
    ),
    (AppPalette.blue, true) => (0xFF11161D, 0xFF1C2530, 0xFF8EB8E0, 0xFFFFC775),
    (AppPalette.sage, false) => (
      0xFFFAF9F5,
      0xFFECEFE4,
      0xFF4D5F2C,
      0xFFA74436,
    ),
    (AppPalette.sage, true) => (0xFF161913, 0xFF23281D, 0xFFB8CC8C, 0xFFF4AF9F),
    (AppPalette.plum, false) => (
      0xFFFAF9FC,
      0xFFEDEBF4,
      0xFF4B4F88,
      0xFFA33E63,
    ),
    (AppPalette.plum, true) => (0xFF161620, 0xFF242435, 0xFFB9BBF5, 0xFFFFADD0),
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

/// Subtle elevation that settles into the surface on press.
ButtonStyle tactileControlStyle(ColorScheme scheme, {double rest = 0}) =>
    ButtonStyle(
      elevation: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.disabled)
            ? 0.0
            : rest,
      ),
      backgroundBuilder: (context, states, child) {
        final down = states.contains(WidgetState.pressed);
        return AnimatedSlide(
          offset: Offset(0, down ? 0.035 : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 125),
          curve: Curves.easeOut,
          child: child,
        );
      },
      shadowColor: WidgetStatePropertyAll(
        scheme.primary.withValues(alpha: .21),
      ),
      animationDuration: const Duration(milliseconds: 150),
    );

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
      0xFF131624,
      0xFF1B2034,
      0xFF171B2C,
      0xFFE85A71,
      0xFFF4F6FB,
      0xFF9BA6BF,
      0xFF2B324B,
      0xFFFFFFFF,
      0xFFE85A71,
      0xFFE85A71,
    ),
    (AppPalette.charcoal, true) => (
      0xFF0B1527,
      0xFF14243C,
      0xFF101F34,
      0xFF84CBFF,
      0xFFF1F7FF,
      0xFFB0C4DC,
      0xFF2B415F,
      0xFF092549,
      0xFF84CBFF,
      0xFF84CBFF,
    ),
    (AppPalette.honey, false) => (
      0xFFFAF6F0,
      0xFFFFFFFF,
      0xFFF3ECE2,
      0xFFC16128,
      0xFF3A1A0C,
      0xFF775948,
      0xFFE4D8C9,
      0xFFFFFFFF,
      0xFFE5A000,
      0xFFC16128,
    ),
    (AppPalette.nude, false) => (
      0xFFF5F0EA,
      0xFFFFFFFF,
      0xFFECE4DC,
      0xFF9F6B5C,
      0xFF2E2A28,
      0xFF706761,
      0xFFE0D6CC,
      0xFFFFFFFF,
      0xFF9F6B5C,
      0xFF9F6B5C,
    ),
    (AppPalette.midnight, false) => (
      0xFFF7F8FB,
      0xFFFFFFFF,
      0xFFEDF0F7,
      0xFFD9415B,
      0xFF162038,
      0xFF5A657D,
      0xFFDCE2EE,
      0xFFFFFFFF,
      0xFFD9415B,
      0xFFD9415B,
    ),
    (AppPalette.charcoal, false) => (
      0xFFF2F6FC,
      0xFFFFFFFF,
      0xFFE8F0FB,
      0xFF1758BC,
      0xFF102951,
      0xFF516683,
      0xFFDCE6F4,
      0xFFFFFFFF,
      0xFF1758BC,
      0xFF1758BC,
    ),
    (AppPalette.honey, true) => (
      0xFF1B1410,
      0xFF251C16,
      0xFF201813,
      0xFFEB9846,
      0xFFF7ECE1,
      0xFFBAA594,
      0xFF3B2E26,
      0xFF1B1410,
      0xFFFFC62D,
      0xFFEB9846,
    ),
    (AppPalette.nude, true) => (
      0xFF1C1918,
      0xFF26211F,
      0xFF211D1B,
      0xFFD49B8B,
      0xFFF3EAE5,
      0xFFB2A39C,
      0xFF3A322E,
      0xFF1C1918,
      0xFFD49B8B,
      0xFFD49B8B,
    ),
    _ => throw StateError('Expected a numbered palette'),
  };
  final label = Color(ink);
  final action = Color(accent);
  final panel = Color(surface);
  final onAction = Color(onAccent);
  final selected = Color.lerp(panel, Color(detail), dark ? .18 : .12)!;
  return base.copyWith(
    background: Color(bg),
    surface: panel,
    surfaceElevated: dark ? Color.lerp(panel, Colors.white, .04)! : panel,
    surfaceSunken: Color(secondary),
    secondary: Color(secondary),
    onSecondary: label,
    secondaryContainer: panel,
    onSecondaryContainer: label,
    textPrimary: label,
    textSecondary: Color(muted),
    textMuted: Color(muted),
    primary: action,
    primaryInk: dark ? action : Color.lerp(action, label, .25)!,
    onPrimary: onAction,
    primaryHover: action,
    accent: action,
    onAccent: onAction,
    primaryContainer: selected,
    onPrimaryContainer: label,
    accentContainer: selected,
    onAccentContainer: label,
    border: Color(border),
    borderControl: Color.lerp(Color(border), label, .28)!,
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
  final ink = dark ? const Color(0xFFF0F4F2) : const Color(0xFF16241F);
  final onAction = dark ? canvas : Colors.white;
  final surface = dark ? Color.lerp(canvas, support, 0.55)! : Colors.white;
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
    textSecondary: Color.lerp(ink, canvas, 0.34),
    border: Color.lerp(support, ink, 0.14),
    borderControl: Color.lerp(surface, ink, 0.32),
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
  final e = isDark ? Elevations.dark : Elevations.light;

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

  final seed = palette == AppPalette.teal
      ? MedColors.primaryEmerald
      : paletteSwatch(palette);
  final medTheme = isDark
      ? MedTheme.dark(seed: seed)
      : MedTheme.light(seed: seed);

  return ThemeData(
    useMaterial3: medTheme.useMaterial3,
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 16),
    listTileTheme: ListTileThemeData(
      iconColor: c.textSecondary,
      selectedColor: c.primaryInk,
      selectedTileColor: c.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.primaryContainer,
    ),
    brightness: medTheme.brightness,
    fontFamily: MedTheme.fontFamily,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: c.primary.withValues(alpha: .13),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t(
        TypeScale.h3,
        color: c.textPrimary,
      ).copyWith(fontWeight: FontWeight.w700),
      iconTheme: IconThemeData(color: c.textPrimary, size: 22),
      actionsIconTheme: IconThemeData(color: c.textPrimary, size: 22),
    ),
    scaffoldBackgroundColor: androidAppearance
        ? Colors.transparent
        : c.background,
    disabledColor: c.disabled,
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: c.surface,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.primaryContainer,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceElevated,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
      elevation: 6,
      shadowColor: c.textPrimary.withValues(alpha: .16),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: t(
        TypeScale.h3,
        color: c.textPrimary,
      ).copyWith(fontWeight: FontWeight.w700),
      contentTextStyle: t(TypeScale.body, color: c.textSecondary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: c.border, width: 1),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surfaceElevated,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.42),
      dragHandleColor: c.borderControl,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        disabledBackgroundColor: c.surfaceSunken,
        disabledForegroundColor: c.textSecondary,
        textStyle: t(TypeScale.button),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ).merge(tactileControlStyle(scheme, rest: 2)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ).merge(tactileControlStyle(scheme, rest: 2)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        backgroundColor: c.surface,
        foregroundColor: c.primaryInk,
        side: BorderSide(color: c.borderControl, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ).merge(tactileControlStyle(scheme)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primaryInk,
        textStyle: t(TypeScale.button),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: c.border),
      selectedColor: c.primaryContainer,
      showCheckmark: true,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surfaceElevated,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(15, 15, 15, 15),
      filled: true,
      fillColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? Color.lerp(c.surface, c.primary, .042)!
            : Color.lerp(c.surface, c.textPrimary, .018)!,
      ),
      prefixIconColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? c.primaryInk
            : c.textSecondary,
      ),
      hintStyle: t(
        TypeScale.body,
        color: c.textSecondary,
      ).copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.55),
      helperMaxLines: 4,
      helperStyle: t(
        TypeScale.caption,
        color: c.textSecondary,
      ).copyWith(height: 1.55),
      errorStyle: t(
        TypeScale.caption,
        color: c.onDangerContainer,
      ).copyWith(height: 1.55),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.danger, width: 1.8),
      ),
      labelStyle: t(TypeScale.body, color: c.textSecondary),
      floatingLabelStyle: t(
        TypeScale.body,
        color: c.primaryInk,
      ).copyWith(fontWeight: FontWeight.w600),
      errorMaxLines: 3,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Color.lerp(c.border, c.borderControl, .84)!,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Color.lerp(c.border, c.borderControl, .84)!,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c.primaryInk, width: 1.7),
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
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.textPrimary,
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      textStyle: t(TypeScale.caption, color: c.background),
    ),
    extensions: [AppTokens(colors: c, elevations: e)],
  );
}
