import '../../pilot/safety.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../../pilot/care.dart';
import 'account_preferences.dart';
import '../../pilot/session.dart';
import '../../pilot/portal.dart';
import '../../ui/field_frame.dart';
import '../../ui/care_art.dart';
import '../../ui/dispensary_art.dart';
import '../../ui/medsmarter_ui_kit.dart';
import '../../ui/clinical_art_frame.dart';

import '../../components/glass_surface.dart';
import '../../medsmarter_ui.dart' as supplied;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../components/app_icon.dart';
import '../../components/screen.dart';
import '../../design/theme.dart';
import '../../core/app_controller.dart';
import '../../core/app_scope.dart';
import '../assistant/grounded_screen.dart';
import '../records/records_screen.dart';
import '../records/batches_screen.dart';
import '../records/taking_screen.dart';
import '../records/sharing_screen.dart';
import '../records/adverse_events_screen.dart';
import '../safety/safety_screen.dart';
import 'local_care.dart';
import 'local_connection.dart';
import 'local_care_directory.dart';
import 'local_provider_dashboard.dart';
import 'local_owner_tools.dart';

enum _Role {
  patient('Patient', 'بیمار', 'Personal identity', 'هویت فردی'),
  physician(
    'Physician',
    'پزشک',
    'Medical registration and licence',
    'شماره نظام پزشکی و پروانه',
  ),
  pharmacist(
    'Pharmacist',
    'داروساز',
    'Professional registration and licence',
    'شماره نظام پزشکی و پروانه',
  ),
  pharmacy(
    'Pharmacy manager',
    'مدیر داروخانه',
    'Pharmacy licence and affiliation',
    'مجوز داروخانه و سمت',
  ),
  industry(
    'Industry representative',
    'نماینده صنعت',
    'Company licence and representation',
    'مجوز شرکت و نمایندگی',
  ),
  researcher(
    'Researcher',
    'پژوهشگر',
    'Institutional affiliation',
    'وابستگی دانشگاهی یا سازمانی',
  );

  const _Role(this.en, this.fa, this.checkEn, this.checkFa);
  final String en, fa, checkEn, checkFa;
}

class LocalAccountApp extends StatefulWidget {
  const LocalAccountApp({super.key, required this.prefs, this.controller});

  final SharedPreferences? prefs;
  final AppController? controller;

  @override
  State<LocalAccountApp> createState() => _LocalAccountAppState();
}

class _LocalAccountAppState extends State<LocalAccountApp> {
  final _online = PilotSession(remember: true);
  SharedPreferences? _accountPrefs;
  SharedPreferences? get _prefs => hasPilot ? _accountPrefs : widget.prefs;
  String? _onlineId;

  void _updateOnlineProfile() {
    final user = _online.user;
    final id = user?['id'] as String?;
    if (id == _onlineId) return;
    _onlineId = id;
    final prefs = widget.prefs;
    _accountPrefs = id == null || prefs == null
        ? null
        : AccountPreferences(prefs, id, onChanged: _online.monitor.schedule);
    _name = user?['name'] as String?;
    _role = _Role.values
        .where((role) => role.name == user?['role'])
        .firstOrNull;
    _affiliation =
        user?['affiliation'] as String? ?? _readProfile()['affiliation'] ?? '';
    _profilePhoto = _readProfilePhoto();
    _medications = _prefs?.getStringList('local.medications') ?? [];
    _loadedTakenKey = null;
    _pendingTaken = null;
    _taken = {};
    _checkIn.clear();
    _checkInDay = null;
    _reportDrafts.clear();
    _ownerCareDrafts.clear();
    _tab = 0;
    syncDoseAlerts(_prefs, _english);
  }

  @override
  void initState() {
    super.initState();
    if (hasPilot) {
      _online.addListener(_updateOnlineProfile);
      _online.monitor.onRestored = () {
        if (!mounted || _onlineId != _online.user?['id']) return;
        setState(() {
          _medications = _prefs?.getStringList('local.medications') ?? [];
          _loadedTakenKey = null;
          _checkInDay = null;
          _pendingTaken = null;
        });
        syncDoseAlerts(_prefs, _english);
      };
      _online.restore();
    } else {
      syncDoseAlerts(_prefs, _english);
    }
  }

  static const _profilePhotoKey = 'local.profilePhoto';
  static const _profilePhotos = MethodChannel('medsmarter/profile_photos');
  late MemoryImage? _profilePhoto = _readProfilePhoto();
  bool _pickingProfilePhoto = false;

  MemoryImage? _readProfilePhoto() {
    final encoded = _prefs?.getString(_profilePhotoKey);
    if (encoded == null) return null;
    try {
      return MemoryImage(base64Decode(encoded));
    } on FormatException {
      return null;
    }
  }

  Future<void> _pickProfilePhoto(BuildContext context) async {
    if (_pickingProfilePhoto || _saving || _name == null) return;
    _pickingProfilePhoto = true;
    try {
      final bytes = await _profilePhotos.invokeMethod<Uint8List>('pick');
      if (bytes == null || !mounted || !context.mounted || _name == null)
        return;
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          final codec = await descriptor.instantiateCodec(
            targetWidth:
                descriptor.width >= descriptor.height && descriptor.width > 256
                ? 256
                : null,
            targetHeight:
                descriptor.height > descriptor.width && descriptor.height > 256
                ? 256
                : null,
          );
          try {
            final frame = await codec.getNextFrame();
            try {
              final data = await frame.image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              if (!mounted || !context.mounted || _name == null || _saving)
                return;
              if (data == null) throw StateError('Photo encoding failed');
              final photo = data.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              );
              final stored = await _prefs?.setString(
                _profilePhotoKey,
                base64Encode(photo),
              );
              if (stored != true) throw StateError('Photo storage failed');
              if (mounted && _name != null)
                setState(() => _profilePhoto = MemoryImage(photo));
            } finally {
              frame.image.dispose();
            }
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    } catch (_) {
      if (context.mounted) {
        _noticeUnavailable(
          context,
          _t('Could not save profile photo.', 'عکس پروفایل ذخیره نشد.'),
        );
      }
    } finally {
      _pickingProfilePhoto = false;
    }
  }

  late bool _english = widget.prefs?.getBool('local.english') ?? false;
  late bool _dark = widget.prefs?.getBool('local.dark') ?? false;
  late AppPalette _palette = paletteFromName(
    widget.prefs?.getString('local.palette') ?? AppPalette.charcoal.name,
  );
  late double _scale = (widget.prefs?.getDouble('local.scale') ?? 1.0)
      .clamp(0.9, 1.3)
      .toDouble();
  late final _storedProfile = _readProfile();
  late String? _name = _storedProfile['name'];
  late String _affiliation = _storedProfile['affiliation'] ?? '';
  late _Role? _role = _Role.values
      .where((role) => role.name == _storedProfile['role'])
      .firstOrNull;
  bool _isAdmin = false;
  int _brandTapCount = 0;
  DateTime? _firstBrandTap;
  bool _openingOwner = false;
  final _form = GlobalKey<FormState>();
  final _nameField = TextEditingController();
  final _testIdField = TextEditingController();
  final _roleCodeField = TextEditingController();
  final _affiliationField = TextEditingController();
  bool _saving = false;
  bool _showRoles = false;
  bool get _useSupplied => !_english;

  _Role? _selectedRegistrationRole;
  final _reportDrafts = <Map<String, dynamic>>[];
  bool get _professional =>
      _role == _Role.physician || _role == _Role.pharmacist;
  bool get _hasPatientWorkspace => _professional || _role == _Role.industry;
  final _localCareDrafts = <CareDirectoryCategory, List<CareDraft>>{};
  final _ownerCareDrafts = <CareDirectoryCategory, List<CareDraft>>{};

  static const _reminderPrefix = 'local.reminder.';
  int _tab = 0;
  Set<String>? _pendingTaken;
  bool _savingMedication = false;
  final _checkIn = TextEditingController();
  String? _checkInDay;
  bool _savingCheckIn = false;
  late List<String> _medications =
      _prefs?.getStringList('local.medications') ?? [];
  String? _loadedTakenKey;
  Set<String> _taken = {};

  Map<String, String> _readProfile() {
    final prefs = _prefs;
    final raw = prefs?.getString('local.profile');
    if (raw != null) {
      try {
        final profile = jsonDecode(raw);
        if (profile is Map &&
            profile['name'] is String &&
            profile['role'] is String) {
          return {
            'name': profile['name'] as String,
            'role': profile['role'] as String,
            if (profile['affiliation'] is String)
              'affiliation': profile['affiliation'] as String,
          };
        }
      } on FormatException {
        return {};
      }
    }
    final name = prefs?.getString('local.name');
    final role = prefs?.getString('local.role');
    return name == null || role == null ? {} : {'name': name, 'role': role};
  }

  Future<bool> _saveProfile(
    String name,
    _Role role, {
    String? affiliation,
  }) async {
    final prefs = _prefs;
    if (hasPilot && (name != _online.user?['name'] || affiliation != null)) {
      final current = _online.user;
      try {
        final result = await _online.call('rename', {
          'name': name,
          if (affiliation != null) 'affiliation': affiliation,
        });
        if (current == null || current != _online.user) return false;
        current['name'] = result['name'];
        if (affiliation != null) current['affiliation'] = affiliation;
      } catch (_) {
        return false;
      }
    }
    if (prefs == null) return true;
    return prefs.setString(
      'local.profile',
      jsonEncode({
        'name': name,
        'role': role.name,
        'affiliation': affiliation ?? _affiliation,
      }),
    );
  }

  Future<void> _resetLocalProfile(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.person_remove_outlined, color: context.colors.danger),
        title: Text(_t('Remove local profile?', 'پروفایل این گوشی حذف شود؟')),
        content: Text(
          _t(
            'This removes the profile, medication list and check-ins from this device.',
            'پروفایل، فهرست داروها و وضعیت‌های ثبت‌شده از این گوشی پاک می‌شوند.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(_t('Cancel', 'انصراف')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.danger,
              foregroundColor: context.colors.onDanger,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(_t('Remove', 'حذف')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _saving = true);
    try {
      final prefs = _prefs;
      if (prefs != null) {
        final keys = prefs.getKeys().where(
          (key) =>
              const {
                'local.profile',
                _profilePhotoKey,
                'local.name',
                'local.role',
                'local.isAdmin',
                supportDraftKey,
                'local.medications',
              }.contains(key) ||
              key.startsWith('pilot.record.') ||
              key.startsWith('local.taken.') ||
              key.startsWith('local.checkin.') ||
              key.startsWith(_reminderPrefix) ||
              key.startsWith(doseLogPrefix) ||
              key.startsWith('local.doseForm.') ||
              key.startsWith('local.doseAmount.') ||
              key.startsWith('local.doseAlerts.'),
        );
        for (final key in keys.toList()) {
          if (!await prefs.remove(key)) {
            if (context.mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _t(
                      'Could not remove local data',
                      'حذف همهٔ داده‌های محلی انجام نشد',
                    ),
                  ),
                ),
              );
            return;
          }
        }
      }
      if (!mounted) return;
      await syncDoseAlerts(prefs, _english);
      if (!mounted) return;
      _online.logout();
      _nameField.clear();
      _affiliationField.clear();
      _checkIn.clear();
      setState(() {
        _name = null;
        _profilePhoto = null;
        _showRoles = false;
        _selectedRegistrationRole = null;
        _reportDrafts.clear();
        _localCareDrafts.clear();
        _ownerCareDrafts.clear();
        _role = null;
        _isAdmin = false;
        _affiliation = '';
        _tab = 0;
        _medications = [];
        _taken = {};
        _loadedTakenKey = null;
        _pendingTaken = null;
        _checkInDay = null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editName(BuildContext context) async {
    var draft = _name!;
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.colors;
        final narrow = MediaQuery.sizeOf(dialogContext).width < 600;
        final pressStyle =
            tactileControlStyle(Theme.of(dialogContext).colorScheme).copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(44, 34)),
              padding: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? const EdgeInsets.fromLTRB(14, 3, 14, 0)
                    : const EdgeInsets.symmetric(horizontal: 14),
              ),
            );
        return Dialog(
          alignment: narrow ? Alignment.bottomCenter : Alignment.center,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          constraints: const BoxConstraints(maxWidth: 315),
          backgroundColor: colors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.primary,
                      child: const Icon(Icons.badge_outlined, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          _t('Edit name', 'ویرایش نام'),
                          style: dialogContext.text.h3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FieldFrame(
                  label: _t('Name', 'نام'),
                  child: TextFormField(
                    decoration: InputDecoration(
                      filled: true,
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 14,
                      ),
                    ),
                    initialValue: draft,
                    autofocus: true,
                    buildCounter: (
                      _, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    maxLength: 80,
                    onChanged: (value) => draft = value.trim(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    FilledButton(
                      style: pressStyle,
                      onPressed: () {
                        if (draft.isNotEmpty)
                          Navigator.of(dialogContext).pop(draft);
                      },
                      child: Text(_t('Save', 'ذخیره')),
                    ),
                    FilledButton.tonal(
                      style: pressStyle,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(_t('Cancel', 'انصراف')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || name == null) return;
    if (await _saveProfile(name, _role!) && mounted) {
      setState(() => _name = name);
    }
  }

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  String get _takenKey => 'local.taken.$_today';

  void _openHistory(BuildContext context) {
    final prefs = _prefs;
    final keys = (prefs?.getKeys() ?? <String>{})
        .where(
          (key) =>
              key.startsWith('local.checkin.') ||
              key.startsWith('local.taken.') ||
              key.startsWith(doseLogPrefix),
        )
        .toList();
    final dates = keys.map((key) => key.split('.').last).toSet().toList()
      ..sort((first, second) => second.compareTo(first));

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(_t('Activity history', 'سابقهٔ ثبت‌ها'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Center(
                  child: CareArt(
                    Motif.history,
                    width: dates.isEmpty ? 150 : 96,
                  ),
                ),
                if (dates.isEmpty)
                  _panel(
                    context,
                    _t('No records yet', 'هنوز سابقه‌ای ثبت نشده'),
                    _t(
                      'Saved check-ins and medication confirmations appear here.',
                      'هنوز وضعیت روزانه یا مصرف دارویی ثبت نکرده‌اید.',
                    ),
                  ),
                for (final date in dates) ...[
                  const SizedBox(height: 12),
                  ListTile(
                    tileColor: context.colors.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      Icons.event_note_outlined,
                      color: context.colors.primary,
                    ),
                    title: Text(
                      MaterialLocalizations.of(context).formatFullDate(
                        DateTime.tryParse(date) ?? DateTime.now(),
                      ),
                      style: context.text.h4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (doseHistory(prefs, date) case final rows
                            when rows.isNotEmpty)
                          _panel(
                            context,
                            _t('Scheduled doses', 'نوبت‌های زمان‌بندی‌شده'),
                            rows.join('\n'),
                          ),
                        if (prefs?.getString('local.checkin.$date')
                            case final String note)
                          _panel(
                            context,
                            _t('Daily check-in', 'وضعیت روزانه'),
                            note,
                          ),
                        if (prefs?.getStringList('local.taken.$date')
                            case final List<String> taken)
                          if (taken.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _panel(
                              context,
                              _t(
                                'Recorded as taken',
                                'داروهایی که مصرفشان را ثبت کرده‌اید',
                              ),
                              taken.join('\n'),
                            ),
                          ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _checkInPage(BuildContext context, StateSetter refresh) {
    final day = _today;
    if (_checkInDay != day) {
      _checkInDay = day;
      _checkIn.text = _prefs?.getString('local.checkin.$day') ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('Today', 'امروز'), style: context.text.h2),
                  const SizedBox(height: 6),
                  Text(
                    MaterialLocalizations.of(context)
                        .formatFullDate(DateTime.now()),
                    style: context.text.body,
                  ),
                ],
              ),
            ),
            CareArt(Motif.journal, width: 112 + _room(context) * 2),
          ],
        ),
        SizedBox(height: 22 + _room(context)),
        FieldFrame(
          label: _t('Today’s note', 'یادداشت امروز'),
          child: TextField(
            controller: _checkIn,
            style: context.text.body.copyWith(height: 1.75),
            maxLength: 500,
            minLines: 5,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: _t('How do you feel today?', 'امروز چه احساسی دارید؟'),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
        SizedBox(height: 10 + _room(context)),
        Align(
          alignment: Alignment.center,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(206, 50)),
            icon: const Icon(Icons.check_rounded, size: 20),
            onPressed: _savingCheckIn
                ? null
                : () async {
                    final value = _checkIn.text.trim();
                    if (value.isEmpty) return;
                    refresh(() => _savingCheckIn = true);
                    try {
                      final saved =
                          await _prefs?.setString(
                            'local.checkin.$day',
                            value,
                          ) ??
                          false;
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            saved
                                ? _t(
                                    'Saved on this device',
                                    'روی این دستگاه ذخیره شد',
                                  )
                                : _t('Could not save', 'ذخیره انجام نشد'),
                          ),
                        ),
                      );
                    } finally {
                      _savingCheckIn = false;
                      if (context.mounted) refresh(() {});
                    }
                  },
            label: Text(_t('Save check-in', 'ذخیرهٔ وضعیت')),
          ),
        ),
        SizedBox(height: 22 + _room(context)),
        _accountSection(context, _t('Previous entries', 'نوشته‌های قبلی')),
        OutlinedButton.icon(
          onPressed: () => _openHistory(context),
          icon: const Icon(Icons.history),
          label: Text(_t('Activity history', 'سابقهٔ ثبت‌ها')),
        ),
      ],
    );
  }

  String _t(String en, String fa) => _english ? en : fa;

  String get _affiliationLabel => switch (_role) {
    _Role.pharmacy => _t('Pharmacy name', 'نام داروخانه'),
    _Role.industry => _t('Company name', 'نام شرکت'),
    _Role.researcher => _t('University or institution', 'نام دانشگاه یا مؤسسه'),
    _Role.physician => _t('Specialty', 'تخصص'),
    _Role.pharmacist => _t(
      'Specialty or field of practice',
      'تخصص یا زمینهٔ فعالیت',
    ),
    _ => '',
  };

  String get _roleIdentifierLabel => switch (_role) {
    _Role.physician || _Role.pharmacist => _t(
      'Professional registration number',
      'شمارهٔ نظام پزشکی',
    ),
    _Role.pharmacy => _t('Pharmacy licence number', 'شمارهٔ مجوز داروخانه'),
    _Role.industry => _t('Company identifier', 'شناسهٔ شرکت'),
    _Role.researcher => _t('Institution identifier', 'شناسهٔ مؤسسه'),
    _ => '',
  };

  IconData _roleIcon(_Role role) => switch (role) {
    _Role.patient => Icons.person_outline,
    _Role.physician => Icons.monitor_heart_outlined,
    _Role.pharmacist => Icons.medication_outlined,
    _Role.pharmacy => Icons.local_pharmacy_outlined,
    _Role.industry => Icons.business_outlined,
    _Role.researcher => Icons.biotech_outlined,
  };

  @override
  void dispose() {
    _online.removeListener(_updateOnlineProfile);
    _online.dispose();
    _nameField.dispose();
    _testIdField.dispose();
    _roleCodeField.dispose();
    _affiliationField.dispose();
    _checkIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return controller == null
        ? _app()
        : AppScope(controller: controller, child: _app());
  }

  Widget _app() => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AI medsmarter',
    locale: Locale(_english ? 'en' : 'fa'),
    supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _suppliedTheme(false),
    darkTheme: _suppliedTheme(true),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    themeAnimationDuration: const Duration(milliseconds: 160),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(
          (MediaQuery.textScalerOf(context).scale(16) / 16 * _scale)
              .clamp(0.8, 2.0)
              .toDouble(),
        ),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
              systemNavigationBarIconBrightness: _dark
                  ? Brightness.light
                  : Brightness.dark,
            ),
        child: AppBackdrop(
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        shape: const CircleBorder(),
                        child: SizedBox.square(
                          dimension: 40,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 19,
                            key: const ValueKey('theme-switch'),
                            icon: Icon(
                              _dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              semanticLabel: _dark ? 'حالت روشن' : 'حالت تاریک',
                            ),
                            onPressed: () {
                              setState(() => _dark = !_dark);
                              widget.prefs?.setBool('local.dark', _dark);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: kIsWeb
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Builder(
                              builder: (c) => MediaQuery(
                                data: MediaQuery.of(c).copyWith(
                                  size: Size(
                                    MediaQuery.sizeOf(c).width
                                        .clamp(0, 620)
                                        .toDouble(),
                                    MediaQuery.sizeOf(c).height,
                                  ),
                                ),
                                child: ClipRect(child: child!),
                              ),
                            ),
                          ),
                        )
                      : child!,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    home: ListenableBuilder(
      listenable: _online,
      builder: (context, _) {
        if (_online.restoring) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (hasPilot && _online.user == null) {
          return PilotLogin(
            _online,
            null,
            onBrandTap: () => _openAdminSignIn(context),
          );
        }
        final account = _name != null && _role != null;
        final patient = _role == _Role.patient;
        final takenKey = _takenKey;
        if (_loadedTakenKey != takenKey) {
          _taken = (_prefs?.getStringList(takenKey) ?? []).toSet();
          _loadedTakenKey = takenKey;
          _pendingTaken = null;
        }
        if (_useSupplied) {
          return PopScope(
            canPop: !account || _tab == 0,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && account && _tab != 0) setState(() => _tab = 0);
            },
            child: _suppliedRoot(context, account: account, patient: patient),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: account && _hasPatientWorkspace && _tab < 3
                ? (_tab == 2
                      ? _careDirectory(context)
                      : _providerDashboard(context))
                : _tab == 5 && account
                ? _careDirectory(context)
                : _tab == 3 && account
                ? _assistant(context)
                : _pageList(
                    key: ValueKey((account, _tab, account ? null : _role)),
                    children: [
                      if (!account) ...[
                        _appearanceToolbar(context),
                        const SizedBox(height: 28),
                        if (_showRoles || _role != null)
                          ..._registration(context)
                        else
                          _welcome(context),
                      ] else
                        ...switch (_tab) {
                          0 => [
                            _greeting(context),
                            const SizedBox(height: 24),
                            if (patient) ...[
                              PatientDoseTimeline(
                                prefs: _prefs,
                                medicines: _medications,
                                today: _today,
                                compact: true,
                                onChanged: () {
                                  if (mounted) setState(() {});
                                },
                              ),
                              if (_medications.isEmpty ||
                                  unscheduledMedicines(
                                    _prefs,
                                    _medications,
                                  ).isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _medicationDashboard(context, takenKey),
                              ],
                            ] else
                              _monitoring(context),
                            const SizedBox(height: 16),
                            _careLink(context),
                            if (patient) ...[
                              const SizedBox(height: 16),
                              _workspace(context, patient: patient),
                            ],
                          ],
                          1 =>
                            patient
                                ? [_medicationDashboard(context, takenKey)]
                                : [_monitoring(context)],
                          2 =>
                            patient
                                ? [
                                    PatientDoseTimeline(
                                      prefs: _prefs,
                                      medicines: _medications,
                                      today: _today,
                                      onChanged: () {
                                        if (mounted) setState(() {});
                                      },
                                    ),
                                    _workspaceLink(
                                      context,
                                      Icons.history,
                                      _t('Activity history', 'سابقهٔ ثبت‌ها'),
                                      () => _openHistory(context),
                                    ),
                                  ]
                                : [_careLink(context), _reportsLink(context)],
                          _ => [_accountPage(context, patient)],
                        },
                    ],
                  ),
          ),
          bottomNavigationBar: account ? _bottomBar(context) : null,
        );
      },
    ),
  );

  AppSection get _activeSection {
    if (_name == null || _role == null) return AppSection.entry;
    return switch (_tab) {
      1 || 2 when _role == _Role.patient => AppSection.medication,
      2 || 5 => AppSection.conversations,
      3 => AppSection.assistant,
      4 => AppSection.account,
      _ => _role == _Role.patient ? AppSection.home : AppSection.professional,
    };
  }

  Widget _sectionPage(AppSection section, Widget child) => Builder(
    builder: (ctx) => Theme(
      data: _suppliedTheme(
        Theme.of(ctx).brightness == Brightness.dark,
        section: section,
      ),
      child: AppBackdrop(child: child),
    ),
  );

  ThemeData _suppliedTheme(bool dark, {AppSection? section}) {
    final provided = dark
        ? supplied.MedSmarterTheme.darkTheme()
        : supplied.MedSmarterTheme.lightTheme();
    final shared = buildTheme(
      dark ? Brightness.dark : Brightness.light,
      palette: _palette,
      androidAppearance: true,
      section: section ?? _activeSection,
    );
    final tokens = shared.extension<AppTokens>()!.colors;
    final defaults = provided.extension<supplied.MedSmarterColors>()!;
    return shared.copyWith(
      extensions: [
        ...shared.extensions.values,
        defaults.copyWith(
          bgList: tokens.background,
          surface: tokens.surface,
          divider: tokens.border,
          navy: tokens.textPrimary,
          muted: tokens.textSecondary,
          primary: tokens.primaryInk,
          onPrimary: tokens.onPrimary,
          mintSoft: tokens.primaryContainer,
          mintBubbleTop: tokens.primaryContainer,
          glassBorder: tokens.borderControl,
          mintBubbleBottom: tokens.accentContainer,
          primaryTop: tokens.primary,
          primaryBottom: tokens.primary,
          coral: tokens.onDangerContainer,
          coralTop: tokens.danger,
          coralBottom: tokens.danger,
          coralSoft: tokens.dangerContainer,
          amber: tokens.onWarningContainer,
          amberSoft: tokens.warningContainer,
          chatBg: tokens.background,
        ),
      ],
    );
  }

  Widget _suppliedRoot(
    BuildContext context, {
    required bool account,
    required bool patient,
  }) {
    if (!account) {
      return MedScaffold(
        extendBody: false,
        extendBodyBehindAppBar: false,
        body: SafeArea(
          child: _pageList(
            key: ValueKey((_showRoles, _role)),
            children: [
              _appearanceToolbar(context),
              const SizedBox(height: 22),
              if (_showRoles || _role != null)
                ..._registration(context)
              else ...[
                _welcome(context),
                if (hasPilot)
                  TextButton(
                    onPressed: () => _openAdminSignIn(context),
                    child: Text(_t('Admin sign-in', 'ورود مدیر')),
                  ),
              ],
            ],
          ),
        ),
      );
    }

    final today = DateTime.now();
    final entries = _suppliedDoses(context, today);
    final pending = entries.where(
      (entry) => entry.status == supplied.DoseLogStatus.notLogged,
    );
    final body = switch (_tab) {
      0 when patient => supplied.PatientHomeScreen(
        patientName: _name!,
        todayDateLabel: MaterialLocalizations.of(context).formatFullDate(today),
        nextDose: pending.firstOrNull,
        todayDoses: entries,
        unreadMessagesCount: 0,
        onOpenAssistantTap: () => setState(() => _tab = 3),
        onOpenRemindersTap: () => setState(() => _tab = 2),
        onOpenChatsTap: () => _openSuppliedCare(context),
        onLogDoseTap: (entry) => _logSuppliedDose(context, entry, today),
        onProfileTap: () => setState(() => _tab = 4),
      ),
      1 when patient => supplied.MedicationsListScreen(
        medications: _medications.map(_suppliedMedication).toList(),
        onAddMedicationTap: () => _openSuppliedMedication(context),
        onSelectMedication: (medicine) =>
            _openSuppliedMedication(context, medicine),
        onManage: (m, action) => _manage(context, (m.name, action)),
        safety: hasPilot
            ? SafetyPage(
                _online,
                inline: true,
                key: ValueKey(_medications.join('|')),
                onHistory: () => _archive(context),
              )
            : null,
      ),
      2 when patient => supplied.RemindersScreen(
        dateLabel: MaterialLocalizations.of(context).formatFullDate(today),
        entries: entries,
        onLogDoseTap: (entry) => _logSuppliedDose(context, entry, today),
      ),
      0 || 1 when _hasPatientWorkspace => _providerDashboard(context),
      2 when !patient => _careDirectory(context),
      5 => _careDirectory(context),
      0 || 1 when !patient => _suppliedRoleHome(context),
      3 => _suppliedAssistant(context),
      4 => Scaffold(
        appBar: AppBar(title: const Text('حساب من')),
        body: _pageList(children: [_accountPage(context, patient)]),
      ),
      _ => _pageList(
        children: [
          _monitoring(context),
          _careLink(context),
          _reportsLink(context),
        ],
      ),
    };
    return MedScaffold(
      extendBody: false,
      extendBodyBehindAppBar: false,
      body: MedTabEntrance(index: _tab, child: body),
      floatingActionButton: _tab == 2 && patient
          ? FloatingActionButton.small(
              heroTag: 'med-smarter-history',
              tooltip: 'سابقهٔ ثبت‌ها',
              onPressed: () => _openHistory(context),
              child: const Icon(Icons.history_rounded),
            )
          : null,
      bottomNavigationBar: _bottomBar(context),
    );
  }

  Future<void> _tapBrand(BuildContext context) async {
    if (_openingOwner || (hasPilot && _online.user != null)) return;
    final now = DateTime.now();
    final first = _firstBrandTap;
    if (first == null || now.difference(first) > const Duration(seconds: 5)) {
      _firstBrandTap = now;
      _brandTapCount = 0;
    }
    if (++_brandTapCount < 7) return;
    _firstBrandTap = null;
    _brandTapCount = 0;
    _openingOwner = true;
    try {
      if (hasPilot) {
        await _openAdminSignIn(context);
        return;
      }
      if (!_isAdmin && !await unlockLocalOwner(context, _prefs)) return;
      if (!mounted || !context.mounted) return;
      setState(() => _isAdmin = true);
      await _openOwnerPanel(context);
    } finally {
      _openingOwner = false;
    }
  }

  Future<void> _openAdminSignIn(BuildContext context) async {
    final staff = PilotSession();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => PilotPortal(staff, 'admin')),
      );
    } finally {
      staff.logout();
      staff.dispose();
    }
  }

  Future<void> _openOwnerPanel(BuildContext context) async {
    if (!_isAdmin) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _sectionPage(
          AppSection.owner,
          Scaffold(
            appBar: AppBar(
              title: Text(_t('Local owner preview', 'پنل آزمایشی مدیر')),
            ),
            body: _pageList(
              children: [
                const Center(child: CareArt(Motif.key, width: 118)),
                _panel(
                  context,
                  _t('On this device only', 'فقط روی همین دستگاه'),
                  _t(
                    'Review local settings before the server is connected.',
                    'تنظیمات محلی را پیش از اتصال سرور بررسی کنید.',
                  ),
                ),
                _workspaceLink(
                  context,
                  Icons.hub_outlined,
                  _t('Server and assistant', 'اتصال سرور و دستیار'),
                  () => _openAssistantConnection(context),
                ),
                _workspaceLink(
                  context,
                  Icons.forum_outlined,
                  _t('Staff conversations', 'گفت‌وگوهای مدیر و پشتیبانی'),
                  () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => LocalCareDirectory(
                        categories: CareDirectoryCategory.values,
                        english: _english,
                        prefs: _prefs,
                        drafts: _ownerCareDrafts,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.lock_outline),
                  onPressed: () {
                    setState(() => _isAdmin = false);
                    Navigator.of(context).pop();
                  },
                  label: Text(_t('Lock the panel', 'قفل کردن پنل')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() => _isAdmin = false);
  }

  void _openPatientConsent(BuildContext context) {
    if (_role != _Role.patient) return;
    _openPage(
      context,
      _t('Health record sharing', 'دسترسی به پروندهٔ سلامت'),
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: CareArt(Motif.shield, width: 154)),
          const SizedBox(height: 16),
          _panel(
            context,
            _t('You choose who can see your record', 'انتخاب افراد با شماست'),
            _t(
              'You can review and revoke individual permissions after the care service is connected.',
              'پس از اتصال سرویس، می‌توانید دسترسی هر پزشک، داروساز یا نمایندهٔ شرکت را جداگانه بررسی یا لغو کنید.',
            ),
          ),
          const SizedBox(height: 12),
          _workspaceLink(
            context,
            Icons.lock_person_outlined,
            _t('Review access', 'بررسی دسترسی‌ها'),
            () => _openClinical(context, const SharingScreen()),
          ),
        ],
      ),
    );
  }

  void _openSupport(BuildContext context) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => _sectionPage(
        AppSection.conversations,
        hasPilot
            ? PilotPortal(_online, _role!.name, support: true)
            : LocalCareChat(
                category: CareDirectoryCategory.support,
                english: _english,
                prefs: _prefs,
                drafts: _localCareDrafts.putIfAbsent(
                  CareDirectoryCategory.support,
                  () => [],
                ),
                initialText:
                    _localCareDrafts[CareDirectoryCategory.support]!.isEmpty
                    ? _prefs?.getString(supportDraftKey)
                    : null,
                persistDraft: (text) async =>
                    await _prefs?.setString(supportDraftKey, text) ?? false,
                shareDraft: (text) => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => SupportDraftScreen(
                      prefs: _prefs,
                      initialText: text.isEmpty ? null : text,
                    ),
                  ),
                ),
              ),
      ),
    ),
  );

  void _noticeUnavailable(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  final _assistantMessages = <supplied.AssistantMessage>[];
  int _assistantSeq = 0;

  Widget _suppliedAssistant(BuildContext context) {
    if (hasPilot) return PilotPortal(_online, _role!.name, ai: true);
    final knowledge = assistantKnowledge(_prefs);
    return supplied.SmartAssistantScreen(
      connectionState: knowledge == null
          ? supplied.AssistantConnectionState.disconnected
          : supplied.AssistantConnectionState.connected,
      messages: _assistantMessages,
      onOpenHistory: () => _openPage(
        context,
        'سابقهٔ پرسش‌ها',
        (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CareArt(
                Motif.message,
                width: _assistantMessages.isEmpty ? 168 : 88,
              ),
            ),
            if (_assistantMessages.isEmpty)
              _panel(
                context,
                'سابقهٔ دستیار هوشمند',
                'هنوز پرسشی ثبت نشده است.',
              ),
            for (final message in _assistantMessages)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _panel(
                  context,
                  message.isUser
                      ? 'پرسش · ${message.time}'
                      : 'پاسخ · ${message.time}',
                  [
                    message.text,
                    if (message.sourceTitle case final source?) 'منبع: $source',
                  ].join('\n'),
                ),
              ),
          ],
        ),
        section: AppSection.assistant,
      ),
      onSendPrompt: _askAssistantLocally,
      onRetryConnection: () => _isAdmin
          ? _openAssistantConnection(context)
          : _noticeUnavailable(context, 'سرویس دستیار هنوز متصل نیست.'),
    );
  }

  Future<void> _openAssistantConnection(BuildContext context) async {
    if (!_isAdmin) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _sectionPage(
          AppSection.owner,
          AssistantConnectionScreen(prefs: _prefs),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Answers from the source the user connected on their own server; nothing is invented when the source has no match.
  void _askAssistantLocally(String question) {
    final knowledge = assistantKnowledge(_prefs);
    final source = assistantSource(_prefs);
    final time = TimeOfDay.now().format(context);
    setState(() {
      _assistantMessages.add(
        supplied.AssistantMessage(
          id: 'q${_assistantSeq++}',
          isUser: true,
          text: question,
          time: time,
        ),
      );
      _assistantMessages.add(
        supplied.AssistantMessage(
          id: 'a${_assistantSeq++}',
          isUser: false,
          text: knowledge == null
              ? 'برای دریافت پاسخ، نشانی سرور و منبع آموزشی را در بخش «اتصال سرور و دستیار» وارد کنید.'
              : groundedReply(knowledge, question),
          time: time,
          sourceTitle: knowledge == null || source == null
              ? null
              : assistantSourceLabel(source),
          disclaimerText: knowledge == null ? null : 'این پاسخ فقط بر اساس منبعی است که متصل کرده‌اید و جای مشورت با پزشک یا داروساز را نمی‌گیرد.',
        ),
      );
    });
  }

  void _openSuppliedReport(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) {
          supplied.AdverseEventReportInput report =
              const supplied.AdverseEventReportInput(
                medicationId: null,
                description: '',
                state: supplied.AdverseEventSubmissionState.idle,
              );
          return StatefulBuilder(
            builder: (context, refresh) => supplied.AdverseEventReportScreen(
              medications: _medications.map(_suppliedMedication).toList(),
              reportState: report,
              onBackTap: () => Navigator.of(pageContext).pop(),
              onSaveDraft: (id, desc) {
                final draft = {'eventDescription': desc, 'medicationId': id};
                if (!_reportDrafts.any(
                  (entry) =>
                      entry['eventDescription'] == desc &&
                      entry['medicationId'] == id,
                ))
                  _reportDrafts.add(draft);
                refresh(
                  () => report = supplied.AdverseEventReportInput(
                    medicationId: id,
                    description: desc,
                    state: supplied.AdverseEventSubmissionState.draftSaved,
                  ),
                );
              },
              onSubmitReport: (id, desc) async {
                if (!hasPilot ||
                    report.state ==
                        supplied.AdverseEventSubmissionState.submitting)
                  return;
                if (id == null || desc.trim().isEmpty || desc.length > 2000) {
                  _noticeUnavailable(
                    context,
                    'دارو را انتخاب و شرح عارضه را در ۱ تا ۲۰۰۰ نویسه وارد کنید.',
                  );
                  return;
                }
                final owner = _online.user;
                final allow = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('ذخیره در حساب شخصی؟'),
                    content: const Text(
                      'نام دارو و شرح عارضه تا ۷ روز روی سرور ذخیره می‌شود. برای پزشک یا سازمان غذا و دارو ارسال نمی‌شود.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('انصراف'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('ذخیره'),
                      ),
                    ],
                  ),
                );
                if (!context.mounted || allow != true || owner != _online.user)
                  return;
                void status(supplied.AdverseEventSubmissionState value) {
                  if (context.mounted)
                    refresh(
                      () => report = supplied.AdverseEventReportInput(
                        medicationId: id,
                        description: desc,
                        state: value,
                      ),
                    );
                }

                status(supplied.AdverseEventSubmissionState.submitting);
                try {
                  await _online.call('save_event', {
                    'drug': id,
                    'description': desc,
                  });
                  status(supplied.AdverseEventSubmissionState.submitted);
                } catch (_) {
                  status(supplied.AdverseEventSubmissionState.error);
                }
              },
            ),
          );
        },
      ),
    );
  }

  List<CareDirectoryCategory> get _careCategories => [
    if (_role != _Role.patient) CareDirectoryCategory.patients,
    if (_role != _Role.physician) CareDirectoryCategory.doctors,
    if (_role != _Role.pharmacist) CareDirectoryCategory.pharmacists,
    if (_role != _Role.industry) CareDirectoryCategory.companies,
  ];

  Widget _careDirectory(BuildContext context) => hasPilot
      ? PilotPortal(_online, _role!.name)
      : LocalCareDirectory(
          categories: _careCategories,
          english: _english,
          openSupport: () => _openSupport(context),
          prefs: _prefs,
          drafts: _localCareDrafts,
        );

  void _openSuppliedCare(BuildContext context) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => _sectionPage(
            AppSection.conversations,
            Builder(builder: _careDirectory),
          ),
        ),
      );

  String _doseFormKey(String medicine) => 'local.doseForm.$medicine';

  supplied.MedicationForm _doseForm(String medicine) =>
      supplied.MedicationForm.values
          .where(
            (form) => form.name == _prefs?.getString(_doseFormKey(medicine)),
          )
          .firstOrNull ??
      supplied.MedicationForm.tablet;

  List<supplied.DoseScheduleEntry> _suppliedDoses(
    BuildContext context,
    DateTime date,
  ) {
    final prefs = _prefs;
    final day = date.toIso8601String().substring(0, 10);
    final stored = prefs?.getStringList('$doseLogPrefix$day') ?? [];
    final logged = stored.map((row) => row.split('\t').first).toSet();
    final rows = <(int, String)>[
      for (final medicine in _medications)
        for (final time in doseMinutesOn(prefs, medicine, date))
          (time, medicine),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final next = rows.indexWhere(
      (row) => !logged.contains('${Uri.encodeComponent(row.$2)}:${row.$1}'),
    );
    return [
      for (final (index, (time, medicine)) in rows.indexed)
        supplied.DoseScheduleEntry(
          id: '${Uri.encodeComponent(medicine)}:$time',
          medicationId: medicine,
          medicationName: medicine,
          form: _doseForm(medicine),
          doseLabel: doseAmount(prefs, medicine) ?? '',
          scheduledTime: TimeOfDay(
            hour: time ~/ 60,
            minute: time % 60,
          ).format(context),
          status: logged.contains('${Uri.encodeComponent(medicine)}:$time')
              ? supplied.DoseLogStatus.loggedOnTime
              : supplied.DoseLogStatus.notLogged,
          isNextUp: index == next,
        ),
    ];
  }

  Future<void> _logSuppliedDose(
    BuildContext context,
    supplied.DoseScheduleEntry entry,
    DateTime date,
  ) async {
    if (_savingMedication) return;
    final day = date.toIso8601String().substring(0, 10);
    if (day != _today) {
      _noticeUnavailable(context, 'ثبت مصرف در برنامهٔ امروز انجام می‌شود.');
      return;
    }
    final key = '$doseLogPrefix$day';
    final prefs = _prefs;
    final entries = prefs?.getStringList(key) ?? [];
    if (entries.any((row) => row.startsWith('${entry.id}\t'))) return;
    final stamp = TimeOfDay.now().format(context);
    setState(() => _savingMedication = true);
    try {
      final saved =
          await prefs?.setStringList(key, [
            ...entries,
            '${entry.id}\t${entry.scheduledTime}\t$stamp',
          ]) ??
          false;
      if (saved) await syncDoseAlerts(prefs, _english);
      if (context.mounted)
        _noticeUnavailable(
          context,
          saved ? 'مصرف ثبت شد.' : 'ثبت مصرف انجام نشد.',
        );
    } finally {
      if (mounted) setState(() => _savingMedication = false);
    }
  }

  supplied.MedicationItem _suppliedMedication(String medicine) {
    final prefs = _prefs;
    final times = doseMinutes(prefs, medicine)
        .map(
          (minutes) =>
              '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}',
        )
        .toList();
    return supplied.MedicationItem(
      id: medicine,
      name: medicine,
      form: _doseForm(medicine),
      doseAmount: doseAmount(prefs, medicine) ?? '',
      times: times,
      repeatRule: 'روزانه',
      reminderEnabled: prefs?.getBool(doseAlertsKey(medicine)) ?? true,
    );
  }

  void _openSuppliedMedication(
    BuildContext context, [
    supplied.MedicationItem? initial,
  ]) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) => supplied.MedicationDetailAndFormScreen(
          initialMedication: initial,
          onBackTap: () => Navigator.of(pageContext).pop(),
          onSaveMedication: (medicine) async {
            if (_savingMedication) return;
            if (medicine.repeatRule != 'روزانه') {
              _noticeUnavailable(
                pageContext,
                'در این نسخه فقط برنامهٔ روزانه ذخیره می‌شود.',
              );
              return;
            }
            if (initial == null && _medications.contains(medicine.name)) {
              _noticeUnavailable(pageContext, 'این دارو در فهرست وجود دارد.');
              return;
            }
            setState(() => _savingMedication = true);
            try {
              final prefs = _prefs;
              final name = initial?.name ?? medicine.name;
              final next = initial == null
                  ? [..._medications, name]
                  : _medications;
              final minutes = medicine.times
                  .map((value) => value.split(':'))
                  .where((value) => value.length == 2)
                  .map(
                    (value) =>
                        (int.tryParse(value[0]) ?? -1) * 60 +
                        (int.tryParse(value[1]) ?? -1),
                  )
                  .where((value) => value >= 0 && value < 1440);
              final saved =
                  prefs != null &&
                  await prefs.setStringList(
                    'local.reminder.$name',
                    minutes.map((value) => '$value').toList(),
                  ) &&
                  await prefs.setString(
                    doseAmountKey(name),
                    medicine.doseAmount,
                  ) &&
                  await prefs.setString(
                    _doseFormKey(name),
                    medicine.form.name,
                  ) &&
                  await prefs.setBool(
                    doseAlertsKey(name),
                    medicine.reminderEnabled,
                  ) &&
                  await prefs.setStringList('local.medications', next);
              if (saved) {
                await syncDoseAlerts(
                  prefs,
                  false,
                  request: medicine.reminderEnabled,
                );
                if (mounted) setState(() => _medications = next);
                if (pageContext.mounted) Navigator.of(pageContext).pop();
              } else if (pageContext.mounted) {
                _noticeUnavailable(pageContext, 'ذخیرهٔ دارو انجام نشد.');
              }
            } finally {
              if (mounted) setState(() => _savingMedication = false);
            }
          },
        ),
      ),
    );
  }

  Widget _providerDashboard(BuildContext context) => LocalProviderDashboard(
    role: _t(_role!.en, _role!.fa),
    name: _name!,
    affiliationLabel: _affiliationLabel,
    affiliation: _affiliation,
    icon: _roleIcon(_role!),
    showProfile: _tab == 0,
    onEditProfile: () =>
        _openPage(context, _t('Edit profile', 'ویرایش پروفایل'), _profilePage),
  );

  Widget _suppliedRoleHome(BuildContext context) {
    final role = _role!;
    final subtitle = switch (role) {
      _Role.pharmacy => 'اطلاعات حرفه‌ای و وضعیت مجوز داروخانه',
      _Role.industry => 'اطلاعات شرکت و دسترسی به گزارش‌های ایمنی',
      _Role.researcher => 'وابستگی سازمانی و دسترسی پژوهشی',
      _ => role.fa,
    };
    return _pageList(
      children: [
        Row(
          children: [
            Expanded(child: Text(role.fa, style: context.text.h1)),
            Icon(_roleIcon(role), color: context.colors.accent, size: 26),
          ],
        ),
        const SizedBox(height: 8),
        Text(subtitle, style: context.text.bodySmall),
        const SizedBox(height: 16),
        _panel(context, _name!, _affiliation.isEmpty ? role.fa : _affiliation),
        const SizedBox(height: 16),
        _verificationPanel(context, role),
        const SizedBox(height: 12),
        _careLink(context),
      ],
    );
  }

  Widget _suppliedFollowUp(BuildContext context) {
    return supplied.TelegramSectionBlock(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('پیگیری', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'موارد پیگیری، یادآوری‌های تمدید دارو و بیماران نیازمند پیگیری اینجا نمایش داده می‌شوند.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Spend spare vertical space on readable gaps, without crowding the keyboard.
  double _room(BuildContext context) {
    final free =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return ((free - 650) / 13).clamp(0.0, 20.0).toDouble();
  }

  Widget _pageList({Key? key, required List<Widget> children}) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(
        key: key,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
        children: children,
      ),
    ),
  );

  Widget _greeting(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_t('Home', 'خانه'), style: context.text.h1),
        const SizedBox(height: 18),
        Row(
          children: [
            CircleAvatar(
              radius: 31,
              backgroundColor: colors.accentContainer,
              foregroundColor: colors.accent,
              child: Icon(_roleIcon(_role!), size: 31),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t('Hello, $_name', 'سلام، $_name!'),
                    style: context.text.h3,
                  ),
                  Text(
                    _role == _Role.patient
                        ? _t(
                            'See your medication schedule for today.',
                            'برنامهٔ مصرف داروهای امروز را مرور کنید.',
                          )
                        : _t(_role!.en, _role!.fa),
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_role == _Role.patient)
          _referenceStrip(
            context,
            Icons.calendar_today_outlined,
            MaterialLocalizations.of(context).formatFullDate(DateTime.now()),
          ),
      ],
    );
  }

  Widget _referenceStrip(BuildContext context, IconData icon, String label) =>
      GlassSurface(
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.colors.accent),
              const SizedBox(width: 9),
              Expanded(child: Text(label, style: context.text.label)),
            ],
          ),
        ),
      );

  Widget _pill(Color color, {double size = 30}) =>
      AppIcon('pill', size: size, color: color);

  Widget _bottomBar(BuildContext context) {
    final selectedTab = _tab == 2 && _role == _Role.patient ? 1 : _tab;
    final entries = [
      (0, Icons.home_outlined, _t('Home', 'خانه')),
      if (_role == _Role.patient) ...[
        (1, Icons.medication_outlined, _t('Meds', 'داروها')),
      ] else ...[
        (
          1,
          Icons.groups_outlined,
          _hasPatientWorkspace
              ? _t('Patients', 'بیماران')
              : _t('Workspace', 'میز کار'),
        ),
      ],
      (3, Icons.smart_toy_outlined, _t('AI assistant', 'دستیار هوشمند')),
      if (_role == _Role.patient)
        (5, Icons.forum_outlined, _t('Conversations', 'گفت‌وگو'))
      else
        (2, Icons.forum_outlined, _t('Conversations', 'گفت‌وگو')),
      (4, Icons.person_outline, _t('Account', 'حساب')),
    ];
    return MedBottomNavBar(
      currentIndex: entries.indexWhere((entry) => entry.$1 == selectedTab),
      onTap: (position) => setState(() => _tab = entries[position].$1),
      items: [
        for (final (index, icon, label) in entries)
          MedNavItem(
            label: label,
            icon: icon,
            activeIcon: icon,
            artwork: index == 3 ? 'assistantChat' : null,
            touchKey: ValueKey('local-tab-$index'),
          ),
      ],
    );
  }

  void _openPage(
    BuildContext context,
    String title,
    WidgetBuilder content, {
    String Function()? localizedTitle,
    AppSection? section,
  }) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _sectionPage(
          section ?? _activeSection,
          Scaffold(
            appBar: AppBar(
              title: Builder(
                builder: (context) {
                  final english =
                      Localizations.localeOf(context).languageCode == 'en';
                  return Text(
                    localizedTitle?.call() ?? title,
                    maxLines: 2,
                    textDirection: english
                        ? TextDirection.ltr
                        : TextDirection.rtl,
                  );
                },
              ),
            ),
            body: SafeArea(
              child: Builder(
                builder: (context) => _pageList(children: [content(context)]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _workspace(
    BuildContext context, {
    required bool patient,
    bool account = false,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      Widget destination(IconData icon, String label, VoidCallback open) =>
          account
          ? _accountLink(context, icon, label, open)
          : _workspaceTile(
              context,
              (constraints.maxWidth - 8) / 2,
              icon,
              label,
              open,
            );
      final destinations = <Widget>[
        destination(
          Icons.person_outline,
          _t('Profile', 'پروفایل'),
          () => _openPage(
            context,
            _t('Profile', 'پروفایل'),
            _profilePage,
            section: AppSection.profile,
          ),
        ),
        destination(
          Icons.settings_outlined,
          _t('Settings', 'تنظیمات'),
          () => _openPage(
            context,
            _t('Settings', 'تنظیمات'),
            (context) => StatefulBuilder(
              builder: (context, refresh) => _settingsPage(context, refresh),
            ),
            localizedTitle: () => _t('Settings', 'تنظیمات'),
            section: AppSection.settings,
          ),
        ),
        if (patient) ...[
          if (account)
            _accountSection(context, _t('Daily care', 'مراقبت روزانه')),
          destination(
            Icons.notifications_none_rounded,
            _t('Reminders', 'یادآوری‌ها'),
            () => setState(() => _tab = 2),
          ),
          destination(
            Icons.edit_note_outlined,
            _t('Daily check-in', 'وضعیت روزانه'),
            () => _openPage(
              context,
              _t('Daily check-in', 'وضعیت روزانه'),
              (context) => StatefulBuilder(builder: _checkInPage),
            ),
          ),
          destination(
            Icons.history,
            _t('Activity history', 'سابقهٔ ثبت‌ها'),
            () => _openHistory(context),
          ),
        ],
      ];
      return account
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: destinations,
            )
          : Wrap(spacing: 8, runSpacing: 8, children: destinations);
    },
  );

  Widget _workspaceTile(
    BuildContext context,
    double width,
    IconData icon,
    String label,
    VoidCallback open,
  ) => SizedBox(
    width: width,
    child: supplied.Raised3D(
      margin: EdgeInsets.zero,
      borderRadius: 16,
      onTap: open,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          supplied.Soft3DIconBox(child: Icon(icon, size: 22)),
          const SizedBox(height: 6),
          Text(label, style: context.text.label, textAlign: TextAlign.center),
        ],
      ),
    ),
  );

  Widget _welcome(BuildContext context) => Column(
    children: [
      SizedBox(height: 28 + _room(context) * 2),
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.transparent,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Column(
            children: [
              const ClinicalArtFrame(child: DispensaryArt(width: 214)),
              const SizedBox(height: 8),
              GestureDetector(
                excludeFromSemantics: true,
                onTap: () => _tapBrand(context),
                child: Text(
                  'AI medsmarter',
                  textDirection: TextDirection.ltr,
                  style: context.text.h2.copyWith(fontSize: 34),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  'Medication reminders and care-team follow-up',
                  'یادآوری مصرف دارو و ارتباط با تیم درمان',
                ),
                style: context.text.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: 14 + _room(context)),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              style: _compactButton().copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
              ),
              icon: const Icon(Icons.login_rounded, size: 17),
              onPressed: () =>
                  _openPage(context, _t('Sign in', 'ورود'), _signInPage),
              label: Text(_t('Sign in', 'ورود')),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: _compactButton().copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
              ),
              onPressed: () => setState(() => _showRoles = true),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 17),
              label: Text(_t('Create local profile', 'ساخت پروفایل روی گوشی')),
            ),
          ],
        ),
      ),
    ],
  );

  ButtonStyle _compactButton() => const ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(104, 46)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    tapTargetSize: MaterialTapTargetSize.padded,
  );

  Widget _signInPage(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      const Center(child: CareArt(Motif.shield, width: 146)),
      const SizedBox(height: 18),
      Text(
        _t('Sign in to AI medsmarter', 'ورود به AI medsmarter'),
        style: context.text.h1,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 10),
      Text(
        _t(
          'Account sign-in requires a connection.',
          'برای ورود به حساب، اتصال سرویس لازم است.',
        ),
        textAlign: TextAlign.center,
        style: context.text.body,
      ),
      SizedBox(height: 22 + _room(context)),
      FieldFrame(
        label: _t('Mobile number', 'شمارهٔ همراه'),
        child: TextField(
          enabled: false,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.phone_android),
          ),
        ),
      ),
      SizedBox(height: 16 + _room(context)),
      FieldFrame(
        label: _t('Password', 'رمز عبور'),
        child: TextField(
          enabled: false,
          obscureText: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline),
          ),
        ),
      ),
      SizedBox(height: 16 + _room(context)),
      Align(
        child: FilledButton.icon(
          style: _compactButton(),
          onPressed: null,
          icon: const Icon(Icons.login_rounded),
          label: Text(_t('Sign in', 'ورود')),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () {
          setState(() => _showRoles = true);
          Navigator.of(context).pop();
        },
        child: Text(_t('Create local profile', 'ساخت پروفایل روی گوشی')),
      ),
    ],
  );

  Widget _assistant(BuildContext context) {
    if (hasPilot) return PilotPortal(_online, _role!.name, ai: true);
    if (widget.controller != null) {
      return GroundedAssistantScreen(
        title: _t('AI assistant', 'دستیار هوشمند'),
        available: false,
      );
    }
    return _pageList(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Center(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: context.colors.primaryContainer,
              child: AppIcon(
                'assistantChat',
                size: 36,
                color: context.colors.primary,
              ),
            ),
          ),
        ),
        _panel(
          context,
          _t('AI assistant', 'دستیار هوشمند'),
          _t(
            'The AI service is not connected.',
            'سرویس هوش مصنوعی هنوز متصل نیست.',
          ),
        ),
      ],
    );
  }

  Widget _monitoring(BuildContext context) {
    if (hasPilot)
      return ValueListenableBuilder<JsonMap?>(
        valueListenable: _online.monitor.state,
        builder: (c, data, _) {
          if (data == null) return const LinearProgressIndicator();
          final records = data['records'] as List? ?? [];
          final alerts = data['alerts'] as List? ?? [];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.monitor_heart_outlined),
              title: Text(_t('Monitoring and permissions', 'پایش و مجوزها')),
              subtitle: Text(
                data['error'] == true
                    ? _t(
                        'Refresh failed. Tap to retry.',
                        'به‌روزرسانی نشد. برای تلاش دوباره لمس کنید.',
                      )
                    : _t(
                        '${records.length} records · ${alerts.length} alerts',
                        '${records.length} پرونده · ${alerts.length} هشدار',
                      ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                c,
                MaterialPageRoute(builder: (_) => CarePage(_online)),
              ),
            ),
          );
        },
      );
    if (!_professional) {
      return _panel(
        context,
        _t('Medication safety', 'ایمنی دارو'),
        _t(
          'There are no connected reports.',
          'هنوز گزارشی از سرور دریافت نشده است.',
        ),
      );
    }
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_t(_role!.en, _role!.fa), style: context.text.h1),
        const SizedBox(height: 8),
        Text(
          _t('Patients with active consent', 'بیماران دارای رضایت فعال'),
          style: context.text.h3,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, icon, color) in [
              (
                _t('Consent', 'رضایت'),
                Icons.verified_user_outlined,
                colors.successContainer,
              ),
              (
                _t('Follow-up', 'پیگیری'),
                Icons.flag_outlined,
                colors.warningContainer,
              ),
              (
                _t('Unrecorded doses', 'مصرف ثبت نشده'),
                Icons.schedule_outlined,
                colors.dangerContainer,
              ),
            ])
              Chip(
                avatar: Icon(icon, size: 17),
                label: Text(label),
                backgroundColor: color,
              ),
          ],
        ),
        const SizedBox(height: 16),
        _panel(
          context,
          _t('No connected patients', 'هنوز بیماری متصل نشده است'),
          _t(
            'Monitoring requires a verified account and the patient’s permission.',
            'پایش به حساب تأییدشدهٔ تیم درمان و اجازهٔ بیمار نیاز دارد.',
          ),
        ),
      ],
    );
  }

  Widget _careLink(BuildContext context, {bool boxed = false}) =>
      _workspaceLink(
        context,
        Icons.forum_outlined,
        _t('Care team messages', 'گفت‌وگو با تیم درمان'),
        () => _openSuppliedCare(context),
        boxed: boxed,
      );

  Widget _reportsLink(BuildContext context, {bool boxed = false}) => hasPilot
      ? (_role != _Role.patient
            ? const SizedBox.shrink()
            : _workspaceLink(
                context,
                Icons.fact_check_outlined,
                _t('My saved reactions', 'عارضه‌های ذخیره‌شدهٔ من'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => _PrivateEvents(_online)),
                ),
                boxed: boxed,
              ))
      : _workspaceLink(
          context,
          Icons.report_outlined,
          _t('Adverse-event reports', 'گزارش عارضهٔ دارویی'),
          () => _openClinical(
            context,
            AdverseEventsScreen(
              drafts: _reportDrafts,
              onOpen: (context, id) =>
                  _openClinical(context, AdverseEventDetailScreen(id: id)),
            ),
          ),
          boxed: boxed,
        );

  void _openClinical(BuildContext context, Widget page) {
    if (widget.controller == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _sectionPage(
          page is SafetyScreen ||
                  page is AdverseEventsScreen ||
                  page is AdverseEventDetailScreen
              ? AppSection.safety
              : AppSection.clinical,
          Scaffold(appBar: AppBar(), body: page),
        ),
      ),
    );
  }

  Widget _accountPage(BuildContext context, bool patient) {
    if (_name == null || _role == null) {
      return Center(child: Text(_t('No profile', 'پروفایلی وجود ندارد')));
    }
    return Column(
      children: [
        GestureDetector(
          excludeFromSemantics: true,
          onTap: () => _tapBrand(context),
          child: _referenceStrip(
            context,
            Icons.medication_outlined,
            'AI medsmarter',
          ),
        ),
        const SizedBox(height: 12),
        _profileIdentity(context),
        if (hasPilot)
          ListenableBuilder(
            listenable: _online,
            builder: (context, _) => _online.user == null
                ? const SizedBox.shrink()
                : _accountLink(
                    context,
                    Icons.logout,
                    _t('Sign out of account', 'خروج از حساب'),
                    () {
                      setState(() => _tab = 0);
                      _online.logout();
                    },
                  ),
          ),
        if (hasPilot && _online.user?['role'] == 'patient')
          _accountLink(
            context,
            Icons.cloud_sync_outlined,
            _t('Health record sync', 'همگام‌سازی پرونده و داروها'),
            () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => CarePage(_online))),
          ),

        _accountLink(
          context,
          Icons.support_agent_rounded,
          _t('Contact support', 'تماس با پشتیبانی'),
          () => _openSupport(context),
        ),
        _accountSection(
          context,
          _t('Profile and preferences', 'پروفایل و تنظیمات'),
        ),
        _workspace(context, patient: patient, account: true),
        if (_useSupplied && patient && _medications.isNotEmpty)
          _accountLink(
            context,
            Icons.medication_outlined,
            'مدیریت داروهای ثبت‌شده',
            () => _openPage(
              context,
              'مدیریت داروها',
              (context) => StatefulBuilder(
                builder: (context, refresh) => Column(
                  children: [
                    for (final medicine in _medications)
                      ListTile(
                        title: Text(medicine),
                        trailing: IconButton(
                          tooltip: 'حذف از فهرست',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () async {
                            await _removeMedication(context, medicine);
                            if (context.mounted) refresh(() {});
                          },
                        ),
                      ),
                    if (unscheduledMedicines(_prefs, _medications).isNotEmpty)
                      _medicationDashboard(
                        context,
                        _takenKey,
                        refresh: refresh,
                      ),
                  ],
                ),
              ),
            ),
          ),
        _accountSection(context, _t('Care and privacy', 'درمان و حریم خصوصی')),
        _careLink(context, boxed: true),
        if (patient)
          _accountLink(
            context,
            Icons.lock_person_outlined,
            _t('Health record sharing', 'دسترسی به پروندهٔ سلامت'),
            () => _openPatientConsent(context),
          ),
        if (_professional)
          _accountLink(
            context,
            Icons.flag_outlined,
            _t('Follow-up', 'پیگیری'),
            () => _openPage(
              context,
              _t('Follow-up', 'پیگیری'),
              _suppliedFollowUp,
            ),
          ),
        if (hasPilot && patient) _reportsLink(context, boxed: true),
        if (_useSupplied && (!hasPilot || patient))
          _accountLink(
            context,
            Icons.health_and_safety_outlined,
            'ثبت عارضه دارویی',
            () => _openSuppliedReport(context),
          ),
        if (widget.controller != null) ...[
          _accountSection(context, _t('Clinical records', 'پروندهٔ بالینی')),
          _reportsLink(context, boxed: true),
          if (patient)
            for (final (icon, label, page) in [
              (
                Icons.folder_open,
                _t('Health record', 'پروندهٔ سلامت'),
                hasPilot
                    ? PilotPortal(_online, 'patient', record: true)
                    : const RecordsScreen(),
              ),
              (
                Icons.history,
                _t('Medication records', 'سوابق دارویی'),
                const TakingScreen(),
              ),
              (
                Icons.inventory_2_outlined,
                _t('Batch tracking', 'رهگیری سری ساخت'),
                const BatchesScreen(),
              ),
              (
                Icons.lock_person_outlined,
                _t('Care-team access', 'دسترسی تیم درمان'),
                const SharingScreen(),
              ),
              (
                Icons.shield_outlined,
                _t('Medication safety', 'ایمنی دارو'),
                const SafetyScreen(),
              ),
            ])
              _accountLink(
                context,
                icon,
                label,
                () => _openClinical(context, page),
              ),
        ],
        if (_isAdmin)
          _accountLink(
            context,
            Icons.hub_outlined,
            'اتصال سرور و دستیار',
            () => _openAssistantConnection(context),
          ),
        if (_isAdmin)
          _accountLink(
            context,
            Icons.admin_panel_settings_outlined,
            _t('Local owner preview', 'پنل آزمایشی مدیر'),
            () => _openOwnerPanel(context),
          ),
      ],
    );
  }

  Widget _accountSection(BuildContext context, String label) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(top: 22, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: context.text.h4.copyWith(
            color: context.colors.primaryInk,
            fontSize: 15,
          ),
        ),
      ),
    ),
  );

  Widget _workspaceLink(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback open, {
    bool boxed = false,
  }) {
    final tile = ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 12),
      minTileHeight: 52,
      leading: CircleAvatar(
        radius: 17,
        backgroundColor: Color.lerp(
          context.colors.surface,
          context.colors.primary,
          .09,
        ),
        child: Icon(icon, size: 20, color: context.colors.primaryInk),
      ),
      title: Text(
        label,
        style: context.text.label.copyWith(fontWeight: FontWeight.w600),
      ),
      trailing: Icon(
        Icons.navigate_next,
        size: 20,
        color: context.colors.textSecondary,
      ),
      onTap: open,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    );
    if (!boxed) return tile;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        child: tile,
      ),
    );
  }

  Widget _accountLink(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback open,
  ) => _workspaceLink(context, icon, label, open, boxed: true);

  Widget _profileIdentity(BuildContext context, {VoidCallback? onPhotoTap}) {
    final colors = context.colors;
    final photo = _profilePhoto;
    final avatar = CircleAvatar(
      radius: 30,
      backgroundColor: colors.surface,
      foregroundColor: colors.primary,
      foregroundImage: photo,
      child: photo == null ? const Icon(Icons.person_outline_rounded) : null,
    );
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            colors.primaryContainer,
            Color.lerp(colors.surface, colors.primaryContainer, .22)!,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          if (onPhotoTap == null)
            avatar
          else
            IconButton(
              tooltip: _t('Choose profile photo', 'انتخاب عکس پروفایل'),
              onPressed: onPhotoTap,
              padding: EdgeInsets.zero,
              icon: Stack(
                alignment: AlignmentDirectional.bottomEnd,
                children: [
                  avatar,
                  CircleAvatar(
                    radius: 9,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    child: const Icon(Icons.photo_camera_outlined, size: 12),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_name!, style: context.text.h2),
                Text(_t(_role!.en, _role!.fa), style: context.text.caption),
              ],
            ),
          ),
          if (MediaQuery.sizeOf(context).width > 340)
            CareArt(
              onPhotoTap == null ? Motif.identity : Motif.shield,
              width: 72,
            ),
        ],
      ),
    );
  }

  Future<void> _editAffiliation(BuildContext context) async {
    final role = _role;
    final name = _name;
    if (role == null || name == null) return;
    var draft = _affiliation;
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_affiliationLabel),
        content: Semantics(
          label: _affiliationLabel,
          child: TextFormField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.business_outlined),
            ),
            initialValue: draft,
            onChanged: (value) => draft = value,
            maxLength: 80,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_t('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(draft.trim()),
            child: Text(_t('Save', 'ذخیره')),
          ),
        ],
      ),
    );
    if (value == null || !mounted) return;
    final saved = await _saveProfile(name, role, affiliation: value);
    if (!mounted) return;
    if (saved) {
      setState(() => _affiliation = value);
    } else if (context.mounted) {
      _noticeUnavailable(
        context,
        _t('Profile could not be saved.', 'پروفایل ذخیره نشد.'),
      );
    }
  }

  Widget _profilePage(BuildContext context) {
    if (_name == null || _role == null) {
      return Center(child: Text(_t('No profile', 'پروفایلی وجود ندارد')));
    }
    return StatefulBuilder(
      builder: (context, refresh) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _profileIdentity(
            context,
            onPhotoTap: () async {
              await _pickProfilePhoto(context);
              if (context.mounted) refresh(() {});
            },
          ),
          _accountSection(context, _t('Personal information', 'اطلاعات شخصی')),
          Align(
            alignment: Alignment.center,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(168, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () async {
                await _editName(context);
                if (context.mounted) refresh(() {});
              },
              icon: const Icon(Icons.edit_outlined),
              label: Text(_t('Edit name', 'ویرایش نام')),
            ),
          ),
          if (_affiliation.isNotEmpty || _hasPatientWorkspace)
            _accountSection(
              context,
              _t('Professional information', 'اطلاعات حرفه‌ای'),
            ),
          if (_affiliation.isNotEmpty)
            _panel(context, _affiliationLabel, _affiliation),
          if (_hasPatientWorkspace)
            OutlinedButton.icon(
              onPressed: () async {
                await _editAffiliation(context);
                if (context.mounted) refresh(() {});
              },
              icon: const Icon(Icons.work_outline),
              label: Text(
                _t('Edit professional details', 'ویرایش اطلاعات حرفه‌ای'),
              ),
            ),
          SizedBox(height: 16 + _room(context)),
          _verificationPanel(context, _role!),
          SizedBox(height: 20 + _room(context)),
          _accountSection(
            context,
            _t('Profile on this device', 'پروفایل در این دستگاه'),
          ),
          _HoldToDelete(
            label: _t('Remove local profile', 'حذف پروفایل این گوشی'),
            hint: _t('Hold for 1 second', '۱ ثانیه نگه دارید'),
            enabled: !_saving,
            onConfirmed: () async {
              if (_saving) return;
              await _resetLocalProfile(context);
              if (context.mounted && _name == null) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Widget _settingsPage(BuildContext context, StateSetter refresh) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(child: CareArt(Motif.controls, width: 116 + _room(context))),
      _appearanceToolbar(
        context,
        onChanged: () => refresh(() {}),
        labeled: true,
      ),
      SizedBox(height: 18 + _room(context)),
      Text(_t('Color theme', 'رنگ‌بندی'), style: context.text.h3),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: 10,
          runSpacing: 14,
          children: [
            for (final palette in AppPalette.numbered)
              SizedBox(
                width: box.maxWidth < 280
                    ? box.maxWidth
                    : (box.maxWidth - 10) / 2,
                child: ChoiceChip(
                  showCheckmark: false,
                  selectedColor: context.colors.primaryContainer,
                  backgroundColor: context.colors.surface,
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  side: BorderSide(
                    color: _palette == palette
                        ? context.colors.primary
                        : Colors.transparent,
                    width: 1.5,
                  ),
                  label: Row(
                    children: [
                      Text(
                        palette.numberLabel(_english),
                        style: context.text.h4,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: Row(
                            children: [
                              for (final swatch in [
                                (paletteColors(palette, _dark).$1, 4),
                                (paletteColors(palette, _dark).$2, 3),
                                (paletteColors(palette, _dark).$3, 3),
                              ])
                                Expanded(
                                  flex: swatch.$2,
                                  child: Container(
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: swatch.$1,
                                      border: Border.all(
                                        width: .5,
                                        color: context.colors.border,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        _palette == palette
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 17,
                        color: _palette == palette
                            ? context.colors.primaryInk
                            : context.colors.textSecondary,
                      ),
                    ],
                  ),
                  selected: _palette == palette,
                  onSelected: (_) {
                    setState(() => _palette = palette);
                    widget.prefs?.setString('local.palette', palette.name);
                    refresh(() {});
                  },
                ),
              ),
          ],
        ),
      ),
      SizedBox(height: 18 + _room(context)),
      Text(_t('Text size', 'اندازهٔ نوشته'), style: context.text.h3),
      const SizedBox(height: 10),
      _panel(
        context,
        '${(_scale * 100).round()}%',
        _t('Medication schedule', 'برنامهٔ مصرف دارو'),
      ),

      Row(
        children: [
          Text('A', style: context.text.caption),
          Expanded(
            child: Slider(
              value: _scale,
              min: 0.9,
              max: 1.3,
              divisions: 4,
              label: '${(_scale * 100).round()}%',
              onChanged: (value) {
                setState(() => _scale = value);
                widget.prefs?.setDouble('local.scale', value);
                refresh(() {});
              },
            ),
          ),
          Text('A', style: context.text.h2),
        ],
      ),
    ],
  );

  Widget _medicationDashboard(
    BuildContext context,
    String takenKey, {
    StateSetter? refresh,
  }) {
    final managesList = _tab == 1;
    final colors = context.colors;
    if (managesList) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPilot) SafetyButton(_online, wide: true),
          TextButton(
            onPressed: () => _manage(context),
            child: const Text("Manage medication"),
          ),
          if (hasPilot)
            TextButton(
              onPressed: () => _archive(context),
              child: const Text("Medication history"),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.medication_outlined, color: colors.primary),
            title: Text(_t('Medications', 'داروها'), style: context.text.h1),
            subtitle: Text(_t('Medication list', 'فهرست داروها')),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            onPressed: _savingMedication ? null : () => _addMedication(context),
            label: Text(_t('Add medication', 'افزودن دارو')),
          ),
          const SizedBox(height: 14),
          if (_medications.isEmpty)
            _panel(
              context,
              _t('No medications recorded', 'دارویی ثبت نشده است'),
              _t(
                'Add a medication to set its dose times.',
                'ابتدا دارو را اضافه کنید. سپس ساعت مصرف را تعیین کنید.',
              ),
            ),
          for (final medicine in _medications)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.border),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: _pill(colors.accent, size: 23),
                  ),
                  title: Text(medicine, style: context.text.h4),
                  subtitle: Text(
                    [
                      if (doseAmount(_prefs, medicine) case final String amount)
                        amount,
                      scheduledDoseTimes(context, _prefs, medicine) ??
                          _t('Dose and reminders', 'دوز و یادآوری'),
                    ].join(' · '),
                  ),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => DoseScheduleScreen(
                          medicine: medicine,
                          prefs: _prefs,
                        ),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                  trailing: PopupMenuButton<String>(
                    tooltip: _t('Medication options', 'گزینه‌های دارو'),
                    onSelected: (_) => _removeMedication(context, medicine),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(_t('Remove from list', 'حذف از فهرست')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }
    final selections = _pendingTaken ?? _taken;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceSunken,
            border: Border.all(color: colors.border.withValues(alpha: 0.28)),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _t('Today’s meds', 'داروهای امروز'),
                    style: context.text.h3.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_medications.isEmpty)
                  Text(
                    _t('No medications recorded', 'دارویی ثبت نشده است'),
                    style: context.text.body.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                for (final medication in unscheduledMedicines(
                  _prefs,
                  _medications,
                ))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(18),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: CheckboxListTile(
                          secondary: _pill(colors.accent, size: 39),
                          checkboxShape: const CircleBorder(),
                          checkboxScaleFactor: 1.2,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          title: Align(
                            alignment: context.isRtl
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Text(
                              medication,
                              textDirection: Directionality.of(context),
                              style: context.text.h4.copyWith(fontSize: 20),
                            ),
                          ),
                          value: selections.contains(medication),
                          onChanged: _savingMedication
                              ? null
                              : (selected) {
                                  final next = {...selections};
                                  if (selected == true) {
                                    next.add(medication);
                                  } else {
                                    next.remove(medication);
                                  }
                                  setState(() => _pendingTaken = next);
                                  refresh?.call(() {});
                                },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Directionality(
          textDirection: TextDirection.ltr,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _palette == AppPalette.sage
                  ? const Color(0xFFCF553F)
                  : null,
              textStyle: context.text.button.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: Icon(
              _medications.isEmpty ? Icons.add : Icons.check_rounded,
              size: 25,
            ),
            iconAlignment: IconAlignment.end,
            onPressed: _savingMedication
                ? null
                : _medications.isEmpty
                ? () => _addMedication(context)
                : _pendingTaken == null
                ? null
                : () async {
                    await _recordTaken(context, takenKey, selections);
                    if (context.mounted) refresh?.call(() {});
                  },
            label: Text(
              _medications.isEmpty
                  ? _t('Add medication', 'افزودن دارو')
                  : _t('Mark taken', 'ثبت مصرف'),
              textDirection: Directionality.of(context),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _recordTaken(
    BuildContext context,
    String key,
    Set<String> values,
  ) async {
    setState(() => _savingMedication = true);
    try {
      final prefs = _prefs;
      final saved =
          prefs == null || await prefs.setStringList(key, values.toList());
      if (!mounted) return;
      if (saved && _loadedTakenKey == key) {
        setState(() {
          _taken = values;
          _pendingTaken = null;
        });
      }
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              saved
                  ? _t('Medication intake saved', 'مصرف دارو ثبت شد')
                  : _t('Could not save', 'ذخیره انجام نشد'),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _savingMedication = false);
    }
  }

  Future<void> _archive(BuildContext c) async {
    try {
      final r = await _online.call('medication_history', {});
      if (!c.mounted) return;
      await showDialog<void>(
        context: c,
        builder: (d) => AlertDialog(
          title: const Text('سابقهٔ تغییرات دارو'),
          scrollable: true,
          content: Column(
            children: [
              if ((r['items'] as List).isEmpty)
                const Text('هنوز تغییری ثبت نشده است.'),
              for (final v in r['items'])
                ListTile(
                  title: Text("${v['drug']} • ${v['action']}"),
                  subtitle: Text(
                    "${v['amount']} • ${DateTime.fromMillisecondsSinceEpoch(v['ts'] * 1000).toLocal()}",
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('بستن'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (c.mounted)
        _noticeUnavailable(c, 'دریافت تاریخچه ممکن نشد. اتصال را بررسی کنید.');
    }
  }

  Future<void> _manage(BuildContext c, [(String, int)? direct]) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final choice =
        direct ??
        await showModalBottomSheet<(String, int)>(
          context: c,
          showDragHandle: true,
          builder: (d) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                if (_medications.isEmpty)
                  const ListTile(title: Text('اول دارو را اضافه کنید.')),
                for (final n in _medications)
                  ListTile(
                    title: Text(n),
                    subtitle: const Text('ویرایش مشخصات'),
                    onTap: () => Navigator.pop(d, (n, 0)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'برنامه مصرف',
                          icon: const Icon(Icons.schedule),
                          onPressed: () => Navigator.pop(d, (n, 1)),
                        ),
                        IconButton(
                          tooltip: 'قطع دارو',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => Navigator.pop(d, (n, 2)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
    if (choice == null || !c.mounted || prefs != _prefs) return;
    final old = choice.$1;
    if (choice.$2 == 2) {
      await _removeMedication(c, old);
      return;
    }
    if (choice.$2 == 1) {
      await Navigator.push(
        c,
        MaterialPageRoute(
          builder: (_) => DoseScheduleScreen(medicine: old, prefs: prefs),
        ),
      );
      if (mounted) setState(() {});
      return;
    }
    const labels = {
      'name': 'نام دارو',
      'generic': 'نام ژنریک',
      'brand': 'نام تجاری',
      'strength': 'قدرت و واحد',
      'doseAmount': 'مقدار مصرف با واحد',
      'reason': 'علت مصرف',
      'notes': 'توضیحات',
      'origin': 'منبع تغییر یا نام تجویزکننده',
    };
    final values = {
      for (final k in labels.keys)
        k: k == 'name' ? old : prefs.getString('local.$k.$old') ?? '',
    };
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: const Text('ویرایش ثبت شخصی'),
        content: Column(
          children: [
            const Text(
              'این ثبت نسخهٔ پزشک را تغییر نمی‌دهد. برای تغییر درمان با متخصص مشورت کنید.',
            ),
            for (final e in labels.entries)
              TextFormField(
                initialValue: values[e.key],
                maxLength: 100,
                decoration: InputDecoration(labelText: e.value),
                onChanged: (v) => values[e.key] = v.trim(),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
    if (ok != true || !c.mounted || prefs != _prefs) return;
    final name = values.remove('name')!;
    if (name.isEmpty || name != old && _medications.contains(name)) {
      _noticeUnavailable(c, 'نام خالی یا تکراری است.');
      return;
    }
    if (values['origin']!.isEmpty) values['origin'] = 'ثبت شخصی بیمار';
    try {
      if (old != name) {
        for (final k in [
          'doseMode',
          'doseStart',
          'doseInterval',
          'doseEnd',
          'doseDays',
          'doseAlerts',
          'reminder',
          'doseForm',
          'doseBegin',
          'muted',
        ]) {
          final v = prefs.get('local.$k.$old');
          final key = 'local.$k.$name';
          if (v is String) await prefs.setString(key, v);
          if (v is int) await prefs.setInt(key, v);
          if (v is bool) await prefs.setBool(key, v);
          if (v is List) await prefs.setStringList(key, v.cast<String>());
        }
      }
      for (final e in values.entries) {
        if (!await prefs.setString('local.${e.key}.$name', e.value))
          throw StateError('save');
      }
      final meds = [for (final n in _medications) n == old ? name : n];
      if (!await prefs.setStringList('local.medications', meds))
        throw StateError('save');
      if (old != name)
        for (final k in [
          ...values.keys,
          'doseMode',
          'doseStart',
          'doseInterval',
          'doseEnd',
          'doseDays',
          'doseAlerts',
          'reminder',
          'doseForm',
          'doseBegin',
          'muted',
        ]) {
          await prefs.remove('local.$k.$old');
        }
      await syncDoseAlerts(prefs, _english);
      if (mounted && prefs == _prefs) setState(() => _medications = meds);
    } catch (_) {
      if (c.mounted)
        _noticeUnavailable(c, 'ذخیره کامل نشد. اطلاعات را بررسی کنید.');
    }
  }

  Future<void> _removeMedication(
    BuildContext context,
    String medication,
  ) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Remove from list?', 'از فهرست حذف شود؟')),
        content: Text(medication),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('Remove', 'حذف')),
          ),
        ],
      ),
    );
    if (!context.mounted || remove != true) return;
    final next = _medications.where((name) => name != medication).toList();
    final prefs = _prefs;
    if (prefs != null &&
        !await prefs.setStringList('local.medications', next)) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Could not update list', 'فهرست به‌روز نشد')),
          ),
        );
      return;
    }
    await prefs?.remove('$_reminderPrefix$medication');
    await prefs?.remove(doseAmountKey(medication));
    await prefs?.remove(_doseFormKey(medication));
    await prefs?.remove(doseAlertsKey(medication));
    await clearDoseSchedule(prefs, medication);
    for (final k in [
      'generic',
      'brand',
      'strength',
      'reason',
      'notes',
      'origin',
      'doseBegin',
      'muted',
    ]) {
      await prefs?.remove('local.$k.$medication');
    }
    await syncDoseAlerts(prefs, _english);
    if (mounted) setState(() => _medications = next);
  }

  Future<void> _addMedication(BuildContext context) async {
    var name = '';
    final medication = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('Add medication', 'افزودن دارو')),
        content: FieldFrame(
          label: _t('Medication name', 'نام دارو'),
          child: TextField(
            autofocus: true,
            maxLength: 100,
            decoration: InputDecoration(),
            onChanged: (value) => name = value.trim(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_t('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () {
              if (name.isNotEmpty) Navigator.of(dialogContext).pop(name);
            },
            child: Text(_t('Save', 'ذخیره')),
          ),
        ],
      ),
    );
    if (!mounted || medication == null || _medications.contains(medication))
      return;
    setState(() => _medications = [..._medications, medication]);
    await _prefs?.setStringList('local.medications', _medications);
  }

  Widget _appearanceToolbar(
    BuildContext context, {
    VoidCallback? onChanged,
    bool labeled = false,
  }) {
    final colors = context.colors;
    Widget group(List<Widget> children) => DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          textDirection: TextDirection.ltr,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
    Widget language(bool english, String label) => TextButton(
      style: TextButton.styleFrom(
        backgroundColor: _english == english ? colors.primary : null,
        foregroundColor: _english == english
            ? colors.onPrimary
            : colors.textPrimary,
        minimumSize: const Size(57, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        textStyle: context.text.button.copyWith(fontSize: 16),
      ),
      onPressed: () {
        _language(english);
        onChanged?.call();
      },
      child: Text(label),
    );
    if (labeled) {
      Widget line(IconData icon, String text, Widget options) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 21, color: colors.primaryInk),
                const SizedBox(width: 8),
                Flexible(child: Text(text, style: context.text.h4)),
              ],
            ),
            options,
          ],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(
            Icons.language_outlined,
            _t('Language', 'زبان برنامه'),
            group([language(false, 'فارسی'), language(true, 'EN')]),
          ),
        ],
      );
    }
    return Wrap(
      textDirection: TextDirection.ltr,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 8,
      children: [
        group([language(false, 'فارسی'), language(true, 'EN')]),
      ],
    );
  }

  void _language(bool value) {
    setState(() => _english = value);
    widget.controller?.setLocale(Locale(value ? 'en' : 'fa'));
    syncDoseAlerts(_prefs, value);
    widget.prefs?.setBool('local.english', value);
  }

  Widget _verificationPanel(BuildContext context, _Role role) {
    final identity = _t('Personal identity', 'هویت فردی');
    final provider = _t(
      'Official identity provider',
      'دولت من یا مرجع رسمی جایگزین',
    );
    final steps = <(String, String)>[
      (identity, provider),
      if (role == _Role.physician || role == _Role.pharmacist) ...[
        (
          _t('Professional registration', 'عضویت حرفه‌ای'),
          _t('Medical Council', 'سازمان نظام پزشکی'),
        ),
        (
          _t('Licence status', 'اعتبار پروانه'),
          _t('Issuing authority', 'مرجع صادرکنندهٔ پروانه'),
        ),
      ],
      if (role == _Role.pharmacy) ...[
        (
          _t('Pharmacy licence', 'مجوز داروخانه'),
          _t('Issuing authority', 'مرجع صادرکنندهٔ مجوز'),
        ),
        (
          _t('Manager affiliation', 'سمت مدیر'),
          _t('Pharmacy confirmation', 'تأیید داروخانه'),
        ),
      ],
      if (role == _Role.industry) ...[
        (
          _t('Company licence', 'مجوز شرکت'),
          _t('Issuing authority', 'مرجع صادرکنندهٔ مجوز'),
        ),
        (
          _t('Representative authority', 'سمت نماینده'),
          _t('Company confirmation', 'تأیید شرکت'),
        ),
      ],
      if (role == _Role.researcher)
        (
          _t('Institutional affiliation', 'وابستگی پژوهشی'),
          _t('University or research institution', 'دانشگاه یا مؤسسهٔ پژوهشی'),
        ),
    ];
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t('Verification steps', 'مراحل تأیید'),
              style: context.text.label,
            ),
            for (final (title, authority) in steps)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: context.text.label),
                          Text(
                            '$authority · ${_t('Pending', 'در انتظار تأیید')}',
                            style: context.text.caption,
                          ),
                        ],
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

  Widget _panel(BuildContext context, String title, String body) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.text.h4),
              const SizedBox(height: 8),
              Text(
                body,
                style: context.text.body.copyWith(
                  height: 1.65,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _roleChoice(BuildContext context, _Role role) {
    final selected = _selectedRegistrationRole == role;
    final colors = context.colors;
    return GlassCard(
      color: selected
          ? Color.lerp(colors.surface, colors.primary, .22)
          : colors.surface,
      margin: const EdgeInsets.only(bottom: 7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: selected ? colors.accent : colors.border),
      ),
      child: ListTile(
        dense: true,
        minTileHeight: 64,
        minVerticalPadding: 4,
        selected: selected,
        leading: CircleAvatar(
          radius: 21,
          backgroundColor: colors.accentContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(_roleIcon(role), size: 20),
        ),
        title: Text(
          role == _Role.industry
              ? _t('Industry', 'صنعت')
              : _t(role.en, role.fa),
          style: context.text.h4,
        ),
        trailing: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: colors.accent,
          size: 19,
        ),
        onTap: () => setState(() => _selectedRegistrationRole = role),
      ),
    );
  }

  static const _publicRegistrationChoices = [
    _Role.patient,
    _Role.physician,
    _Role.pharmacist,
    _Role.industry,
  ];

  InputDecoration _registrationInput(
    BuildContext context,
    String label, {
    String? example,
  }) => InputDecoration(
    prefixIcon: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Icon(
        example != null
            ? Icons.badge_outlined
            : label == _affiliationLabel
            ? Icons.business_outlined
            : Icons.person_outline_rounded,
        size: 22,
      ),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  );

  List<Widget> _registration(BuildContext context) => [
    if (_role == null) ...[
      Center(child: CareArt(Motif.team, width: 110 + _room(context) * 2)),
      SizedBox(height: 14 + _room(context) * .65),
      Text(
        _t('Choose your account type', 'نوع حساب خود را انتخاب کنید'),
        style: context.text.h1,
      ),
    ] else
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _t('Create your profile', 'ساخت پروفایل'),
                  style: context.text.h1,
                ),
              ),
              const CareArt(Motif.identity, width: 82),
            ],
          ),
        ),
      ),
    SizedBox(height: 14 + _room(context) * .65),
    if (_role == null) ...[
      for (final choice in _publicRegistrationChoices)
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: _roleChoice(context, choice),
          ),
        ),
      SizedBox(height: 16 + _room(context) * .6),
      Align(
        alignment: Alignment.center,
        child: FilledButton.icon(
          style: _compactButton().copyWith(
            minimumSize: const WidgetStatePropertyAll(Size(180, 48)),
          ),
          onPressed: _selectedRegistrationRole == null
              ? null
              : () => setState(() => _role = _selectedRegistrationRole),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(_t('Continue', 'ادامه')),
        ),
      ),
    ] else
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: Material(
            elevation: 2,
            shadowColor: context.colors.scrim.withValues(alpha: .16),
            surfaceTintColor: Colors.transparent,
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _roleIcon(_role!),
                          size: 23,
                          color: context.colors.primaryInk,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _t(_role!.en, _role!.fa),
                            style: context.text.h3,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14 + _room(context) * .65),
                    FieldFrame(
                      label: _t('Name', 'نام'),
                      child: TextFormField(
                        controller: _nameField,
                        maxLength: 80,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                        decoration: _registrationInput(
                          context,
                          _t('Name', 'نام'),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? _t('Enter a name', 'نام را وارد کنید')
                            : null,
                      ),
                    ),
                    SizedBox(height: 16 + _room(context) * .6),
                    FieldFrame(
                      label: _t('Identity code', 'شناسهٔ هویت'),
                      note: _t(
                        'Enter TEST-01',
                        'کد \u2066TEST-01\u2069 را وارد کنید.',
                      ),
                      child: TextFormField(
                        controller: _testIdField,
                        decoration: _registrationInput(
                          context,
                          _t('Identity code', 'شناسهٔ هویت'),
                          example: 'TEST-01',
                        ),
                        validator: (value) =>
                            value?.trim().toUpperCase() == 'TEST-01'
                            ? null
                            : _t('Enter TEST-01', 'TEST-01 را وارد کنید'),
                      ),
                    ),
                    if (_role != _Role.patient) ...[
                      SizedBox(height: 16 + _room(context) * .6),
                      FieldFrame(
                        label: _affiliationLabel,
                        child: TextFormField(
                          controller: _affiliationField,
                          maxLength: 100,
                          buildCounter: (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          decoration: _registrationInput(
                            context,
                            _affiliationLabel,
                          ),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? _t(
                                  'Fill in this field',
                                  'این بخش را تکمیل کنید',
                                )
                              : null,
                        ),
                      ),
                      SizedBox(height: 16 + _room(context) * .5),
                      FieldFrame(
                        label: _roleIdentifierLabel,
                        note: _t(
                          'Enter TEST-02',
                          'کد \u2066TEST-02\u2069 را وارد کنید.',
                        ),
                        child: TextFormField(
                          controller: _roleCodeField,
                          decoration: _registrationInput(
                            context,
                            _roleIdentifierLabel,
                            example: 'TEST-02',
                          ),
                          validator: (value) =>
                              value?.trim().toUpperCase() == 'TEST-02'
                              ? null
                              : _t('Enter TEST-02', 'TEST-02 را وارد کنید'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.center,
                      child: FilledButton.icon(
                        icon: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 19,
                        ),
                        style: _compactButton().copyWith(
                          minimumSize: const WidgetStatePropertyAll(
                            Size(180, 48),
                          ),
                        ),
                        onPressed: _saving
                            ? null
                            : () async {
                                if (!_form.currentState!.validate()) return;
                                final name = _nameField.text.trim();
                                final role = _role!;
                                setState(() => _saving = true);
                                try {
                                  final affiliation = role == _Role.patient
                                      ? ''
                                      : _affiliationField.text.trim();
                                  final saved = await _saveProfile(
                                    name,
                                    role,
                                    affiliation: affiliation,
                                  );
                                  if (!context.mounted) return;
                                  if (!saved) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          _t(
                                            'Could not save profile',
                                            'پروفایل ذخیره نشد',
                                          ),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  _testIdField.clear();
                                  _roleCodeField.clear();
                                  setState(() {
                                    _name = name;
                                    _affiliation = affiliation;
                                  });
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        label: Text(_t('Create profile', 'ساخت پروفایل')),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        style: _compactButton().copyWith(
                          minimumSize: const WidgetStatePropertyAll(
                            Size(180, 48),
                          ),
                        ),
                        onPressed: _saving
                            ? null
                            : () => setState(() => _role = null),
                        child: Text(_t('Change selection', 'تغییر انتخاب')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
  ];
}

class _HoldToDelete extends StatefulWidget {
  const _HoldToDelete({
    required this.label,
    required this.hint,
    required this.enabled,
    required this.onConfirmed,
  });

  final String label;
  final String hint;
  final bool enabled;
  final VoidCallback onConfirmed;

  @override
  State<_HoldToDelete> createState() => _HoldToDeleteState();
}

class _HoldToDeleteState extends State<_HoldToDelete>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(seconds: 1);
  late final _progress = AnimationController(vsync: this, duration: _duration);

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      hint: widget.hint,
      excludeSemantics: true,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          if (widget.enabled)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(() => LongPressGestureRecognizer(duration: _duration), (
                  recognizer,
                ) {
                  recognizer.onLongPressDown = (_) {
                    _progress.forward(from: 0);
                  };
                  recognizer.onLongPressCancel = _progress.reset;
                  recognizer.onLongPress = () {
                    _progress.reset();
                    widget.onConfirmed();
                  };
                  recognizer.onLongPressEnd = (_) => _progress.reset();
                }),
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.danger.withValues(alpha: .55)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (context, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _progress.value,
                      child: ColoredBox(color: colors.dangerContainer),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: context.text.label.copyWith(
                          color: colors.danger,
                        ),
                      ),
                      Text(
                        widget.hint,
                        textAlign: TextAlign.center,
                        style: context.text.bodySmall,
                      ),
                    ],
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

class _PrivateEvents extends StatefulWidget {
  const _PrivateEvents(this.session);
  final PilotSession session;
  @override
  State<_PrivateEvents> createState() => _PrivateEventsState();
}

class _PrivateEventsState extends State<_PrivateEvents> {
  late final owner = widget.session.user;
  late Future<JsonMap> entries = widget.session.call('my_events', {});
  void reload() =>
      setState(() => entries = widget.session.call('my_events', {}));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('عارضه‌های من'),
      actions: [IconButton(onPressed: reload, icon: const Icon(Icons.refresh))],
    ),
    body: ListenableBuilder(
      listenable: widget.session,
      builder: (c, _) => widget.session.user != owner
          ? const SizedBox.shrink()
          : FutureBuilder<JsonMap>(
              future: entries,
              builder: (c, s) {
                if (s.hasError)
                  return Center(
                    child: TextButton(
                      onPressed: reload,
                      child: const Text('بارگذاری نشد؛ تلاش دوباره'),
                    ),
                  );
                if (!s.hasData)
                  return const Center(child: CircularProgressIndicator());
                final list = s.data!['items'] as List;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'خصوصی · نگهداری تا ۷ روز · بدون ارسال به پزشک یا مرجع رسمی',
                    ),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('هنوز عارضه‌ای ذخیره نشده است.'),
                      ),
                    for (final item in list)
                      Card(
                        child: ListTile(
                          title: Text(item['drug']),
                          subtitle: Text(item['description']),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              final yes = await showDialog<bool>(
                                context: c,
                                builder: (d) => AlertDialog(
                                  title: const Text('این گزارش حذف شود؟'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(d, false),
                                      child: const Text('انصراف'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(d, true),
                                      child: const Text('حذف'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes != true ||
                                  !mounted ||
                                  owner != widget.session.user)
                                return;
                              try {
                                await widget.session.call('delete_event', {
                                  'id': item['id'],
                                });
                                if (mounted) reload();
                              } catch (_) {
                                if (c.mounted)
                                  ScaffoldMessenger.of(c).showSnackBar(
                                    const SnackBar(
                                      content: Text('حذف انجام نشد'),
                                    ),
                                  );
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    ),
  );
}
