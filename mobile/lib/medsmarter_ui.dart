// مسیر پیشنهادی: mobile/lib/medsmarter_ui.dart
// شامل: تم (روشن/تیره)، مدل‌ها، ویجت‌های مشترک، تمام صفحه‌های اپ و پیش‌نمایش اختیاری در انتها.

import 'dart:math' as math;
import 'package:flutter/material.dart';

// =============================================================================
// 1. THEME & COLOR TOKENS (تم روشن و تیره مطابق پروتوتایپ تأییدشده)
// =============================================================================

@immutable
class MedSmarterColors extends ThemeExtension<MedSmarterColors> {
  const MedSmarterColors({
    required this.bgPhone,
    required this.surface,
    required this.border,
    required this.navy,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.mintFill,
    required this.mintBorder,
    required this.mintDeep,
    required this.coralFill,
    required this.coralText,
    required this.coralBorder,
    required this.amberFill,
    required this.amberText,
    required this.amberBorder,
    required this.cardShadow,
  });

  final Color bgPhone;
  final Color surface;
  final Color border;
  final Color navy;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color mintFill;
  final Color mintBorder;
  final Color mintDeep;
  final Color coralFill;
  final Color coralText;
  final Color coralBorder;
  final Color amberFill;
  final Color amberText;
  final Color amberBorder;
  final Color cardShadow;

  static const MedSmarterColors light = MedSmarterColors(
    bgPhone: Color(0xFFF9F9F6),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE4E8E7),
    navy: Color(0xFF1A2B3C),
    muted: Color(0xFF5A6B78),
    primary: Color(0xFF0B6E5C),
    onPrimary: Color(0xFFFFFFFF),
    mintFill: Color(0xFFDFF3EC),
    mintBorder: Color(0xFF86CEBC),
    mintDeep: Color(0xFFD2EFE6),
    coralFill: Color(0xFFFCEAEA),
    coralText: Color(0xFFC63D3D),
    coralBorder: Color(0xFFF2BDBD),
    amberFill: Color(0xFFFEF3DC),
    amberText: Color(0xFFB45309),
    amberBorder: Color(0xFFF5D491),
    cardShadow: Color(0x091A2B3C),
  );

  static const MedSmarterColors dark = MedSmarterColors(
    bgPhone: Color(0xFF1C242A),
    surface: Color(0xFF253038),
    border: Color(0xFF33424D),
    navy: Color(0xFFF1F5F8),
    muted: Color(0xFF9EB0BD),
    primary: Color(0xFF00A88F),
    onPrimary: Color(0xFF071A17),
    mintFill: Color(0xFF1A3A37),
    mintBorder: Color(0xFF2B6961),
    mintDeep: Color(0xFF204642),
    coralFill: Color(0xFF3E2327),
    coralText: Color(0xFFF58989),
    coralBorder: Color(0xFF6D343B),
    amberFill: Color(0xFF3C301D),
    amberText: Color(0xFFF7C56E),
    amberBorder: Color(0xFF6B5228),
    cardShadow: Color(0x40000000),
  );

  @override
  MedSmarterColors copyWith({
    Color? bgPhone,
    Color? surface,
    Color? border,
    Color? navy,
    Color? muted,
    Color? primary,
    Color? onPrimary,
    Color? mintFill,
    Color? mintBorder,
    Color? mintDeep,
    Color? coralFill,
    Color? coralText,
    Color? coralBorder,
    Color? amberFill,
    Color? amberText,
    Color? amberBorder,
    Color? cardShadow,
  }) {
    return MedSmarterColors(
      bgPhone: bgPhone ?? this.bgPhone,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      navy: navy ?? this.navy,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      mintFill: mintFill ?? this.mintFill,
      mintBorder: mintBorder ?? this.mintBorder,
      mintDeep: mintDeep ?? this.mintDeep,
      coralFill: coralFill ?? this.coralFill,
      coralText: coralText ?? this.coralText,
      coralBorder: coralBorder ?? this.coralBorder,
      amberFill: amberFill ?? this.amberFill,
      amberText: amberText ?? this.amberText,
      amberBorder: amberBorder ?? this.amberBorder,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  MedSmarterColors lerp(ThemeExtension<MedSmarterColors>? other, double t) {
    if (other is! MedSmarterColors) return this;
    return MedSmarterColors(
      bgPhone: Color.lerp(bgPhone, other.bgPhone, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      mintFill: Color.lerp(mintFill, other.mintFill, t)!,
      mintBorder: Color.lerp(mintBorder, other.mintBorder, t)!,
      mintDeep: Color.lerp(mintDeep, other.mintDeep, t)!,
      coralFill: Color.lerp(coralFill, other.coralFill, t)!,
      coralText: Color.lerp(coralText, other.coralText, t)!,
      coralBorder: Color.lerp(coralBorder, other.coralBorder, t)!,
      amberFill: Color.lerp(amberFill, other.amberFill, t)!,
      amberText: Color.lerp(amberText, other.amberText, t)!,
      amberBorder: Color.lerp(amberBorder, other.amberBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

class MedSmarterTheme {
  static const String fontFamily = 'Vazirmatn';

  static ThemeData lightTheme() {
    const ext = MedSmarterColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: ext.primary,
      brightness: Brightness.light,
      primary: ext.primary,
      onPrimary: ext.onPrimary,
      secondary: const Color(0xFF2AA198),
      onSecondary: Colors.white,
      surface: ext.surface,
      onSurface: ext.navy,
      error: ext.coralText,
      onError: Colors.white,
    );
    return _build(scheme, ext, Brightness.light);
  }

  static ThemeData darkTheme() {
    const ext = MedSmarterColors.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: ext.primary,
      brightness: Brightness.dark,
      primary: ext.primary,
      onPrimary: ext.onPrimary,
      secondary: const Color(0xFF4CD4C0),
      onSecondary: ext.onPrimary,
      surface: ext.surface,
      onSurface: ext.navy,
      error: ext.coralText,
      onError: const Color(0xFF2B0E10),
    );
    return _build(scheme, ext, Brightness.dark);
  }

  static ThemeData _build(
    ColorScheme scheme,
    MedSmarterColors ext,
    Brightness brightness,
  ) {
    final textTheme = TextTheme(
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: ext.navy,
        height: 1.35,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: ext.navy,
        height: 1.35,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: ext.navy,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: ext.navy,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: ext.muted,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: ext.muted,
        height: 1.3,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: ext.bgPhone,
      textTheme: textTheme,
      extensions: [ext],
      appBarTheme: AppBarTheme(
        backgroundColor: ext.bgPhone,
        foregroundColor: ext.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ext.primary,
          foregroundColor: ext.onPrimary,
          minimumSize: const Size(double.infinity, 50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ext.navy,
          side: BorderSide(color: ext.border),
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.primary, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          color: ext.muted,
        ),
      ),
    );
  }
}

extension MedSmarterThemeX on BuildContext {
  MedSmarterColors get msColors =>
      Theme.of(this).extension<MedSmarterColors>() ?? MedSmarterColors.light;
}

// =============================================================================
// 2. DATA MODELS (مدل‌های داده بدون وابستگی به بک‌اند)
// =============================================================================

enum UserRole {
  patient('بیمار', 'مدیریت داروها و یادآوری مصرف', true),
  doctor('پزشک', 'مدیریت بیماران و نسخه‌ها', true),
  pharmacist('داروساز', 'مدیریت نسخه‌ها و مشاوره دارویی', true),
  caregiver('نماینده صنعت', 'پیگیری گزارش‌های ایمنی شرکت دارویی', false),
  careManager('مدیر داروخانه', 'هماهنگی امور داروخانه', false),
  researcher('پژوهشگر', 'پایش داده‌های مجاز پژوهشی', false);

  const UserRole(this.titleFa, this.subtitleFa, this.isPrimary);
  final String titleFa;
  final String subtitleFa;
  final bool isPrimary;
}

/// نبود ثبت هرگز به معنی مصرف‌نکردن نمایش داده نمی‌شود
enum DoseLogStatus {
  loggedOnTime('ثبت‌شده'),
  loggedDelayed('با تأخیر ثبت‌شده'),
  notLogged('مصرف ثبت نشده');

  const DoseLogStatus(this.labelFa);
  final String labelFa;
}

@immutable
class MedicationItem {
  const MedicationItem({
    required this.id,
    required this.name,
    required this.dosageForm,
    required this.doseAmount,
    required this.scheduleSummary,
    required this.times,
    required this.repeatRule,
    required this.reminderEnabled,
  });

  final String id;
  final String name;
  final String dosageForm;
  final String doseAmount;
  final String scheduleSummary;
  final List<String> times;
  final String repeatRule;
  final bool reminderEnabled;
}

@immutable
class DoseScheduleEntry {
  const DoseScheduleEntry({
    required this.id,
    required this.medicationId,
    required this.medicationName,
    required this.doseLabel,
    required this.scheduledTime,
    required this.status,
    this.delayMinutes = 0,
    this.isNextUp = false,
  });

  final String id;
  final String medicationId;
  final String medicationName;
  final String doseLabel;
  final String scheduledTime;
  final DoseLogStatus status;
  final int delayMinutes;
  final bool isNextUp;
}

enum AssistantConnectionState {
  checking,
  connected,
  disconnected,
}

@immutable
class AssistantMessage {
  const AssistantMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.time,
    this.sourceTitle,
    this.disclaimerText,
  });

  final String id;
  final bool isUser;
  final String text;
  final String time;
  final String? sourceTitle;
  final String? disclaimerText;
}

enum CareChatChannelType {
  patientWithDoctor('پزشک درمان'),
  patientWithPharmacist('داروساز'),
  doctorWithPharmacist('هم‌فکری پزشک و داروساز'),
  authorizedPharmaCompany('کانال مجاز شرکت دارویی');

  const CareChatChannelType(this.badgeFa);
  final String badgeFa;
}

enum MessageDeliveryStatus {
  sending('در حال ارسال...'),
  sent('ارسال شد'),
  failed('خطا در ارسال');

  const MessageDeliveryStatus(this.labelFa);
  final String labelFa;
}

@immutable
class CareThreadSummary {
  const CareThreadSummary({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.channelType,
    this.hasUnread = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String time;
  final CareChatChannelType channelType;
  final bool hasUnread;
}

@immutable
class CareChatMessage {
  const CareChatMessage({
    required this.id,
    required this.senderLabel,
    required this.isMine,
    required this.text,
    required this.time,
    required this.deliveryStatus,
  });

  final String id;
  final String senderLabel;
  final bool isMine;
  final String text;
  final String time;
  final MessageDeliveryStatus deliveryStatus;
}

@immutable
class CareTeamAccessGrant {
  const CareTeamAccessGrant({
    required this.providerId,
    required this.roleTitle,
    required this.providerName,
    required this.scopeDescription,
    required this.isGranted,
    required this.isProfessionalVerified,
  });

  final String providerId;
  final String roleTitle;
  final String providerName;
  final String scopeDescription;
  final bool isGranted;
  final bool isProfessionalVerified;
}

@immutable
class ManagedPatientSummary {
  const ManagedPatientSummary({
    required this.patientId,
    required this.displayName,
    required this.recordCode,
    required this.hasPatientConsent,
    required this.isProfessionalVerified,
    required this.statusLabel,
    required this.isCriticalFollowUp,
    required this.needsRefill,
    required this.adherencePercent7Days,
    required this.loggedDaysCount,
    required this.unloggedDaysCount,
    required this.weeklyAdherenceBars,
    required this.recentLogs,
  });

  final String patientId;
  final String displayName;
  final String recordCode;
  final bool hasPatientConsent;
  final bool isProfessionalVerified;
  final String statusLabel;
  final bool isCriticalFollowUp;
  final bool needsRefill;
  final int adherencePercent7Days;
  final int loggedDaysCount;
  final int unloggedDaysCount;
  final List<double> weeklyAdherenceBars;
  final List<DoseScheduleEntry> recentLogs;
}

enum AdverseEventSubmissionState {
  idle,
  draftSaved,
  submitting,
  submitted,
  error,
}

@immutable
class AdverseEventReportInput {
  const AdverseEventReportInput({
    required this.medicationId,
    required this.description,
    required this.state,
    this.errorMessage,
    this.referenceCode,
  });

  final String? medicationId;
  final String description;
  final AdverseEventSubmissionState state;
  final String? errorMessage;
  final String? referenceCode;
}

// =============================================================================
// 3. SHARED WIDGETS & VECTOR PAINTERS
// =============================================================================

class DirectionalText extends StatelessWidget {
  const DirectionalText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  static bool _isLatin(String s) {
    final t = s.trim();
    if (t.isEmpty) return false;
    final c = t.runes.first;
    return (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isLatin(text) ? TextDirection.ltr : TextDirection.rtl,
      child: Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

class MsCard extends StatelessWidget {
  const MsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 18,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? c.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: c.cardShadow,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return box;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

class AssistantBubbleSvgIcon extends StatelessWidget {
  const AssistantBubbleSvgIcon({
    super.key,
    this.size = 22,
    this.color,
    this.withCircleBackdrop = false,
  });

  final double size;
  final Color? color;
  final bool withCircleBackdrop;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final paintColor = color ?? c.primary;

    final widget = CustomPaint(
      size: Size.square(size),
      painter: _AssistantBubbleSvgPainter(color: paintColor),
    );

    if (!withCircleBackdrop) return widget;

    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        color: c.mintFill,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: widget,
    );
  }
}

class _AssistantBubbleSvgPainter extends CustomPainter {
  _AssistantBubbleSvgPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3 * s, 5 * s, 15 * s, 12 * s),
        Radius.circular(4 * s),
      ),
      stroke,
    );

    final tail = Path()
      ..moveTo(7 * s, 17 * s)
      ..lineTo(5 * s, 21 * s)
      ..lineTo(9.5 * s, 17 * s);
    canvas.drawPath(tail, stroke);

    canvas.drawCircle(Offset(8.5 * s, 11 * s), 1.1 * s, fill);
    canvas.drawCircle(Offset(13 * s, 11 * s), 1.1 * s, fill);

    final sparkStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(19.5 * s, 2 * s), Offset(19.5 * s, 6 * s), sparkStroke);
    canvas.drawLine(Offset(17.5 * s, 4 * s), Offset(21.5 * s, 4 * s), sparkStroke);
  }

  @override
  bool shouldRepaint(covariant _AssistantBubbleSvgPainter oldDelegate) =>
      oldDelegate.color != color;
}

class DoseStatusBadge extends StatelessWidget {
  const DoseStatusBadge({
    super.key,
    required this.status,
    this.delayMinutes = 0,
  });

  final DoseLogStatus status;
  final int delayMinutes;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final Color bg;
    final Color fg;
    String text;

    switch (status) {
      case DoseLogStatus.loggedOnTime:
        bg = c.mintFill;
        fg = c.primary;
        text = '✓ ${status.labelFa}';
        break;
      case DoseLogStatus.loggedDelayed:
        bg = c.amberFill;
        fg = c.amberText;
        text = delayMinutes > 0
            ? '${status.labelFa} ($delayMinutes دقیقه)'
            : status.labelFa;
        break;
      case DoseLogStatus.notLogged:
        bg = c.coralFill;
        fg = c.coralText;
        text = status.labelFa;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: MedSmarterTheme.fontFamily,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class MsEmptyState extends StatelessWidget {
  const MsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: c.mintFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.mintBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: c.primary),
          const SizedBox(height: 8),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(description, style: t.bodyMedium, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(150, 38),
                backgroundColor: c.surface,
                side: BorderSide(color: c.primary),
                foregroundColor: c.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class MsBottomNavBar extends StatelessWidget {
  const MsBottomNavBar({
    super.key,
    required this.isProviderRole,
    required this.currentIndex,
    required this.onTap,
  });

  final bool isProviderRole;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;

    final tabs = isProviderRole
        ? const [
            _TabDef('خانه', Icons.home_outlined, false),
            _TabDef('بیماران', Icons.people_outline_rounded, false),
            _TabDef('پیگیری', Icons.flag_outlined, false),
            _TabDef('دستیار هوشمند', null, true),
            _TabDef('حساب', Icons.person_outline_rounded, false),
          ]
        : const [
            _TabDef('خانه', Icons.home_outlined, false),
            _TabDef('داروها', Icons.medication_outlined, false),
            _TabDef('یادآوری', Icons.notifications_none_rounded, false),
            _TabDef('دستیار هوشمند', null, true),
            _TabDef('حساب', Icons.person_outline_rounded, false),
          ];

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              final active = index == currentIndex;
              final fg = active ? c.primary : c.muted;

              return Expanded(
                flex: tab.isAssistant ? 13 : 10,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onTap(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                    decoration: BoxDecoration(
                      color: active ? c.mintFill : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tab.isAssistant)
                          AssistantBubbleSvgIcon(size: 20, color: fg)
                        else
                          Icon(tab.icon, size: 21, color: fg),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: MedSmarterTheme.fontFamily,
                              fontSize: 10.5,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabDef {
  const _TabDef(this.label, this.icon, this.isAssistant);
  final String label;
  final IconData? icon;
  final bool isAssistant;
}

// =============================================================================
// 4. AUTHENTICATION, ROLE SELECTION & PROFILE SETUP SCREENS
// =============================================================================

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onLoginTap,
    required this.onCreateAccountTap,
  });

  final VoidCallback onLoginTap;
  final VoidCallback onCreateAccountTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 46),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        children: [
                          SizedBox(
                            width: 110,
                            height: 82,
                            child: CustomPaint(
                              painter: _CapsuleLogoPainter(
                                primary: c.primary,
                                leafColor: c.mintDeep,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'med smarter',
                            style: t.headlineMedium?.copyWith(fontSize: 28),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'همراه هوشمند مدیریت دارو\nو مراقبت درمانی شما',
                            style: t.bodyLarge?.copyWith(color: c.muted),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: 210,
                            height: 175,
                            child: CustomPaint(
                              painter: _WelcomeClipboardPainter(
                                primary: c.primary,
                                mintFill: c.mintFill,
                                mintBorder: c.mintBorder,
                                surface: c.surface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Column(
                        children: [
                          ElevatedButton(
                            onPressed: onLoginTap,
                            child: const Text('ورود'),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: onCreateAccountTap,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.mintFill,
                              foregroundColor: c.primary,
                            ),
                            child: const Text('ساخت حساب'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onBackTap,
    required this.onSubmitLogin,
    required this.onForgotPasswordTap,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final VoidCallback onBackTap;
  final void Function(String phone, String password) onSubmitLogin;
  final VoidCallback onForgotPasswordTap;
  final bool isSubmitting;
  final String? errorMessage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: widget.onBackTap,
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('ورود به med smarter',
                    style: t.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('با شماره موبایل و رمز عبور خود وارد شوید.',
                    style: t.bodyMedium, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'شماره موبایل',
                    hintText: '09123456789',
                    prefixIcon: Icon(Icons.smartphone_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passController,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'رمز عبور',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (widget.errorMessage != null &&
                    widget.errorMessage!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  MsCard(
                    backgroundColor: c.coralFill,
                    borderColor: c.coralBorder,
                    child: Text(
                      widget.errorMessage!,
                      style: t.bodyMedium?.copyWith(
                          color: c.coralText, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: widget.isSubmitting
                      ? null
                      : () => widget.onSubmitLogin(
                            _phoneController.text.trim(),
                            _passController.text,
                          ),
                  child: const Text('ورود'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: widget.onForgotPasswordTap,
                  child: Text(
                    'بازیابی رمز عبور',
                    style: TextStyle(
                      fontFamily: MedSmarterTheme.fontFamily,
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({
    super.key,
    this.initialRole = UserRole.patient,
    required this.onContinueWithRole,
    this.onBackTap,
  });

  final UserRole initialRole;
  final ValueChanged<UserRole> onContinueWithRole;
  final VoidCallback? onBackTap;

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late UserRole _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialRole;
  }

  IconData _roleIcon(UserRole role) {
    switch (role) {
      case UserRole.patient:
        return Icons.person_outline_rounded;
      case UserRole.doctor:
        return Icons.medical_services_outlined;
      case UserRole.pharmacist:
        return Icons.local_pharmacy_outlined;
      case UserRole.caregiver:
        return Icons.people_outline_rounded;
      case UserRole.careManager:
        return Icons.folder_outlined;
      case UserRole.researcher:
        return Icons.verified_user_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final primaryRoles = UserRole.values.where((r) => r.isPrimary).toList();
    final otherRoles = UserRole.values.where((r) => !r.isPrimary).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: widget.onBackTap != null
            ? AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: widget.onBackTap,
                ),
              )
            : null,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('نقش خود را انتخاب کنید',
                          style: t.headlineMedium, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(
                        'برای استفاده بهتر، نقش مناسب خود را در med smarter مشخص کنید.',
                        style: t.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      Text('نقش‌های اصلی', style: t.titleMedium),
                      const SizedBox(height: 8),
                      ...primaryRoles.map((role) {
                        final sel = _selected == role;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MsCard(
                            onTap: () => setState(() => _selected = role),
                            backgroundColor: sel ? c.mintFill : c.surface,
                            borderColor: sel ? c.primary : c.border,
                            child: Row(
                              children: [
                                Icon(
                                  sel
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: sel ? c.primary : c.muted,
                                  size: 21,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(role.titleFa, style: t.titleMedium),
                                      Text(role.subtitleFa,
                                          style: t.bodyMedium
                                              ?.copyWith(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Icon(_roleIcon(role), color: c.navy, size: 25),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      Text('سایر نقش‌های پروژه', style: t.titleMedium),
                      const SizedBox(height: 8),
                      Row(
                        children: otherRoles.map((role) {
                          final sel = _selected == role;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: MsCard(
                                onTap: () => setState(() => _selected = role),
                                backgroundColor: sel ? c.mintFill : c.surface,
                                borderColor: sel ? c.primary : c.border,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 12),
                                child: Column(
                                  children: [
                                    Icon(_roleIcon(role),
                                        color: sel ? c.primary : c.navy),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        role.titleFa,
                                        style: t.bodyLarge?.copyWith(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                child: ElevatedButton(
                  onPressed: () => widget.onContinueWithRole(_selected),
                  child: const Text('ادامه'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    required this.selectedRole,
    required this.onBackTap,
    required this.onSubmitProfile,
  });

  final UserRole selectedRole;
  final VoidCallback onBackTap;
  final void Function({
    required String fullName,
    required String phoneNumber,
    String? licenseOrNationalCode,
  }) onSubmitProfile;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final isClinical = widget.selectedRole == UserRole.doctor ||
        widget.selectedRole == UserRole.pharmacist;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ساخت پروفایل'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: widget.onBackTap,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                backgroundColor: c.mintFill,
                borderColor: c.mintBorder,
                child: Text(
                  'نقش انتخاب‌شده: ${widget.selectedRole.titleFa}',
                  style: t.titleMedium?.copyWith(color: c.primary),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'نام و نام خانوادگی',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'شماره موبایل',
                  prefixIcon: Icon(Icons.smartphone_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: isClinical
                      ? 'شماره نظام پزشکی / داروسازی'
                      : 'کد ملی یا شماره پرونده (اختیاری)',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => widget.onSubmitProfile(
                  fullName: _nameCtrl.text.trim(),
                  phoneNumber: _phoneCtrl.text.trim(),
                  licenseOrNationalCode: _codeCtrl.text.trim(),
                ),
                child: const Text('ثبت و تکمیل پروفایل'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapsuleLogoPainter extends CustomPainter {
  _CapsuleLogoPainter({required this.primary, required this.leafColor});
  final Color primary;
  final Color leafColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Paint()..color = leafColor;
    canvas.save();
    canvas.translate(38, 48);
    canvas.rotate(-32 * math.pi / 180);
    canvas.drawOval(const Rect.fromLTWH(-18, -10, 36, 20), leaf);
    canvas.restore();

    canvas.save();
    canvas.translate(72, 48);
    canvas.rotate(32 * math.pi / 180);
    canvas.drawOval(const Rect.fromLTWH(-18, -10, 36, 20), leaf);
    canvas.restore();

    canvas.save();
    canvas.translate(55, 36);
    canvas.rotate(-45 * math.pi / 180);
    const rect = Rect.fromLTWH(-26, -13, 52, 26);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(13));
    canvas.clipRRect(rrect);
    canvas.drawRect(
        const Rect.fromLTWH(-26, -13, 26, 26), Paint()..color = primary);
    canvas.drawRect(
        const Rect.fromLTWH(0, -13, 26, 26), Paint()..color = Colors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CapsuleLogoPainter oldDelegate) => false;
}

class _WelcomeClipboardPainter extends CustomPainter {
  _WelcomeClipboardPainter({
    required this.primary,
    required this.mintFill,
    required this.mintBorder,
    required this.surface,
  });

  final Color primary;
  final Color mintFill;
  final Color mintBorder;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(const Offset(105, 92), 74, Paint()..color = mintFill);

    final stroke = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final board = RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 28, 84, 112), const Radius.circular(12));
    canvas.drawRRect(board, Paint()..color = surface);
    canvas.drawRRect(board, stroke);

    final clip = RRect.fromRectAndRadius(
        const Rect.fromLTWH(68, 21, 36, 13), const Radius.circular(5));
    canvas.drawRRect(clip, Paint()..color = mintBorder);
    canvas.drawRRect(clip, stroke);

    for (final y in [58.0, 84.0, 110.0]) {
      canvas.drawCircle(Offset(64, y), 7, Paint()..color = mintFill);
      canvas.drawLine(Offset(61, y), Offset(63, y + 2.5), stroke);
      canvas.drawLine(Offset(63, y + 2.5), Offset(67, y - 2), stroke);
      canvas.drawLine(Offset(78, y), Offset(112, y), stroke);
    }

    final bottle = RRect.fromRectAndRadius(
        const Rect.fromLTWH(114, 72, 48, 72), const Radius.circular(8));
    canvas.drawRRect(bottle, Paint()..color = primary);

    final cap = RRect.fromRectAndRadius(
        const Rect.fromLTWH(111, 60, 54, 13), const Radius.circular(4));
    canvas.drawRRect(cap, Paint()..color = mintBorder);
    canvas.drawRRect(cap, stroke);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(121, 90, 34, 34), const Radius.circular(4)),
      Paint()..color = Colors.white,
    );
    canvas.drawLine(const Offset(138, 99), const Offset(138, 115), stroke);
    canvas.drawLine(const Offset(130, 107), const Offset(146, 107), stroke);
  }

  @override
  bool shouldRepaint(covariant _WelcomeClipboardPainter oldDelegate) => false;
}

// =============================================================================
// 5. PATIENT SCREENS: HOME, MEDICATIONS, DOSE DETAILS & REMINDERS
// =============================================================================

class PatientHomeScreen extends StatelessWidget {
  const PatientHomeScreen({
    super.key,
    required this.patientName,
    required this.todayDateLabel,
    required this.nextDose,
    required this.todayTimeline,
    required this.onLogDoseTap,
    required this.onProfileTap,
    required this.onAddMedicationTap,
  });

  final String patientName;
  final String todayDateLabel;
  final DoseScheduleEntry? nextDose;
  final List<DoseScheduleEntry> todayTimeline;
  final ValueChanged<DoseScheduleEntry> onLogDoseTap;
  final VoidCallback onProfileTap;
  final VoidCallback onAddMedicationTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('خانه')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patientName.isEmpty ? 'سلام!' : 'سلام، $patientName!',
                          style: t.titleLarge?.copyWith(fontSize: 19),
                        ),
                        Text(
                          'مدیریت داروهایتان را با med smarter ادامه دهید.',
                          style: t.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: onProfileTap,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: c.mintFill,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.mintBorder, width: 1.5),
                      ),
                      child: Icon(Icons.person_outline_rounded,
                          color: c.primary, size: 25),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // کپسول تاریخ روز
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: c.mintFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 17, color: c.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        todayDateLabel,
                        style: t.bodyLarge?.copyWith(
                            fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // کارت برجسته نوبت بعدی دارو
              if (nextDose != null)
                MsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('نوبت بعدی دارو',
                                    style: t.bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                DirectionalText(nextDose!.medicationName,
                                    style:
                                        t.titleLarge?.copyWith(fontSize: 17)),
                                Text(nextDose!.doseLabel, style: t.bodyMedium),
                              ],
                            ),
                          ),
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: c.mintFill,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Transform.rotate(
                              angle: -0.75,
                              child: Icon(Icons.medication_rounded,
                                  color: c.primary, size: 26),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: c.mintFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.access_time_rounded,
                                size: 17, color: c.primary),
                            const SizedBox(width: 6),
                            Text(
                              'ساعت ${nextDose!.scheduledTime}',
                              style: t.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed:
                            nextDose!.status == DoseLogStatus.loggedOnTime
                                ? null
                                : () => onLogDoseTap(nextDose!),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          nextDose!.status == DoseLogStatus.loggedOnTime
                              ? 'مصرف ثبت شد'
                              : 'ثبت مصرف',
                        ),
                      ),
                    ],
                  ),
                )
              else
                MsEmptyState(
                  icon: Icons.medication_outlined,
                  title: 'نوبت فعالی در انتظار نیست',
                  description: 'برنامه دارویی امروز شما بدون نوبت معوق است.',
                  actionLabel: 'افزودن دارو',
                  onAction: onAddMedicationTap,
                ),

              const SizedBox(height: 20),
              Text('برنامه امروز', style: t.titleMedium),
              const SizedBox(height: 8),

              // خط زمانی برنامه امروز
              if (todayTimeline.isEmpty)
                MsCard(
                  child: Text(
                    'امروز دارویی در برنامه شما ثبت نشده است.',
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                MsCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    children: List.generate(todayTimeline.length, (idx) {
                      final item = todayTimeline[idx];
                      final isDone = item.status == DoseLogStatus.loggedOnTime ||
                          item.status == DoseLogStatus.loggedDelayed;
                      final isHighlight = item.isNextUp &&
                          item.status != DoseLogStatus.loggedOnTime;

                      return IntrinsicHeight(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 22,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      color: idx == 0
                                          ? Colors.transparent
                                          : c.mintBorder,
                                    ),
                                  ),
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: isDone ? c.primary : c.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isDone ? c.primary : c.navy,
                                        width: 2,
                                      ),
                                    ),
                                    child: isDone
                                        ? const Icon(Icons.check_rounded,
                                            size: 12, color: Colors.white)
                                        : null,
                                  ),
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      color: idx == todayTimeline.length - 1
                                          ? Colors.transparent
                                          : c.mintBorder,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 44,
                              child: Text(
                                item.scheduledTime,
                                style: t.bodyLarge?.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: isHighlight
                                      ? c.mintFill
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: DirectionalText(
                                  item.medicationName,
                                  style: t.bodyLarge?.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: isHighlight
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MedicationsListScreen extends StatelessWidget {
  const MedicationsListScreen({
    super.key,
    required this.medications,
    required this.onAddMedicationTap,
    required this.onSelectMedication,
  });

  final List<MedicationItem> medications;
  final VoidCallback onAddMedicationTap;
  final ValueChanged<MedicationItem> onSelectMedication;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('داروها')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('فهرست داروهای شما',
                  style: t.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: onAddMedicationTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.mintFill,
                  foregroundColor: c.primary,
                ),
                icon: const Icon(Icons.add_rounded, size: 22),
                label: const Text('افزودن دارو'),
              ),
              const SizedBox(height: 16),
              if (medications.isEmpty)
                MsEmptyState(
                  icon: Icons.medication_outlined,
                  title: 'هنوز دارویی ثبت نشده است',
                  description:
                      'داروهای خود را اضافه کنید تا برنامه مصرف و یادآوری‌ها فعال شوند.',
                  actionLabel: 'افزودن دارو',
                  onAction: onAddMedicationTap,
                )
              else
                ...medications.map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: MsCard(
                        onTap: () => onSelectMedication(m),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: c.mintFill,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Transform.rotate(
                                angle: -0.75,
                                child: Icon(Icons.medication_rounded,
                                    color: c.primary, size: 24),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DirectionalText(m.name, style: t.titleMedium),
                                  Text(m.dosageForm,
                                      style: t.bodyMedium
                                          ?.copyWith(fontSize: 12)),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_outlined,
                                          size: 14, color: c.muted),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(m.scheduleSummary,
                                            style: t.bodyMedium
                                                ?.copyWith(fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_left_rounded, color: c.muted),
                          ],
                        ),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}

class MedicationDetailAndFormScreen extends StatefulWidget {
  const MedicationDetailAndFormScreen({
    super.key,
    this.initialMedication,
    required this.onBackTap,
    required this.onSaveMedication,
  });

  final MedicationItem? initialMedication;
  final VoidCallback onBackTap;
  final ValueChanged<MedicationItem> onSaveMedication;

  @override
  State<MedicationDetailAndFormScreen> createState() =>
      _MedicationDetailAndFormScreenState();
}

class _MedicationDetailAndFormScreenState
    extends State<MedicationDetailAndFormScreen> {
  late final TextEditingController _nameCtrl;
  late String _dose;
  late String _repeat;
  late List<String> _times;
  late bool _reminder;

  @override
  void initState() {
    super.initState();
    final m = widget.initialMedication;
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _dose = m?.doseAmount ?? '۱ قرص';
    _repeat = m?.repeatRule ?? 'روزانه';
    _times = List<String>.from(m?.times ?? ['08:00']);
    _reminder = m?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final isEdit = widget.initialMedication != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: widget.onBackTap,
          ),
          title: Text(isEdit ? 'جزئیات دوز و یادآوری' : 'افزودن دارو'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: c.mintFill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Transform.rotate(
                        angle: -0.75,
                        child: Icon(Icons.medication_rounded,
                            color: c.primary, size: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: isEdit
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DirectionalText(_nameCtrl.text,
                                    style: t.titleMedium),
                                Text('ویرایش دوز و یادآوری مصرف',
                                    style:
                                        t.bodyMedium?.copyWith(fontSize: 12)),
                              ],
                            )
                          : TextField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                hintText: 'نام دارو و دوز (مثلاً متفورمین ۵۰۰)',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('مقدار مصرف', style: t.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _dose,
                items: const ['نصف قرص', '۱ قرص', '۲ قرص', '۱ کپسول']
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _dose = v);
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('زمان مصرف', style: t.titleMedium),
                  TextButton(
                    onPressed: () => setState(() => _times.add('20:00')),
                    child: Text('+ افزودن ساعت',
                        style: TextStyle(
                            fontFamily: MedSmarterTheme.fontFamily,
                            color: c.primary,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              ...List.generate(_times.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MsCard(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 8, minute: 0),
                      );
                      if (picked != null) {
                        setState(() {
                          _times[i] =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 18, color: c.navy),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_times[i],
                              style: t.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        if (_times.length > 1)
                          InkWell(
                            onTap: () => setState(() => _times.removeAt(i)),
                            child: Icon(Icons.close_rounded,
                                size: 18, color: c.coralText),
                          ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 10),
              Text('تکرار', style: t.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _repeat,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                ),
                items: const ['روزانه', 'هر ۱۲ ساعت', 'یک روز در میان', 'هفتگی']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _repeat = v);
                },
              ),
              const SizedBox(height: 16),
              MsCard(
                child: Row(
                  children: [
                    const Icon(Icons.notifications_none_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('اعلان یادآوری', style: t.titleMedium),
                          Text('در زمان مقرر به شما یادآوری می‌شود.',
                              style: t.bodyMedium?.copyWith(fontSize: 12)),
                        ],
                      ),
                    ),
                    Switch(
                      value: _reminder,
                      activeColor: c.primary,
                      onChanged: (v) => setState(() => _reminder = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  final name = _nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  widget.onSaveMedication(
                    MedicationItem(
                      id: widget.initialMedication?.id ??
                          DateTime.now().millisecondsSinceEpoch.toString(),
                      name: name,
                      dosageForm:
                          widget.initialMedication?.dosageForm ?? 'قرص',
                      doseAmount: _dose,
                      scheduleSummary: '$_repeat ، ${_times.length} نوبت',
                      times: _times,
                      repeatRule: _repeat,
                      reminderEnabled: _reminder,
                    ),
                  );
                },
                icon: const Icon(Icons.check_rounded, size: 20),
                label: const Text('ذخیره تغییرات'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({
    super.key,
    required this.selectedDateLabel,
    required this.entries,
    required this.onPreviousDayTap,
    required this.onNextDayTap,
    required this.onLogDoseTap,
  });

  final String selectedDateLabel;
  final List<DoseScheduleEntry> entries;
  final VoidCallback onPreviousDayTap;
  final VoidCallback onNextDayTap;
  final ValueChanged<DoseScheduleEntry> onLogDoseTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    final cOnTime =
        entries.where((e) => e.status == DoseLogStatus.loggedOnTime).length;
    final cDelayed =
        entries.where((e) => e.status == DoseLogStatus.loggedDelayed).length;
    final cUnlogged =
        entries.where((e) => e.status == DoseLogStatus.notLogged).length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none_rounded, size: 22),
              SizedBox(width: 6),
              Text('یادآوری‌ها'),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: onPreviousDayTap,
                    ),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 16, color: c.primary),
                        const SizedBox(width: 8),
                        Text(selectedDateLabel,
                            style: t.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: onNextDayTap,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('برنامه مصرف امروز', style: t.titleMedium),
                  Text('${entries.length} نوبت', style: t.bodyMedium),
                ],
              ),
              const SizedBox(height: 8),
              ...entries.map((item) {
                final Color bg;
                final Color bd;
                switch (item.status) {
                  case DoseLogStatus.loggedOnTime:
                    bg = c.mintFill;
                    bd = c.mintBorder;
                    break;
                  case DoseLogStatus.loggedDelayed:
                    bg = c.amberFill;
                    bd = c.amberBorder;
                    break;
                  case DoseLogStatus.notLogged:
                    bg = c.coralFill;
                    bd = c.coralBorder;
                    break;
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MsCard(
                    backgroundColor: bg,
                    borderColor: bd,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DirectionalText(item.medicationName,
                                  style: t.titleMedium),
                              Text('ساعت ${item.scheduledTime}',
                                  style: t.bodyMedium?.copyWith(fontSize: 12)),
                              const SizedBox(height: 8),
                              DoseStatusBadge(
                                status: item.status,
                                delayMinutes: item.delayMinutes,
                              ),
                            ],
                          ),
                        ),
                        if (item.status != DoseLogStatus.loggedOnTime)
                          ElevatedButton(
                            onPressed: () => onLogDoseTap(item),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(98, 38),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('ثبت مصرف',
                                style: TextStyle(fontSize: 13)),
                          ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text('وضعیت مصرف امروز', style: t.titleMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  _statTile(cOnTime, 'ثبت‌شده', c.mintFill, c.primary),
                  const SizedBox(width: 8),
                  _statTile(
                      cDelayed, 'با تأخیر ثبت‌شده', c.amberFill, c.amberText),
                  const SizedBox(width: 8),
                  _statTile(
                      cUnlogged, 'مصرف ثبت نشده', c.coralFill, c.coralText),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile(int count, String label, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontFamily: MedSmarterTheme.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: MedSmarterTheme.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 6. SMART ASSISTANT & HUMAN CARE-TEAM CHAT SCREENS
// =============================================================================

class SmartAssistantScreen extends StatefulWidget {
  const SmartAssistantScreen({
    super.key,
    required this.connectionState,
    required this.messages,
    required this.onSendPrompt,
    required this.onRetryConnection,
    this.isAwaitingResponse = false,
  });

  final AssistantConnectionState connectionState;
  final List<AssistantMessage> messages;
  final ValueChanged<String> onSendPrompt;
  final VoidCallback onRetryConnection;
  final bool isAwaitingResponse;

  @override
  State<SmartAssistantScreen> createState() => _SmartAssistantScreenState();
}

class _SmartAssistantScreenState extends State<SmartAssistantScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty || widget.isAwaitingResponse) return;
    _ctrl.clear();
    widget.onSendPrompt(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    if (widget.connectionState == AssistantConnectionState.disconnected) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text('دستیار هوشمند')),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomLeft,
                    children: [
                      const AssistantBubbleSvgIcon(size: 76),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: c.coralFill,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.coralBorder, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text('!',
                            style: TextStyle(
                                color: c.coralText, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('دستیار متصل نیست', style: t.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'در حال حاضر دستیار هوشمند به سرویس آنلاین متصل نمی‌شود. ممکن است اتصال اینترنت شما قطع باشد یا سرویس موقتاً در دسترس نباشد.',
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  MsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• اتصال اینترنت خود را بررسی کنید.',
                            style: t.bodyMedium),
                        const SizedBox(height: 8),
                        Text('• چند دقیقه بعد دوباره تلاش کنید.',
                            style: t.bodyMedium),
                        const SizedBox(height: 8),
                        Text(
                            '• در صورت تداوم مشکل، از سایر بخش‌های برنامه استفاده کنید.',
                            style: t.bodyMedium),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: widget.onRetryConnection,
                    child: const Text('تلاش مجدد'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final isConnected =
        widget.connectionState == AssistantConnectionState.connected;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('دستیار هوشمند'),
              const SizedBox(width: 6),
              Text('✦', style: TextStyle(color: c.primary)),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isConnected ? c.mintFill : c.amberFill,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isConnected
                    ? '● دستیار متصل است'
                    : '● در حال بررسی اتصال سرویس...',
                style: TextStyle(
                  fontFamily: MedSmarterTheme.fontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isConnected ? c.primary : c.amberText,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: widget.messages.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                      child: Column(
                        children: [
                          const AssistantBubbleSvgIcon(
                              size: 52, withCircleBackdrop: true),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('دستیار هوشمند ', style: t.titleLarge),
                              DirectionalText('med smarter',
                                  style: t.titleLarge),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'مربی هوشمند سلامت شما برای پاسخ به سؤال‌های عمومی درباره داروها، عوارض، تداخل‌ها و سبک زندگی سالم.',
                            style: t.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text('نمونه سؤال‌ها:', style: t.titleMedium),
                          ),
                          const SizedBox(height: 8),
                          ...[
                            'این دارو چه عوارضی دارد؟',
                            'با چه داروهایی تداخل دارد؟',
                            'برای کاهش عوارض چه نکاتی را رعایت کنم؟'
                          ].map((q) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: MsCard(
                                  onTap: () => widget.onSendPrompt(q),
                                  backgroundColor: c.mintFill,
                                  borderColor: c.mintBorder,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Text('💬 $q',
                                          style: t.bodyLarge?.copyWith(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              )),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: widget.messages.length,
                      itemBuilder: (context, idx) {
                        final m = widget.messages[idx];
                        if (m.isUser) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: c.mintFill,
                                  child: Icon(Icons.person_outline_rounded,
                                      size: 18, color: c.primary),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: c.mintFill,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: DirectionalText(m.text,
                                            style: t.bodyLarge?.copyWith(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(m.time, style: t.labelSmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: c.mintFill,
                                    child: Text('✦',
                                        style: TextStyle(color: c.primary)),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        MsCard(
                                          child: DirectionalText(m.text,
                                              style: t.bodyLarge?.copyWith(
                                                  fontSize: 13.5,
                                                  height: 1.6)),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(m.time, style: t.labelSmall),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (m.sourceTitle != null) ...[
                                const SizedBox(height: 8),
                                MsCard(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('📖 منبع پاسخ',
                                                style: t.titleMedium
                                                    ?.copyWith(fontSize: 14)),
                                            Text(m.sourceTitle!,
                                                style: t.bodyMedium
                                                    ?.copyWith(fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_left_rounded,
                                          color: c.muted),
                                    ],
                                  ),
                                ),
                              ],
                              if (m.disclaimerText != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: c.mintFill,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text('ⓘ ${m.disclaimerText!}',
                                      style: t.bodyMedium
                                          ?.copyWith(fontSize: 12)),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'سؤال خود را بنویسید',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: c.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(21),
                    onTap: _send,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 19),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CareTeamMessagesListScreen extends StatelessWidget {
  const CareTeamMessagesListScreen({
    super.key,
    required this.threads,
    required this.onSelectThread,
    required this.onStartNewMessageTap,
    this.onBackTap,
  });

  final List<CareThreadSummary> threads;
  final ValueChanged<CareThreadSummary> onSelectThread;
  final VoidCallback onStartNewMessageTap;
  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: onBackTap != null
              ? IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: onBackTap,
                )
              : null,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mail_outline_rounded, color: c.primary),
              const SizedBox(width: 8),
              const Text('پیام‌های امن'),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ارتباط امن با تیم درمان (مجزا از دستیار هوشمند)',
                style: t.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...threads.map((th) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MsCard(
                      onTap: () => onSelectThread(th),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: c.mintFill,
                            child: Icon(Icons.mail_outline_rounded,
                                color: c.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(th.title,
                                        style: t.titleMedium
                                            ?.copyWith(fontSize: 14.5)),
                                    Text(th.time, style: t.labelSmall),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(th.subtitle,
                                          style: t.bodyMedium
                                              ?.copyWith(fontSize: 12)),
                                    ),
                                    if (th.hasUnread)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: c.coralText,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: c.muted),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onStartNewMessageTap,
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: const Text('ارسال پیام جدید'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CareTeamChatDetailScreen extends StatefulWidget {
  const CareTeamChatDetailScreen({
    super.key,
    required this.thread,
    required this.messages,
    required this.onBackTap,
    required this.onSendMessage,
  });

  final CareThreadSummary thread;
  final List<CareChatMessage> messages;
  final VoidCallback onBackTap;
  final ValueChanged<String> onSendMessage;

  @override
  State<CareTeamChatDetailScreen> createState() =>
      _CareTeamChatDetailScreenState();
}

class _CareTeamChatDetailScreenState extends State<CareTeamChatDetailScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    widget.onSendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: widget.onBackTap,
          ),
          title: Column(
            children: [
              Text(widget.thread.title,
                  style: t.titleMedium?.copyWith(fontSize: 15)),
              Text(
                '● ${widget.thread.channelType.badgeFa}',
                style: t.labelSmall?.copyWith(color: c.primary),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: widget.messages.length,
                itemBuilder: (context, i) {
                  final m = widget.messages[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: m.isMine
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                      children: [
                        Container(
                          constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: m.isMine ? c.mintFill : c.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: m.isMine ? c.mintBorder : c.border),
                          ),
                          child: DirectionalText(m.text,
                              style: t.bodyLarge?.copyWith(fontSize: 13.5)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          m.isMine
                              ? '${m.time} • ${m.deliveryStatus.labelFa}'
                              : m.time,
                          style: t.labelSmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'پیام خود را بنویسید...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: c.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(21),
                    onTap: _send,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 19),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 7. PROVIDER DASHBOARDS & PATIENT MONITORING SCREENS
// =============================================================================

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({
    super.key,
    required this.isProfessionalVerified,
    required this.patients,
    required this.onSelectPatient,
  });

  final bool isProfessionalVerified;
  final List<ManagedPatientSummary> patients;
  final ValueChanged<ManagedPatientSummary> onSelectPatient;

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    if (!widget.isProfessionalVerified) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: MsEmptyState(
                icon: Icons.verified_user_outlined,
                title: 'در انتظار تأیید دسترسی حرفه‌ای',
                description:
                    'پایش بیماران تنها پس از تأیید نظام پزشکی و رضایت صریح بیمار فعال می‌شود.',
              ),
            ),
          ),
        ),
      );
    }

    final consented =
        widget.patients.where((p) => p.hasPatientConsent).toList();
    final filtered = consented
        .where((p) =>
            _query.isEmpty ||
            p.displayName.contains(_query) ||
            p.recordCode.contains(_query))
        .toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('پزشک'),
              const SizedBox(width: 6),
              Icon(Icons.medical_services_outlined, color: c.primary, size: 20),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('داشبورد پایش بیماران (با رضایت)',
                  style: t.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Row(
                children: [
                  _statBox(consented.length, 'بیمار با\nرضایت فعال', c.mintFill,
                      c.primary),
                  const SizedBox(width: 8),
                  _statBox(
                      consented.where((p) => p.needsRefill).length,
                      'نیاز به پیگیری\n(کاهش پایبندی)',
                      c.amberFill,
                      c.amberText),
                  const SizedBox(width: 8),
                  _statBox(
                      consented.where((p) => p.isCriticalFollowUp).length,
                      'نیاز به پیگیری\n(ثبت‌نشده)',
                      c.coralFill,
                      c.coralText),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'جستجوی بیمار (نام، کد یا شماره پرونده)',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 16),
              Text('بیماران نیازمند پیگیری', style: t.titleMedium),
              const SizedBox(height: 8),
              ...filtered.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MsCard(
                      onTap: () => widget.onSelectPatient(p),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 21,
                            backgroundColor: c.mintFill,
                            child: Icon(Icons.person_outline_rounded,
                                color: c.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.displayName,
                                    style:
                                        t.titleMedium?.copyWith(fontSize: 14.5)),
                                const SizedBox(height: 3),
                                Text(
                                  '${p.isCriticalFollowUp ? '⊗' : '⚑'} ${p.statusLabel}',
                                  style: TextStyle(
                                    fontFamily: MedSmarterTheme.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.isCriticalFollowUp
                                        ? c.coralText
                                        : c.amberText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: c.muted),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBox(int count, String label, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontFamily: MedSmarterTheme.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: MedSmarterTheme.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PharmacistPatientsScreen extends StatefulWidget {
  const PharmacistPatientsScreen({
    super.key,
    required this.isProfessionalVerified,
    required this.patients,
    required this.onSelectPatient,
  });

  final bool isProfessionalVerified;
  final List<ManagedPatientSummary> patients;
  final ValueChanged<ManagedPatientSummary> onSelectPatient;

  @override
  State<PharmacistPatientsScreen> createState() =>
      _PharmacistPatientsScreenState();
}

class _PharmacistPatientsScreenState extends State<PharmacistPatientsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final consented =
        widget.patients.where((p) => p.hasPatientConsent).toList();

    final list = consented.where((p) {
      if (_filter == 1) return p.needsRefill;
      if (_filter == 2) return p.isCriticalFollowUp;
      return true;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('داروساز'),
              const SizedBox(width: 6),
              Icon(Icons.local_pharmacy_outlined, color: c.primary, size: 20),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('فهرست بیماران (با رضایت)',
                  style: t.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Row(
                children: [
                  _pill('همه ${consented.length}', _filter == 0,
                      () => setState(() => _filter = 0), c),
                  const SizedBox(width: 8),
                  _pill(
                      'نیاز به تمدید ${consented.where((p) => p.needsRefill).length}',
                      _filter == 1,
                      () => setState(() => _filter = 1),
                      c),
                  const SizedBox(width: 8),
                  _pill(
                      'پیگیری ${consented.where((p) => p.isCriticalFollowUp).length}',
                      _filter == 2,
                      () => setState(() => _filter = 2),
                      c),
                ],
              ),
              const SizedBox(height: 12),
              const TextField(
                decoration: InputDecoration(
                  hintText: 'جستجوی بیمار (نام، کد یا شماره پرونده)',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              ...list.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MsCard(
                      onTap: () => widget.onSelectPatient(p),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 21,
                            backgroundColor: c.mintFill,
                            child: Icon(Icons.person_outline_rounded,
                                color: c.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.displayName,
                                    style:
                                        t.titleMedium?.copyWith(fontSize: 14.5)),
                                const SizedBox(height: 3),
                                Text(
                                  p.statusLabel,
                                  style: TextStyle(
                                    fontFamily: MedSmarterTheme.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.isCriticalFollowUp
                                        ? c.coralText
                                        : c.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: c.muted),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(
      String label, bool active, VoidCallback onTap, MedSmarterColors c) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: active ? c.primary : c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? c.primary : c.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: MedSmarterTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? c.onPrimary : c.navy,
          ),
        ),
      ),
    );
  }
}

class PatientMonitoringDetailScreen extends StatelessWidget {
  const PatientMonitoringDetailScreen({
    super.key,
    required this.patient,
    required this.onBackTap,
  });

  final ManagedPatientSummary patient;
  final VoidCallback onBackTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    const days = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنج‌شنبه',
      'جمعه'
    ];

    if (!patient.hasPatientConsent || !patient.isProfessionalVerified) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_rounded),
              onPressed: onBackTap,
            ),
            title: const Text('جزئیات بیمار'),
          ),
          body: const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: MsEmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'دسترسی پایش مجاز نیست',
                description:
                    'اجازه بیمار یا تأیید حرفه‌ای برای نمایش این پرونده فعال نیست.',
              ),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onBackTap,
          ),
          title: Column(
            children: [
              Text('جزئیات بیمار',
                  style: t.titleMedium?.copyWith(fontSize: 15)),
              Text(patient.displayName, style: t.labelSmall),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('پایبندی به درمان', style: t.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: CustomPaint(
                            painter: _RingChartPainter(
                              progress: patient.adherencePercent7Days / 100,
                              primary: c.primary,
                              track: c.mintFill,
                            ),
                            child: Center(
                              child: Text(
                                '${patient.adherencePercent7Days}٪',
                                style: t.titleLarge?.copyWith(
                                    color: c.primary, fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🟩 مصرف ثبت‌شده توسط بیمار: ${patient.loggedDaysCount} روز',
                                style: t.bodyMedium?.copyWith(fontSize: 12.5),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '🟥 نوبت بدون ثبت: ${patient.unloggedDaysCount} روز',
                                style: t.bodyMedium?.copyWith(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('روند هفتگی پایبندی', style: t.titleMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 110,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(7, (i) {
                          final v = i < patient.weeklyAdherenceBars.length
                              ? patient.weeklyAdherenceBars[i].clamp(0.1, 1.0)
                              : 0.1;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  width: 18,
                                  height: v * 82,
                                  decoration: BoxDecoration(
                                    color:
                                        v >= 0.65 ? c.primary : c.coralText,
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(6)),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(days[i], style: t.labelSmall),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('آخرین ثبت‌ها', style: t.titleMedium),
              const SizedBox(height: 8),
              ...patient.recentLogs.map((log) {
                final ok = log.status != DoseLogStatus.notLogged;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: ok ? c.mintFill : c.coralFill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          ok ? '✓ ثبت‌شده (توسط بیمار)' : '⊗ مصرف ثبت نشده',
                          style: t.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700, color: c.navy),
                        ),
                        Text(log.scheduledTime, style: t.bodyMedium),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingChartPainter extends CustomPainter {
  _RingChartPainter({
    required this.progress,
    required this.primary,
    required this.track,
  });

  final double progress;
  final Color primary;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const radius = 35.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingChartPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// =============================================================================
// 8. ACCOUNT, HEALTH RECORD, DRUG SAFETY, ADVERSE REPORT & TEAM ACCESS
// =============================================================================

class AccountOverviewScreen extends StatelessWidget {
  const AccountOverviewScreen({
    super.key,
    required this.onHealthRecordTap,
    required this.onDrugSafetyTap,
    required this.onMessagesTap,
    required this.onTeamAccessTap,
    required this.onToggleDarkMode,
    required this.isDarkMode,
  });

  final VoidCallback onHealthRecordTap;
  final VoidCallback onDrugSafetyTap;
  final VoidCallback onMessagesTap;
  final VoidCallback onTeamAccessTap;
  final ValueChanged<bool> onToggleDarkMode;
  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('♥ ', style: TextStyle(color: c.primary)),
              const Flexible(child: DirectionalText('med smarter')),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                backgroundColor: c.mintFill,
                borderColor: c.mintBorder,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: c.surface,
                      child: Icon(Icons.person_outline_rounded, color: c.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('حساب کاربری من', style: t.titleMedium),
                          Text('مدیریت اطلاعات، دسترسی‌ها و تنظیمات',
                              style: t.bodyMedium?.copyWith(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _menuTile(Icons.folder_outlined, 'پرونده سلامت',
                  'سوابق، نتایج و مدارک پزشکی من', onHealthRecordTap, c, t),
              const SizedBox(height: 8),
              _menuTile(Icons.verified_user_outlined, 'ایمنی دارو',
                  'هشدارها، تداخل‌ها و گزارش عوارض', onDrugSafetyTap, c, t),
              const SizedBox(height: 8),
              _menuTile(Icons.mail_outline_rounded, 'پیام‌ها',
                  'پیام‌های امن با تیم درمان', onMessagesTap, c, t),
              const SizedBox(height: 8),
              _menuTile(Icons.people_outline_rounded, 'دسترسی تیم درمان',
                  'مدیریت دسترسی به پرونده سلامت من', onTeamAccessTap, c, t),
              const SizedBox(height: 8),
              MsCard(
                child: Row(
                  children: [
                    Icon(
                        isDarkMode
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        color: c.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('حالت تیره (Dark Mode)', style: t.titleMedium),
                    ),
                    Switch(
                      value: isDarkMode,
                      activeColor: c.primary,
                      onChanged: onToggleDarkMode,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, String sub, VoidCallback onTap,
      MedSmarterColors c, TextTheme t) {
    return MsCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: c.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                Text(sub, style: t.bodyMedium?.copyWith(fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_left_rounded, color: c.muted),
        ],
      ),
    );
  }
}

class HealthRecordScreen extends StatelessWidget {
  const HealthRecordScreen({
    super.key,
    required this.hasRecords,
    required this.onBackTap,
    required this.onAddRecordTap,
  });

  final bool hasRecords;
  final VoidCallback onBackTap;
  final VoidCallback onAddRecordTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onBackTap,
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_outlined, color: c.primary),
              const SizedBox(width: 8),
              const Text('پرونده سلامت'),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            children: [
              ...[
                'خلاصه سلامت',
                'سوابق بیماری‌ها',
                'نتایج آزمایش‌ها',
                'تصاویر و مدارک پزشکی',
                'آلرژی‌ها و حساسیت‌ها'
              ].map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MsCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(item,
                              style: t.titleMedium?.copyWith(fontSize: 14.5)),
                          Icon(Icons.chevron_left_rounded, color: c.muted),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 12),
              if (!hasRecords)
                MsEmptyState(
                  icon: Icons.folder_outlined,
                  title: 'هنوز اطلاعاتی ثبت نشده است',
                  description:
                      'می‌توانید نتایج آزمایش، مدارک پزشکی یا سوابق بیماری خود را به پرونده سلامت اضافه کنید.',
                  actionLabel: '+ افزودن اطلاعات',
                  onAction: onAddRecordTap,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MedicationSafetyScreen extends StatelessWidget {
  const MedicationSafetyScreen({
    super.key,
    required this.onBackTap,
    required this.onReportAdverseEventTap,
  });

  final VoidCallback onBackTap;
  final VoidCallback onReportAdverseEventTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onBackTap,
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user_outlined, color: c.primary),
              const SizedBox(width: 8),
              const Text('ایمنی دارو'),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MsCard(
                backgroundColor: c.mintFill,
                borderColor: c.mintBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مصرف ایمن‌تر داروها', style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'اطلاع از هشدارها، تداخل‌ها و گزارش عوارض احتمالی دارو',
                      style: t.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MsCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('⚠️ هشدارها و نکات ایمنی',
                        style: t.titleMedium?.copyWith(fontSize: 14)),
                    Icon(Icons.chevron_left_rounded, color: c.muted),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              MsCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('💊 تداخل دارویی',
                        style: t.titleMedium?.copyWith(fontSize: 14)),
                    Icon(Icons.chevron_left_rounded, color: c.muted),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              MsCard(
                onTap: onReportAdverseEventTap,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('📄 گزارش عوارض دارویی',
                        style: t.titleMedium?.copyWith(fontSize: 14)),
                    Icon(Icons.chevron_left_rounded, color: c.muted),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onReportAdverseEventTap,
                child: const Text('ثبت گزارش عارضه'),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.mintFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'ⓘ اگر پس از مصرف دارو، علامت یا مشکل غیرعادی داشتید، آن را به تیم درمان گزارش کنید.',
                  style: t.bodyMedium?.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdverseEventReportScreen extends StatefulWidget {
  const AdverseEventReportScreen({
    super.key,
    required this.medications,
    required this.reportState,
    required this.onBackTap,
    required this.onSaveDraft,
    required this.onSubmitReport,
  });

  final List<MedicationItem> medications;
  final AdverseEventReportInput reportState;
  final VoidCallback onBackTap;
  final void Function(String? medicationId, String description) onSaveDraft;
  final void Function(String? medicationId, String description) onSubmitReport;

  @override
  State<AdverseEventReportScreen> createState() =>
      _AdverseEventReportScreenState();
}

class _AdverseEventReportScreenState extends State<AdverseEventReportScreen> {
  String? _medId;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _medId = widget.reportState.medicationId ??
        (widget.medications.isNotEmpty ? widget.medications.first.id : null);
    _descCtrl = TextEditingController(text: widget.reportState.description);
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final st = widget.reportState.state;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: widget.onBackTap,
          ),
          title: const Text('گزارش عارضه دارویی'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('انتخاب دارو', style: t.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: widget.medications.any((m) => m.id == _medId)
                    ? _medId
                    : null,
                items: widget.medications
                    .map((m) => DropdownMenuItem(
                          value: m.id,
                          child: DirectionalText(m.name),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _medId = v),
              ),
              const SizedBox(height: 16),
              Text('توصیف عارضه یا علائم', style: t.titleMedium),
              const SizedBox(height: 8),
              TextField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'زمان شروع علائم و شرح مشکل را بنویسید...',
                ),
              ),
              if (st == AdverseEventSubmissionState.draftSaved) ...[
                const SizedBox(height: 12),
                MsCard(
                  child: Text(
                    '✏️ پیش‌نویس ذخیره شد (هنوز ارسال نشده است)',
                    style: t.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: c.navy),
                  ),
                ),
              ] else if (st == AdverseEventSubmissionState.submitted) ...[
                const SizedBox(height: 12),
                MsCard(
                  backgroundColor: c.mintFill,
                  borderColor: c.mintBorder,
                  child: Text(
                    '✓ گزارش با تأیید سرویس به تیم درمان ارسال شد',
                    style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700, color: c.primary),
                  ),
                ),
              ] else if (st == AdverseEventSubmissionState.error) ...[
                const SizedBox(height: 12),
                MsCard(
                  backgroundColor: c.coralFill,
                  borderColor: c.coralBorder,
                  child: Text(
                    widget.reportState.errorMessage ??
                        '⚠️ خطا در ارسال گزارش؛ نیازمند تلاش مجدد',
                    style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700, color: c.coralText),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    widget.onSaveDraft(_medId, _descCtrl.text.trim()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.mintFill,
                  foregroundColor: c.primary,
                ),
                child: const Text('ذخیره پیش‌نویس'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () =>
                    widget.onSubmitReport(_medId, _descCtrl.text.trim()),
                child: const Text('ثبت و ارسال گزارش'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CareTeamAccessScreen extends StatelessWidget {
  const CareTeamAccessScreen({
    super.key,
    required this.grants,
    required this.onBackTap,
    required this.onToggleAccess,
  });

  final List<CareTeamAccessGrant> grants;
  final VoidCallback onBackTap;
  final void Function(String providerId, bool granted) onToggleAccess;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onBackTap,
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline_rounded, color: c.primary),
              const SizedBox(width: 8),
              const Text('دسترسی تیم درمان'),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('مدیریت دسترسی به پرونده سلامت من',
                  style: t.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.mintFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'ⓘ با اعطای دسترسی، اعضای تیم درمان می‌توانند بخش‌های مرتبط از پرونده سلامت شما را مشاهده و برای ارائه مراقبت بهتر از آن استفاده کنند.',
                  style: t.bodyMedium?.copyWith(fontSize: 12.5),
                ),
              ),
              const SizedBox(height: 16),
              ...grants.map((g) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                g.roleTitle.contains('داروساز')
                                    ? Icons.local_pharmacy_outlined
                                    : Icons.medical_services_outlined,
                                color: c.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text('دسترسی ${g.roleTitle}',
                                            style: t.titleMedium),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: g.isGranted
                                                ? c.mintFill
                                                : c.coralFill,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            g.isGranted ? 'فعال' : 'لغو شده',
                                            style: TextStyle(
                                              fontFamily:
                                                  MedSmarterTheme.fontFamily,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: g.isGranted
                                                  ? c.primary
                                                  : c.coralText,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(g.scopeDescription,
                                        style: t.bodyMedium
                                            ?.copyWith(fontSize: 12)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: g.isGranted,
                                activeColor: c.primary,
                                onChanged: (v) =>
                                    onToggleAccess(g.providerId, v),
                              ),
                            ],
                          ),
                          if (g.isGranted) ...[
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () =>
                                  onToggleAccess(g.providerId, false),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 40),
                                side: BorderSide(color: c.coralBorder),
                                foregroundColor: c.coralText,
                              ),
                              child: const Text('🗑 لغو دسترسی',
                                  style: TextStyle(fontSize: 13)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 9. OPTIONAL PREVIEW RUNNER (فایل پیش‌نمایش اختیاری با داده آزمایشی)
// =============================================================================

void main() {
  runApp(const MedSmarterPreviewApp());
}

class MedSmarterPreviewApp extends StatefulWidget {
  const MedSmarterPreviewApp({super.key});

  @override
  State<MedSmarterPreviewApp> createState() => _MedSmarterPreviewAppState();
}

class _MedSmarterPreviewAppState extends State<MedSmarterPreviewApp> {
  bool _darkMode = false;
  String _stage = 'welcome';
  UserRole _role = UserRole.patient;
  int _tab = 0;

  AssistantConnectionState _astConn = AssistantConnectionState.connected;
  final List<AssistantMessage> _astMsgs = [];

  final List<MedicationItem> _meds = [
    const MedicationItem(
      id: 'med1',
      name: 'داروی نمونه ۵۰۰ میلی‌گرم',
      dosageForm: 'قرص',
      doseAmount: '۱ قرص',
      scheduleSummary: 'روزانه ، ۳ نوبت',
      times: ['08:00', '14:00', '20:00'],
      repeatRule: 'روزانه',
      reminderEnabled: true,
    ),
    const MedicationItem(
      id: 'med2',
      name: 'داروی نمونه ۲۰ میلی‌گرم',
      dosageForm: 'قرص',
      doseAmount: '۱ قرص',
      scheduleSummary: 'روزانه ، ۱ نوبت',
      times: ['09:00'],
      repeatRule: 'روزانه',
      reminderEnabled: true,
    ),
  ];

  List<DoseScheduleEntry> _timeline = [
    const DoseScheduleEntry(
      id: 'd1',
      medicationId: 'med1',
      medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
      doseLabel: '۱ قرص',
      scheduledTime: '08:00',
      status: DoseLogStatus.loggedOnTime,
    ),
    const DoseScheduleEntry(
      id: 'd2',
      medicationId: 'med1',
      medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
      doseLabel: '۱ قرص',
      scheduledTime: '14:00',
      status: DoseLogStatus.loggedDelayed,
      delayMinutes: 30,
      isNextUp: true,
    ),
    const DoseScheduleEntry(
      id: 'd3',
      medicationId: 'med1',
      medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
      doseLabel: '۱ قرص',
      scheduledTime: '20:00',
      status: DoseLogStatus.notLogged,
    ),
  ];

  AdverseEventReportInput _adverse = const AdverseEventReportInput(
    medicationId: 'med1',
    description: '',
    state: AdverseEventSubmissionState.idle,
  );

  List<CareTeamAccessGrant> _grants = const [
    CareTeamAccessGrant(
      providerId: 'doc',
      roleTitle: 'پزشک',
      providerName: 'پزشک درمان',
      scopeDescription: 'مشاهده سوابق، نتایج و داروهای من',
      isGranted: true,
      isProfessionalVerified: true,
    ),
    CareTeamAccessGrant(
      providerId: 'pharma',
      roleTitle: 'داروساز',
      providerName: 'داروساز مشاور',
      scopeDescription: 'مشاهده داروها، حساسیت‌ها و تداخل‌های دارویی',
      isGranted: true,
      isProfessionalVerified: true,
    ),
  ];

  final List<ManagedPatientSummary> _patients = [
    const ManagedPatientSummary(
      patientId: 'p1',
      displayName: 'بیمار (با رضایت)',
      recordCode: 'MS-1042',
      hasPatientConsent: true,
      isProfessionalVerified: true,
      statusLabel: 'نیاز به پیگیری ثبت مصرف',
      isCriticalFollowUp: true,
      needsRefill: false,
      adherencePercent7Days: 71,
      loggedDaysCount: 5,
      unloggedDaysCount: 2,
      weeklyAdherenceBars: [0.75, 0.85, 0.45, 0.55, 0.78, 0.88, 0.50],
      recentLogs: [
        DoseScheduleEntry(
          id: 'l1',
          medicationId: 'med1',
          medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
          doseLabel: '۱ قرص',
          scheduledTime: 'امروز، ۰۸:۰۰',
          status: DoseLogStatus.loggedOnTime,
        ),
        DoseScheduleEntry(
          id: 'l2',
          medicationId: 'med1',
          medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
          doseLabel: '۱ قرص',
          scheduledTime: 'دیروز، ۲۰:۰۰',
          status: DoseLogStatus.notLogged,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'med smarter',
      theme: MedSmarterTheme.lightTheme(),
      darkTheme: MedSmarterTheme.darkTheme(),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: _buildRoot(),
    );
  }

  Widget _buildRoot() {
    if (_stage == 'welcome') {
      return WelcomeScreen(
        onLoginTap: () => setState(() => _stage = 'login'),
        onCreateAccountTap: () => setState(() => _stage = 'role'),
      );
    }
    if (_stage == 'login') {
      return LoginScreen(
        onBackTap: () => setState(() => _stage = 'welcome'),
        onSubmitLogin: (_, __) => setState(() => _stage = 'role'),
        onForgotPasswordTap: () {},
      );
    }
    if (_stage == 'role') {
      return RoleSelectionScreen(
        initialRole: _role,
        onBackTap: () => setState(() => _stage = 'welcome'),
        onContinueWithRole: (r) => setState(() {
          _role = r;
          _tab = 0;
          _stage = 'shell';
        }),
      );
    }

    final isProvider =
        _role == UserRole.doctor || _role == UserRole.pharmacist;

    Widget body;
    if (_tab == 3) {
      body = SmartAssistantScreen(
        connectionState: _astConn,
        messages: _astMsgs,
        onSendPrompt: (q) {
          setState(() {
            _astMsgs.add(AssistantMessage(
                id: 'u_${_astMsgs.length}',
                isUser: true,
                text: q,
                time: '۱۰:۱۸'));
            _astMsgs.add(AssistantMessage(
              id: 'a_${_astMsgs.length}',
              isUser: false,
              text:
                  'بله، در برخی افراد ممکن است این دارو باعث خواب‌آلودگی شود. تا زمانی که واکنش بدن خود را نمی‌دانید از انجام کارهای حساس خودداری کنید.',
              time: '۱۰:۲۱',
              sourceTitle: 'راهنمای معتبر دارو (خلاصه اطلاعات دارو)',
              disclaimerText:
                  'این پاسخ فقط برای اطلاع‌رسانی عمومی است و توصیه درمانی محسوب نمی‌شود.',
            ));
          });
        },
        onRetryConnection: () => setState(() => _astConn =
            _astConn == AssistantConnectionState.connected
                ? AssistantConnectionState.disconnected
                : AssistantConnectionState.connected),
      );
    } else if (_tab == 4) {
      body = AccountOverviewScreen(
        isDarkMode: _darkMode,
        onToggleDarkMode: (v) => setState(() => _darkMode = v),
        onHealthRecordTap: () => _open(HealthRecordScreen(
          hasRecords: false,
          onBackTap: () => Navigator.pop(context),
          onAddRecordTap: () {},
        )),
        onDrugSafetyTap: () => _open(MedicationSafetyScreen(
          onBackTap: () => Navigator.pop(context),
          onReportAdverseEventTap: () => _open(AdverseEventReportScreen(
            medications: _meds,
            reportState: _adverse,
            onBackTap: () => Navigator.pop(context),
            onSaveDraft: (id, desc) => setState(() => _adverse =
                AdverseEventReportInput(
                    medicationId: id,
                    description: desc,
                    state: AdverseEventSubmissionState.draftSaved)),
            onSubmitReport: (id, desc) => setState(() => _adverse =
                AdverseEventReportInput(
                    medicationId: id,
                    description: desc,
                    state: AdverseEventSubmissionState.submitted)),
          )),
        )),
        onMessagesTap: () => _open(CareTeamMessagesListScreen(
          threads: const [
            CareThreadSummary(
              id: 't1',
              title: 'پرسش درباره دارو',
              subtitle: 'پاسخ جدید از تیم درمان',
              time: 'امروز ۱۰:۲۴',
              channelType: CareChatChannelType.patientWithDoctor,
              hasUnread: true,
            ),
          ],
          onBackTap: () => Navigator.pop(context),
          onSelectThread: (th) => _open(CareTeamChatDetailScreen(
            thread: th,
            messages: const [
              CareChatMessage(
                id: 'c1',
                senderLabel: 'شما',
                isMine: true,
                text: 'سلام دکتر، این دارو را بعد از غذا مصرف کنم؟',
                time: '۱۰:۱۵',
                deliveryStatus: MessageDeliveryStatus.sent,
              ),
              CareChatMessage(
                id: 'c2',
                senderLabel: 'پزشک درمان',
                isMine: false,
                text: 'سلام، بله مصرف همراه غذا باعث کاهش ناراحتی معده می‌شود.',
                time: '۱۰:۲۴',
                deliveryStatus: MessageDeliveryStatus.sent,
              ),
            ],
            onBackTap: () => Navigator.pop(context),
            onSendMessage: (_) {},
          )),
          onStartNewMessageTap: () {},
        )),
        onTeamAccessTap: () => _open(CareTeamAccessScreen(
          grants: _grants,
          onBackTap: () => Navigator.pop(context),
          onToggleAccess: (id, v) => setState(() {
            _grants = _grants
                .map((g) => g.providerId == id
                    ? CareTeamAccessGrant(
                        providerId: g.providerId,
                        roleTitle: g.roleTitle,
                        providerName: g.providerName,
                        scopeDescription: g.scopeDescription,
                        isGranted: v,
                        isProfessionalVerified: g.isProfessionalVerified,
                      )
                    : g)
                .toList();
          }),
        )),
      );
    } else if (isProvider) {
      body = _role == UserRole.doctor && _tab == 0
          ? DoctorDashboardScreen(
              isProfessionalVerified: true,
              patients: _patients,
              onSelectPatient: (p) => _open(PatientMonitoringDetailScreen(
                  patient: p, onBackTap: () => Navigator.pop(context))),
            )
          : PharmacistPatientsScreen(
              isProfessionalVerified: true,
              patients: _patients,
              onSelectPatient: (p) => _open(PatientMonitoringDetailScreen(
                  patient: p, onBackTap: () => Navigator.pop(context))),
            );
    } else if (_tab == 0) {
      body = PatientHomeScreen(
        patientName: '',
        todayDateLabel: 'امروز، سه‌شنبه ۱۸ دی ۱۴۰۳',
        nextDose: _timeline.firstWhere(
            (e) => e.status != DoseLogStatus.loggedOnTime,
            orElse: () => _timeline.first),
        todayTimeline: _timeline,
        onLogDoseTap: _logDose,
        onProfileTap: () => setState(() => _tab = 4),
        onAddMedicationTap: () => setState(() => _tab = 1),
      );
    } else if (_tab == 1) {
      body = MedicationsListScreen(
        medications: _meds,
        onAddMedicationTap: () => _open(MedicationDetailAndFormScreen(
          onBackTap: () => Navigator.pop(context),
          onSaveMedication: (m) {
            setState(() => _meds.add(m));
            Navigator.pop(context);
          },
        )),
        onSelectMedication: (m) => _open(MedicationDetailAndFormScreen(
          initialMedication: m,
          onBackTap: () => Navigator.pop(context),
          onSaveMedication: (_) => Navigator.pop(context),
        )),
      );
    } else {
      body = RemindersScreen(
        selectedDateLabel: 'امروز، سه‌شنبه ۱۱ دی',
        entries: _timeline,
        onPreviousDayTap: () {},
        onNextDayTap: () {},
        onLogDoseTap: _logDose,
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: MsBottomNavBar(
        isProviderRole: isProvider,
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  void _logDose(DoseScheduleEntry target) {
    setState(() {
      _timeline = _timeline
          .map((e) => e.id == target.id
              ? DoseScheduleEntry(
                  id: e.id,
                  medicationId: e.medicationId,
                  medicationName: e.medicationName,
                  doseLabel: e.doseLabel,
                  scheduledTime: e.scheduledTime,
                  status: DoseLogStatus.loggedOnTime,
                )
              : e)
          .toList();
    });
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}