import 'ui/field_frame.dart';
import 'ui/care_art.dart';
import 'ui/dispensary_art.dart';
import 'components/glass_surface.dart';
// مسیر پیشنهادی: mobile/lib/medsmarter_ui.dart
// شامل: تم روشن و حالت شب تلگرامی، مدل‌ها، آیکون‌های اختصاصی اشکال دارویی (قرص، کپسول، شربت، آمپول، قطره، اسپری، پماد)،
// دکمه‌های بالشتی سه‌بعدی (Puffy 3D Buttons)، تمام صفحه‌های اپ با پارامتر و callback، و فایل پیش‌نمایش اختیاری در انتها.

import 'ui/medsmarter_ui_kit.dart';

import 'package:flutter/material.dart';

import 'components/app_icon.dart';
import 'design/theme.dart' show AppTokens;

// =============================================================================
// 1. THEME & TACTILE COLOR TOKENS (روشن + حالت شب تلگرامی)
// =============================================================================

@immutable
class MedSmarterColors extends ThemeExtension<MedSmarterColors> {
  const MedSmarterColors({
    required this.bgList,
    required this.surface,
    required this.navy,
    required this.muted,
    required this.primary,
    required this.primaryTop,
    required this.primaryBottom,
    required this.onPrimary,
    required this.mintSoft,
    required this.mintBubbleTop,
    required this.mintBubbleBottom,
    required this.coral,
    required this.coralTop,
    required this.coralBottom,
    required this.coralSoft,
    required this.amber,
    required this.amberSoft,
    required this.divider,
    required this.chatBg,
    required this.glassBorder,
    required this.blockShadow,
  });

  final Color bgList;
  final Color surface;
  final Color navy;
  final Color muted;
  final Color primary;
  final Color primaryTop;
  final Color primaryBottom;
  final Color onPrimary;
  final Color mintSoft;
  final Color mintBubbleTop;
  final Color mintBubbleBottom;
  final Color coral;
  final Color coralTop;
  final Color coralBottom;
  final Color coralSoft;
  final Color amber;
  final Color amberSoft;
  final Color divider;
  final Color chatBg;
  final Color glassBorder;
  final Color blockShadow;

  static const MedSmarterColors light = MedSmarterColors(
    bgList: Color(0xFFE2E8E5),
    surface: Color(0xFFFBFDFC),
    navy: Color(0xFF142433),
    muted: Color(0xFF5D6C79),
    primary: Color(0xFF0B7A66),
    primaryTop: Color(0xFF149C83),
    primaryBottom: Color(0xFF085E4E),
    onPrimary: Color(0xFFFFFFFF),
    mintSoft: Color(0xFFE3F6EF),
    mintBubbleTop: Color(0xFFE8FAF3),
    mintBubbleBottom: Color(0xFFD3F1E6),
    coral: Color(0xFFD63E3E),
    coralTop: Color(0xFFEE5858),
    coralBottom: Color(0xFFB82E2E),
    coralSoft: Color(0xFFFDECEC),
    amber: Color(0xFFC46200),
    amberSoft: Color(0xFFFEF3DC),
    divider: Color(0x14142433),
    chatBg: Color(0xFFDCE5E0),
    glassBorder: Color(0xBFFFFFFF),
    blockShadow: Color(0x1A102430),
  );

  static const MedSmarterColors dark = MedSmarterColors(
    bgList: Color(0xFF070C11),
    surface: Color(0xFF111A23),
    navy: Color(0xFFF4F7FA),
    muted: Color(0xFF8496A9),
    primary: Color(0xFF14B89A),
    primaryTop: Color(0xFF26D7B7),
    primaryBottom: Color(0xFF0E8F77),
    onPrimary: Color(0xFF051A16),
    mintSoft: Color(0x2614B89A),
    mintBubbleTop: Color(0xFF214442),
    mintBubbleBottom: Color(0xFF183433),
    coral: Color(0xFFF57C7C),
    coralTop: Color(0xFFFF9494),
    coralBottom: Color(0xFFD45555),
    coralSoft: Color(0x26F57C7C),
    amber: Color(0xFFF7BE68),
    amberSoft: Color(0x26F7BE68),
    divider: Color(0x14FFFFFF),
    chatBg: Color(0xFF060A0E),
    glassBorder: Color(0x1FFFFFFF),
    blockShadow: Color(0x66000000),
  );

  @override
  MedSmarterColors copyWith({
    Color? bgList,
    Color? surface,
    Color? navy,
    Color? muted,
    Color? primary,
    Color? primaryTop,
    Color? primaryBottom,
    Color? onPrimary,
    Color? mintSoft,
    Color? mintBubbleTop,
    Color? mintBubbleBottom,
    Color? coral,
    Color? coralTop,
    Color? coralBottom,
    Color? coralSoft,
    Color? amber,
    Color? amberSoft,
    Color? divider,
    Color? chatBg,
    Color? glassBorder,
    Color? blockShadow,
  }) {
    return MedSmarterColors(
      bgList: bgList ?? this.bgList,
      surface: surface ?? this.surface,
      navy: navy ?? this.navy,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      primaryTop: primaryTop ?? this.primaryTop,
      primaryBottom: primaryBottom ?? this.primaryBottom,
      onPrimary: onPrimary ?? this.onPrimary,
      mintSoft: mintSoft ?? this.mintSoft,
      mintBubbleTop: mintBubbleTop ?? this.mintBubbleTop,
      mintBubbleBottom: mintBubbleBottom ?? this.mintBubbleBottom,
      coral: coral ?? this.coral,
      coralTop: coralTop ?? this.coralTop,
      coralBottom: coralBottom ?? this.coralBottom,
      coralSoft: coralSoft ?? this.coralSoft,
      amber: amber ?? this.amber,
      amberSoft: amberSoft ?? this.amberSoft,
      divider: divider ?? this.divider,
      chatBg: chatBg ?? this.chatBg,
      glassBorder: glassBorder ?? this.glassBorder,
      blockShadow: blockShadow ?? this.blockShadow,
    );
  }

  @override
  MedSmarterColors lerp(ThemeExtension<MedSmarterColors>? other, double t) {
    if (other is! MedSmarterColors) return this;
    return MedSmarterColors(
      bgList: Color.lerp(bgList, other.bgList, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryTop: Color.lerp(primaryTop, other.primaryTop, t)!,
      primaryBottom: Color.lerp(primaryBottom, other.primaryBottom, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      mintBubbleTop: Color.lerp(mintBubbleTop, other.mintBubbleTop, t)!,
      mintBubbleBottom: Color.lerp(
        mintBubbleBottom,
        other.mintBubbleBottom,
        t,
      )!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralTop: Color.lerp(coralTop, other.coralTop, t)!,
      coralBottom: Color.lerp(coralBottom, other.coralBottom, t)!,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      chatBg: Color.lerp(chatBg, other.chatBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      blockShadow: Color.lerp(blockShadow, other.blockShadow, t)!,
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
      surface: ext.surface,
      onSurface: ext.navy,
      error: ext.coral,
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
      surface: ext.surface,
      onSurface: ext.navy,
      error: ext.coral,
    );
    return _build(scheme, ext, Brightness.dark);
  }

  static ThemeData _build(
    ColorScheme scheme,
    MedSmarterColors ext,
    Brightness brightness,
  ) {
    final textTheme = TextTheme(
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: ext.navy,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: ext.navy,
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
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: ext.muted,
        height: 1.45,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: ext.muted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: ext.bgList,
      textTheme: textTheme,
      extensions: [ext],
      cardTheme: CardThemeData(
        color: ext.surface,
        elevation: 3,
        shadowColor: brightness == Brightness.dark
            ? Colors.black.withOpacity(0.65)
            : const Color(0xFF102430).withOpacity(0.22),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 1.5,
          shadowColor: Colors.black.withValues(alpha: 0.22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ext.surface,
        elevation: 8,
        shadowColor: Colors.black.withOpacity(0.5),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: ext.surface,
        elevation: 8,
        shadowColor: Colors.black.withOpacity(0.5),
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: ext.surface,
        foregroundColor: ext.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
    );
  }
}

extension MedSmarterThemeX on BuildContext {
  MedSmarterColors get msColors =>
      Theme.of(this).extension<MedSmarterColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? MedSmarterColors.dark
          : MedSmarterColors.light);
}

// =============================================================================
// 2. DATA MODELS & MEDICATION DOSAGE FORMS (اشکال دارویی مجزا)
// =============================================================================

enum UserRole {
  patient('بیمار', 'مدیریت داروها، یادآوری مصرف و ارتباط با تیم درمان', true),
  doctor('پزشک', 'پایش بیماران دارای رضایت و پیگیری روند درمان', true),
  pharmacist('داروساز', 'بررسی تداخل‌ها، تمدید دارو و مشاوره دارویی', true),
  caregiver('نماینده صنعت', 'پیگیری گزارش‌های ایمنی شرکت دارویی', false),
  careManager('مدیر داروخانه', 'هماهنگی امور داروخانه', false),
  researcher('پژوهشگر', 'پایش داده‌های مجاز پژوهشی', false);

  const UserRole(this.titleFa, this.subtitleFa, this.isPrimary);
  final String titleFa;
  final String subtitleFa;
  final bool isPrimary;
}

/// اشکال دارویی مختلف با آیکون اختصاصی و رنگ متمایز
enum MedicationForm {
  tablet('قرص', '۱ قرص'),
  capsule('کپسول', '۱ کپسول'),
  syrup('شربت', '۵ میلی‌لیتر'),
  injection('آمپول / تزریقی', '۱ ویال / سرنگ'),
  drops('قطره', '۲ قطره'),
  inhaler('اسپری تنفسی', '۲ پاف'),
  ointment('پماد / کرم موضعی', 'موضعی');

  const MedicationForm(this.labelFa, this.defaultDose);
  final String labelFa;
  final String defaultDose;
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
    required this.form,
    required this.doseAmount,
    required this.times,
    required this.repeatRule,
    required this.reminderEnabled,
  });

  final String id;
  final String name;
  final MedicationForm form;
  final String doseAmount;
  final List<String> times;
  final String repeatRule;
  final bool reminderEnabled;

  String get subtitleSummary =>
      '$doseAmount • $repeatRule، ${times.length} نوبت (${times.join('، ')})';
}

@immutable
class DoseScheduleEntry {
  const DoseScheduleEntry({
    required this.id,
    required this.medicationId,
    required this.medicationName,
    required this.form,
    required this.doseLabel,
    required this.scheduledTime,
    required this.status,
    this.delayMinutes = 0,
    this.isNextUp = false,
  });

  final String id;
  final String medicationId;
  final String medicationName;
  final MedicationForm form;
  final String doseLabel;
  final String scheduledTime;
  final DoseLogStatus status;
  final int delayMinutes;
  final bool isNextUp;
}

enum AssistantConnectionState { checking, connected, disconnected }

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
  patientWithDoctor('پزشک معالج'),
  patientWithPharmacist('داروساز مشاور'),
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
    required this.roleSubtitle,
    required this.lastMessage,
    required this.time,
    required this.channelType,
    this.unreadCount = 0,
  });

  final String id;
  final String title;
  final String roleSubtitle;
  final String lastMessage;
  final String time;
  final CareChatChannelType channelType;
  final int unreadCount;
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
    required this.statusBadge,
    required this.subtitle,
    required this.isCriticalFollowUp,
    required this.needsRefill,
    required this.adherencePercent7Days,
    required this.weeklyAdherenceBars,
    required this.recentLogs,
  });

  final String patientId;
  final String displayName;
  final String recordCode;
  final bool hasPatientConsent;
  final bool isProfessionalVerified;
  final String statusBadge;
  final String subtitle;
  final bool isCriticalFollowUp;
  final bool needsRefill;
  final int adherencePercent7Days;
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
  });

  final String? medicationId;
  final String description;
  final AdverseEventSubmissionState state;
  final String? errorMessage;
}

// =============================================================================
// 3. TACTILE 3D WIDGETS & DEDICATED MEDICATION FORM ICONS
// =============================================================================

class DirectionalText extends StatelessWidget {
  const DirectionalText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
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
      child: Text(text, style: style, maxLines: maxLines, overflow: overflow),
    );
  }
}

/// Muted color options for icon backgrounds.
enum Icon3DStyle { teal, cyan, mint, amber, coral, navy }

/// A compact icon with a tinted background.
class Soft3DIconBox extends StatelessWidget {
  const Soft3DIconBox({
    super.key,
    required this.child,
    this.style = Icon3DStyle.teal,
    this.size = 40,
    this.borderRadius = 13,
  });

  final Widget child;
  final Icon3DStyle style;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink =
        theme.extension<AppTokens>()?.colors.primaryInk ??
        theme.colorScheme.primary;
    final tile = theme.colorScheme.primaryContainer;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tile,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: ink.withValues(alpha: .12)),
        boxShadow: [
          BoxShadow(
            color: ink.withValues(alpha: .10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
        child: child,
      ),
    );
  }
}

/// A lightly raised surface used for cards and options.
class Raised3D extends StatefulWidget {
  const Raised3D({
    super.key,
    required this.child,
    this.baseColor,
    this.borderRadius = 20,
    this.padding = EdgeInsets.zero,
    this.margin = const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    this.onTap,
    this.depth = 4,
    this.neon,
  });

  final Widget child;
  final Color? baseColor;

  /// هالهٔ رنگی ملایم دور کارت (برای گزینه‌های انتخاب‌شده و کارت اصلی).
  final Color? neon;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double depth;

  @override
  State<Raised3D> createState() => _Raised3DState();
}

class _Raised3DState extends State<Raised3D> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final depth = widget.depth * 0.18;
    final surface = AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 110),
      transform: Matrix4.translationValues(0, _pressed ? depth : 0, 0),
      child: GlassSurface(
        color: widget.baseColor,
        radius: widget.borderRadius,
        padding: widget.padding,
        child: widget.child,
      ),
    );

    final body = widget.onTap == null
        ? surface
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) {
              setState(() => _pressed = false);
              widget.onTap!();
            },
            child: surface,
          );

    return Padding(
      padding: EdgeInsets.only(
        left: widget.margin.horizontal / 2,
        right: widget.margin.horizontal / 2,
        top: widget.margin.vertical / 2,
        bottom: widget.margin.vertical / 2 + depth + 2,
      ),
      child: body,
    );
  }
}

/// ویجت اختصاصی آیکون اشکال دارویی (قرص، کپسول، شربت، آمپول، قطره، اسپری، پماد)
class MedicationForm3DBadge extends StatelessWidget {
  const MedicationForm3DBadge({super.key, required this.form, this.size = 42});

  final MedicationForm form;
  final double size;

  Icon3DStyle get _styleForForm {
    switch (form) {
      case MedicationForm.tablet:
        return Icon3DStyle.teal;
      case MedicationForm.capsule:
        return Icon3DStyle.cyan;
      case MedicationForm.syrup:
        return Icon3DStyle.amber;
      case MedicationForm.injection:
        return Icon3DStyle.coral;
      case MedicationForm.drops:
        return Icon3DStyle.mint;
      case MedicationForm.inhaler:
        return Icon3DStyle.navy;
      case MedicationForm.ointment:
        return Icon3DStyle.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Soft3DIconBox(
      style: _styleForForm,
      size: size,
      borderRadius: size * 0.32,
      child: CustomPaint(
        size: Size.square(size * 0.58),
        painter: _MedicationFormPainter(form: form),
      ),
    );
  }
}

class _MedicationFormPainter extends CustomPainter {
  _MedicationFormPainter({required this.form});
  final MedicationForm form;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillSoft = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..style = PaintingStyle.fill;
    final fillSolid = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    switch (form) {
      case MedicationForm.tablet:
        // قرص گرد با خط شکست وسط و درخشش
        final center = Offset(w * 0.5, h * 0.5);
        final r = w * 0.38;
        canvas.drawCircle(center, r, fillSoft);
        canvas.drawCircle(center, r, stroke);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-0.65);
        canvas.drawLine(Offset(-r * 0.85, 0), Offset(r * 0.85, 0), stroke);
        canvas.restore();
        break;

      case MedicationForm.capsule:
        // کپسول دو رنگ مورب (نیمی توپر سفید، نیمی شفاف)
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.78);
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: w * 0.84,
          height: h * 0.42,
        );
        final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h * 0.21));
        canvas.clipRRect(rrect);
        canvas.drawRect(
          Rect.fromLTWH(-w * 0.42, -h * 0.21, w * 0.42, h * 0.42),
          fillSolid,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, -h * 0.21, w * 0.42, h * 0.42),
          fillSoft,
        );
        canvas.drawRRect(rrect, stroke);
        canvas.restore();
        break;

      case MedicationForm.syrup:
        // شیشه شربت همراه با درب و پیمانه/برچسب
        final cap = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.34, h * 0.12, w * 0.32, h * 0.14),
          Radius.circular(w * 0.05),
        );
        canvas.drawRRect(cap, fillSolid);
        final bottle = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.52, h * 0.60),
          Radius.circular(w * 0.12),
        );
        canvas.drawRRect(bottle, fillSoft);
        canvas.drawRRect(bottle, stroke);
        // خط سطح مایع داخل شیشه
        canvas.drawLine(
          Offset(w * 0.27, h * 0.58),
          Offset(w * 0.73, h * 0.58),
          stroke,
        );
        break;

      case MedicationForm.injection:
        // سرنگ و سوزن تزریقی مورب
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.78);
        // بدنه سرنگ
        final barrel = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(-w * 0.04, 0),
            width: w * 0.52,
            height: h * 0.28,
          ),
          Radius.circular(w * 0.05),
        );
        canvas.drawRRect(barrel, fillSoft);
        canvas.drawRRect(barrel, stroke);
        // سوزن جلو
        canvas.drawLine(Offset(w * 0.22, 0), Offset(w * 0.44, 0), stroke);
        // پیستون عقب
        canvas.drawLine(Offset(-w * 0.30, 0), Offset(-w * 0.42, 0), stroke);
        canvas.drawLine(
          Offset(-w * 0.42, -h * 0.12),
          Offset(-w * 0.42, h * 0.12),
          stroke,
        );
        canvas.restore();
        break;

      case MedicationForm.drops:
        // قطره دارویی (چشمی/خوراکی)
        final drop = Path()
          ..moveTo(w * 0.5, h * 0.14)
          ..cubicTo(w * 0.5, h * 0.14, w * 0.22, h * 0.48, w * 0.22, h * 0.64)
          ..arcToPoint(
            Offset(w * 0.78, h * 0.64),
            radius: Radius.circular(w * 0.28),
            clockwise: false,
          )
          ..cubicTo(w * 0.78, h * 0.48, w * 0.5, h * 0.14, w * 0.5, h * 0.14)
          ..close();
        canvas.drawPath(drop, fillSoft);
        canvas.drawPath(drop, stroke);
        break;

      case MedicationForm.inhaler:
        // اسپری تنفسی (L-shaped MDI)
        final path = Path()
          ..moveTo(w * 0.36, h * 0.16)
          ..lineTo(w * 0.62, h * 0.16)
          ..lineTo(w * 0.62, h * 0.62)
          ..lineTo(w * 0.80, h * 0.62)
          ..lineTo(w * 0.80, h * 0.84)
          ..lineTo(w * 0.36, h * 0.84)
          ..close();
        canvas.drawPath(path, fillSoft);
        canvas.drawPath(path, stroke);
        break;

      case MedicationForm.ointment:
        // تیوپ پماد موضعی
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.78);
        final tube = Path()
          ..moveTo(-w * 0.36, -h * 0.18)
          ..lineTo(w * 0.18, -h * 0.12)
          ..lineTo(w * 0.18, h * 0.12)
          ..lineTo(-w * 0.36, h * 0.18)
          ..close();
        canvas.drawPath(tube, fillSoft);
        canvas.drawPath(tube, stroke);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.18, -h * 0.07, w * 0.14, h * 0.14),
          fillSolid,
        );
        canvas.restore();
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MedicationFormPainter oldDelegate) =>
      oldDelegate.form != form;
}

/// دکمه بالشتی سه‌بعدی (Puffy 3D Button) با انیمیشن فشردن واقعی هنگام لمس
class PuffyButton extends StatefulWidget {
  const PuffyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isSoftMint = false,
    this.isCoral = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isSoftMint;
  final bool isCoral;
  final bool compact;

  @override
  State<PuffyButton> createState() => _PuffyButtonState();
}

class _PuffyButtonState extends State<PuffyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Color> grad;
    final Color fg;
    final Color lipColor;
    final Color shadowColor;

    if (widget.isCoral) {
      grad = [c.coralTop, c.coralBottom];
      fg = Colors.white;
      lipColor = const Color(0xFF8F1E1E);
      shadowColor = c.coral.withValues(alpha: 0.15);
    } else if (widget.isSoftMint) {
      grad = isDark
          ? [const Color(0xFF254A46), const Color(0xFF193633)]
          : [const Color(0xFFF0FBF7), const Color(0xFFD4EFE5)];
      fg = isDark ? const Color(0xFF4AE3C6) : const Color(0xFF095E4F);
      lipColor = isDark ? const Color(0xFF102422) : const Color(0xFFB3DFCF);
      shadowColor = c.primary.withOpacity(0.16);
    } else {
      grad = [c.primaryTop, c.primaryBottom];
      fg = c.onPrimary;
      lipColor = Color.lerp(c.primary, Colors.black, .24)!;
      shadowColor = c.primary.withValues(alpha: 0.16);
    }

    final height = widget.compact ? 44.0 : 50.0;
    final radius = 15.0;

    return GestureDetector(
      onTapDown: widget.onPressed == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onPressed == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onPressed!();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 16,
          vertical: 8,
        ),
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..translate(0.0, _pressed ? 2.0 : 0.0)
          ..scale(_pressed ? 0.98 : 1.0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: grad,
          ),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: Colors.white.withOpacity(isDark ? 0.14 : 0.24),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: lipColor,
              offset: Offset(0, _pressed ? 0.25 : 0.7),
              blurRadius: 0,
            ),
            BoxShadow(
              color: shadowColor,
              offset: Offset(0, _pressed ? 2 : 4),
              blurRadius: _pressed ? 2 : 6,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: widget.compact ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: widget.compact ? 16 : 20, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: MedSmarterTheme.fontFamily,
                  fontSize: widget.compact ? 12.5 : 15,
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

/// دکمه دایره‌ای بالشتی در هدر
class PuffyCircleIconButton extends StatelessWidget {
  const PuffyCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final btn = InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          border: Border.all(color: c.glassBorder),
          boxShadow: [
            BoxShadow(
              color: c.blockShadow,
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: iconColor ?? c.navy),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

/// بلوک لیست تلگرامی با لبه‌های گرد و سایه محیطی نرم
class TelegramSectionBlock extends StatelessWidget {
  const TelegramSectionBlock({
    super.key,
    required this.children,
    this.backgroundColor,
    this.flat = false,
  });

  final List<Widget> children;
  final Color? backgroundColor;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    return GlassSurface(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: flat ? Colors.transparent : backgroundColor,
      radius: flat ? 0 : 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(children.length, (i) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 14,
                  endIndent: 14,
                  color: c.divider,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class TelegramSectionHeader extends StatelessWidget {
  const TelegramSectionHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final icon = switch (title) {
      'مشخصات دارو' => Icons.medication_outlined,
      'شکل دارویی' => Icons.vaccines_outlined,
      'ساعت‌های مصرف' => Icons.schedule_outlined,
      'اعلان یادآوری' => Icons.notifications_none_rounded,
      'اطلاعات عارضه' => Icons.assignment_outlined,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: c.primary, size: 21),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: MedSmarterTheme.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// دستیار هوشمند
class AssistantBubbleIcon extends StatelessWidget {
  const AssistantBubbleIcon({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      AppIcon('assistantChat', size: size, color: color);
}

/// نوار ناوبری پایین ۵تایی با کپسول برجسته
class MsTelegramBottomNav extends StatelessWidget {
  const MsTelegramBottomNav({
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
            _NavTab('خانه', Icons.home_rounded, false),
            _NavTab('بیماران', Icons.people_alt_rounded, false),
            _NavTab('گفت‌وگو', Icons.forum_rounded, false),
            _NavTab('دستیار هوشمند', null, true),
            _NavTab('حساب', Icons.person_rounded, false),
          ]
        : const [
            _NavTab('خانه', Icons.home_rounded, false),
            _NavTab('داروها', Icons.medication_rounded, false),
            _NavTab('یادآوری', Icons.notifications_rounded, false),
            _NavTab('دستیار هوشمند', null, true),
            _NavTab('حساب', Icons.person_rounded, false),
          ];

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider)),
        boxShadow: [
          BoxShadow(
            color: c.blockShadow,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 7),
          child: Row(
            children: List.generate(tabs.length, (i) {
              final tab = tabs[i];
              final active = i == currentIndex;
              final fg = active ? c.primary : c.muted;

              return Expanded(
                flex: tab.isAssistant ? 14 : 10,
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: active ? c.mintSoft : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tab.isAssistant)
                          AssistantBubbleIcon(size: 20, color: fg)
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
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w700,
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

class _NavTab {
  const _NavTab(this.label, this.icon, this.isAssistant);
  final String label;
  final IconData? icon;
  final bool isAssistant;
}

// =============================================================================
// 4. SCREENS: AUTH, ROLE SELECTION, HOME, MEDICATIONS, REMINDERS
// =============================================================================

class WelcomeAndRoleScreen extends StatefulWidget {
  const WelcomeAndRoleScreen({
    super.key,
    this.initialRole = UserRole.patient,
    required this.onEnterApp,
    required this.onCreateProfileTap,
    this.onBrandTap,
  });

  final VoidCallback? onBrandTap;
  final UserRole initialRole;
  final void Function(UserRole role, String phone, String password) onEnterApp;
  final ValueChanged<UserRole> onCreateProfileTap;

  @override
  State<WelcomeAndRoleScreen> createState() => _WelcomeAndRoleScreenState();
}

class _WelcomeAndRoleScreenState extends State<WelcomeAndRoleScreen> {
  late UserRole _role;
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passCtrl.dispose();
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
          title: Row(
            children: [
              const Soft3DIconBox(
                style: Icon3DStyle.teal,
                size: 40,
                borderRadius: 14,
                child: Icon(Icons.medication_rounded, color: Colors.white),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          excludeFromSemantics: true,
                          onTap: widget.onBrandTap,
                          child: DirectionalText(
                            'med smarter',
                            style: Theme.of(context).appBarTheme.titleTextStyle,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'همراه هوشمند مدیریت دارو و تیم درمان',
                      style: t.labelSmall?.copyWith(
                        color: Theme.of(context).appBarTheme.foregroundColor
                            ?.withValues(alpha: 0.83),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TelegramSectionHeader(
                'چطور از med smarter استفاده می‌کنید؟',
              ),
              TelegramSectionBlock(
                children: [
                  _roleTile(
                    UserRole.patient,
                    Icon3DStyle.teal,
                    Icons.person_rounded,
                    c,
                    t,
                  ),
                  _roleTile(
                    UserRole.doctor,
                    Icon3DStyle.cyan,
                    Icons.medical_services_rounded,
                    c,
                    t,
                  ),
                  _roleTile(
                    UserRole.pharmacist,
                    Icon3DStyle.mint,
                    Icons.local_pharmacy_rounded,
                    c,
                    t,
                  ),
                ],
              ),
              TelegramSectionBlock(
                children: [
                  _roleTile(
                    UserRole.caregiver,
                    Icon3DStyle.navy,
                    Icons.groups_rounded,
                    c,
                    t,
                  ),
                ],
              ),
              const TelegramSectionHeader('اطلاعات ورود'),
              TelegramSectionBlock(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 72,
                          child: Text('موبایل', style: t.bodyMedium),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              hintText: '09123456789',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 72,
                          child: Text('رمز عبور', style: t.bodyMedium),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: '••••••••',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                child: PuffyButton(
                  label: 'ورود و ادامه',
                  icon: Icons.check_rounded,
                  onPressed: () => widget.onEnterApp(
                    _role,
                    _phoneCtrl.text.trim(),
                    _passCtrl.text,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: PuffyButton(
                  label: 'ساخت حساب و پروفایل جدید',
                  isSoftMint: true,
                  onPressed: () => widget.onCreateProfileTap(_role),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleTile(
    UserRole role,
    Icon3DStyle style,
    IconData icon,
    MedSmarterColors c,
    TextTheme t,
  ) {
    final selected = _role == role;
    return InkWell(
      onTap: () => setState(() => _role = role),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Soft3DIconBox(
              style: style,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(role.titleFa, style: t.titleMedium),
                  Text(role.subtitleFa, style: t.bodyMedium),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? c.primary : c.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class PatientHomeScreen extends StatelessWidget {
  const PatientHomeScreen({
    super.key,
    required this.patientName,
    required this.todayDateLabel,
    required this.nextDose,
    required this.todayDoses,
    required this.unreadMessagesCount,
    required this.onLogDoseTap,
    required this.onOpenAssistantTap,
    required this.onOpenChatsTap,
    required this.onProfileTap,
    this.onOpenRemindersTap,
  });

  final String patientName;
  final String todayDateLabel;
  final DoseScheduleEntry? nextDose;
  final List<DoseScheduleEntry> todayDoses;
  final int unreadMessagesCount;
  final ValueChanged<DoseScheduleEntry> onLogDoseTap;
  final VoidCallback onOpenAssistantTap;
  final VoidCallback onOpenChatsTap;
  final VoidCallback onProfileTap;
  final VoidCallback? onOpenRemindersTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final loggedCount = todayDoses
        .where((entry) => entry.status != DoseLogStatus.notLogged)
        .length;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          toolbarHeight: 74,
          leadingWidth: 64,
          leading: Center(
            child: IconButton.filledTonal(
              tooltip: 'پروفایل',
              onPressed: onProfileTap,
              icon: const Icon(Icons.person_outline),
            ),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patientName.isEmpty ? 'سلام!' : 'سلام، $patientName',
                style: t.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
              Text(todayDateLabel, style: t.bodySmall),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.forum_outlined),
              tooltip: 'پیام‌های تیم درمان',
              onPressed: onOpenChatsTap,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (nextDose case final dose?)
                _GlassDoseCard(dose: dose, onLog: () => onLogDoseTap(dose)),
              GlassSurface(
                radius: 15,
                color: c.surface,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: TelegramSectionHeader('برنامه مصرف امروز'),
                        ),
                        if (onOpenRemindersTap != null)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 12),
                            child: TextButton.icon(
                              onPressed: onOpenRemindersTap,
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                size: 17,
                              ),
                              label: const Text('یادآوری‌ها'),
                            ),
                          ),
                      ],
                    ),
                    if (todayDoses.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 1, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: MedStateSwap(
                                child: Text(
                                  '$loggedCount از ${todayDoses.length} نوبت ثبت شده',
                                  key: ValueKey(loggedCount),
                                  style: t.bodySmall,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 86,
                              child: TweenAnimationBuilder<double>(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                tween: Tween(
                                  end: loggedCount / todayDoses.length,
                                ),
                                builder: (context, value, _) =>
                                    LinearProgressIndicator(
                                      value: value,
                                      minHeight: 5,
                                      borderRadius: BorderRadius.circular(5),
                                      backgroundColor: c.mintSoft,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Column(
                      children: todayDoses.indexed.map((entry) {
                        final (index, d) = entry;
                        final pending = d.status == DoseLogStatus.notLogged;
                        final marker = pending
                            ? c.primary
                            : d.status == DoseLogStatus.loggedDelayed
                            ? c.amber
                            : c.primary;

                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => onLogDoseTap(d),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 58,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        d.scheduledTime,
                                        textDirection: TextDirection.ltr,
                                        style: t.titleMedium?.copyWith(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Column(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          color: index == 0 ? null : c.divider,
                                        ),
                                      ),
                                      AnimatedContainer(
                                        duration:
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? Duration.zero
                                            : const Duration(milliseconds: 240),
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: pending ? c.mintSoft : marker,
                                        ),
                                        child: Icon(
                                          pending
                                              ? Icons.schedule_rounded
                                              : Icons.check_rounded,
                                          color: pending ? marker : c.onPrimary,
                                          size: 17,
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          color: index == todayDoses.length - 1
                                              ? null
                                              : c.divider,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 6,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              DirectionalText(
                                                d.medicationName,
                                                style: t.titleMedium,
                                              ),
                                              Wrap(
                                                spacing: 8,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    '${d.doseLabel} · ${d.form.labelFa}',
                                                    style: t.bodyMedium,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          _statusPill(
                                            d.status,
                                            d.delayMinutes,
                                            c,
                                          ),
                                        ],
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Raised3D(
                          margin: EdgeInsets.zero,
                          onTap: onOpenAssistantTap,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CareArt(Motif.robot, width: 56),
                              const SizedBox(height: 6),
                              Text(
                                'گفت‌وگو با دستیار هوشمند',
                                style: t.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'عوارض، تداخل‌ها و راهنمای مصرف',
                                style: t.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Raised3D(
                          margin: EdgeInsets.zero,
                          onTap: onOpenChatsTap,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CareArt(Motif.message, width: 56),
                                  if (unreadMessagesCount > 0)
                                    Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        start: 8,
                                      ),
                                      child: Text(
                                        '$unreadMessagesCount',
                                        style: t.titleMedium,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text('پیام‌های تیم درمان', style: t.titleSmall),
                              const SizedBox(height: 4),
                              Text(
                                'گفت‌وگو با پزشک و داروساز',
                                style: t.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: DirectionalText('AI medsmarter')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(DoseLogStatus status, int delay, MedSmarterColors c) {
    final Color fg;
    final String label;
    switch (status) {
      case DoseLogStatus.loggedOnTime:
        fg = c.primary;
        label = 'ثبت‌شده';
        break;
      case DoseLogStatus.loggedDelayed:
        fg = c.amber;
        label = delay > 0 ? 'با تأخیر ($delay د)' : 'با تأخیر ثبت‌شده';
        break;
      case DoseLogStatus.notLogged:
        fg = c.coral;
        label = 'ثبت نشده';
        break;
    }
    return MedStateSwap(
      child: Row(
        key: ValueKey(status),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == DoseLogStatus.loggedOnTime) ...[
            AppIcon('check', size: 13, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: MedSmarterTheme.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _DoseScene extends StatelessWidget {
  const _DoseScene({super.key, required this.width});
  final double width;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 520),
    child: DispensaryArt(width: width * .87),
    builder: (context, t, art) {
      final rise = 1 - Curves.easeOutBack.transform(t);
      return SizedBox.square(
        dimension: width,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: 1 - .16 * rise,
              child: FractionallySizedBox(
                widthFactor: .9,
                heightFactor: .9,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xffd6f5f6),
                  ),
                ),
              ),
            ),
            for (final angle in [-.86, .64, 2.14])
              Transform.rotate(
                angle: angle + rise * .54,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xff91efd8),
                    ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, width * .14 * rise),
              child: Transform.rotate(angle: .16 * rise, child: art),
            ),
          ],
        ),
      );
    },
  );
}

class _GlassDoseCard extends StatelessWidget {
  const _GlassDoseCard({required this.dose, required this.onLog});

  final DoseScheduleEntry dose;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final dark = theme.brightness == Brightness.dark;
    const ink = Colors.white;
    final navy = Color.lerp(
      const Color(0xff09244b),
      colors.primary,
      dark ? .10 : .32,
    )!;
    const mint = Color(0xff91efd8);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [navy, Color.lerp(navy, const Color(0xff147b87), .45)!],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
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
                          'نوبت بعدی دارو',
                          style: text.titleSmall?.copyWith(color: mint),
                        ),
                        Text(
                          dose.scheduledTime,
                          textDirection: TextDirection.ltr,
                          style: text.headlineLarge?.copyWith(
                            fontSize: 42,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        DirectionalText(
                          dose.medicationName,
                          style: text.titleLarge?.copyWith(color: ink),
                        ),
                        Text(
                          dose.doseLabel,
                          style: text.bodyMedium?.copyWith(color: ink),
                        ),
                      ],
                    ),
                  ),
                  _DoseScene(
                    key: ValueKey((dose.scheduledTime, dose.medicationName)),
                    width: MediaQuery.sizeOf(context).width < 360 ? 94 : 128,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: mint,
                  foregroundColor: const Color(0xff072c40),
                  disabledForegroundColor: Colors.white70,
                  disabledBackgroundColor: Colors.white12,
                ),
                onPressed: dose.status == DoseLogStatus.loggedOnTime
                    ? null
                    : onLog,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 21),
                label: Text(
                  dose.status == DoseLogStatus.loggedOnTime
                      ? 'ثبت شد'
                      : 'ثبت مصرف',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MedicationsListScreen extends StatefulWidget {
  const MedicationsListScreen({
    super.key,
    required this.medications,
    this.safety,
    this.onManage,
    required this.onAddMedicationTap,
    required this.onSelectMedication,
  });

  final Widget? safety;
  final void Function(MedicationItem, int)? onManage;
  final List<MedicationItem> medications;
  final VoidCallback onAddMedicationTap;
  final ValueChanged<MedicationItem> onSelectMedication;

  @override
  State<MedicationsListScreen> createState() => _MedicationsListScreenState();
}

enum _MedicationFilter {
  all('همه'),
  scheduled('برنامه‌دار'),
  unscheduled('بدون برنامه');

  const _MedicationFilter(this.label);
  final String label;
}

class _MedicationsListScreenState extends State<MedicationsListScreen> {
  _MedicationFilter _filter = _MedicationFilter.all;

  @override
  Widget build(BuildContext context) {
    final medications = widget.medications;
    final visible = medications.where(
      (medicine) => switch (_filter) {
        _MedicationFilter.all => true,
        _MedicationFilter.scheduled => medicine.times.isNotEmpty,
        _MedicationFilter.unscheduled => medicine.times.isEmpty,
      },
    );
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.safety != null) widget.safety!,
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Color.lerp(c.surface, c.primary, .12),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('داروهای من', style: t.headlineSmall),
                            Text(
                              '${medications.length} داروی فعال در برنامه',
                              style: t.bodyMedium,
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              label: const Text('افزودن داروی جدید'),
                              icon: const Icon(Icons.add_rounded, size: 19),
                              onPressed: widget.onAddMedicationTap,
                            ),
                          ],
                        ),
                      ),
                      MedicineCase(
                        width: MediaQuery.sizeOf(context).width < 360
                            ? 72
                            : 110,
                      ),
                    ],
                  ),
                ),
                const TelegramSectionHeader('فهرست داروهای شما'),
                if (medications.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final filter in _MedicationFilter.values)
                          ChoiceChip(
                            label: Text(filter.label),
                            showCheckmark: false,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            selectedColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            backgroundColor: c.surface,
                            side: BorderSide.none,
                            labelStyle: t.titleSmall?.copyWith(
                              color: _filter == filter
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : c.muted,
                            ),
                            selected: _filter == filter,
                            onSelected: (_) => setState(() => _filter = filter),
                          ),
                      ],
                    ),
                  ),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      medications.isEmpty
                          ? 'هنوز دارویی ثبت نشده است.'
                          : 'دارویی در این دسته نیست.',
                      style: t.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  TelegramSectionBlock(
                    flat: false,
                    children: visible.map((m) {
                      return InkWell(
                        onTap: () => widget.onSelectMedication(m),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: c.mintSoft,
                                child: MedicationForm3DBadge(
                                  form: m.form,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    DirectionalText(
                                      m.name,
                                      style: t.titleLarge,
                                    ),
                                    Text(
                                      m.subtitleSummary,
                                      style: t.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.onManage != null)
                                PopupMenuButton<int>(
                                  tooltip: 'گزینه‌های دارو',
                                  icon: const Icon(Icons.more_vert_rounded),
                                  onSelected: (i) => widget.onManage!(m, i),
                                  itemBuilder: (ctx) => [
                                    for (final entry in [
                                      (Icons.edit_outlined, 'ویرایش نام و دوز'),
                                      (Icons.schedule_rounded, 'برنامه مصرف'),
                                      (Icons.stop_circle_outlined, 'قطع مصرف'),
                                    ].indexed)
                                      PopupMenuItem(
                                        value: entry.$1,
                                        child: Row(
                                          children: [
                                            Icon(
                                              entry.$2.$1,
                                              color: entry.$1 == 2
                                                  ? Theme.of(ctx)
                                                        .colorScheme
                                                        .error
                                                  : c.primary,
                                            ),
                                            const SizedBox(width: 12),
                                            Flexible(child: Text(entry.$2.$2)),
                                          ],
                                        ),
                                      ),
                                  ],
                                )
                              else
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      m.reminderEnabled
                                          ? Icons.notifications_active_outlined
                                          : Icons.notifications_off_outlined,
                                      size: 18,
                                      color: m.reminderEnabled
                                          ? c.primary
                                          : c.muted,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      m.reminderEnabled ? 'فعال' : 'خاموش',
                                      style: t.labelSmall?.copyWith(
                                        color: c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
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
  late MedicationForm _form;
  late String _dose;
  late String _repeat;
  late List<String> _times;
  late bool _reminder;

  @override
  void initState() {
    super.initState();
    final m = widget.initialMedication;
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _form = m?.form ?? MedicationForm.tablet;
    _dose = m?.doseAmount ?? _form.defaultDose;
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
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          toolbarHeight: 72,
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: 12),
              child: CareArt(Motif.medicine, width: 70),
            ),
          ],
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: PuffyCircleIconButton(
              icon: Icons.arrow_forward_rounded,
              onTap: widget.onBackTap,
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEdit ? 'جزئیات دوز و یادآوری' : 'افزودن دارو',
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
              Text(
                _form.labelFa,
                style: t.labelSmall?.copyWith(
                  color: Theme.of(context).appBarTheme.foregroundColor
                      ?.withValues(alpha: 0.83),
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TelegramSectionHeader('مشخصات دارو'),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 370),
                  child: TelegramSectionBlock(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FieldFrame(
                              label: 'نام دارو',
                              child: TextField(
                                controller: _nameCtrl,
                                decoration: InputDecoration(
                                  hintText: 'نام روی بسته را بنویسید',
                                  prefixIcon: Icon(
                                    Icons.medication_outlined,
                                    size: 22,
                                    color: c.primary,
                                  ),

                                  filled: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 75,
                              child: Text('مقدار', style: t.bodyMedium),
                            ),
                            Text(_dose, style: t.titleMedium),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 75,
                              child: Text('تکرار', style: t.bodyMedium),
                            ),
                            Text(_repeat, style: t.titleMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const TelegramSectionHeader('شکل دارویی'),
              SizedBox(
                height: 84,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  itemCount: MedicationForm.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final f = MedicationForm.values[idx];
                    final sel = _form == f;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() {
                        _form = f;
                        _dose = f.defaultDose;
                      }),
                      child: Container(
                        width: 76,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? c.mintSoft : c.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel ? c.primary : c.glassBorder,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            MedicationForm3DBadge(form: f, size: 34),
                            const SizedBox(height: 5),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                f.labelFa,
                                style: TextStyle(
                                  fontFamily: MedSmarterTheme.fontFamily,
                                  fontSize: 12,
                                  fontWeight: sel
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: sel ? c.primary : c.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const TelegramSectionHeader('ساعت‌های مصرف'),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 370),
                  child: TelegramSectionBlock(
                    children: [
                      ...List.generate(_times.length, (i) {
                        return InkWell(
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Soft3DIconBox(
                                  style: Icon3DStyle.cyan,
                                  size: 25,
                                  borderRadius: 9,
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'ساعت ${_times[i]}',
                                    style: t.titleMedium,
                                  ),
                                ),
                                Text(
                                  'تغییر',
                                  style: TextStyle(
                                    color: c.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      InkWell(
                        onTap: () => setState(() => _times.add('20:00')),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Text(
                            '+ افزودن نوبت جدید',
                            style: TextStyle(
                              fontFamily: MedSmarterTheme.fontFamily,
                              color: c.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const TelegramSectionHeader('اعلان یادآوری'),
              TelegramSectionBlock(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Soft3DIconBox(
                          style: Icon3DStyle.amber,
                          child: Icon(
                            Icons.notifications_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('یادآوری هوشمند', style: t.titleMedium),
                              Text(
                                'هشدار در زمان مقرر مصرف',
                                style: t.bodyMedium,
                              ),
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
                ],
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                child: PuffyButton(
                  label: 'ذخیره تغییرات',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    final name = _nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    widget.onSaveMedication(
                      MedicationItem(
                        id:
                            widget.initialMedication?.id ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        name: name,
                        form: _form,
                        doseAmount: _dose,
                        times: _times,
                        repeatRule: _repeat,
                        reminderEnabled: _reminder,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.dateLabel,
    required this.entries,
    required this.onLogDoseTap,
  });

  final String dateLabel;
  final List<DoseScheduleEntry> entries;
  final ValueChanged<DoseScheduleEntry> onLogDoseTap;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    final filtered = widget.entries.where((e) {
      if (_tab == 1) return e.status == DoseLogStatus.loggedOnTime;
      if (_tab == 2) return e.status == DoseLogStatus.loggedDelayed;
      if (_tab == 3) return e.status == DoseLogStatus.notLogged;
      return true;
    }).toList();

    final cOn = widget.entries
        .where((e) => e.status == DoseLogStatus.loggedOnTime)
        .length;
    final cDel = widget.entries
        .where((e) => e.status == DoseLogStatus.loggedDelayed)
        .length;
    final cUnl = widget.entries
        .where((e) => e.status == DoseLogStatus.notLogged)
        .length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          toolbarHeight: 72,
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: 12),
              child: CareArt(Motif.planner, width: 70),
            ),
          ],
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'یادآوری‌ها',
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
              Text(
                '${widget.dateLabel} • ${widget.entries.length} نوبت',
                style: t.labelSmall?.copyWith(
                  color: Theme.of(context).appBarTheme.foregroundColor
                      ?.withValues(alpha: 0.83),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              color: c.surface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _folderChip('همه (${widget.entries.length})', 0, c),
                    const SizedBox(width: 6),
                    _folderChip('ثبت‌شده ($cOn)', 1, c),
                    const SizedBox(width: 6),
                    _folderChip('با تأخیر ($cDel)', 2, c),
                    const SizedBox(width: 6),
                    _folderChip('ثبت نشده ($cUnl)', 3, c),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 12, bottom: 22),
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 40,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 40,
                              color: c.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'نوبتی برای نمایش وجود ندارد',
                              style: t.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : TelegramSectionBlock(
                        children: filtered.map((d) {
                          final statusLabel =
                              d.status == DoseLogStatus.loggedOnTime
                              ? '✓ ثبت‌شده'
                              : (d.status == DoseLogStatus.loggedDelayed
                                    ? 'با تأخیر ثبت‌شده (${d.delayMinutes} دقیقه)'
                                    : 'مصرف ثبت نشده');
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 20,
                            ),
                            child: Row(
                              children: [
                                MedicationForm3DBadge(form: d.form, size: 40),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DirectionalText(
                                        d.medicationName,
                                        style: t.titleMedium,
                                      ),
                                      Text(
                                        'ساعت ${d.scheduledTime}',
                                        style: t.titleMedium?.copyWith(
                                          color: c.primary,
                                        ),
                                      ),
                                      Text(statusLabel, style: t.bodyMedium),
                                    ],
                                  ),
                                ),
                                if (d.status != DoseLogStatus.loggedOnTime)
                                  PuffyButton(
                                    label: 'ثبت مصرف',
                                    compact: true,
                                    onPressed: () => widget.onLogDoseTap(d),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _folderChip(String label, int index, MedSmarterColors c) {
    final active = _tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: active ? c.mintSoft : c.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: MedSmarterTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? c.primary : c.muted,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 5. SMART ASSISTANT & CARE-TEAM HUMAN CHAT SCREENS
// =============================================================================

class SmartAssistantScreen extends StatefulWidget {
  const SmartAssistantScreen({
    super.key,
    required this.connectionState,
    required this.messages,
    required this.onSendPrompt,
    required this.onRetryConnection,
    this.onOpenHistory,
  });

  final AssistantConnectionState connectionState;
  final List<AssistantMessage> messages;
  final ValueChanged<String> onSendPrompt;
  final VoidCallback onRetryConnection;
  final VoidCallback? onOpenHistory;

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
    if (text.isEmpty) return;
    _ctrl.clear();
    widget.onSendPrompt(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final isConnected =
        widget.connectionState == AssistantConnectionState.connected;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          actions: [
            if (widget.onOpenHistory != null)
              IconButton(
                tooltip: 'سابقهٔ پرسش‌ها',
                onPressed: widget.onOpenHistory,
                icon: const Icon(Icons.history_rounded),
              ),
          ],
          title: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.mintSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: AppIcon('assistantChat', size: 31, color: c.primary),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'دستیار هوشمند',
                            style: Theme.of(context).appBarTheme.titleTextStyle,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      widget.connectionState ==
                              AssistantConnectionState.disconnected
                          ? '● قطع اتصال'
                          : (isConnected
                                ? '● متصل به سرویس آنلاین'
                                : '● در حال بررسی اتصال...'),
                      style: t.labelSmall?.copyWith(
                        color:
                            widget.connectionState ==
                                AssistantConnectionState.disconnected
                            ? c.coral
                            : c.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: widget.connectionState == AssistantConnectionState.disconnected
            ? Center(
                child: SingleChildScrollView(
                  child: GlassSurface(
                    margin: const EdgeInsets.all(22),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CareArt(Motif.robot, width: 154),
                        const SizedBox(height: 12),
                        Text('دستیار متصل نیست', style: t.titleLarge),
                        const SizedBox(height: 6),
                        Text(
                          'اتصال به دستیار برقرار نشد. اینترنت را بررسی کنید و دوباره تلاش کنید.',
                          style: t.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        PuffyButton(
                          label: 'تلاش مجدد',
                          compact: true,
                          onPressed: widget.onRetryConnection,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                      children: [
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.92,
                            ),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(18),
                                topRight: Radius.circular(18),
                                bottomRight: Radius.circular(18),
                                bottomLeft: Radius.circular(5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.messages.isEmpty) ...[
                                  const Center(
                                    child: CareArt(Motif.robot, width: 152),
                                  ),
                                  const SizedBox(height: 10),
                                  Center(
                                    child: Text(
                                      'دستیار هوشمند',
                                      style: t.titleLarge,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ] else
                                  Row(
                                    children: [
                                      const CareArt(Motif.robot, width: 88),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'دستیار هوشمند',
                                          style: t.titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  'دربارهٔ روش مصرف، عوارض یا تداخل داروها چه سؤالی دارید؟',
                                  style: t.bodyLarge?.copyWith(height: 1.6),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children:
                                      [
                                            'این دارو چه عوارضی دارد؟',
                                            'با چه داروهایی تداخل دارد؟',
                                          ]
                                          .map(
                                            (q) => InkWell(
                                              onTap: () =>
                                                  widget.onSendPrompt(q),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 13,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: c.mintSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.forum_outlined,
                                                      size: 18,
                                                      color: c.primary,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Expanded(
                                                      child: Text(
                                                        q,
                                                        style: t.titleSmall
                                                            ?.copyWith(
                                                              color: c.primary,
                                                            ),
                                                      ),
                                                    ),
                                                    Icon(
                                                      Icons
                                                          .chevron_left_rounded,
                                                      size: 20,
                                                      color: c.primary,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...widget.messages.map((m) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Align(
                              alignment: m.isUser
                                  ? AlignmentDirectional.centerStart
                                  : AlignmentDirectional.centerEnd,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.84,
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  13,
                                  10,
                                  13,
                                  7,
                                ),
                                decoration: BoxDecoration(
                                  color: m.isUser ? c.mintSoft : c.surface,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!m.isUser)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 3,
                                        ),
                                        child: Text(
                                          'دستیار هوشمند',
                                          style: t.labelSmall?.copyWith(
                                            color: c.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    DirectionalText(m.text, style: t.bodyLarge),
                                    if (m.sourceTitle != null) ...[
                                      const SizedBox(height: 7),
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: c.mintSoft,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: BorderDirectional(
                                            start: BorderSide(
                                              color: c.primary,
                                              width: 3.5,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'منبع پاسخ: ${m.sourceTitle!}',
                                              style: t.labelSmall?.copyWith(
                                                color: c.navy,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (m.disclaimerText != null)
                                              Text(
                                                m.disclaimerText!,
                                                style: t.labelSmall,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 3),
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: Text(m.time, style: t.labelSmall),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Container(
                    color: c.surface,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Row(
                          textDirection: TextDirection.ltr,
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: c.bgList,
                                  border: Border.all(color: c.divider),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: TextField(
                                  controller: _ctrl,
                                  onSubmitted: (_) => _send(),
                                  decoration: const InputDecoration(
                                    hintText: 'سؤال خود را بنویسید',
                                    filled: false,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(21),
                              onTap: _send,
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: c.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.send_rounded,
                                  color: c.onPrimary,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
    required this.onBackTap,
  });

  final List<CareThreadSummary> threads;
  final ValueChanged<CareThreadSummary> onSelectThread;
  final VoidCallback onBackTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: PuffyCircleIconButton(
              icon: Icons.arrow_forward_rounded,
              onTap: onBackTap,
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'گفت‌وگوی تیم درمان',
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
              Text(
                'ارتباط مستقیم انسانی (مجزا از دستیار)',
                style: t.labelSmall?.copyWith(
                  color: Theme.of(context).appBarTheme.foregroundColor
                      ?.withValues(alpha: 0.83),
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 10, bottom: 22),
          child: TelegramSectionBlock(
            children: threads.map((th) {
              return InkWell(
                onTap: () => onSelectThread(th),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Soft3DIconBox(
                        style:
                            th.channelType ==
                                CareChatChannelType.authorizedPharmaCompany
                            ? Icon3DStyle.navy
                            : (th.channelType ==
                                      CareChatChannelType.patientWithPharmacist
                                  ? Icon3DStyle.cyan
                                  : Icon3DStyle.teal),
                        size: 46,
                        borderRadius: 16,
                        child: Text(
                          th.title.characters.first,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(th.title, style: t.titleMedium),
                                Text(th.time, style: t.labelSmall),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    th.lastMessage,
                                    style: t.bodyMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (th.unreadCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [c.coralTop, c.coralBottom],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${th.unreadCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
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
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: PuffyCircleIconButton(
              icon: Icons.arrow_forward_rounded,
              onTap: widget.onBackTap,
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.thread.title,
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
              Text(
                widget.thread.roleSubtitle,
                style: t.labelSmall?.copyWith(
                  color: Theme.of(context).appBarTheme.foregroundColor
                      ?.withValues(alpha: 0.83),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: widget.messages.length,
                itemBuilder: (context, i) {
                  final m = widget.messages[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Align(
                      alignment: m.isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.8,
                        ),
                        padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
                        decoration: BoxDecoration(
                          gradient: m.isMine
                              ? LinearGradient(
                                  colors: [c.mintBubbleTop, c.mintBubbleBottom],
                                )
                              : null,
                          color: m.isMine ? null : c.surface,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!m.isMine)
                              Text(
                                m.senderLabel,
                                style: t.labelSmall?.copyWith(
                                  color: c.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            DirectionalText(m.text, style: t.bodyLarge),
                            const SizedBox(height: 3),
                            Text(
                              m.isMine
                                  ? '${m.time} • ${m.deliveryStatus.labelFa}'
                                  : m.time,
                              style: t.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              color: c.surface,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: c.bgList,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'پیام بنویسید',
                          border: InputBorder.none,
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
                        gradient: LinearGradient(
                          colors: [c.primaryTop, c.primaryBottom],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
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
// 6. PROVIDER DASHBOARDS & ACCOUNT / SAFETY SCREENS
// =============================================================================

class ProviderPatientsListScreen extends StatelessWidget {
  const ProviderPatientsListScreen({
    super.key,
    required this.isDoctor,
    required this.isProfessionalVerified,
    required this.patients,
    required this.onSelectPatient,
    required this.onOpenChatsTap,
  });

  final bool isDoctor;
  final bool isProfessionalVerified;
  final List<ManagedPatientSummary> patients;
  final ValueChanged<ManagedPatientSummary> onSelectPatient;
  final VoidCallback onOpenChatsTap;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;
    final consented = patients.where((p) => p.hasPatientConsent).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDoctor ? 'پنل پزشک' : 'پنل داروساز',
                      style: Theme.of(context).appBarTheme.titleTextStyle,
                    ),
                    Text(
                      'پایش بیماران دارای رضایت فعال',
                      style: t.labelSmall?.copyWith(
                        color: Theme.of(context).appBarTheme.foregroundColor
                            ?.withValues(alpha: 0.83),
                      ),
                    ),
                  ],
                ),
              ),
              PuffyCircleIconButton(
                icon: Icons.mail_outline_rounded,
                onTap: onOpenChatsTap,
              ),
            ],
          ),
        ),
        body: !isProfessionalVerified
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'پایش بیماران تنها پس از تأیید هویت حرفه‌ای و اجازه بیمار فعال می‌شود.',
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.only(top: 12, bottom: 22),
                child: TelegramSectionBlock(
                  children: consented.map((p) {
                    return InkWell(
                      onTap: () => onSelectPatient(p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Soft3DIconBox(
                              style: p.isCriticalFollowUp
                                  ? Icon3DStyle.coral
                                  : Icon3DStyle.teal,
                              size: 44,
                              borderRadius: 15,
                              child: const Text(
                                'ب',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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
                                      Text(p.displayName, style: t.titleMedium),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.isCriticalFollowUp
                                              ? c.coralSoft
                                              : (p.needsRefill
                                                    ? c.amberSoft
                                                    : c.mintSoft),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          p.statusBadge,
                                          style: TextStyle(
                                            fontFamily:
                                                MedSmarterTheme.fontFamily,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: p.isCriticalFollowUp
                                                ? c.coral
                                                : (p.needsRefill
                                                      ? c.amber
                                                      : c.primary),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(p.subtitle, style: t.bodyMedium),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
      ),
    );
  }
}

class AccountAndSettingsScreen extends StatelessWidget {
  const AccountAndSettingsScreen({
    super.key,
    required this.grants,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    required this.onToggleAccess,
    required this.onOpenChatsTap,
    required this.onOpenAdverseReportTap,
    this.onOpenConnectionTap,
    this.onOpenOwnerPanel,
    this.onOpenSupportTap,
    this.onBrandTap,
    this.onOpenPatientConsent,
  });

  final List<CareTeamAccessGrant> grants;
  final bool isDarkMode;
  final ValueChanged<bool> onToggleDarkMode;
  final void Function(String providerId, bool granted) onToggleAccess;
  final VoidCallback onOpenChatsTap;
  final VoidCallback onOpenAdverseReportTap;
  final VoidCallback? onOpenConnectionTap;
  final VoidCallback? onOpenOwnerPanel;
  final VoidCallback? onOpenSupportTap;
  final VoidCallback? onBrandTap;
  final VoidCallback? onOpenPatientConsent;

  @override
  Widget build(BuildContext context) {
    final c = context.msColors;
    final t = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Soft3DIconBox(
                style: Icon3DStyle.teal,
                size: 40,
                borderRadius: 14,
                child: Text(
                  'M',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      children: [
                        GestureDetector(
                          excludeFromSemantics: true,
                          onTap: onBrandTap,
                          child: DirectionalText(
                            'med smarter',
                            style: Theme.of(context).appBarTheme.titleTextStyle,
                          ),
                        ),
                        Text(
                          ' • حساب من',
                          style: Theme.of(context).appBarTheme.titleTextStyle,
                        ),
                      ],
                    ),
                    Text(
                      'پرونده سلامت، ایمنی دارو و دسترسی تیم درمان',
                      style: t.labelSmall?.copyWith(
                        color: Theme.of(context).appBarTheme.foregroundColor
                            ?.withValues(alpha: 0.83),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TelegramSectionHeader('پرونده و ارتباطات'),
              TelegramSectionBlock(
                children: [
                  _navRow(
                    Icon3DStyle.cyan,
                    Icons.mail_outline_rounded,
                    'پیام‌های تیم درمان',
                    'گفت‌وگو با پزشک، داروساز و کانال مجاز دارویی',
                    onOpenChatsTap,
                    c,
                    t,
                  ),
                  _navRow(
                    Icon3DStyle.coral,
                    Icons.verified_user_rounded,
                    'ایمنی دارو و گزارش عارضه',
                    'تداخل‌های دارویی و ثبت عارضه احتمالی',
                    onOpenAdverseReportTap,
                    c,
                    t,
                  ),
                  if (onOpenConnectionTap
                      case final VoidCallback openConnection)
                    _navRow(
                      Icon3DStyle.mint,
                      Icons.hub_rounded,
                      'اتصال سرور و منبع دستیار',
                      'آدرس API و منبع آموزشی روی سرور خودِ شما',
                      openConnection,
                      c,
                      t,
                    ),
                  if (onOpenSupportTap case final VoidCallback openSupport)
                    _navRow(
                      Icon3DStyle.cyan,
                      Icons.support_agent_rounded,
                      'تماس با پشتیبانی',
                      'پیشنهاد، انتقاد و گزارش مشکل',
                      openSupport,
                      c,
                      t,
                    ),
                  if (onOpenOwnerPanel case final VoidCallback openOwner)
                    _navRow(
                      Icon3DStyle.navy,
                      Icons.admin_panel_settings_rounded,
                      'پنل آزمایشی مدیر',
                      'تنظیمات محلی همین دستگاه',
                      openOwner,
                      c,
                      t,
                    ),
                ],
              ),
              const TelegramSectionHeader('مجوز دسترسی تیم درمان'),
              if (onOpenPatientConsent case final VoidCallback openConsent)
                TelegramSectionBlock(
                  children: [
                    _navRow(
                      Icon3DStyle.mint,
                      Icons.lock_person_outlined,
                      'مدیریت دسترسی به پرونده',
                      'بررسی و لغو دسترسی افراد',
                      openConsent,
                      c,
                      t,
                    ),
                  ],
                ),
              TelegramSectionBlock(
                children: grants.map((g) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Soft3DIconBox(
                          style: g.roleTitle.contains('داروساز')
                              ? Icon3DStyle.mint
                              : Icon3DStyle.teal,
                          child: Icon(
                            g.roleTitle.contains('داروساز')
                                ? Icons.local_pharmacy_rounded
                                : Icons.person_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'دسترسی ${g.roleTitle} به پرونده',
                                style: t.titleMedium,
                              ),
                              Text(
                                g.isGranted
                                    ? 'فعال — ${g.scopeDescription}'
                                    : 'لغو شده',
                                style: t.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: g.isGranted,
                          activeColor: c.primary,
                          onChanged: (v) => onToggleAccess(g.providerId, v),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const TelegramSectionHeader('ظاهر برنامه'),
              TelegramSectionBlock(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Soft3DIconBox(
                          style: Icon3DStyle.navy,
                          child: Icon(
                            Icons.dark_mode_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('حالت شب (Dark Mode)', style: t.titleMedium),
                              Text(
                                'تغییر پوسته روشن و تاریک',
                                style: t.bodyMedium,
                              ),
                            ],
                          ),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _navRow(
    Icon3DStyle style,
    IconData icon,
    String title,
    String sub,
    VoidCallback onTap,
    MedSmarterColors c,
    TextTheme t,
  ) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Soft3DIconBox(
              style: style,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleMedium),
                  Text(sub, style: t.bodyMedium),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded, color: c.muted),
          ],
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
    _medId =
        widget.reportState.medicationId ??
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
      child: MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          toolbarHeight: 72,
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: 12),
              child: CareArt(Motif.report, width: 70),
            ),
          ],
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: PuffyCircleIconButton(
              icon: Icons.arrow_forward_rounded,
              onTap: widget.onBackTap,
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'گزارش عارضه دارویی',
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
              Text(
                'نام دارو و شرح عارضه را بنویسید',
                style: t.labelSmall?.copyWith(
                  color: Theme.of(context).appBarTheme.foregroundColor
                      ?.withValues(alpha: 0.83),
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TelegramSectionHeader('اطلاعات عارضه'),
              TelegramSectionBlock(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 65,
                          child: Text('دارو', style: t.bodyMedium),
                        ),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value:
                                  widget.medications.any((m) => m.id == _medId)
                                  ? _medId
                                  : null,
                              isExpanded: true,
                              items: widget.medications
                                  .map(
                                    (m) => DropdownMenuItem(
                                      value: m.id,
                                      child: Row(
                                        children: [
                                          MedicationForm3DBadge(
                                            form: m.form,
                                            size: 28,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: DirectionalText(m.name),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => setState(() => _medId = v),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: FieldFrame(
                            label: 'شرح عارضه',
                            child: TextField(
                              controller: _descCtrl,
                              maxLines: 4,
                              style: t.bodyLarge?.copyWith(height: 1.7),
                              decoration: const InputDecoration(
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),

                                hintText:
                                    'چه علائمی داشتید و از چه زمانی شروع شدند؟',
                                hintMaxLines: 2,
                                alignLabelWithHint: true,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (st != AdverseEventSubmissionState.idle)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Text(
                    st == AdverseEventSubmissionState.draftSaved
                        ? '✏️ پیش‌نویس ذخیره شد (هنوز ارسال نشده است).'
                        : (st == AdverseEventSubmissionState.submitted
                              ? 'گزارش در حساب شخصی ذخیره شد.'
                              : st == AdverseEventSubmissionState.submitting
                              ? 'در حال ذخیره…'
                              : (widget.reportState.errorMessage ??
                                    'گزارش ارسال نشد. دوباره تلاش کنید.')),
                    style: TextStyle(
                      fontFamily: MedSmarterTheme.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: st == AdverseEventSubmissionState.error
                          ? c.coral
                          : c.primary,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: PuffyButton(
                        label: 'پیش‌نویس',
                        isSoftMint: true,
                        onPressed: () =>
                            widget.onSaveDraft(_medId, _descCtrl.text.trim()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: PuffyButton(
                        label: st == AdverseEventSubmissionState.submitting
                            ? 'در حال ذخیره…'
                            : 'ذخیره در حساب',
                        onPressed: () => widget.onSubmitReport(
                          _medId,
                          _descCtrl.text.trim(),
                        ),
                      ),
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
}

// =============================================================================
// 7. OPTIONAL PREVIEW RUNNER (پیش‌نمایش اختیاری با نمونه‌های قرص، کپسول، شربت و آمپول)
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
  bool _loggedIn = false;
  UserRole _role = UserRole.patient;
  int _tab = 0;

  AssistantConnectionState _astConn = AssistantConnectionState.connected;
  final List<AssistantMessage> _astMsgs = [
    const AssistantMessage(
      id: 'a1',
      isUser: true,
      text: 'آیا این دارو باعث خواب‌آلودگی می‌شود؟',
      time: '۱۰:۱۸',
    ),
    const AssistantMessage(
      id: 'a2',
      isUser: false,
      text: 'بله، در برخی افراد ممکن است این دارو باعث خواب‌آلودگی شود. تا زمانی که واکنش بدن خود را نمی‌دانید از رانندگی و کارهای حساس خودداری کنید.',
      time: '۱۰:۲۱',
      sourceTitle: 'راهنمای معتبر دارو (خلاصه اطلاعات دارو)',
      disclaimerText: 'اطلاع‌رسانی عمومی؛ جایگزین توصیه درمانی نیست.',
    ),
  ];

  final List<MedicationItem> _meds = [
    const MedicationItem(
      id: 'm1',
      name: 'داروی نمونه ۵۰۰ میلی‌گرم',
      form: MedicationForm.tablet,
      doseAmount: '۱ قرص',
      times: ['08:00', '14:00', '20:00'],
      repeatRule: 'روزانه',
      reminderEnabled: true,
    ),
    const MedicationItem(
      id: 'm2',
      name: 'کپسول ویتامین نمونه',
      form: MedicationForm.capsule,
      doseAmount: '۱ کپسول',
      times: ['09:00'],
      repeatRule: 'روزانه',
      reminderEnabled: true,
    ),
    const MedicationItem(
      id: 'm3',
      name: 'شربت خوراکی نمونه',
      form: MedicationForm.syrup,
      doseAmount: '۵ میلی‌لیتر',
      times: ['12:00'],
      repeatRule: 'روزانه',
      reminderEnabled: true,
    ),
    const MedicationItem(
      id: 'm4',
      name: 'آمپول تزریقی نمونه',
      form: MedicationForm.injection,
      doseAmount: '۱ ویال',
      times: ['18:00'],
      repeatRule: 'هفتگی',
      reminderEnabled: false,
    ),
  ];

  List<DoseScheduleEntry> _doses = [
    const DoseScheduleEntry(
      id: 'd1',
      medicationId: 'm1',
      medicationName: 'داروی نمونه ۵۰۰ میلی‌گرم',
      form: MedicationForm.tablet,
      doseLabel: '۱ قرص',
      scheduledTime: '08:00',
      status: DoseLogStatus.loggedOnTime,
    ),
    const DoseScheduleEntry(
      id: 'd2',
      medicationId: 'm3',
      medicationName: 'شربت خوراکی نمونه',
      form: MedicationForm.syrup,
      doseLabel: '۵ میلی‌لیتر',
      scheduledTime: '14:00',
      status: DoseLogStatus.loggedDelayed,
      delayMinutes: 30,
      isNextUp: true,
    ),
    const DoseScheduleEntry(
      id: 'd3',
      medicationId: 'm4',
      medicationName: 'آمپول تزریقی نمونه',
      form: MedicationForm.injection,
      doseLabel: '۱ ویال',
      scheduledTime: '20:00',
      status: DoseLogStatus.notLogged,
    ),
  ];

  AdverseEventReportInput _adverse = const AdverseEventReportInput(
    medicationId: 'm1',
    description: '',
    state: AdverseEventSubmissionState.idle,
  );

  List<CareTeamAccessGrant> _grants = const [
    CareTeamAccessGrant(
      providerId: 'doc',
      roleTitle: 'پزشک',
      providerName: 'پزشک معالج',
      scopeDescription: 'مشاهده سوابق و داروها',
      isGranted: true,
      isProfessionalVerified: true,
    ),
    CareTeamAccessGrant(
      providerId: 'pharma',
      roleTitle: 'داروساز',
      providerName: 'داروساز مشاور',
      scopeDescription: 'بررسی تداخل و تمدید',
      isGranted: true,
      isProfessionalVerified: true,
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
      home: !_loggedIn
          ? WelcomeAndRoleScreen(
              initialRole: _role,
              onEnterApp: (r, _, __) => setState(() {
                _role = r;
                _tab = 0;
                _loggedIn = true;
              }),
              onCreateProfileTap: (r) => setState(() {
                _role = r;
                _loggedIn = true;
              }),
            )
          : _buildShell(),
    );
  }

  Widget _buildShell() {
    final isProv = _role == UserRole.doctor || _role == UserRole.pharmacist;

    Widget body;
    if (_tab == 3) {
      body = SmartAssistantScreen(
        connectionState: _astConn,
        messages: _astMsgs,
        onSendPrompt: (q) => setState(
          () => _astMsgs.add(
            AssistantMessage(id: 'u', isUser: true, text: q, time: 'اکنون'),
          ),
        ),
        onRetryConnection: () => setState(
          () => _astConn = _astConn == AssistantConnectionState.connected
              ? AssistantConnectionState.disconnected
              : AssistantConnectionState.connected,
        ),
      );
    } else if (_tab == 4) {
      body = AccountAndSettingsScreen(
        grants: _grants,
        isDarkMode: _darkMode,
        onToggleDarkMode: (v) => setState(() => _darkMode = v),
        onToggleAccess: (id, v) => setState(() {
          _grants = _grants
              .map(
                (g) => g.providerId == id
                    ? CareTeamAccessGrant(
                        providerId: g.providerId,
                        roleTitle: g.roleTitle,
                        providerName: g.providerName,
                        scopeDescription: g.scopeDescription,
                        isGranted: v,
                        isProfessionalVerified: g.isProfessionalVerified,
                      )
                    : g,
              )
              .toList();
        }),
        onOpenChatsTap: _openChats,
        onOpenAdverseReportTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdverseEventReportScreen(
              medications: _meds,
              reportState: _adverse,
              onBackTap: () => Navigator.pop(context),
              onSaveDraft: (id, desc) => setState(
                () => _adverse = AdverseEventReportInput(
                  medicationId: id,
                  description: desc,
                  state: AdverseEventSubmissionState.draftSaved,
                ),
              ),
              onSubmitReport: (id, desc) => setState(
                () => _adverse = AdverseEventReportInput(
                  medicationId: id,
                  description: desc,
                  state: AdverseEventSubmissionState.submitted,
                ),
              ),
            ),
          ),
        ),
      );
    } else if (isProv) {
      body = ProviderPatientsListScreen(
        isDoctor: _role == UserRole.doctor,
        isProfessionalVerified: true,
        patients: const [
          ManagedPatientSummary(
            patientId: 'p1',
            displayName: 'بیمار (با رضایت)',
            recordCode: 'MS-1042',
            hasPatientConsent: true,
            isProfessionalVerified: true,
            statusBadge: 'پیگیری',
            subtitle: 'نیاز به پیگیری ثبت مصرف • ۲ روز بدون ثبت',
            isCriticalFollowUp: true,
            needsRefill: false,
            adherencePercent7Days: 71,
            weeklyAdherenceBars: [0.75, 0.85, 0.45, 0.55, 0.78, 0.88, 0.50],
            recentLogs: [],
          ),
        ],
        onSelectPatient: (_) {},
        onOpenChatsTap: _openChats,
      );
    } else if (_tab == 0) {
      body = PatientHomeScreen(
        patientName: '',
        todayDateLabel: 'امروز، سه‌شنبه ۱۸ دی ۱۴۰۳',
        nextDose: _doses.firstWhere(
          (e) => e.status != DoseLogStatus.loggedOnTime,
          orElse: () => _doses.first,
        ),
        todayDoses: _doses,
        unreadMessagesCount: 1,
        onLogDoseTap: _markLogged,
        onOpenAssistantTap: () => setState(() => _tab = 3),
        onOpenChatsTap: _openChats,
        onProfileTap: () => setState(() => _tab = 4),
      );
    } else if (_tab == 1) {
      body = MedicationsListScreen(
        medications: _meds,
        onAddMedicationTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MedicationDetailAndFormScreen(
              onBackTap: () => Navigator.pop(context),
              onSaveMedication: (m) {
                setState(() => _meds.add(m));
                Navigator.pop(context);
              },
            ),
          ),
        ),
        onSelectMedication: (m) => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MedicationDetailAndFormScreen(
              initialMedication: m,
              onBackTap: () => Navigator.pop(context),
              onSaveMedication: (_) => Navigator.pop(context),
            ),
          ),
        ),
      );
    } else {
      body = RemindersScreen(
        dateLabel: 'امروز، سه‌شنبه ۱۱ دی',
        entries: _doses,
        onLogDoseTap: _markLogged,
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: MsTelegramBottomNav(
        isProviderRole: isProv,
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  void _markLogged(DoseScheduleEntry target) {
    setState(() {
      _doses = _doses
          .map(
            (e) => e.id == target.id
                ? DoseScheduleEntry(
                    id: e.id,
                    medicationId: e.medicationId,
                    medicationName: e.medicationName,
                    form: e.form,
                    doseLabel: e.doseLabel,
                    scheduledTime: e.scheduledTime,
                    status: DoseLogStatus.loggedOnTime,
                  )
                : e,
          )
          .toList();
    });
  }

  void _openChats() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CareTeamMessagesListScreen(
          threads: const [
            CareThreadSummary(
              id: 'c1',
              title: 'پزشک درمان',
              roleSubtitle: 'پزشک معالج • آنلاین',
              lastMessage: 'بله، مصرف همراه غذا باعث کاهش ناراحتی معده می‌شود.',
              time: '۱۰:۲۴',
              channelType: CareChatChannelType.patientWithDoctor,
              unreadCount: 1,
            ),
            CareThreadSummary(
              id: 'c2',
              title: 'داروساز مشاور',
              roleSubtitle: 'داروساز • بررسی تداخل‌ها',
              lastMessage: 'تداخلی بین داروهای فعلی شما وجود ندارد.',
              time: 'دیروز',
              channelType: CareChatChannelType.patientWithPharmacist,
            ),
            CareThreadSummary(
              id: 'c3',
              title: 'ارتباط مجاز شرکت دارویی',
              roleSubtitle: 'کانال تأییدشده اصالت دارو',
              lastMessage: 'استعلام اصالت بسته دارویی تأیید شد.',
              time: 'شنبه',
              channelType: CareChatChannelType.authorizedPharmaCompany,
            ),
          ],
          onBackTap: () => Navigator.pop(context),
          onSelectThread: (th) => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CareTeamChatDetailScreen(
                thread: th,
                messages: const [
                  CareChatMessage(
                    id: 'm1',
                    senderLabel: 'شما',
                    isMine: true,
                    text: 'سلام دکتر، این دارو را بعد از غذا مصرف کنم؟',
                    time: '۱۰:۱۵',
                    deliveryStatus: MessageDeliveryStatus.sent,
                  ),
                  CareChatMessage(
                    id: 'm2',
                    senderLabel: 'پزشک درمان',
                    isMine: false,
                    text: 'سلام، بله مصرف همراه یا بلافاصله بعد از غذا باعث کاهش ناراحتی معده می‌شود.',
                    time: '۱۰:۲۴',
                    deliveryStatus: MessageDeliveryStatus.sent,
                  ),
                ],
                onBackTap: () => Navigator.pop(context),
                onSendMessage: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }
}
