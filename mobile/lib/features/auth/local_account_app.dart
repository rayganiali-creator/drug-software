import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../design/theme.dart';

enum _Role {
  patient('Patient', 'بیمار', 'Personal identity', 'هویت فردی'),
  physician('Physician', 'پزشک', 'Medical registration and licence', 'شماره نظام پزشکی و پروانه'),
  pharmacist('Pharmacist', 'داروساز', 'Professional registration and licence', 'شماره نظام پزشکی و پروانه'),
  pharmacy('Pharmacy manager', 'مدیر داروخانه', 'Pharmacy licence and affiliation', 'مجوز داروخانه و سمت'),
  industry('Industry representative', 'نماینده صنعت', 'Company licence and representation', 'مجوز شرکت و نمایندگی'),
  researcher('Researcher', 'پژوهشگر', 'Institutional affiliation', 'وابستگی دانشگاهی یا سازمانی');

  const _Role(this.en, this.fa, this.checkEn, this.checkFa);
  final String en, fa, checkEn, checkFa;
}

class LocalAccountApp extends StatefulWidget {
  const LocalAccountApp({super.key, required this.prefs});

  final SharedPreferences? prefs;

  @override
  State<LocalAccountApp> createState() => _LocalAccountAppState();
}

class _LocalAccountAppState extends State<LocalAccountApp> {
  late bool _english = widget.prefs?.getBool('local.english') ?? false;
  late bool _dark = widget.prefs?.getBool('local.dark') ?? false;
  late AppPalette _palette = paletteFromName(widget.prefs?.getString('local.palette') ?? 'blue');
  late double _scale = widget.prefs?.getDouble('local.scale') ?? 1;
  late final _storedProfile = _readProfile();
  late String? _name = _storedProfile['name'];
  late String _affiliation = _storedProfile['affiliation'] ?? '';
  late _Role? _role = _Role.values.where(
    (role) => role.name == _storedProfile['role'],
  ).firstOrNull;
  final _form = GlobalKey<FormState>();
  final _nameField = TextEditingController();
  final _testIdField = TextEditingController();
  final _roleCodeField = TextEditingController();
  final _affiliationField = TextEditingController();
  bool _saving = false;
  int _tab = 0;
  Set<String>? _pendingTaken;
  bool _savingMedication = false;
  final _checkIn = TextEditingController();
  String? _checkInDay;
  bool _savingCheckIn = false;
  late List<String> _medications = widget.prefs?.getStringList('local.medications') ?? [];
  String? _loadedTakenKey;
  Set<String> _taken = {};

  Map<String, String> _readProfile() {
    final prefs = widget.prefs;
    final raw = prefs?.getString('local.profile');
    if (raw != null) {
      try {
        final profile = jsonDecode(raw);
        if (profile is Map && profile['name'] is String && profile['role'] is String) {
          return {
            'name': profile['name'] as String,
            'role': profile['role'] as String,
            if (profile['affiliation'] is String) 'affiliation': profile['affiliation'] as String,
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

  Future<bool> _saveProfile(String name, _Role role, {String? affiliation}) async {
    final prefs = widget.prefs;
    if (prefs == null) return true;
    return prefs.setString('local.profile', jsonEncode({'name': name, 'role': role.name, 'affiliation': affiliation ?? _affiliation}));
  }

  Future<void> _resetLocalProfile(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Remove local profile?', 'پروفایل این گوشی حذف شود؟')),
        content: Text(_t(
          'This removes the profile, medication list and check-ins from this device.',
          'پروفایل، فهرست داروها و وضعیت‌های ثبت‌شده از این گوشی پاک می‌شوند.',
        )),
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
    );
    if (!mounted || confirmed != true) return;
    setState(() => _saving = true);
    try {
      final prefs = widget.prefs;
      if (prefs != null) {
        final keys = prefs.getKeys().where((key) =>
          const {'local.profile', 'local.name', 'local.role', 'local.medications'}.contains(key) ||
          key.startsWith('local.taken.') || key.startsWith('local.checkin.'));
        for (final key in keys.toList()) {
          if (!await prefs.remove(key)) {
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_t('Could not remove local data', 'حذف همهٔ داده‌های محلی انجام نشد'))),
            );
            return;
          }
        }
      }
      if (!mounted) return;
      _nameField.clear();
      _affiliationField.clear();
      _checkIn.clear();
      setState(() {
        _name = null;
        _role = null;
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
      builder: (dialogContext) => AlertDialog(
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
        .where((key) => key.startsWith('local.checkin.') || key.startsWith('local.taken.'))
        .toList();
    final dates = keys.map((key) => key.split('.').last).toSet().toList()
      ..sort((first, second) => second.compareTo(first));

    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(_t('Activity history', 'سابقهٔ ثبت‌ها'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              if (dates.isEmpty)
                _panel(context, _t('No records yet', 'هنوز سابقه‌ای ثبت نشده'),
                  _t('Saved check-ins and medication confirmations appear here.', 'وضعیت‌های روزانه و مصرف دارو پس از ثبت اینجا نمایش داده می‌شوند.')),
              for (final date in dates) ...[
                const SizedBox(height: 12),
                Text(
                  MaterialLocalizations.of(context).formatFullDate(
                    DateTime.tryParse(date) ?? DateTime.now(),
                  ),
                  style: context.text.h3,
                ),
                const SizedBox(height: 8),
                if (prefs?.getString('local.checkin.$date') case final String note)
                  _panel(context, _t('Daily check-in', 'وضعیت روزانه'), note),
                if (prefs?.getStringList('local.taken.$date') case final List<String> taken)
                  if (taken.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _panel(context, _t('Recorded as taken', 'داروهای ثبت‌شده به‌عنوان مصرف‌شده'), taken.join('\n')),
                  ],
              ],
            ],
          ),
        ),
      ),
    ));
  }

  Widget _checkInPage(BuildContext context) {
    final day = _today;
    if (_checkInDay != day) {
      _checkInDay = day;
      _checkIn.text = widget.prefs?.getString('local.checkin.$day') ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_t('Daily check-in', 'ثبت وضعیت روزانه'), style: context.text.h1),
        const SizedBox(height: 16),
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
          onPressed: _savingCheckIn ? null : () async {
            final value = _checkIn.text.trim();
            if (value.isEmpty) return;
            setState(() => _savingCheckIn = true);
            try {
              final saved = await widget.prefs?.setString('local.checkin.$day', value) ?? false;
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(saved
                    ? _t('Saved on this device', 'روی این دستگاه ذخیره شد')
                    : _t('Could not save', 'ذخیره انجام نشد')),
              ));
            } finally {
              if (mounted) setState(() => _savingCheckIn = false);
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
    _Role.pharmacist => _t('Workplace', 'محل فعالیت'),
    _ => '',
  };

  String get _roleIdentifierLabel => switch (_role) {
    _Role.physician || _Role.pharmacist =>
      _t('Test professional registration number', 'شمارهٔ آزمایشی نظام پزشکی'),
    _Role.pharmacy => _t('Test pharmacy licence number', 'شمارهٔ آزمایشی مجوز داروخانه'),
    _Role.industry => _t('Test company identifier', 'شناسهٔ آزمایشی شرکت'),
    _Role.researcher => _t('Test institution identifier', 'شناسهٔ آزمایشی مؤسسه'),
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

  ThemeData _appearance(Brightness brightness) {
    final base = buildTheme(brightness, palette: _palette);
    final scheme = base.colorScheme;
    final background = Color.alphaBlend(
      scheme.primary.withValues(alpha: brightness == Brightness.dark ? 0.08 : 0.04),
      base.scaffoldBackgroundColor,
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: Locale(_english ? 'en' : 'fa'),
    supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _appearance(Brightness.light),
    darkTheme: _appearance(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: Builder(builder: (context) {
      final colors = context.colors;
      final account = _name != null && _role != null;
      final takenKey = _takenKey;
      if (_loadedTakenKey != takenKey) {
        _taken = (widget.prefs?.getStringList(takenKey) ?? []).toSet();
        _loadedTakenKey = takenKey;
        _pendingTaken = null;
      }
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 2,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear((MediaQuery.textScalerOf(context).scale(16) / 16 * _scale).clamp(0.8, 2.0).toDouble()),
          ),
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: ListView(
                    padding: const EdgeInsets.all(22),
                    children: [
                      _appearanceToolbar(context),
                      const SizedBox(height: 24),
                      if (!account) ..._registration(context)
                      else if (_tab < 2) ...[
                        if (_tab == 0) Row(children: [
                          Expanded(child: Text(_t('Hello, $_name', 'سلام، $_name'), style: context.text.h1)),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(22)),
                            child: Icon(_roleIcon(_role!), color: colors.primary, size: 32),
                          ),
                        ]),
                        const SizedBox(height: 24),
                        if (_role == _Role.patient)
                          _medicationDashboard(context, takenKey)
                        else ...[
                          _panel(context, _t(_role!.en, _role!.fa),
                            _t('Awaiting role verification', 'در انتظار تأیید نقش')),
                          const SizedBox(height: 16),
                          _panel(
                            context,
                            switch (_role!) {
                              _Role.physician => _t('Clinical workspace', 'میز کار پزشک'),
                              _Role.pharmacist => _t('Medication safety', 'ایمنی دارو'),
                              _Role.pharmacy => _t('Pharmacy operations', 'مدیریت داروخانه'),
                              _Role.industry => _t('Safety reports', 'گزارش‌های ایمنی'),
                              _Role.researcher => _t('Research projects', 'طرح‌های پژوهشی'),
                              _Role.patient => _t('Medications', 'داروها'),
                            },
                            _t('Available after verification', 'پس از تأیید نقش فعال می‌شود'),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(onPressed: () => setState(() => _tab = 2), child: Text(_t('View verification steps', 'مراحل تأیید'))),
                        ],
                      ] else if (_role == _Role.patient && _tab == 3)
                        _checkInPage(context)
                      else ...[
                        _panel(context, _name!, _t(_role!.en, _role!.fa)),
                        if (_affiliation.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _panel(context, _affiliationLabel, _affiliation),
                        ],
                        TextButton.icon(
                          onPressed: () => _editName(context),
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(_t('Edit display name', 'ویرایش نام نمایشی')),
                        ),
                        const SizedBox(height: 16),
                        _verificationPanel(context, _role!),
                        const SizedBox(height: 16),
                        Text(_t('Color theme', 'رنگ‌بندی'), style: context.text.h3),
                        Wrap(spacing: 8, children: [
                          for (final palette in AppPalette.values)
                            ChoiceChip(
                              label: Text(switch (palette) {
                                AppPalette.teal => _t('Teal', 'فیروزه‌ای'),
                                AppPalette.blue => _t('Blue', 'آبی'),
                                AppPalette.sage => _t('Sage', 'سبز'),
                                AppPalette.plum => _t('Plum', 'بنفش'),
                              }),
                              selected: _palette == palette,
                              onSelected: (_) {
                                setState(() => _palette = palette);
                                widget.prefs?.setString('local.palette', palette.name);
                              },
                            ),
                        ]),
                        Text(_t('Text size', 'اندازه نوشته'), style: context.text.h3),
                        Slider(value: _scale, min: 0.9, max: 1.3, divisions: 4, onChanged: (value) {
                          setState(() => _scale = value);
                          widget.prefs?.setDouble('local.scale', value);
                        }),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _saving ? null : () => _resetLocalProfile(context),
                          child: Text(_t('Remove local profile', 'حذف پروفایل این گوشی')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: account ? NavigationBar(
              selectedIndex: _role == _Role.patient ? _tab : (_tab == 0 ? 0 : 1),
              onDestinationSelected: (tab) => setState(() => _tab = _role == _Role.patient || tab == 0 ? tab : 2),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), label: _t('Home', 'خانه')),
                if (_role == _Role.patient)
                  NavigationDestination(icon: const Icon(Icons.medication_outlined), label: _t('Medications', 'داروها')),
                NavigationDestination(icon: const Icon(Icons.person_outline), label: _t('Profile', 'پروفایل')),
                if (_role == _Role.patient)
                  NavigationDestination(icon: const Icon(Icons.edit_note_outlined), label: _t('Check-in', 'وضعیت')),
              ],
            ) : null,
          ),
        ),
      );
    }),
  );

  Widget _medicationDashboard(BuildContext context, String takenKey) {
    final managesList = _tab == 1;
    final colors = context.colors;
    final selections = _pendingTaken ?? _taken;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    managesList
                        ? _t('Medication list', 'فهرست داروها')
                        : _t('Today’s medications', 'داروهای امروز'),
                    style: context.text.h3.copyWith(color: colors.onPrimaryContainer),
                  ),
                ),
                if (_medications.isEmpty)
                  Text(
                    _t('No medications recorded', 'دارویی ثبت نشده است'),
                    style: context.text.body.copyWith(color: colors.onPrimaryContainer),
                  ),
                for (final medication in _medications)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(18),
                      child: managesList
                          ? ListTile(
                              leading: Icon(Icons.medication_outlined, color: colors.primary),
                              title: Text(medication),
                              trailing: IconButton(
                                tooltip: _t('Remove from list', 'حذف از فهرست'),
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: _savingMedication ? null : () => _removeMedication(context, medication),
                              ),
                            )
                          : CheckboxListTile(
                              secondary: Icon(Icons.medication_outlined, color: colors.primary),
                              title: Text(medication),
                              value: selections.contains(medication),
                              onChanged: _savingMedication ? null : (selected) {
                                final next = {...selections};
                                if (selected == true) {
                                  next.add(medication);
                                } else {
                                  next.remove(medication);
                                }
                                setState(() => _pendingTaken = next);
                              },
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (managesList || _medications.isEmpty)
          FilledButton.icon(
            icon: const Icon(Icons.add),
            onPressed: _savingMedication ? null : () => _addMedication(context),
            label: Text(_t('Add medication', 'افزودن دارو')),
          )
        else
          FilledButton.icon(
            icon: const Icon(Icons.check),
            onPressed: _pendingTaken == null || _savingMedication
                ? null
                : () => _recordTaken(context, takenKey, selections),
            label: Text(_t('Save medication intake', 'ثبت مصرف')),
          ),
      ],
    );
  }

  Future<void> _recordTaken(BuildContext context, String key, Set<String> values) async {
    setState(() => _savingMedication = true);
    try {
      final prefs = widget.prefs;
      final saved = prefs == null || await prefs.setStringList(key, values.toList());
      if (!mounted) return;
      if (saved && _loadedTakenKey == key) {
        setState(() {
          _taken = values;
          _pendingTaken = null;
        });
      }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(saved
            ? _t('Medication intake saved', 'مصرف دارو ثبت شد')
            : _t('Could not save', 'ذخیره انجام نشد'))),
      );
    } finally {
      if (mounted) setState(() => _savingMedication = false);
    }
  }

  Future<void> _removeMedication(BuildContext context, String medication) async {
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
    final prefs = widget.prefs;
    if (prefs != null && !await prefs.setStringList('local.medications', next)) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('Could not update list', 'فهرست به‌روز نشد'))),
      );
      return;
    }
    if (mounted) setState(() => _medications = next);
  }

  Future<void> _addMedication(BuildContext context) async {
    var name = '';
    final medication = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('Add medication', 'افزودن دارو')),
        content: TextField(
          autofocus: true,
          maxLength: 100,
          decoration: InputDecoration(labelText: _t('Medication name', 'نام دارو')),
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
    );
    if (!mounted || medication == null || _medications.contains(medication)) return;
    setState(() => _medications = [..._medications, medication]);
    await widget.prefs?.setStringList('local.medications', _medications);
  }

  Widget _appearanceToolbar(BuildContext context) {
    final colors = context.colors;
    Widget group(List<Widget> children) => DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
    Widget language(bool english, String label) => TextButton(
      style: TextButton.styleFrom(
        backgroundColor: _english == english ? colors.primaryContainer : null,
        foregroundColor: _english == english ? colors.onPrimaryContainer : colors.textPrimary,
        minimumSize: const Size(44, 44),
      ),
      onPressed: () => _language(english),
      child: Text(label),
    );
    Widget brightness(bool dark, IconData icon, String label) => IconButton(
      tooltip: label,
      isSelected: _dark == dark,
      style: IconButton.styleFrom(
        backgroundColor: _dark == dark ? colors.primaryContainer : null,
        foregroundColor: _dark == dark ? colors.onPrimaryContainer : colors.textSecondary,
      ),
      icon: Icon(icon),
      onPressed: () {
        if (_dark == dark) return;
        setState(() => _dark = dark);
        widget.prefs?.setBool('local.dark', dark);
      },
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 8,
      children: [
        group([language(false, 'فارسی'), language(true, 'EN')]),
        group([
          brightness(false, Icons.light_mode_outlined, _t('Light', 'روشن')),
          brightness(true, Icons.dark_mode_outlined, _t('Dark', 'تیره')),
        ]),
      ],
    );
  }

  void _language(bool value) {
    setState(() => _english = value);
    widget.prefs?.setBool('local.english', value);
  }

  Widget _verificationPanel(BuildContext context, _Role role) {
    final identity = _t('Personal identity', 'هویت فردی');
    final provider = _t('Official identity provider', 'دولت من یا مرجع رسمی جایگزین');
    final steps = <(String, String)>[
      (identity, provider),
      if (role == _Role.physician || role == _Role.pharmacist) ...[
        (_t('Professional registration', 'عضویت حرفه‌ای'), _t('Medical Council', 'سازمان نظام پزشکی')),
        (_t('Licence status', 'اعتبار پروانه'), _t('Issuing authority', 'مرجع صادرکنندهٔ پروانه')),
      ],
      if (role == _Role.pharmacy) ...[
        (_t('Pharmacy licence', 'مجوز داروخانه'), _t('Issuing authority', 'مرجع صادرکنندهٔ مجوز')),
        (_t('Manager affiliation', 'سمت مدیر'), _t('Pharmacy confirmation', 'تأیید داروخانه')),
      ],
      if (role == _Role.industry) ...[
        (_t('Company licence', 'مجوز شرکت'), _t('Issuing authority', 'مرجع صادرکنندهٔ مجوز')),
        (_t('Representative authority', 'سمت نماینده'), _t('Company confirmation', 'تأیید شرکت')),
      ],
      if (role == _Role.researcher)
        (_t('Institutional affiliation', 'وابستگی پژوهشی'), _t('University or research institution', 'دانشگاه یا مؤسسهٔ پژوهشی')),
    ];
    final colors = context.colors;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_t('Verification steps', 'مراحل تأیید'),
              style: context.text.h3.copyWith(color: colors.onPrimaryContainer)),
            const SizedBox(height: 10),
            for (final (title, authority) in steps)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.schedule, color: colors.onPrimaryContainer),
                title: Text(title, style: context.text.label.copyWith(color: colors.onPrimaryContainer)),
                subtitle: Text('$authority · ${_t('Pending', 'در انتظار تأیید')}',
                  style: context.text.bodySmall.copyWith(color: colors.onPrimaryContainer)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, String title, String body) => DecoratedBox(
    decoration: BoxDecoration(color: context.colors.primaryContainer, borderRadius: BorderRadius.circular(24)),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: context.text.h3),
        const SizedBox(height: 8),
        Text(body, style: context.text.body),
      ]),
    ),
  );

  List<Widget> _registration(BuildContext context) => [
    Text(_role == null ? _t('What is your role?', 'با چه نقشی وارد می‌شوی؟') : _t('Create your profile', 'ساخت پروفایل'), style: context.text.h1),
    const SizedBox(height: 16),
    if (_role == null)
      for (final role in _Role.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            color: context.colors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: Icon(_roleIcon(role), color: context.colors.primary),
              title: Text(_t(role.en, role.fa)),
              trailing: const Icon(Icons.navigate_next),
              onTap: () => setState(() => _role = role),
            ),
          ),
        )
    else
      Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_t(_role!.en, _role!.fa), style: context.text.h3),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameField,
            maxLength: 80,
            decoration: InputDecoration(labelText: _t('Display name', 'نام نمایشی')),
            validator: (value) => (value ?? '').trim().isEmpty ? _t('Enter a name', 'نام را وارد کن') : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _testIdField,
            decoration: InputDecoration(labelText: _t('Test identity code', 'شناسهٔ آزمایشی هویت'), helperText: _t('Use TEST-01', 'از TEST-01 استفاده کن')),
            validator: (value) => value?.trim().toUpperCase() == 'TEST-01' ? null : _t('Enter TEST-01', 'TEST-01 را وارد کن'),
          ),
          if (_role != _Role.patient) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _affiliationField,
              maxLength: 100,
              decoration: InputDecoration(labelText: _affiliationLabel),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? _t('Fill in this field', 'این بخش را تکمیل کن')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _roleCodeField,
              decoration: InputDecoration(
                labelText: _roleIdentifierLabel,
                helperText: _t('Use TEST-02', 'از TEST-02 استفاده کن'),
              ),
              validator: (value) => value?.trim().toUpperCase() == 'TEST-02'
                  ? null
                  : _t('Enter TEST-02', 'TEST-02 را وارد کن'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : () async {
              if (!_form.currentState!.validate()) return;
              final name = _nameField.text.trim();
              final role = _role!;
              setState(() => _saving = true);
              try {
                final affiliation = role == _Role.patient ? '' : _affiliationField.text.trim();
                final saved = await _saveProfile(name, role, affiliation: affiliation);
                if (!context.mounted) return;
                if (!saved) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(_t('Could not save profile', 'ذخیرهٔ پروفایل انجام نشد')),
                  ));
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
            child: Text(_t('Create profile', 'ساخت پروفایل')),
          ),
          TextButton(onPressed: _saving ? null : () => setState(() => _role = null), child: Text(_t('Change role', 'تغییر نقش'))),
        ]),
      ),
  ];
}
