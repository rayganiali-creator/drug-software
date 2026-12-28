import 'pdf_native.dart' if (dart.library.html) 'pdf_web.dart';
import 'safety.dart';

import 'package:flutter/services.dart';

import '../ui/clinical_art_frame.dart';
import '../ui/dispensary_art.dart';
import '../features/records/records_screen.dart';
import 'records.dart';
import 'care.dart';

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../features/auth/local_care_directory.dart';
import 'session.dart';

part 'directory.dart';
part 'conversations.dart';

String _t(BuildContext c, String fa, String en) =>
    Directionality.of(c) == TextDirection.rtl ? fa : en;
String _error(BuildContext c, Object e) => switch (e is PilotError
    ? e.status
    : 0) {
  401 => _t(
    c,
    'شماره یا کد درست نیست یا زمان ورود تمام شده است.',
    'Invalid credentials or expired session.',
  ),
  403 => _t(c, 'برای این حساب دسترسی ندارید.', 'Access denied.'),
  409 => _t(c, 'این شماره قبلاً ثبت شده است.', 'Phone already registered.'),
  507 => _t(c, 'ظرفیت ثبت‌نام تکمیل است.', 'Registration capacity reached.'),
  429 => _t(
    c,
    'سقف درخواست‌ها پر شده است. بعداً دوباره تلاش کنید.',
    'Request limit reached. Try later.',
  ),
  400 => _t(
    c,
    'ورودی را بررسی کنید. اطلاعات شخصی نفرستید.',
    'Check your input. Omit personal information.',
  ),
  503 => _t(c, 'سرویس فعلاً در دسترس نیست.', 'Service unavailable.'),
  _ => _t(
    c,
    'پاسخی دریافت نشد. اتصال را بررسی کنید.',
    'No response. Check your connection.',
  ),
};

const _groups = {
  'patient': CareDirectoryCategory.patients,
  'physician': CareDirectoryCategory.doctors,
  'pharmacist': CareDirectoryCategory.pharmacists,
  'industry': CareDirectoryCategory.companies,
  'admin': CareDirectoryCategory.support,
};

class PilotPortal extends StatelessWidget {
  const PilotPortal(
    this.session,
    this.role, {
    super.key,
    this.record = false,
    this.ai = false,
    this.support = false,
  });
  final PilotSession session;
  final String role;
  final bool ai, support, record;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (c, _) {
      final me = session.user;
      final en = Directionality.of(c) == TextDirection.ltr;
      if (me == null || me['role'] != role) return PilotLogin(session, role);
      if (record)
        return RecordsScreen(key: ObjectKey(me), client: PilotRecords(session));
      return Scaffold(
        appBar: AppBar(
          title: ai
              ? Text(_t(c, 'دستیار هوشمند', 'AI Assistant'))
              : Row(
                  children: [
                    Icon(
                      Icons.forum_rounded,
                      color: Theme.of(c).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _t(c, 'گفت‌وگوها', 'Chats'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
          actions: [
            SafetyButton(session),
            if ([
              'patient',
              'physician',
              'pharmacist',
              'industry',
            ].contains(role))
              IconButton(
                tooltip: _t(c, 'دسترسی و هشدارها', 'Access & alerts'),
                icon: ValueListenableBuilder<JsonMap?>(
                  valueListenable: session.monitor.state,
                  builder: (_, d, child) => Badge(
                    isLabelVisible:
                        (d?['alerts'] as List?)?.isNotEmpty ?? false,
                    child: child,
                  ),
                  child: const Icon(Icons.health_and_safety_outlined),
                ),
                onPressed: () {
                  session.monitor.english = en;
                  Navigator.push(
                    c,
                    MaterialPageRoute(builder: (_) => CarePage(session)),
                  );
                },
              ),
            IconButton(
              tooltip: _t(c, 'خروج از سرور', 'Sign out'),
              icon: const Icon(Icons.logout),
              onPressed: session.logout,
            ),
          ],
        ),
        body: SafeArea(
          child: ai
              ? _Thread(session, null)
              : support
              ? _People(session, 'admin')
              : _Directory(session, key: ObjectKey(me)),
        ),
      );
    },
  );
}

class PilotLogin extends StatefulWidget {
  const PilotLogin(this.session, this.role, {super.key, this.onBrandTap});
  final VoidCallback? onBrandTap;
  final PilotSession session;
  final String? role;

  @override
  State<PilotLogin> createState() => _LoginState();
}

enum _EntryStep { welcome, signIn, credentials, profile }

class _LoginState extends State<PilotLogin> {
  final phone = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final form = GlobalKey<FormState>();
  final firstField = FocusNode();
  late var step = widget.role == null ? _EntryStep.welcome : _EntryStep.signIn;
  String? role, error;
  bool busy = false, obscured = true;

  String t(String fa, String en) => _t(context, fa, en);

  String digits(String value) {
    const localized = '۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩';
    return value.replaceAllMapped(RegExp('[۰-۹٠-٩]'), (match) {
      return (localized.indexOf(match[0]!) % 10).toString();
    });
  }

  void go(_EntryStep next) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = next;
      error = null;
      obscured = true;
      if (next == _EntryStep.welcome) {
        password.clear();
      }
    });
    if (next == _EntryStep.signIn || next == _EntryStep.profile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && step == next) firstField.requestFocus();
      });
    }
  }

  void back() => go(
    step == _EntryStep.profile ? _EntryStep.credentials : _EntryStep.welcome,
  );

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    if (step == _EntryStep.credentials) {
      go(_EntryStep.profile);
      return;
    }
    final registering = step == _EntryStep.profile;
    final number = digits(phone.text.trim());
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (registering) {
        await widget.session.register(
          number,
          password.text.trim(),
          role!,
          name.text.trim(),
        );
      } else {
        await widget.session.login(number, password.text.trim(), widget.role);
      }
    } catch (e) {
      if (mounted) setState(() => error = _error(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [phone, password, name]) {
      controller.dispose();
    }
    firstField.dispose();
    super.dispose();
  }

  InputDecoration field(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    counterText: '',
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  );

  Widget credentials(bool registering) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (registering) ...[
        TextFormField(
          controller: name,
          focusNode: firstField,
          enabled: !busy,
          decoration: field(
            t('نام و نام خانوادگی', 'Full name'),
            Icons.person_outline,
          ),
          textInputAction: TextInputAction.next,
          maxLength: 60,
          validator: (value) => (value?.trim().isEmpty ?? true)
              ? t('نام را وارد کنید.', 'Enter your name.')
              : null,
        ),
        const SizedBox(height: 14),
      ],
      TextFormField(
        key: const ValueKey('auth-phone'),
        controller: phone,
        focusNode: registering ? null : firstField,
        enabled: !busy,
        decoration: field(
          t('شمارهٔ همراه', 'Phone number'),
          Icons.phone_android_outlined,
        ),
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        textDirection: TextDirection.ltr,
        autofillHints: const [AutofillHints.telephoneNumber],
        maxLength: 20,
        validator: (value) =>
            RegExp(r'^(?:09\d{9}|(?:\+98|0098)9\d{9})$').hasMatch(
              digits(value?.trim() ?? '').replaceAll(RegExp(r'[\s-]'), ''),
            )
            ? null
            : t(
                'شمارهٔ همراه معتبر وارد کنید.',
                'Enter a valid mobile number.',
              ),
      ),
      const SizedBox(height: 14),
      TextFormField(
        key: const ValueKey('auth-password'),
        controller: password,
        enabled: !busy,
        decoration: field(t('رمز عبور', 'Password'), Icons.lock_outline)
            .copyWith(
              suffixIcon: IconButton(
                tooltip: obscured
                    ? t('نمایش رمز', 'Show password')
                    : t('پنهان کردن رمز', 'Hide password'),
                onPressed: () => setState(() => obscured = !obscured),
                icon: Icon(
                  obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
        obscureText: obscured,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        textDirection: TextDirection.ltr,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: [
          registering ? AutofillHints.newPassword : AutofillHints.password,
        ],
        maxLength: 80,
        onFieldSubmitted: (_) => submit(),
        validator: (value) =>
            (value?.trim().length ?? 0) >= (registering ? 12 : 1)
            ? null
            : registering
            ? t('رمز حداقل ۱۲ نویسه باشد.', 'Use at least 12 characters.')
            : t('رمز را وارد کنید.', 'Enter your password.'),
      ),
    ],
  );

  Widget profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DropdownButtonFormField<String>(
        initialValue: role,
        decoration: field(t('نوع حساب', 'Account type'), Icons.groups_outlined),
        items: [
          for (final (value, fa, en) in const [
            ('patient', 'بیمار', 'Patient'),
            ('physician', 'پزشک', 'Physician'),
            ('pharmacist', 'داروساز', 'Pharmacist'),
            ('industry', 'صنعت', 'Industry'),
          ])
            DropdownMenuItem(value: value, child: Text(t(fa, en))),
        ],
        onChanged: busy ? null : (value) => setState(() => role = value),
        validator: (value) => value == null
            ? t('نوع حساب را انتخاب کنید.', 'Select an account type.')
            : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final welcome = step == _EntryStep.welcome;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('MedSmarter'),
        centerTitle: false,
        leading: !welcome && widget.role == null
            ? BackButton(onPressed: busy ? null : back)
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 36),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              child: AutofillGroup(
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ClinicalArtFrame(
                          key: ValueKey(step),
                          child: DispensaryArt(width: welcome ? 214 : 122),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        switch (step) {
                          _EntryStep.welcome => t(
                            'به مداسمارتر خوش آمدید',
                            'Welcome to MedSmarter',
                          ),
                          _EntryStep.signIn => t('ورود به حساب', 'Sign in'),
                          _EntryStep.credentials => t(
                            'ساخت حساب',
                            'Create your account',
                          ),
                          _EntryStep.profile => t(
                            'ایجاد پروفایل',
                            'Create your profile',
                          ),
                        },
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        switch (step) {
                          _EntryStep.welcome => t(
                            'حساب دارید؟ وارد شوید یا یک حساب جدید بسازید.',
                            'Sign in or create a new account.',
                          ),
                          _EntryStep.signIn => t(
                            'شماره و رمز حساب خود را وارد کنید.',
                            'Enter your phone number and password.',
                          ),
                          _EntryStep.credentials => t(
                            'مرحلهٔ ۱ از ۲ · نوع حساب',
                            'Step 1 of 2 · Account type',
                          ),
                          _EntryStep.profile => t(
                            'مرحلهٔ ۲ از ۲ · نام، شماره و رمز',
                            'Step 2 of 2 · Profile details',
                          ),
                        },
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (welcome) ...[
                        FilledButton(
                          onPressed: () => go(_EntryStep.signIn),
                          child: Text(t('ورود', 'Sign in')),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => go(_EntryStep.credentials),
                          child: Text(t('ثبت‌نام', 'Register')),
                        ),
                        if (widget.onBrandTap != null)
                          TextButton(
                            onPressed: widget.onBrandTap,
                            child: Text(t('ورود مدیر', 'Admin sign-in')),
                          ),
                      ] else ...[
                        if (step == _EntryStep.credentials)
                          profile()
                        else
                          credentials(step == _EntryStep.profile),
                        if (error != null) ...[
                          const SizedBox(height: 14),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error!,
                              style: TextStyle(color: colors.error),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: Text(
                            busy
                                ? t('در حال بررسی…', 'Please wait…')
                                : switch (step) {
                                    _EntryStep.credentials => t(
                                      'ادامه',
                                      'Continue',
                                    ),
                                    _EntryStep.profile => t(
                                      'ساخت حساب و ورود',
                                      'Create account and sign in',
                                    ),
                                    _ => t('ورود', 'Sign in'),
                                  },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _People extends StatefulWidget {
  const _People(this.session, this.role);
  final PilotSession session;
  final String role;
  @override
  State<_People> createState() => _PeopleState();
}

class _PeopleState extends State<_People> {
  Timer? debounce;
  final query = TextEditingController();
  List people = [];
  int generation = 0;
  bool busy = true;
  Object? error;
  @override
  void initState() {
    super.initState();
    search();
  }

  @override
  void dispose() {
    debounce?.cancel();
    query.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final id = ++generation;
    setState(() {
      busy = true;
      error = null;
      people = [];
    });
    try {
      final data = await widget.session.call('search', {
        'role': widget.role,
        'q': query.text.trim(),
      });
      if (mounted && id == generation) {
        setState(() => people = data['people'] as List);
      }
    } catch (e) {
      if (mounted && id == generation) setState(() => error = e);
    } finally {
      if (mounted && id == generation) setState(() => busy = false);
    }
  }

  Future<void> editSpecialty(JsonMap person) async {
    final field = TextEditingController(
      text: person['specialty'] as String? ?? '',
    );
    try {
      final specialty = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(_t(c, 'تخصص مخاطب', 'Contact specialty')),
          content: TextField(controller: field, maxLength: 80),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(_t(c, 'انصراف', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, field.text.trim()),
              child: Text(_t(c, 'ذخیره', 'Save')),
            ),
          ],
        ),
      );
      if (!mounted || specialty == null) return;
      await _threadAction(context, widget.session, 'specialty', {
        'peer': person['id'],
        'specialty': specialty,
      }, _t(context, 'تخصص ثبت شد.', 'Specialty saved.'));
      if (mounted) await search();
    } finally {
      field.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      TextField(
        controller: query,
        onChanged: (_) {
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 450), search);
        },
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => search(),
        maxLength: 64,
        decoration: InputDecoration(
          prefixIcon: Icon(
            _groups[widget.role]!.icon,
            color: _groups[widget.role]!.tint,
          ),
          hintText: widget.role == 'patient'
              ? _t(
                  context,
                  'نام کامل یا شمارهٔ کامل بیمار',
                  'Full patient name or phone',
                )
              : _t(
                  context,
                  'نام، تخصص یا شمارهٔ کامل همراه',
                  'Name, specialty or full phone number',
                ),
          counterText: '',
          suffixIcon: IconButton(
            onPressed: search,
            tooltip: _t(context, 'جست‌وجو', 'Search'),
            icon: const Icon(Icons.search),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (busy)
        const LinearProgressIndicator()
      else if (error != null)
        Text(_error(context, error!))
      else if (people.isEmpty)
        Text(
          _t(
            context,
            'در میان مخاطبان مجاز، کسی با این مشخصات پیدا نشد.',
            'No matching authorized contacts.',
          ),
        ),
      for (final p in people)
        Card(
          child: ListTile(
            leading: _badge(
              _groups[widget.role]!.icon,
              _groups[widget.role]!.tint,
            ),
            title: Text(p['name']),
            subtitle: Text(
              (p['specialty'] as String?)?.isNotEmpty == true
                  ? p['specialty'] as String
                  : _t(context, 'تخصص ثبت نشده', 'No specialty listed'),
            ),
            trailing: Icon(
              p['connected'] == true
                  ? Icons.chat_outlined
                  : Icons.person_add_outlined,
            ),
            onLongPress:
                widget.session.user?['role'] == 'admin' &&
                    ['physician', 'pharmacist', 'industry'].contains(p['role'])
                ? () => editSpecialty(Map<String, dynamic>.from(p as Map))
                : null,
            onTap: () async {
              final person = Map<String, dynamic>.from(p as Map);
              try {
                if (person['connected'] == true) {
                  await _openThread(context, widget.session, person);
                } else {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(
                        _t(
                          c,
                          'ارسال درخواست ارتباط؟',
                          'Send a contact request?',
                        ),
                      ),
                      content: Text(person['name'] as String),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: Text(_t(c, 'انصراف', 'Cancel')),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(_t(c, 'ارسال', 'Send')),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !mounted) return;
                  final response = await widget.session.call('request', {
                    'peer': person['id'],
                  });
                  if (response['status'] == 'incoming' && mounted) {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            _RelationshipCenter(widget.session, 'requests'),
                      ),
                    );
                    if (mounted) await search();
                    return;
                  }
                  if (mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _t(
                            context,
                            'درخواست ارتباط ارسال شد.',
                            'Contact request sent.',
                          ),
                        ),
                      ),
                    );
                }
                if (mounted) await search();
              } catch (e) {
                if (mounted) setState(() => error = e);
              }
            },
          ),
        ),
    ],
  );
}

Future<void> _openThread(
  BuildContext context,
  PilotSession session,
  JsonMap p,
) {
  final owner = session.user;
  return Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => ListenableBuilder(
        listenable: session,
        builder: (c, _) => Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  child: Text((p['name'] as String).characters.first),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    p['name'] as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              if (p['role'] == 'patient' &&
                  [
                    'physician',
                    'pharmacist',
                    'industry',
                  ].contains(session.user?['role']))
                PopupMenuButton<String>(
                  tooltip: _t(
                    c,
                    'درخواست دسترسی پزشکی',
                    'Request medical access',
                  ),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'medications',
                      child: Text(
                        _t(
                          c,
                          'داروها و برنامهٔ مصرف',
                          'Medications and schedule',
                        ),
                      ),
                    ),
                    if (session.user?['role'] != 'industry')
                      PopupMenuItem(
                        value: 'clinical',
                        child: Text(
                          _t(
                            c,
                            'بیماری‌ها، حساسیت‌ها و علائم',
                            'Conditions, allergies and symptoms',
                          ),
                        ),
                      ),
                  ],
                  onSelected: (scope) => _threadAction(
                    c,
                    session,
                    'medical_request',
                    {
                      'peer': p['id'],
                      'scope': scope,
                      if (session.user?['role'] == 'industry')
                        'purpose': 'medication_review',
                    },
                    _t(c, 'درخواست دسترسی ثبت شد.', 'Access request recorded.'),
                  ),
                ),
              IconButton(
                tooltip: _t(c, 'مسدودکردن', 'Block'),
                icon: const Icon(Icons.block_outlined),
                onPressed: () async {
                  final blocked = await _threadAction(c, session, 'block', {
                    'peer': p['id'],
                    'blocked': true,
                  }, _t(c, 'مخاطب مسدود شد.', 'Contact blocked.'));
                  if (blocked && c.mounted) Navigator.pop(c);
                },
              ),
            ],
          ),
          body: owner != null && session.user == owner
              ? _Thread(
                  session,
                  p['id'] as String,
                  peerName: p['name'] as String?,
                )
              : const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

Future<bool> _threadAction(
  BuildContext context,
  PilotSession session,
  String route,
  JsonMap args,
  String success,
) async {
  try {
    await session.call(route, args);
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    return true;
  } catch (e) {
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_error(context, e))));
    return false;
  }
}

class _RelationshipCenter extends StatefulWidget {
  const _RelationshipCenter(this.session, this.route, {this.reviewOwner});
  final _DirectoryState? reviewOwner;
  final PilotSession session;
  final String route;
  @override
  State<_RelationshipCenter> createState() => _RelationshipCenterState();
}

class _RelationshipCenterState extends State<_RelationshipCenter> {
  late Future<JsonMap> data = widget.session.call(widget.route, {});
  bool busy = false;

  Future<void> act(String route, JsonMap args) async {
    if (busy) return;
    setState(() => busy = true);
    final saved = await _threadAction(
      context,
      widget.session,
      route,
      args,
      _t(context, 'تغییر ثبت شد.', 'Change saved.'),
    );
    if (mounted && saved && route == 'respond' && args['accept'] == true) {
      Navigator.pop(context);
      return;
    }
    if (mounted) {
      setState(() {
        busy = false;
        data = widget.session.call(widget.route, {});
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(switch (widget.route) {
        'requests' => _t(context, 'درخواست‌های ارتباط', 'Contact requests'),
        'medical_permissions' => _t(
          context,
          'مجوزهای پزشکی',
          'Medical permissions',
        ),
        'audit' => _t(context, 'سابقهٔ دسترسی', 'Access history'),
        'blocks' => _t(context, 'مخاطبان مسدودشده', 'Blocked contacts'),
        _ => _t(context, 'تاریخچهٔ گفت‌وگوها', 'Conversation history'),
      }),
    ),
    body: FutureBuilder<JsonMap>(
      future: data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => data = widget.session.call(widget.route, {})),
              child: Text(_error(context, snap.error!)),
            ),
          );
        }
        final result = snap.data ?? {};
        final patient = widget.session.user?['role'] == 'patient';
        final tiles = <Widget>[
          if (widget.reviewOwner case final _DirectoryState directory)
            if (directory.mounted &&
                directory.reviews.any(
                  (r) => ['pending', 'granted'].contains(r['status']),
                ))
              ListTile(
                leading: _badge(Icons.verified_user_rounded, Colors.teal),
                title: Text(
                  _t(
                    context,
                    'مجوزهای بررسی پرونده',
                    'Record review permissions',
                  ),
                ),
                subtitle: Text(
                  _t(
                    context,
                    'مشاهده و مدیریت در گفت‌وگوها',
                    'View and manage in conversations',
                  ),
                ),
                onTap: () => Navigator.pop(context),
              ),
          for (final p in (result['people'] as List? ?? const []))
            ListTile(
              title: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    child: Text((p['name'] as String).characters.first),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p['name'] as String,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              onTap: widget.route == 'inbox'
                  ? () => _openThread(
                      context,
                      widget.session,
                      Map<String, dynamic>.from(p as Map),
                    )
                  : null,
              trailing: widget.route == 'blocks'
                  ? TextButton(
                      onPressed: busy
                          ? null
                          : () => act('block', {
                              'peer': p['id'],
                              'blocked': false,
                            }),
                      child: Text(_t(context, 'رفع مسدودی', 'Unblock')),
                    )
                  : null,
            ),
          for (final r in (result['incoming'] as List? ?? const []))
            ListTile(
              leading: _badge(Icons.waving_hand_rounded, Colors.teal),
              title: Text(r['name'] as String),
              subtitle: Text(
                _t(
                  context,
                  'می‌خواهد با شما گفت‌وگو کند. اجازه می‌دهید؟',
                  'Wants to chat. Allow?',
                ),
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: _t(context, 'پذیرش', 'Accept'),
                    icon: const Icon(Icons.check),
                    onPressed: busy
                        ? null
                        : () => act('respond', {
                            'peer': r['peer'],
                            'accept': true,
                          }),
                  ),
                  IconButton(
                    tooltip: _t(context, 'رد', 'Decline'),
                    icon: const Icon(Icons.close),
                    onPressed: busy
                        ? null
                        : () => act('respond', {
                            'peer': r['peer'],
                            'accept': false,
                          }),
                  ),
                ],
              ),
            ),
          for (final r in (result['outgoing'] as List? ?? const []))
            ListTile(
              title: Text(r['name'] as String),
              subtitle: Text(switch (r['status']) {
                'accepted' => _t(context, 'پذیرفته شد', 'Accepted'),
                'rejected' => _t(context, 'رد شد', 'Declined'),
                _ => _t(context, 'در انتظار پاسخ', 'Awaiting response'),
              }),
            ),
          for (final p in (result['permissions'] as List? ?? const []))
            ListTile(
              title: Text('${p['name']} · ${p['role']}'),
              subtitle: Text(
                (p['scope'] == 'medications'
                        ? _t(
                            context,
                            'داروها، دوز و برنامهٔ مصرف',
                            'Medications, dose and schedule',
                          )
                        : _t(
                            context,
                            'بیماری‌ها، حساسیت‌ها و علائم',
                            'Conditions, allergies and symptoms',
                          )) +
                    '\n' +
                    (p['role'] == 'industry'
                        ? _t(
                            context,
                            'فقط برای بررسی داروها\n',
                            'Medication review only\n',
                          )
                        : '') +
                    (switch (p['status']) {
                      'pending' => _t(context, 'در انتظار', 'Pending'),
                      'granted' => _t(context, 'تأییدشده', 'Granted'),
                      'denied' => _t(context, 'ردشده', 'Denied'),
                      _ => _t(context, 'لغوشده', 'Revoked'),
                    }),
              ),
              trailing: !patient
                  ? null
                  : Wrap(
                      children: [
                        if (p['status'] == 'pending') ...[
                          IconButton(
                            tooltip: _t(context, 'تأیید', 'Approve'),
                            icon: const Icon(Icons.check),
                            onPressed: busy
                                ? null
                                : () => act('medical_respond', {
                                    'peer': p['peer'],
                                    'scope': p['scope'],
                                    'accept': true,
                                  }),
                          ),
                          IconButton(
                            tooltip: _t(context, 'رد', 'Decline'),
                            icon: const Icon(Icons.close),
                            onPressed: busy
                                ? null
                                : () => act('medical_respond', {
                                    'peer': p['peer'],
                                    'scope': p['scope'],
                                    'accept': false,
                                  }),
                          ),
                        ],
                        if (p['status'] == 'granted')
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => act('medical_revoke', {
                                    'peer': p['peer'],
                                    'scope': p['scope'],
                                  }),
                            child: Text(_t(context, 'لغو مجوز', 'Revoke')),
                          ),
                      ],
                    ),
            ),
          for (final event in (result['events'] as List? ?? const []))
            ListTile(
              title: Text('${event['actor']} · ${event['action']}'),
              subtitle: Text(
                '${event['scope']} · ${DateTime.fromMillisecondsSinceEpoch((event['created'] as int) * 1000).toLocal()}',
              ),
            ),
        ];
        return tiles.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _badge(Icons.inbox_rounded, Colors.teal),
                    const SizedBox(height: 12),
                    Text(
                      _t(context, 'فعلاً موردی اینجا نیست', 'Nothing here yet'),
                    ),
                  ],
                ),
              )
            : ListView(padding: const EdgeInsets.all(12), children: tiles);
      },
    ),
  );
}

class _Thread extends StatefulWidget {
  const _Thread(this.session, this.peer, {this.peerName});
  final String? peerName;
  final PilotSession session;
  final String? peer;
  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> {
  late final editor = TextEditingController(
    text: widget.session.drafts[widget.peer] ?? '',
  );
  final rows = <int, JsonMap>{};
  final acknowledged = <int>{};
  int revision = 0;
  bool loading = false, sending = false, more = false, blocked = false;
  Object? error;
  String? pending, nonce;
  JsonMap? replying;
  final scroll = ScrollController();
  final anchors = <int, GlobalKey>{};
  final menus = <int, GlobalKey<PopupMenuButtonState<String>>>{};
  int? highlighted;
  double drag = 0;
  int? dragging;
  Future<void> jump(int? id) async {
    if (id == null) return;
    while (mounted && !rows.containsKey(id) && more && !loading) {
      final n = rows.length;
      await read(older: true);
      if (rows.length == n) break;
    }
    if (!mounted || !rows.containsKey(id)) return;
    for (int i = 0; i < 80 && mounted && scroll.hasClients; i++) {
      final c = anchors[id]?.currentContext;
      if (c != null) {
        await Scrollable.ensureVisible(
          c,
          alignment: .5,
          duration: const Duration(milliseconds: 220),
        );
        if (!mounted) return;
        setState(() => highlighted = id);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted && highlighted == id) setState(() => highlighted = null);
        return;
      }
      final visible = anchors.keys.where(
        (k) => anchors[k]?.currentContext != null,
      );
      final dir = visible.isEmpty || id < visible.reduce(min) ? 1 : -1;
      scroll.jumpTo(
        (scroll.offset + dir * scroll.position.viewportDimension * .8)
            .clamp(0, scroll.position.maxScrollExtent)
            .toDouble(),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  Widget enter(Widget child, VoidCallback action) => Focus(
    canRequestFocus: false,
    onKeyEvent: (node, e) {
      if (e.logicalKey != LogicalKeyboardKey.enter &&
          e.logicalKey != LogicalKeyboardKey.numpadEnter)
        return KeyEventResult.ignored;
      if (HardwareKeyboard.instance.isShiftPressed)
        return KeyEventResult.ignored;
      if (e is KeyDownEvent) action();
      return KeyEventResult.handled;
    },
    child: child,
  );
  Widget interactive(JsonMap row, Widget bubble) {
    final id = row['id'] as int;
    return GestureDetector(
      key: anchors.putIfAbsent(id, () => GlobalKey()),
      onSecondaryTap: () => menus[id]?.currentState?.showButtonMenu(),
      onHorizontalDragStart: (_) {
        drag = 0;
        dragging = id;
      },
      onHorizontalDragUpdate: (d) =>
          setState(() => drag = (drag + d.delta.dx).clamp(0, 84).toDouble()),
      onHorizontalDragCancel: () => setState(() => dragging = null),
      onHorizontalDragEnd: (_) {
        setState(() => dragging = null);
        if (drag >= 54 && !sending && row['deleted'] != true)
          setState(() {
            replying = row;
            pending = null;
          });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        color: highlighted == id
            ? Theme.of(context).colorScheme.secondaryContainer
            : Colors.transparent,
        child: Transform.translate(
          offset: Offset(dragging == id ? drag * .6 : 0, 0),
          child: bubble,
        ),
      ),
    );
  }

  String title15 = '';
  bool switching = false, olderTurns = false;
  int? parent;
  bool useMeds = false;
  bool get ai => widget.peer == null;
  @override
  void initState() {
    super.initState();
    if (ai) {
      loadAssistantHistory();
    } else {
      listen();
    }
  }

  Timer? retry;
  Future<void> pause(int seconds) {
    final c = Completer<void>();
    retry = Timer(Duration(seconds: seconds), () => c.complete());
    return c.future;
  }

  Future<void> listen() async {
    await read();
    while (mounted && !blocked) {
      final active =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true;
      if (!active) {
        await pause(1);
        continue;
      }
      try {
        final update = await widget.session.call('events', {
          'revision': revision,
        });
        if (!mounted || blocked) return;
        if (update['revision'] != revision) await read();
      } catch (e) {
        failed(e);
        if (!mounted || blocked) return;
        await pause(3);
        if (mounted && !blocked) await read();
      }
    }
  }

  @override
  void dispose() {
    retry?.cancel();
    scroll.dispose();
    editor.dispose();
    super.dispose();
  }

  void failed(Object e) {
    if (!mounted) return;
    setState(() {
      error = e;
      if (e is PilotError && [401, 403].contains(e.status)) {
        rows.clear();
        blocked = true;
      }
    });
  }

  Future<void> loadAssistantHistory({bool older = false}) async {
    try {
      final cid = widget.session.currentChat;
      final result = await widget.session.call('assistant_history', {
        'chat': cid,
        if (older) 'before': widget.session.evidence.last['turn_id'],
      });
      if (cid != widget.session.currentChat) return;
      if (!mounted || sending) return;
      if (!older) {
        widget.session.answers.clear();
        widget.session.evidence.clear();
      }
      title15 = result['title'] ?? '';
      olderTurns = result['more'] == true;
      setState(() {
        for (final turn in (result['turns'] as List? ?? const [])) {
          widget.session.evidence.add(Map<String, dynamic>.from(turn));
          widget.session.answers.addAll([
            turn['answer'] as String,
            turn['question'] as String,
          ]);
        }
      });
    } catch (e) {
      failed(e);
    }
  }

  Future<void> markRead(List<int> ids) async {
    if (ids.isEmpty) return;
    try {
      await widget.session.call('receipts', {
        'peer': widget.peer,
        'ids': ids,
        'seen': true,
      });
      acknowledged.addAll(ids);
    } catch (e) {
      if (e is PilotError && [401, 403].contains(e.status)) failed(e);
    }
  }

  Future<void> read({bool older = false}) async {
    if (loading || blocked) return;
    loading = true;
    try {
      final before = rows.isEmpty ? null : rows.keys.reduce(min);
      final result = await widget.session.call('history', {
        'peer': widget.peer,
        if (older && before != null) 'before': before,
        if (!older && rows.isNotEmpty) 'loaded': rows.keys.take(500).toList(),
      });
      if (!mounted || blocked) return;
      setState(() {
        if (!older) revision = result['revision'] as int? ?? revision;
        for (final change in result['changes'] ?? []) {
          final id = change['id'];
          if (rows.containsKey(id))
            rows[id]!.addAll(Map<String, dynamic>.from(change));
          for (final item in rows.values) {
            if (item['reply_to'] == id)
              item['quote'] = change['deleted'] == true ? null : change['body'];
          }
          if (replying?['id'] == id && change['deleted'] == true)
            replying = null;
        }
        if (older || rows.isEmpty) more = result['more'] == true;
        for (final row in result['messages']) {
          rows[row['id']] = row;
        }
        if (pending == null) error = null;
      });
      if (ModalRoute.of(context)?.isCurrent == true) {
        await markRead([
          for (final row in result['messages'])
            if (row['sender'] == widget.peer &&
                !acknowledged.contains(row['id']))
              row['id'] as int,
        ]);
      }
    } catch (e) {
      failed(e);
    } finally {
      loading = false;
    }
  }

  bool verifying = false, multi = false;
  String? pdf, job;
  String progress = '';
  Future<Map<String, dynamic>> runJob(String text) async {
    var r = await widget.session.call('agent_start', {
      'question': text,
      'nonce': nonce,
      'verify': verifying,
      'chat': widget.session.currentChat,
      if (parent != null) 'parent': parent,
      if (pdf != null) 'pdf': pdf,
      if (useMeds && !verifying) 'use_medications': true,
    });
    final elapsed = Stopwatch()..start();
    while (elapsed.elapsed < const Duration(minutes: 8)) {
      if (r['status'] == 'completed') return r;
      if (!mounted || ['failed', 'cancelled'].contains(r['status']))
        throw StateError('توقف بررسی');
      setState(() {
        job = r['id'];
        progress = [r['phase'], r['progress']].whereType<String>().join('  ');
      });
      await Future.delayed(Duration(milliseconds: elapsed.elapsed.inSeconds < 15 ? 1300 : 3000));
      if (!mounted) throw StateError('closed');
      r = await widget.session.call('agent_status', {'id': job});
    }
    throw TimeoutException('status');
  }

  Future<void> send() async {
    final text = editor.text.trim();
    if (sending || switching || blocked || text.isEmpty) return;
    if (pending != text) {
      final random = Random.secure();
      nonce = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }
    pending = text;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final result =
          ai &&
              (verifying ||
                  multi ||
                  text.startsWith('https://') ||
                  RegExp(
                    r'سرچ|جست و جو|جست وجو|search|تحقیق|جستجو|جست‌وجو|آخرین|گایدلاین|research|latest|[؟?].+[؟?]',
                    caseSensitive: false,
                  ).hasMatch(text))
          ? await runJob(text)
          : await widget.session.call(
              ai ? 'ask' : 'send',
              ai
                  ? {
                      'question': text,
                      'chat': widget.session.currentChat,
                      'nonce': nonce,
                      if (parent != null) 'parent': parent,
                      if (useMeds) 'use_medications': true,
                    }
                  : {
                      'peer': widget.peer,
                      'text': text,
                      'nonce': nonce,
                      if (replying != null) 'reply_to': replying!['id'],
                    },
            );
      if (ai) {
        parent = null;
        widget.session.evidence.insert(0, result);
        widget.session.answers.insertAll(0, [result['answer'] as String, text]);
        useMeds = false;
        pdf = null;
        verifying = false;
        multi = false;
      }
      if (!mounted) return;
      pending = null;
      replying = null;
      editor.clear();
      widget.session.drafts.remove(widget.peer);
      if (!ai) await read();
    } catch (e) {
      failed(e);
    } finally {
      if (mounted)
        setState(() {
          sending = false;
          job = null;
        });
    }
  }

  Future<void> react(JsonMap row, String kind) async {
    try {
      await widget.session.call('react', {
        'message_id': row['id'],
        'kind': row['mine'] == kind ? null : kind,
      });
      await read();
    } catch (e) {
      failed(e);
    }
  }

  Future<void> changeMessage(JsonMap row, bool erase) async {
    var draft = row['body'] as String;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          erase
              ? _t(c, 'حذف برای هر دو نفر؟', 'Delete for both?')
              : _t(c, 'ویرایش پیام', 'Edit message'),
        ),
        content: erase
            ? Text(draft, maxLines: 3, overflow: TextOverflow.ellipsis)
            : enter(
                TextFormField(
                  initialValue: draft,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 1200,
                  onChanged: (v) => draft = v,
                ),
                () {
                  if (draft.trim().isNotEmpty) Navigator.pop(c, true);
                },
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(_t(c, 'انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              erase ? _t(c, 'حذف', 'Delete') : _t(c, 'ذخیره', 'Save'),
            ),
          ),
        ],
      ),
    );
    if (!mounted || ok != true || (!erase && draft.trim().isEmpty)) return;
    try {
      await widget.session.call(erase ? 'delete_message' : 'edit_message', {
        'message_id': row['id'],
        if (!erase) 'text': draft.trim(),
      });
      if (mounted) await read();
    } catch (e) {
      failed(e);
    }
  }

  Widget message(String body, {required bool mine, JsonMap? row}) {
    final colors = Theme.of(context).colorScheme;
    final ink = mine ? colors.onPrimaryContainer : colors.onSurface;
    final reactions = row?['reactions'] as Map?;
    if (row?['deleted'] == true)
      return Center(
        child: Chip(label: Text(_t(context, 'پیام حذف شد', 'Message deleted'))),
      );
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * (ai ? .91 : .79),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mine ? colors.primaryContainer : colors.surface,
            gradient: mine
                ? LinearGradient(
                    colors: [
                      colors.primaryContainer,
                      Color.alphaBlend(
                        colors.tertiary.withValues(alpha: .09),
                        colors.primaryContainer,
                      ),
                    ],
                  )
                : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x14002845),
                blurRadius: 9,
                offset: Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: mine ? colors.primaryContainer : colors.outlineVariant,
            ),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(22),
              topEnd: const Radius.circular(22),
              bottomStart: Radius.circular(mine ? 22 : 6),
              bottomEnd: Radius.circular(mine ? 6 : 22),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 11, 15, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ai && !mine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      _t(context, 'دستیار مداسمارتر', 'MedSmarter assistant'),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (row?['quote'] != null)
                  InkWell(
                    onTap: () => jump(row['reply_to']),
                    child: Text(
                      '↪ ${row!['quote']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink, fontStyle: FontStyle.italic),
                    ),
                  ),
                if (row == null)
                  !mine
                      ? _formattedAnswer(body, ink)
                      : SelectableText(
                          body,
                          style: TextStyle(color: ink, height: 1.65),
                        )
                else
                  Text(body, style: TextStyle(color: ink, height: 1.65)),
                if (row != null)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        TimeOfDay.fromDateTime(
                          DateTime.fromMillisecondsSinceEpoch(
                            row['created'] * 1000,
                          ),
                        ).format(context),
                        style: TextStyle(color: ink, fontSize: 11),
                      ),
                      if (mine)
                        Icon(
                          row['delivered'] == null && row['seen'] == null
                              ? Icons.check_rounded
                              : Icons.done_all_rounded,
                          color: row['seen'] != null ? colors.primary : ink,
                          size: 16,
                          semanticLabel: row['seen'] != null
                              ? _t(context, 'خوانده شد', 'Read')
                              : row['delivered'] != null
                              ? _t(context, 'دریافت شد', 'Delivered')
                              : _t(context, 'ارسال شد', 'Sent'),
                        ),
                      if (row['edited'] == true)
                        Text(
                          _t(context, 'ویرایش شد', 'Edited'),
                          style: TextStyle(color: ink, fontSize: 10),
                        ),
                      IconButton(
                        tooltip: _t(context, 'پسندیدن', 'Like'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          row['mine'] == 'like'
                              ? Icons.thumb_up_rounded
                              : Icons.thumb_up_outlined,
                          size: 16,
                          color: row['mine'] == 'like' ? colors.primary : ink,
                        ),
                        onPressed: () => react(row, 'like'),
                      ),
                      if (reactions != null && reactions.isNotEmpty)
                        Text(
                          reactions.entries
                              .map(
                                (entry) =>
                                    '${entry.key == 'heart' ? '♥' : '👍'} ${entry.value}',
                              )
                              .join('  '),
                          style: TextStyle(color: ink, fontSize: 12),
                        ),
                      PopupMenuButton<String>(
                        key: menus.putIfAbsent(
                          row['id'],
                          () => GlobalKey<PopupMenuButtonState<String>>(),
                        ),
                        tooltip: _t(
                          context,
                          'واکنش به پیام',
                          'React to message',
                        ),
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          size: 18,
                          color: ink,
                        ),
                        onSelected: (kind) async {
                          if (kind == 'copy') {
                            await Clipboard.setData(ClipboardData(text: body));
                            return;
                          }
                          if (kind == 'edit' || kind == 'delete') {
                            await changeMessage(row, kind == 'delete');
                          } else if (kind == 'reply') {
                            setState(() {
                              replying = row;
                              pending = null;
                            });
                          } else if (kind == 'report') {
                            await _threadAction(
                              context,
                              widget.session,
                              'report',
                              {'message_id': row['id']},
                              _t(context, 'گزارش ثبت شد.', 'Report received.'),
                            );
                          } else {
                            await react(row, kind);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'reply',
                            child: Text(_t(context, 'پاسخ', 'Reply')),
                          ),
                          PopupMenuItem(
                            value: 'copy',
                            child: Text(_t(context, 'کپی', 'Copy')),
                          ),
                          if (mine) ...[
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(
                                _t(context, 'ویرایش پیام', 'Edit message'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                _t(
                                  context,
                                  'حذف برای هر دو نفر',
                                  'Delete for both',
                                ),
                                style: TextStyle(color: colors.error),
                              ),
                            ),
                          ],
                          if (!mine)
                            PopupMenuItem(
                              value: 'report',
                              child: Text(
                                _t(context, 'گزارش تخلف', 'Report abuse'),
                              ),
                            ),
                          PopupMenuItem(
                            value: 'like',
                            child: Text(_t(context, '👍 پسند', '👍 Like')),
                          ),
                          PopupMenuItem(
                            value: 'heart',
                            child: Text(_t(context, '♥ قلب', '♥ Heart')),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ids = rows.keys.toList()..sort((a, b) => b.compareTo(a));
    final answers = widget.session.answers;
    final count = ai ? answers.length : ids.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        image: ai
            ? null
            : const DecorationImage(
                image: AssetImage('assets/chat_wallpapers/3.webp'),
                fit: BoxFit.cover,
                opacity: .22,
              ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                children: [
                  if (ai) chatHeader(),
                  if (ai &&
                      count == 0 &&
                      MediaQuery.viewInsetsOf(context).bottom == 0)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _t(
                          context,
                          'فقط مفاهیم عمومی برای مدل فرستاده می‌شود. نام و شماره تماس ننویسید.',
                          'Omit identifying details. Only public terms go to the model.',
                        ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  Expanded(
                    child: count == 0 && ai
                        ? startPanel()
                        : count == 0
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    ai
                                        ? Icons.auto_awesome_outlined
                                        : Icons.forum_outlined,
                                    size: 42,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    ai
                                        ? _t(
                                            context,
                                            'دربارهٔ سلامت سؤال بپرسید',
                                            'Ask a health question',
                                          )
                                        : _t(
                                            context,
                                            'هنوز پیامی نیست',
                                            'No messages yet',
                                          ),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (ai) ...[
                                    const SizedBox(height: 12),
                                    ActionChip(
                                      label: Text(
                                        _t(
                                          context,
                                          'فشار خون بالا چه علائمی دارد؟',
                                          'What are the symptoms of high blood pressure?',
                                        ),
                                      ),
                                      onPressed: () => editor.text = _t(
                                        context,
                                        'فشار خون بالا چه علائمی دارد؟',
                                        'What are the symptoms of high blood pressure?',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scroll,
                            reverse: true,
                            padding: const EdgeInsets.all(14),
                            itemCount:
                                count + ((ai ? olderTurns : more) ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              if (index == count) {
                                return Center(
                                  child: TextButton(
                                    onPressed: loading
                                        ? null
                                        : () => ai
                                              ? loadAssistantHistory(
                                                  older: true,
                                                )
                                              : read(older: true),
                                    child: Text(
                                      _t(
                                        context,
                                        'پیام‌های قبلی',
                                        'Older messages',
                                      ),
                                    ),
                                  ),
                                );
                              }
                              if (ai) {
                                final bubble = message(
                                  answers[index],
                                  mine: index.isOdd,
                                );
                                if (index.isOdd ||
                                    index ~/ 2 >=
                                        widget.session.evidence.length)
                                  return bubble;
                                final info =
                                    widget.session.evidence[index ~/ 2];
                                final refs = (info['sources'] as List? ?? [])
                                    .whereType<String>()
                                    .toList();
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (info['urgency_level'] == 1 ||
                                        info['urgency_level'] == 2)
                                      Text(
                                        info['urgency_level'] == 1
                                            ? '🔴 اقدام اورژانسی'
                                            : '🟠 ارزیابی فوری',
                                        style: TextStyle(
                                          color: theme.colorScheme.error,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    bubble,
                                    turnTools(
                                      info,
                                      answers[index + 1],
                                      answers[index],
                                    ),
                                    Wrap(
                                      children: [
                                        if (refs.isNotEmpty)
                                          TextButton.icon(
                                            icon: const Icon(
                                              Icons.menu_book_outlined,
                                            ),
                                            label: Text(
                                              _t(
                                                context,
                                                'مشاهده منابع',
                                                'Evidence',
                                              ),
                                            ),
                                            onPressed: () => showDialog<void>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: const Text('منابع پاسخ'),
                                                content: SingleChildScrollView(
                                                  child: sourceList(refs),
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(ctx),
                                                    child: const Text('بستن'),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (info['turn_id'] != null)
                                          for (final good in [true, false])
                                            IconButton(
                                              tooltip: good
                                                  ? 'مفید بود'
                                                  : 'مفید نبود',
                                              icon: Icon(
                                                good
                                                    ? Icons
                                                          .thumb_up_alt_outlined
                                                    : Icons
                                                          .thumb_down_alt_outlined,
                                                color: info['helpful'] == good
                                                    ? theme.colorScheme.primary
                                                    : null,
                                              ),
                                              onPressed: () async {
                                                try {
                                                  await widget.session.call(
                                                    'assistant_feedback',
                                                    {
                                                      'turn_id':
                                                          info['turn_id'],
                                                      'helpful': good,
                                                    },
                                                  );
                                                  if (mounted)
                                                    setState(
                                                      () => info['helpful'] =
                                                          good,
                                                    );
                                                } catch (e) {
                                                  failed(e);
                                                }
                                              },
                                            ),
                                      ],
                                    ),
                                  ],
                                );
                              }
                              final row = rows[ids[index]]!;
                              return interactive(
                                row,
                                message(
                                  row['body'] as String,
                                  mine:
                                      row['sender'] ==
                                      widget.session.user?['id'],
                                  row: row,
                                ),
                              );
                            },
                          ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _error(context, error!),
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    ),
                  if (replying != null && !blocked)
                    ListTile(
                      onTap: () => jump(replying?['id']),
                      title: Text(
                        '↪ ${replying!['body']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: sending
                            ? null
                            : () => setState(() {
                                replying = null;
                                pending = null;
                              }),
                      ),
                    ),
                  if (ai && parent != null)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.reply),
                      title: Text(
                        widget.session.evidence.firstWhere(
                              (v) => v['turn_id'] == parent,
                              orElse: () => {},
                            )['question'] ??
                            label(
                              'پاسخ به سؤال قبلی',
                              'Reply to previous question',
                            ),
                        maxLines: 1,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => parent = null),
                      ),
                    ),
                  if (ai && !sending)
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilterChip(
                          avatar: const Icon(Icons.link, size: 17),
                          label: Text(
                            label('راستی‌آزمایی لینک', 'Verify link'),
                          ),
                          selected: verifying,
                          onSelected: (v) => setState(() {
                            verifying = v;
                            multi = false;
                            pdf = null;
                            pending = null;
                            useMeds = false;
                          }),
                        ),
                        if (!verifying)
                          FilterChip(
                            label: Text(label('چندمرحله‌ای', 'Multi-step')),
                            selected: multi,
                            onSelected: (v) => setState(() {
                              multi = v;
                              pending = null;
                            }),
                          ),
                        if (verifying)
                          TextButton.icon(
                            icon: Icon(
                              pdf == null ? Icons.attach_file : Icons.close,
                            ),
                            label: const Text('PDF'),
                            onPressed: () async {
                              if (pdf != null) {
                                setState(() {
                                  pdf = null;
                                  pending = null;
                                  editor.clear();
                                });
                                return;
                              }
                              try {
                                final data = await pickPdf();
                                if (mounted && data != null)
                                  setState(() {
                                    pending = null;
                                    pdf = data;
                                    editor.text = 'بررسی سند PDF';
                                  });
                              } catch (_) {
                                if (mounted)
                                  setState(
                                    () => error =
                                        'فایل PDF تا ۱٫۲ مگابایت انتخاب کنید',
                                  );
                              }
                            },
                          ),
                        if (verifying)
                          const Text(
                            'فقط محتوای عمومی بدون اطلاعات شخصی ارسال کنید.',
                            style: TextStyle(fontSize: 11),
                          ),
                      ],
                    ),
                  if (job != null)
                    TextButton(
                      onPressed: () async {
                        try {
                          await widget.session.call('agent_cancel', {
                            'id': job,
                          });
                          if (mounted) setState(() => pending = null);
                        } catch (e) {
                          failed(e);
                        }
                      },
                      child: Text('$progress · لغو'),
                    ),
                  if (ai &&
                      !verifying &&
                      widget.session.user?['role'] == 'patient')
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _t(
                          context,
                          'فقط این سؤال با بررسی داروهای ثبت‌شده روی سرور',
                          'Check saved medicines for this question only',
                        ),
                      ),
                      value: useMeds,
                      onChanged: sending
                          ? null
                          : (v) => setState(() => useMeds = v == true),
                    ),
                  if (sending)
                    Text(
                      _t(
                        context,
                        'در انتظار پاسخ سرور…',
                        'Waiting for the server…',
                      ),
                    ),
                  if (sending) const LinearProgressIndicator(minHeight: 2),
                  Material(
                    color: colors.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: enter(
                              TextField(
                                controller: editor,
                                enabled: !sending && !blocked,
                                keyboardType: TextInputType.multiline,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: verifying
                                    ? 3000
                                    : ai
                                    ? 1500
                                    : 1200,
                                onChanged: (text) {
                                  if (!ai)
                                    widget.session.drafts[widget.peer!] = text;
                                },
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: colors.surfaceContainerHighest,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(26),
                                    borderSide: BorderSide.none,
                                  ),
                                  counterText: '',
                                  hintText: verifying
                                      ? "لینک یا متن ادعا"
                                      : ai
                                      ? _t(
                                          context,
                                          'سؤال خود را بنویسید',
                                          'Write your question',
                                        )
                                      : _t(
                                          context,
                                          'پیام بنویسید',
                                          'Write a message',
                                        ),
                                ),
                              ),
                              send,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: editor,
                            builder: (context, value, _) => IconButton.filled(
                              onPressed:
                                  sending ||
                                      blocked ||
                                      value.text.trim().isEmpty
                                  ? null
                                  : send,
                              tooltip: _t(context, 'ارسال', 'Send'),
                              icon: const Icon(Icons.arrow_upward_rounded),
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(49),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
