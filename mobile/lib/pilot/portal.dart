import '../features/records/records_screen.dart';
import 'records.dart';
import 'care.dart';

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../features/auth/local_care_directory.dart';
import '../ui/field_frame.dart';
import 'session.dart';

String _t(BuildContext c, String fa, String en) =>
    Directionality.of(c) == TextDirection.rtl ? fa : en;
String _error(BuildContext c, Object e) =>
    switch (e is PilotError ? e.status : 0) {
      401 => _t(
        c,
        'شماره یا کد درست نیست یا زمان ورود تمام شده است.',
        'Invalid credentials or expired session.',
      ),
      403 => _t(c, 'برای این حساب دسترسی ندارید.', 'Access denied.'),
      409 => _t(
        c,
        'شماره قبلاً ثبت شده یا ظرفیت حساب‌ها پر است.',
        'Phone already registered or account limit reached.',
      ),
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
          title: Text(ai ? _t(c, 'دستیار هوشمند', 'AI Assistant') : me['name']),
          actions: [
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
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      _t(c, 'گفت‌وگوها', 'Conversations'),
                      style: Theme.of(c).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      leading: const Icon(Icons.chat_outlined),
                      title: Text(
                        _t(c, 'تاریخچهٔ گفت‌وگوها', 'Conversation history'),
                      ),
                      onTap: () => Navigator.push(
                        c,
                        MaterialPageRoute(
                          builder: (_) => _RelationshipCenter(session, 'inbox'),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_add_outlined),
                      title: Text(
                        _t(c, 'درخواست‌های ارتباط', 'Contact requests'),
                      ),
                      onTap: () => Navigator.push(
                        c,
                        MaterialPageRoute(
                          builder: (_) =>
                              _RelationshipCenter(session, 'requests'),
                        ),
                      ),
                    ),
                    if (role != 'admin')
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: Text(
                          _t(c, 'مجوزهای پزشکی', 'Medical permissions'),
                        ),
                        onTap: () => Navigator.push(
                          c,
                          MaterialPageRoute(
                            builder: (_) => _RelationshipCenter(
                              session,
                              'medical_permissions',
                            ),
                          ),
                        ),
                      ),
                    if (role == 'patient')
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(_t(c, 'سابقهٔ دسترسی', 'Access history')),
                        onTap: () => Navigator.push(
                          c,
                          MaterialPageRoute(
                            builder: (_) =>
                                _RelationshipCenter(session, 'audit'),
                          ),
                        ),
                      ),
                    ListTile(
                      leading: const Icon(Icons.block_outlined),
                      title: Text(
                        _t(c, 'مخاطبان مسدودشده', 'Blocked contacts'),
                      ),
                      onTap: () => Navigator.push(
                        c,
                        MaterialPageRoute(
                          builder: (_) =>
                              _RelationshipCenter(session, 'blocks'),
                        ),
                      ),
                    ),
                    for (final g in _groups.entries)
                      if (g.key != 'admin' || role != 'admin')
                        Card(
                          child: ListTile(
                            leading: Icon(g.value.icon),
                            title: Text(g.value.label(en)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              c,
                              MaterialPageRoute(
                                builder: (ctx) => ListenableBuilder(
                                  listenable: session,
                                  builder: (ctx, _) => Scaffold(
                                    appBar: AppBar(
                                      title: Text(g.value.label(en)),
                                    ),
                                    body: session.user == me
                                        ? _People(session, g.key)
                                        : const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
        ),
      );
    },
  );
}

class PilotLogin extends StatefulWidget {
  const PilotLogin(
    this.session,
    this.role, {
    super.key,
    this.onBrandTap,
    this.profileName,
  });
  final String? profileName;
  final VoidCallback? onBrandTap;
  final PilotSession session;
  final String? role;
  @override
  State<PilotLogin> createState() => _LoginState();
}

class _LoginState extends State<PilotLogin> {
  final phone = TextEditingController(), code = TextEditingController();
  bool busy = false;
  final name = TextEditingController();
  String registrationRole = 'patient';
  bool? mode;
  bool detailsDone = false;
  bool get registering => mode == true;
  bool get publicEntry => widget.role == null;
  String? error;

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final number = phone.text.trim();
      final secret = code.text.trim();
      if (registering) {
        await widget.session.register(
          number,
          secret,
          widget.role ?? registrationRole,
          widget.profileName ?? name.text.trim(),
        );
      } else {
        await widget.session.login(number, secret, widget.role);
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is PilotError && e.status == 400
              ? _t(
                  context,
                  'شماره و رمز را بررسی کنید.',
                  'Check your phone number and password.',
                )
              : _error(context, e),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: widget.onBrandTap == null
          ? Text(_t(context, 'ورود به سرویس آنلاین', 'Online sign-in'))
          : GestureDetector(
              onTap: widget.onBrandTap,
              child: const Text('AI medsmarter'),
            ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (publicEntry && mode == null) ...[
          FilledButton(
            onPressed: () => setState(() => mode = true),
            child: Text(_t(context, 'ساخت حساب جدید', 'Create account')),
          ),
          OutlinedButton(
            onPressed: () => setState(() => mode = false),
            child: Text(_t(context, 'ورود', 'Sign in')),
          ),
          if (widget.onBrandTap != null)
            TextButton(
              onPressed: widget.onBrandTap,
              child: Text(_t(context, 'ورود مدیر', 'Admin sign-in')),
            ),
        ] else ...[
          if (widget.role == 'admin')
            Text(
              _t(
                context,
                'شماره و رمز حساب مدیر را وارد کنید.',
                'Enter your administrator phone and password.',
              ),
            ),
          if (publicEntry && registering && !detailsDone) ...[
            DropdownButtonFormField<String>(
              initialValue: registrationRole,
              decoration: InputDecoration(
                labelText: _t(context, 'نوع حساب', 'Account type'),
              ),
              items: [
                for (final (role, fa, en) in const [
                  ('patient', 'بیمار', 'Patient'),
                  ('physician', 'پزشک', 'Physician'),
                  ('pharmacist', 'داروساز', 'Pharmacist'),
                  ('industry', 'صنعت', 'Industry'),
                ])
                  DropdownMenuItem(
                    value: role,
                    child: Text(_t(context, fa, en)),
                  ),
              ],
              onChanged: (role) => setState(() => registrationRole = role!),
            ),
            FieldFrame(
              label: _t(context, 'نام و نام خانوادگی', 'Full name'),
              child: TextField(controller: name, maxLength: 60),
            ),
            FilledButton(
              onPressed: () => setState(() {
                if (name.text.trim().isEmpty) {
                  error = _t(context, 'نام را وارد کنید.', 'Enter your name.');
                } else {
                  detailsDone = true;
                  error = null;
                }
              }),
              child: Text(_t(context, 'ادامه', 'Continue')),
            ),
            if (error != null) Text(error!),
          ] else ...[
            FieldFrame(
              label: _t(context, 'شمارهٔ همراه', 'Phone'),
              child: TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                maxLength: 20,
                autofillHints: const [AutofillHints.telephoneNumber],
              ),
            ),
            FieldFrame(
              label: registering
                  ? _t(
                      context,
                      'رمز عبور، حداقل ۱۲ نویسه',
                      'Password, at least 12 characters',
                    )
                  : _t(
                      context,
                      'رمز عبور یا کد خصوصی',
                      'Password or access code',
                    ),
              child: TextField(
                controller: code,
                obscureText: true,
                autofillHints: [
                  registering
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 80,
                textDirection: TextDirection.ltr,
              ),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(
                registering
                    ? _t(context, 'ساخت حساب', 'Create account')
                    : _t(context, 'ورود', 'Sign in'),
              ),
            ),
            if (widget.profileName != null)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        mode = !registering;
                        error = null;
                      }),
                child: Text(
                  registering
                      ? _t(context, 'حساب دارم', 'I have an account')
                      : _t(context, 'ساخت حساب جدید', 'Create a new account'),
                ),
              ),
          ],
          if (publicEntry)
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      error = null;
                      if (registering && detailsDone) {
                        detailsDone = false;
                      } else {
                        mode = null;
                        code.clear();
                      }
                    }),
              child: Text(_t(context, 'برگشت', 'Back')),
            ),
        ],
      ],
    ),
  );
}

class _People extends StatefulWidget {
  const _People(this.session, this.role);
  final PilotSession session;
  final String role;
  @override
  State<_People> createState() => _PeopleState();
}

class _PeopleState extends State<_People> {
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
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => search(),
        maxLength: 64,
        decoration: InputDecoration(
          hintText: _t(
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
            leading: Icon(_groups[widget.role]!.icon),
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
                  await widget.session.call('request', {'peer': person['id']});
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
            title: Text(p['name'] as String),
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
                    {'peer': p['id'], 'scope': scope},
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
              ? _Thread(session, p['id'] as String)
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
  const _RelationshipCenter(this.session, this.route);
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
    await _threadAction(
      context,
      widget.session,
      route,
      args,
      _t(context, 'تغییر ثبت شد.', 'Change saved.'),
    );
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
          for (final p in (result['people'] as List? ?? const []))
            ListTile(
              title: Text(p['name'] as String),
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
              title: Text(r['name'] as String),
              subtitle: Text(
                _t(context, 'درخواست دریافتی', 'Incoming request'),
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
                child: Text(_t(context, 'موردی ثبت نشده', 'Nothing here yet')),
              )
            : ListView(padding: const EdgeInsets.all(12), children: tiles);
      },
    ),
  );
}

class _Thread extends StatefulWidget {
  const _Thread(this.session, this.peer);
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
  bool loading = false,
      sending = false,
      more = false,
      blocked = false,
      consent = false;
  Object? error;
  String? pending, nonce;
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

  Future<void> listen() async {
    await read();
    while (mounted && !blocked) {
      final active =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true;
      if (!active) {
        await Future<void>.delayed(const Duration(seconds: 1));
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
        await Future<void>.delayed(const Duration(seconds: 3));
        if (mounted && !blocked) await read();
      }
    }
  }

  @override
  void dispose() {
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

  Future<void> loadAssistantHistory() async {
    try {
      final result = await widget.session.call('assistant_history', {});
      if (!mounted || widget.session.answers.isNotEmpty) return;
      setState(() {
        for (final turn in (result['turns'] as List? ?? const [])) {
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
      });
      if (!mounted || blocked) return;
      setState(() {
        if (!older) revision = result['revision'] as int? ?? revision;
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

  Future<void> send() async {
    final text = editor.text.trim();
    if (sending || blocked || text.isEmpty || ai && !consent) return;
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
      final result = await widget.session.call(
        ai ? 'ask' : 'send',
        ai
            ? {'question': text}
            : {'peer': widget.peer, 'text': text, 'nonce': nonce},
      );
      if (ai)
        widget.session.answers.insertAll(0, [result['answer'] as String, text]);
      if (!mounted) return;
      pending = null;
      editor.clear();
      widget.session.drafts.remove(widget.peer);
      if (!ai) await read();
    } catch (e) {
      failed(e);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ids = rows.keys.toList()..sort((a, b) => b.compareTo(a));
    final answers = widget.session.answers;
    final count = ai ? answers.length : ids.length;
    return SafeArea(
      child: Column(
        children: [
          if (ai)
            CheckboxListTile(
              value: consent,
              onChanged: (v) => setState(() => consent = v == true),
              title: Text(
                _t(
                  context,
                  'جست‌وجو در منابع و ارسال سؤال عمومی به آوال‌ای را می‌پذیرم.',
                  'Allow reference retrieval and sending the public question to AvalAI.',
                ),
              ),
              subtitle: Text(
                _t(
                  context,
                  'فقط برای آموزش عمومی. اطلاعات شخصی ننویسید. برای تصمیم درمانی با پزشک مشورت کنید.',
                  'Education only. Omit personal data. Consult a clinician for treatment.',
                ),
              ),
            ),
          Expanded(
            child: count == 0
                ? Center(
                    child: Text(
                      _t(context, 'هنوز پیامی نیست', 'No messages yet'),
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: count + (more ? 1 : 0),
                    itemBuilder: (ctx, i) {
                      if (i == count)
                        return TextButton(
                          onPressed: () => read(older: true),
                          child: Text(
                            _t(ctx, 'پیام‌های قبلی', 'Older messages'),
                          ),
                        );
                      final row = ai ? null : rows[ids[i]];
                      final mine = ai
                          ? i.isOdd
                          : row!['sender'] == widget.session.user?['id'];
                      final ink = mine ? colors.onPrimary : colors.onSurface;
                      return Align(
                        alignment: mine
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(ctx).width * .79,
                          ),
                          margin: const EdgeInsets.only(bottom: 7),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: mine ? colors.primary : colors.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ai ? answers[i] : row!['body'],
                                style: TextStyle(color: ink, height: 1.6),
                              ),
                              if (row != null && mine)
                                Text(
                                  row['seen'] != null
                                      ? _t(ctx, 'خوانده شد', 'Read')
                                      : row['delivered'] != null
                                      ? _t(ctx, 'دریافت شد', 'Delivered')
                                      : _t(ctx, 'ارسال شد', 'Sent'),
                                  style: TextStyle(color: ink, fontSize: 11),
                                ),
                              if (row != null)
                                Wrap(
                                  children: [
                                    for (final kind in ['like', 'heart'])
                                      IconButton(
                                        tooltip: kind == 'like'
                                            ? _t(ctx, 'پسند', 'Like')
                                            : _t(ctx, 'قلب', 'Heart'),
                                        icon: Icon(
                                          kind == 'like'
                                              ? Icons.thumb_up_outlined
                                              : Icons.favorite_border,
                                          color: ink,
                                          size: 18,
                                        ),
                                        onPressed: () async {
                                          try {
                                            await widget.session.call('react', {
                                              'message_id': row['id'],
                                              'kind': row['mine'] == kind
                                                  ? null
                                                  : kind,
                                            });
                                            await read();
                                          } catch (e) {
                                            failed(e);
                                          }
                                        },
                                      ),
                                    if ((row['reactions'] as Map?)
                                            ?.isNotEmpty ==
                                        true)
                                      Text(
                                        (row['reactions'] as Map).entries
                                            .map(
                                              (e) =>
                                                  '${e.key == 'heart' ? '♥' : '👍'} ${e.value}',
                                            )
                                            .join(' · '),
                                        style: TextStyle(color: ink),
                                      ),
                                  ],
                                ),
                              if (row != null)
                                Text(
                                  TimeOfDay.fromDateTime(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      row['created'] * 1000,
                                    ),
                                  ).format(ctx),
                                  style: TextStyle(color: ink, fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (error != null)
            Text(
              _error(context, error!),
              style: TextStyle(color: colors.error),
            ),
          if (sending) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: editor,
                    enabled: !sending && !blocked,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: ai ? 350 : 1200,
                    onChanged: (text) {
                      if (!ai) widget.session.drafts[widget.peer!] = text;
                    },
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: ai
                          ? _t(context, 'سؤال شما', 'Your question')
                          : _t(context, 'پیام بنویسید', 'Message'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: sending || blocked || ai && !consent ? null : send,
                  tooltip: _t(context, 'ارسال', 'Send'),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
