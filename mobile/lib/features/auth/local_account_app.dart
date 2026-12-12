import '../../ui/medsmarter_ui_kit.dart';

import 'dart:ui' as ui;

import '../../components/glass_surface.dart';
import '../../medsmarter_ui.dart' as supplied;

import 'dart:convert';

import 'package:flutter/material.dart';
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
import '../records/messages_screen.dart';
import '../records/adverse_events_screen.dart';
import '../drugs/drug_screens.dart';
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
  late bool _english = widget.prefs?.getBool('local.english') ?? false;
  late bool _dark = widget.prefs?.getBool('local.dark') ?? true;
  late AppPalette _palette = paletteFromName(
    widget.prefs?.getString('local.palette') ?? 'teal',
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
      widget.prefs?.getStringList('local.medications') ?? [];
  String? _loadedTakenKey;
  Set<String> _taken = {};

  Map<String, String> _readProfile() {
    final prefs = widget.prefs;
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
    final prefs = widget.prefs;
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
      builder: (context) => _glassDialog(
        AlertDialog(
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
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(_t('Remove', 'حذف')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _saving = true);
    try {
      final prefs = widget.prefs;
      if (prefs != null) {
        final keys = prefs.getKeys().where(
          (key) =>
              const {
                'local.profile',
                'local.name',
                'local.role',
                'local.isAdmin',
                supportDraftKey,
                'local.medications',
              }.contains(key) ||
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
      _nameField.clear();
      _affiliationField.clear();
      _checkIn.clear();
      setState(() {
        _name = null;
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
      builder: (dialogContext) => _glassDialog(
        AlertDialog(
          title: Text(_t('Edit display name', 'ویرایش نام نمایشی')),
          content: TextFormField(
            initialValue: draft,
            autofocus: true,
            maxLength: 80,
            onChanged: (value) => draft = value.trim(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(_t('Cancel', 'انصراف')),
            ),
            FilledButton(
              onPressed: () {
                if (draft.isNotEmpty) Navigator.of(dialogContext).pop(draft);
              },
              child: Text(_t('Save', 'ذخیره')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || name == null) return;
    if (await _saveProfile(name, _role!) && mounted) {
      setState(() => _name = name);
    }
  }

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  String get _takenKey => 'local.taken.$_today';

  void _openHistory(BuildContext context) {
    final prefs = widget.prefs;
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
              padding: const EdgeInsets.all(22),
              children: [
                if (dates.isEmpty)
                  _panel(
                    context,
                    _t('No records yet', 'هنوز سابقه‌ای ثبت نشده'),
                    _t(
                      'Saved check-ins and medication confirmations appear here.',
                      'وضعیت‌های روزانه و مصرف دارو پس از ثبت اینجا نمایش داده می‌شوند.',
                    ),
                  ),
                for (final date in dates) ...[
                  const SizedBox(height: 12),
                  Text(
                    MaterialLocalizations.of(
                      context,
                    ).formatFullDate(DateTime.tryParse(date) ?? DateTime.now()),
                    style: context.text.h3,
                  ),
                  const SizedBox(height: 8),
                  if (doseHistory(prefs, date) case final rows
                      when rows.isNotEmpty)
                    _panel(
                      context,
                      _t('Scheduled doses', 'نوبت‌های زمان‌بندی‌شده'),
                      rows.join('\n'),
                    ),
                  if (prefs?.getString('local.checkin.$date')
                      case final String note)
                    _panel(context, _t('Daily check-in', 'وضعیت روزانه'), note),
                  if (prefs?.getStringList('local.taken.$date')
                      case final List<String> taken)
                    if (taken.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _panel(
                        context,
                        _t(
                          'Recorded as taken',
                          'داروهای ثبت‌شده به‌عنوان مصرف‌شده',
                        ),
                        taken.join('\n'),
                      ),
                    ],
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
      _checkIn.text = widget.prefs?.getString('local.checkin.$day') ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _checkIn,
          maxLength: 500,
          minLines: 3,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: _t('How are you feeling today?', 'امروز حالت چطور است؟'),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _savingCheckIn
              ? null
              : () async {
                  final value = _checkIn.text.trim();
                  if (value.isEmpty) return;
                  refresh(() => _savingCheckIn = true);
                  try {
                    final saved =
                        await widget.prefs?.setString(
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
          child: Text(_t('Save check-in', 'ذخیرهٔ وضعیت')),
        ),
        const SizedBox(height: 12),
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
      'Test professional registration number',
      'شمارهٔ آزمایشی نظام پزشکی',
    ),
    _Role.pharmacy => _t(
      'Test pharmacy licence number',
      'شمارهٔ آزمایشی مجوز داروخانه',
    ),
    _Role.industry => _t('Test company identifier', 'شناسهٔ آزمایشی شرکت'),
    _Role.researcher => _t(
      'Test institution identifier',
      'شناسهٔ آزمایشی مؤسسه',
    ),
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
    title: 'med smarter',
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
        child: AppBackdrop(child: child!),
      ),
    ),
    home: Builder(
      builder: (context) {
        final account = _name != null && _role != null;
        final patient = _role == _Role.patient;
        final takenKey = _takenKey;
        if (_loadedTakenKey != takenKey) {
          _taken = (widget.prefs?.getStringList(takenKey) ?? []).toSet();
          _loadedTakenKey = takenKey;
          _pendingTaken = null;
        }
        if (_useSupplied)
          return _suppliedRoot(context, account: account, patient: patient);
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
                                prefs: widget.prefs,
                                medicines: _medications,
                                today: _today,
                                compact: true,
                                onChanged: () {
                                  if (mounted) setState(() {});
                                },
                              ),
                              if (_medications.isEmpty ||
                                  unscheduledMedicines(
                                    widget.prefs,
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
                                      prefs: widget.prefs,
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

  Widget _sectionPage(AppSection section, Widget child) => Theme(
    data: _suppliedTheme(_dark, section: section),
    child: AppBackdrop(child: child),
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
          primary: dark ? tokens.accent : tokens.primary,
          onPrimary: tokens.onPrimary,
          mintSoft: tokens.primaryContainer,
          mintBubbleTop: tokens.primaryContainer,
          glassBorder: tokens.borderControl,
          mintBubbleBottom: tokens.accentContainer,
          primaryTop: tokens.primary,
          primaryBottom: Color.lerp(tokens.primary, Colors.black, 0.14),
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
        body: KeyedSubtree(
          key: ValueKey((_showRoles, _role)),
          child: _authRoot(context),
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
      body: body,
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
    if (_openingOwner) return;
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
      if (!_isAdmin && !await unlockLocalOwner(context, widget.prefs)) return;
      if (!mounted || !context.mounted) return;
      setState(() => _isAdmin = true);
      await _openOwnerPanel(context);
    } finally {
      _openingOwner = false;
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
                        prefs: widget.prefs,
                        drafts: _ownerCareDrafts,
                      ),
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    setState(() => _isAdmin = false);
                    Navigator.of(context).pop();
                  },
                  child: Text(_t('Lock the panel', 'قفل کردن پنل')),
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
        LocalCareChat(
          category: CareDirectoryCategory.support,
          english: _english,
          prefs: widget.prefs,
          drafts: _localCareDrafts.putIfAbsent(
            CareDirectoryCategory.support,
            () => [],
          ),
          initialText: _localCareDrafts[CareDirectoryCategory.support]!.isEmpty
              ? widget.prefs?.getString(supportDraftKey)
              : null,
          persistDraft: (text) async =>
              await widget.prefs?.setString(supportDraftKey, text) ?? false,
          shareDraft: (text) => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => SupportDraftScreen(
                prefs: widget.prefs,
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
    final knowledge = assistantKnowledge(widget.prefs);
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
          AssistantConnectionScreen(prefs: widget.prefs),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Answers from the source the user connected on their own server; nothing is invented when the source has no match.
  void _askAssistantLocally(String question) {
    final knowledge = assistantKnowledge(widget.prefs);
    final source = assistantSource(widget.prefs);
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
              ? 'برای پاسخ دادن، ابتدا در «اتصال سرور و دستیار» آدرس سرور و منبع آموزشی خود را وصل کنید.'
              : groundedReply(knowledge, question),
          time: time,
          sourceTitle: knowledge == null || source == null
              ? null
              : assistantSourceLabel(source),
          disclaimerText: knowledge == null ? null : 'پاسخ فقط از منبع متصل‌شدهٔ شما استخراج شده است و جای مشاورهٔ پزشک یا داروساز را نمی‌گیرد.',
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
              onSubmitReport: (_, __) => _noticeUnavailable(
                context,
                'ارسال گزارش به اتصال سرویس نیاز دارد.',
              ),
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

  Widget _careDirectory(BuildContext context) => LocalCareDirectory(
    categories: _careCategories,
    english: _english,
    openSupport: () => _openSupport(context),
    prefs: widget.prefs,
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
            (form) =>
                form.name == widget.prefs?.getString(_doseFormKey(medicine)),
          )
          .firstOrNull ??
      supplied.MedicationForm.tablet;

  List<supplied.DoseScheduleEntry> _suppliedDoses(
    BuildContext context,
    DateTime date,
  ) {
    final prefs = widget.prefs;
    final day = date.toIso8601String().substring(0, 10);
    final stored = prefs?.getStringList('$doseLogPrefix$day') ?? [];
    final logged = stored.map((row) => row.split('\t').first).toSet();
    final rows = <(int, String)>[
      for (final medicine in _medications)
        for (final time in doseMinutes(prefs, medicine)) (time, medicine),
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
    final prefs = widget.prefs;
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
    final prefs = widget.prefs;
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
              final prefs = widget.prefs;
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
        (2, Icons.forum_outlined, _t('Conversations', 'گفت‌وگو')),
      ],
      (
        3,
        Icons.chat_bubble_outline_rounded,
        _t('AI assistant', 'دستیار هوشمند'),
      ),
      if (_role == _Role.patient)
        (5, Icons.forum_outlined, _t('Conversations', 'گفت‌وگو')),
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

  Widget _workspace(BuildContext context, {required bool patient}) =>
      LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _workspaceTile(
              context,
              (constraints.maxWidth - 8) / 2,
              Icons.person_outline,
              _t('Profile', 'پروفایل'),
              () => _openPage(
                context,
                _t('Profile', 'پروفایل'),
                _profilePage,
                section: AppSection.profile,
              ),
            ),
            _workspaceTile(
              context,
              (constraints.maxWidth - 8) / 2,
              Icons.settings_outlined,
              _t('Settings', 'تنظیمات'),
              () => _openPage(
                context,
                _t('Settings', 'تنظیمات'),
                (context) => StatefulBuilder(
                  builder: (context, refresh) =>
                      _settingsPage(context, refresh),
                ),
                localizedTitle: () => _t('Settings', 'تنظیمات'),
                section: AppSection.settings,
              ),
            ),
            if (patient) ...[
              _workspaceTile(
                context,
                (constraints.maxWidth - 8) / 2,
                Icons.notifications_none_rounded,
                _t('Reminders', 'یادآوری‌ها'),
                () => setState(() => _tab = 2),
              ),
              _workspaceTile(
                context,
                (constraints.maxWidth - 8) / 2,
                Icons.edit_note_outlined,
                _t('Daily check-in', 'وضعیت روزانه'),
                () => _openPage(
                  context,
                  _t('Daily check-in', 'وضعیت روزانه'),
                  (context) => StatefulBuilder(builder: _checkInPage),
                ),
              ),
              _workspaceTile(
                context,
                (constraints.maxWidth - 8) / 2,
                Icons.history,
                _t('Activity history', 'سابقهٔ ثبت‌ها'),
                () => _openHistory(context),
              ),
            ],
          ],
        ),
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

  Widget _welcome(BuildContext context, {bool compact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          const SizedBox(height: 6),
          _brandHero(context),
          const SizedBox(height: 18),
        ],
        SizedBox(
          height: 54,
          child: MedPrimaryButton(
            icon: Icons.login_rounded,
            onPressed: () =>
                _openPage(context, _t('Sign in', 'ورود'), _signInPage),
            label: _t('Sign in', 'ورود'),
          ),
        ),
        const SizedBox(height: 10),
        MedSecondaryButton(
          fullWidth: true,
          onPressed: () => setState(() => _showRoles = true),
          icon: Icons.person_add_alt_1_outlined,
          label: _t('Create local profile', 'ساخت پروفایل روی گوشی'),
        ),
      ],
    );
  }

  Widget _brandHero(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final top = dark
        ? const Color(0xFF126E5D)
        : Color.lerp(colors.primary, Colors.white, 0.10)!;
    final deep = dark
        ? const Color(0xFF06342C)
        : Color.lerp(colors.primary, const Color(0xFF022E27), 0.62)!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [top, deep],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: deep.withValues(alpha: 0.30),
            blurRadius: 30,
            spreadRadius: -10,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -64,
              end: -42,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: -58,
              start: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                    width: 18,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 24, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: const Icon(
                          Icons.monitor_heart_rounded,
                          size: 23,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _t('Medical', 'پزشکی'),
                          style: TextStyle(
                            fontFamily: supplied.MedSmarterTheme.fontFamily,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  GestureDetector(
                    excludeFromSemantics: true,
                    onTap: () => _tapBrand(context),
                    child: Text(
                      'med smarter',
                      textDirection: TextDirection.ltr,
                      style: context.text.display.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      _t(
                        'Medication reminders and care-team follow-up',
                        'یادآوری مصرف دارو و ارتباط با تیم درمان',
                      ),
                      style: context.text.bodySmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 17,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _t(
                            'Patient · Physician · Pharmacist · Industry',
                            'بیمار · پزشک · داروساز · صنعت',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.caption.copyWith(
                            color: Colors.white.withValues(alpha: 0.82),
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
  }

  Widget _signInPage(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 22),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B3D2F).withValues(alpha: 0.06),
                blurRadius: 24,
                spreadRadius: -8,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.lock_person_outlined,
                      size: 21,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('Sign in', 'ورود به حساب'),
                          style: context.text.h2,
                        ),
                        Text(
                          _t(
                            'Account sign-in requires a connection.',
                            'برای ورود به حساب، اتصال سرویس لازم است.',
                          ),
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                enabled: false,
                decoration: InputDecoration(
                  labelText: _t('Mobile number', 'شمارهٔ موبایل'),
                  prefixIcon: const Icon(Icons.phone_android),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                enabled: false,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: _t('Password', 'رمز عبور'),
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.login_rounded, size: 19),
                label: Text(_t('Sign in', 'ورود')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () {
            setState(() => _showRoles = true);
            Navigator.of(context).pop();
          },
          child: Text(_t('Create local profile', 'ساخت پروفایل روی گوشی')),
        ),
      ],
    );
  }

  Widget _authRoot(BuildContext context) {
    final registering = _showRoles || _role != null;
    final content = <Widget>[
      _appearanceToolbar(context),
      const SizedBox(height: 18),
      if (registering) ..._registration(context) else _welcome(context),
    ];
    final intro = _authIntro(context);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 820) {
                return LayoutBuilder(
                  builder: (context, viewport) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (viewport.maxHeight - 56).clamp(0, 9999),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: content,
                      ),
                    ),
                  ),
                );
              }
              return Center(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 9,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 20, 8, 24),
                        child: intro,
                      ),
                    ),
                    Expanded(
                      flex: 11,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(8, 0, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _appearanceToolbar(context),
                            const SizedBox(height: 18),
                            if (registering)
                              ..._registration(context)
                            else
                              _welcome(context, compact: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _authIntro(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _brandHero(context),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.shield_outlined, size: 19, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _t(
                    'Your local profile stays on this device.',
                    'پروفایل محلی روی همین گوشی ذخیره می‌شود.',
                  ),
                  style: context.text.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _assistant(BuildContext context) {
    if (widget.controller != null) {
      return GroundedAssistantScreen(
        title: _t('AI assistant', 'دستیار هوشمند'),
        available: false,
      );
    }
    return _pageList(
      children: [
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

  Widget _careLink(BuildContext context) => _workspaceLink(
    context,
    Icons.forum_outlined,
    _t('Care team messages', 'گفت‌وگو با تیم درمان'),
    () => _openSuppliedCare(context),
  );

  Widget _reportsLink(BuildContext context) => _workspaceLink(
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
            'med smarter',
          ),
        ),
        const SizedBox(height: 12),
        GlassSurface(
          radius: 30,
          blur: true,
          color: context.colors.primaryContainer,
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: context.colors.surface,
                foregroundColor: context.colors.primary,
                child: const Icon(Icons.person_outline_rounded, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('My account', 'حساب کاربری من'),
                      style: context.text.label,
                    ),
                    Text(
                      '$_name · ${_t(_role!.en, _role!.fa)}',
                      style: context.text.h2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _workspaceLink(
          context,
          Icons.support_agent_rounded,
          _t('Contact support', 'تماس با پشتیبانی'),
          () => _openSupport(context),
        ),
        _accountSection(
          context,
          _t('Profile and preferences', 'پروفایل و تنظیمات'),
        ),
        _workspace(context, patient: patient),
        if (_useSupplied && patient && _medications.isNotEmpty)
          _workspaceLink(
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
                    if (unscheduledMedicines(
                      widget.prefs,
                      _medications,
                    ).isNotEmpty)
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
        _careLink(context),
        if (patient)
          _workspaceLink(
            context,
            Icons.lock_person_outlined,
            _t('Health record sharing', 'دسترسی به پروندهٔ سلامت'),
            () => _openPatientConsent(context),
          ),
        if (_professional)
          _workspaceLink(
            context,
            Icons.flag_outlined,
            _t('Follow-up', 'پیگیری'),
            () => _openPage(
              context,
              _t('Follow-up', 'پیگیری'),
              _suppliedFollowUp,
            ),
          ),
        if (_useSupplied)
          _workspaceLink(
            context,
            Icons.health_and_safety_outlined,
            'ثبت پیش‌نویس عارضه دارویی',
            () => _openSuppliedReport(context),
          ),
        if (widget.controller != null) ...[
          _accountSection(
            context,
            _t('Records and reference', 'پرونده و مرجع دارو'),
          ),
          _reportsLink(context),
          if (patient)
            for (final (icon, label, page) in [
              (
                Icons.folder_open,
                _t('Health record', 'پروندهٔ سلامت'),
                const RecordsScreen(),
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
              (
                Icons.mail_outline,
                _t('Care notifications', 'پیام‌های پیگیری'),
                const MessagesScreen(),
              ),
              (
                Icons.menu_book_outlined,
                _t('Drug reference', 'مرجع دارو'),
                DrugSearchScreen(
                  onOpen: (context, id) => _openClinical(
                    context,
                    DrugDetailScreen(
                      id: id,
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ),
            ])
              _workspaceLink(
                context,
                icon,
                label,
                () => _openClinical(context, page),
              ),
        ],
        if (_isAdmin)
          _workspaceLink(
            context,
            Icons.hub_outlined,
            'اتصال سرور و دستیار',
            () => _openAssistantConnection(context),
          ),
        if (_isAdmin)
          _workspaceLink(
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
      padding: const EdgeInsetsDirectional.only(top: 16, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(label, style: context.text.h4),
      ),
    ),
  );

  Widget _workspaceLink(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback open,
  ) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.colors.border)),
    ),
    child: ListTile(
      leading: supplied.Soft3DIconBox(
        size: 38,
        borderRadius: 11,
        child: Icon(icon, size: 20),
      ),
      title: Text(label),
      trailing: const Icon(Icons.navigate_next),
      onTap: open,
    ),
  );

  Future<void> _editAffiliation(BuildContext context) async {
    final role = _role;
    final name = _name;
    if (role == null || name == null) return;
    var draft = _affiliation;
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _glassDialog(
        AlertDialog(
          title: Text(_affiliationLabel),
          content: TextFormField(
            initialValue: draft,
            onChanged: (value) => draft = value,
            maxLength: 80,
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
        _t('Profile could not be saved.', 'ذخیرهٔ پروفایل انجام نشد.'),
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
          _panel(context, _name!, _t(_role!.en, _role!.fa)),
          if (_affiliation.isNotEmpty) ...[
            const SizedBox(height: 12),
            _panel(context, _affiliationLabel, _affiliation),
          ],
          TextButton.icon(
            onPressed: () async {
              await _editName(context);
              if (context.mounted) refresh(() {});
            },
            icon: const Icon(Icons.edit_outlined),
            label: Text(_t('Edit display name', 'ویرایش نام نمایشی')),
          ),
          if (_hasPatientWorkspace)
            TextButton.icon(
              onPressed: () async {
                await _editAffiliation(context);
                if (context.mounted) refresh(() {});
              },
              icon: const Icon(Icons.work_outline),
              label: Text(
                _t('Edit professional details', 'ویرایش اطلاعات حرفه‌ای'),
              ),
            ),
          const SizedBox(height: 16),
          _verificationPanel(context, _role!),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () async {
              if (_saving) return;
              await _resetLocalProfile(context);
              if (context.mounted && _name == null) Navigator.of(context).pop();
            },
            child: Text(_t('Remove local profile', 'حذف پروفایل این گوشی')),
          ),
        ],
      ),
    );
  }

  Widget _settingsPage(BuildContext context, StateSetter refresh) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _appearanceToolbar(context, onChanged: () => refresh(() {})),
      const SizedBox(height: 24),
      Text(_t('Color theme', 'رنگ‌بندی'), style: context.text.h3),
      Wrap(
        spacing: 8,
        children: [
          for (final palette in AppPalette.values)
            ChoiceChip(
              avatar: CircleAvatar(
                radius: 7,
                backgroundColor: paletteSwatch(palette),
              ),
              label: Text(switch (palette) {
                AppPalette.teal => _t('Teal', 'فیروزه‌ای'),
                AppPalette.blue => _t('Blue', 'آبی'),
                AppPalette.sage => _t('Olive and coral', 'زیتونی و مرجانی'),
                AppPalette.plum => _t('Purple', 'بنفش'),
              }),
              selected: _palette == palette,
              onSelected: (_) {
                setState(() => _palette = palette);
                widget.prefs?.setString('local.palette', palette.name);
                refresh(() {});
              },
            ),
        ],
      ),
      const SizedBox(height: 16),
      Text(_t('Text size', 'اندازهٔ نوشته'), style: context.text.h3),
      Slider(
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
          Text(_t('Medications', 'داروها'), style: context.text.h1),
          const SizedBox(height: 10),
          Text(_t('Medication list', 'فهرست داروها'), style: context.text.body),
          const SizedBox(height: 15),
          FilledButton.tonalIcon(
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
                'دارو را اضافه کنید تا ساعت مصرف را تنظیم کنید.',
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
                    child: _pill(colors.accent, size: 29),
                  ),
                  title: Text(medicine, style: context.text.h4),
                  subtitle: Text(
                    [
                      if (doseAmount(widget.prefs, medicine)
                          case final String amount)
                        amount,
                      scheduledDoseTimes(context, widget.prefs, medicine) ??
                          _t('Dose and reminders', 'دوز و یادآوری'),
                    ].join(' · '),
                  ),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => DoseScheduleScreen(
                          medicine: medicine,
                          prefs: widget.prefs,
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
                  widget.prefs,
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
      final prefs = widget.prefs;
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

  Future<void> _removeMedication(
    BuildContext context,
    String medication,
  ) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => _glassDialog(
        AlertDialog(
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
      ),
    );
    if (!context.mounted || remove != true) return;
    final next = _medications.where((name) => name != medication).toList();
    final prefs = widget.prefs;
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
    await syncDoseAlerts(prefs, _english);
    if (mounted) setState(() => _medications = next);
  }

  Future<void> _addMedication(BuildContext context) async {
    var name = '';
    final medication = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _glassDialog(
        AlertDialog(
          title: Text(_t('Add medication', 'افزودن دارو')),
          content: TextField(
            autofocus: true,
            maxLength: 100,
            decoration: InputDecoration(
              labelText: _t('Medication name', 'نام دارو'),
            ),
            onChanged: (value) => name = value.trim(),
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
      ),
    );
    if (!mounted || medication == null || _medications.contains(medication))
      return;
    setState(() => _medications = [..._medications, medication]);
    await widget.prefs?.setStringList('local.medications', _medications);
  }

  Widget _appearanceToolbar(BuildContext context, {VoidCallback? onChanged}) {
    final colors = context.colors;
    Widget group(List<Widget> children) => DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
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
            : colors.textSecondary,
        minimumSize: const Size(57, 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: context.text.button.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: () {
        _language(english);
        onChanged?.call();
      },
      child: Text(label),
    );
    Widget brightness(bool dark, IconData icon, String label) => IconButton(
      tooltip: label,
      isSelected: _dark == dark,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        backgroundColor: _dark == dark ? colors.primary : null,
        foregroundColor: _dark == dark
            ? colors.onPrimary
            : colors.textSecondary,
      ),
      icon: Icon(icon, size: 19),
      onPressed: () {
        if (_dark == dark) return;
        setState(() => _dark = dark);
        widget.prefs?.setBool('local.dark', dark);
        onChanged?.call();
      },
    );
    return Wrap(
      textDirection: TextDirection.ltr,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Row(
          textDirection: TextDirection.ltr,
          mainAxisSize: MainAxisSize.min,
          children: [
            group([language(false, 'فارسی'), language(true, 'EN')]),
            const SizedBox(width: 8),
            group([
              brightness(false, Icons.light_mode_outlined, _t('Light', 'روشن')),
              brightness(true, Icons.dark_mode_outlined, _t('Dark', 'تیره')),
            ]),
          ],
        ),
      ],
    );
  }

  void _language(bool value) {
    setState(() => _english = value);
    widget.controller?.setLocale(Locale(value ? 'en' : 'fa'));
    syncDoseAlerts(widget.prefs, value);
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
    return GlassCard(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _t('Verification steps', 'مراحل تأیید'),
              style: context.text.h3.copyWith(color: colors.onPrimaryContainer),
            ),
            const SizedBox(height: 10),
            for (final (title, authority) in steps)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.schedule, color: colors.onPrimaryContainer),
                title: Text(
                  title,
                  style: context.text.label.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                subtitle: Text(
                  '$authority · ${_t('Pending', 'در انتظار تأیید')}',
                  style: context.text.bodySmall.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, String title, String body) =>
      GlassSurface(
        color: Color.lerp(
          context.colors.surface,
          context.colors.primaryContainer,
          .25,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.text.h3),
              const SizedBox(height: 8),
              Text(body, style: context.text.body),
            ],
          ),
        ),
      );

  Widget _roleChoice(BuildContext context, _Role role) {
    final selected = _selectedRegistrationRole == role;
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => setState(() => _selectedRegistrationRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 12, 14),
          decoration: BoxDecoration(
            color: selected
                ? colors.primaryContainer.withValues(alpha: 0.75)
                : colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.10),
                      blurRadius: 16,
                      spreadRadius: -6,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primary
                          : colors.primaryContainer.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _roleIcon(role),
                      size: 20,
                      color: selected ? colors.onPrimary : colors.primary,
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      bottom: -4,
                      start: -4,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.surface, width: 2),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 9,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role == _Role.industry
                          ? _t('Industry', 'صنعت')
                          : _t(role.en, role.fa),
                      style: context.text.label.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _t(role.checkEn, role.checkFa),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.caption,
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

  static const _publicRegistrationChoices = [
    _Role.patient,
    _Role.physician,
    _Role.pharmacist,
    _Role.industry,
  ];

  Widget _stepLabel(BuildContext context, String number, String label) => Row(
    children: [
      Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          number,
          style: context.text.caption.copyWith(
            color: context.colors.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label,
          style: context.text.caption.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    ],
  );

  List<Widget> _registration(BuildContext context) {
    final colors = context.colors;
    return [
      if (_role == null) ...[
        Text(
          _t('Choose your account type', 'نوع حساب خود را انتخاب کنید'),
          style: context.text.h2,
        ),
        const SizedBox(height: 6),
        _stepLabel(context, '۱', _t('Account type', 'نوع حساب')),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 540;
            if (!wide) {
              return Column(
                children: [
                  for (final choice in _publicRegistrationChoices)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _roleChoice(context, choice),
                    ),
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < _publicRegistrationChoices.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _roleChoice(
                            context,
                            _publicRegistrationChoices[i],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: i + 1 < _publicRegistrationChoices.length
                              ? _roleChoice(
                                  context,
                                  _publicRegistrationChoices[i + 1],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _selectedRegistrationRole == null
                ? null
                : () => setState(() => _role = _selectedRegistrationRole),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 19),
            label: Text(_t('Continue', 'ادامه')),
          ),
        ),
      ] else
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _roleIcon(_role!),
                      size: 20,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('Create your profile', 'ساخت پروفایل'),
                          style: context.text.h2,
                        ),
                        Text(
                          _role == _Role.industry
                              ? _t('Industry', 'صنعت')
                              : _t(_role!.en, _role!.fa),
                          style: context.text.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameField,
                      maxLength: 80,
                      decoration: InputDecoration(
                        labelText: _t('Display name', 'نام نمایشی'),
                        prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? _t('Enter a name', 'نام را وارد کن')
                          : null,
                    ),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _testIdField,
                      decoration: InputDecoration(
                        labelText: _t(
                          'Test identity code',
                          'شناسهٔ آزمایشی هویت',
                        ),
                        helperText: _t('Use TEST-01', 'از TEST-01 استفاده کن'),
                        prefixIcon: const Icon(
                          Icons.fingerprint_rounded,
                          size: 20,
                        ),
                      ),
                      validator: (value) =>
                          value?.trim().toUpperCase() == 'TEST-01'
                          ? null
                          : _t('Enter TEST-01', 'TEST-01 را وارد کن'),
                    ),
                    if (_role != _Role.patient) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _affiliationField,
                        maxLength: 100,
                        decoration: InputDecoration(
                          labelText: _affiliationLabel,
                          prefixIcon: const Icon(
                            Icons.apartment_rounded,
                            size: 20,
                          ),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? _t('Fill in this field', 'این بخش را تکمیل کن')
                            : null,
                      ),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _roleCodeField,
                        decoration: InputDecoration(
                          labelText: _roleIdentifierLabel,
                          helperText: _t(
                            'Use TEST-02',
                            'از TEST-02 استفاده کن',
                          ),
                          prefixIcon: const Icon(
                            Icons.verified_outlined,
                            size: 20,
                          ),
                        ),
                        validator: (value) =>
                            value?.trim().toUpperCase() == 'TEST-02'
                            ? null
                            : _t('Enter TEST-02', 'TEST-02 را وارد کن'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: FilledButton(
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
                                      'ذخیرهٔ پروفایل انجام نشد',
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
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(_t('Create profile', 'ساخت پروفایل')),
                ),
              ),
              TextButton(
                onPressed: _saving ? null : () => setState(() => _role = null),
                child: Text(_t('Change selection', 'تغییر انتخاب')),
              ),
            ],
          ),
        ),
    ];
  }
}

Widget _glassDialog(Widget child) => BackdropFilter(
  filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
  child: child,
);
