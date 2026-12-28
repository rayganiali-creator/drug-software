part of 'portal.dart';

Widget _badge(IconData icon, Color color) => Container(
  width: 44,
  height: 44,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(15),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [color.withValues(alpha: .21), color.withValues(alpha: .08)],
    ),
  ),
  child: Icon(icon, color: color, size: 24),
);

class _Directory extends StatefulWidget {
  const _Directory(this.session, {super.key});
  final PilotSession session;
  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  late final s = widget.session;
  late final owner = s.user;
  String get role => owner!['role'];
  List incoming = [], reviews = [], contacts = [];
  int generation = 0;
  bool busy = false, failed = false, loading = true;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    load();
    timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!busy &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)
        load();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final n = ++generation;
    try {
      final results = await Future.wait([
        s.call('requests', {}),
        s.call('inbox', {}),
        if (role != 'admin') s.call('reviews', {}),
      ]);
      if (!mounted || n != generation || owner != s.user) return;
      setState(() {
        incoming = results[0]['incoming'] ?? [];
        contacts = results[1]['people'] ?? [];
        reviews = role == 'admin' ? [] : results[2]['items'] ?? [];
        failed = false;
        loading = false;
      });
    } catch (_) {
      if (mounted && n == generation)
        setState(() {
          failed = true;
          loading = false;
        });
    }
  }

  Future<void> open(Widget child) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: s,
          builder: (_, __) => s.user == owner ? child : const SizedBox.shrink(),
        ),
      ),
    );
    if (mounted) await load();
  }

  Future<void> decide(String route, JsonMap data) async {
    if (busy || s.user != owner) return;
    setState(() => busy = true);
    try {
      await s.call(route, data);
      if (mounted) await load();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is PilotError && e.status == 409
                  ? 'ابتدا از بخش پرونده، همگام‌سازی را فعال کنید.'
                  : _error(context, e),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String t(String fa, String en) => _t(context, fa, en);
  String label(String key) =>
      _groups[key]!.label(Directionality.of(context) == TextDirection.ltr);
  Map<String, String> get fields => {
    'medications': t(
      'داروها، دوز و زمان مصرف',
      'Medication, dose and schedule',
    ),
    'clinical': t(
      'بیماری‌ها، علائم و حساسیت‌ها',
      'Conditions, symptoms and allergies',
    ),
    'history': t('سابقهٔ مصرف', 'Dose history'),
    'status': t('یادداشت‌های روزانه', 'Daily notes'),
    'age': t('سن', 'Age'),
    'sex': t('جنسیت', 'Sex'),
  };
  Future<void> review(dynamic p) async {
    int duration = 30;
    final selected = <String>{};
    String age = '', sex = '';
    final result = await showDialog<JsonMap>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          final years = int.tryParse(age);
          return AlertDialog(
            title: Text(p['name']),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label(p['role']), style: Theme.of(c).textTheme.labelLarge),
                Text(
                  t(
                    'برای بررسی داروها، کدام اطلاعات تا پایان مدت انتخابی یا لغو مجوز قابل مشاهده باشد؟ تغییرات بعدی هم نمایش داده می‌شوند. رد کردن روی چت اثری ندارد.',
                    'Choose what to share for medication review until expiry or revocation, including updates. Declining keeps chat open.',
                  ),
                ),
                if (p['role'] == 'industry')
                  Text(
                    t(
                      'گیرنده حساب صنعت است. فقط فهرست داروها برای بررسی دارویی قابل اشتراک است.',
                      'Recipient is an industry account.',
                    ),
                    style: TextStyle(color: Theme.of(c).colorScheme.error),
                  ),
                DropdownButtonFormField<int>(
                  initialValue: duration,
                  decoration: const InputDecoration(labelText: 'مدت مجوز'),
                  items: [
                    for (final n in [1, 7, 30, 90, 365])
                      DropdownMenuItem(value: n, child: Text('$n روز')),
                  ],
                  onChanged: (v) => duration = v ?? 30,
                ),
                for (final e in fields.entries)
                  if (p['role'] != 'industry' || e.key == 'medications')
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(e.value),
                      value: selected.contains(e.key),
                      onChanged: (v) => update(() {
                        if (v == true) {
                          selected.add(e.key);
                        } else {
                          selected.remove(e.key);
                        }
                      }),
                    ),
                if (selected.contains('age'))
                  TextField(
                    key: const ValueKey('years'),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: fields['age'],
                      hintText: '1–125',
                    ),
                    onChanged: (v) => update(() {
                      age = v.split('').map((x) {
                        final i = '۰۱۲۳۴۵۶۷۸۹'.indexOf(x);
                        return i < 0 ? x : '$i';
                      }).join();
                    }),
                  ),
                if (selected.contains('sex'))
                  DropdownButton<String>(
                    isExpanded: true,
                    value: sex.isEmpty ? null : sex,
                    hint: Text(fields['sex']!),
                    items: [
                      for (final e in {
                        'female': t('زن', 'Female'),
                        'male': t('مرد', 'Male'),
                        'other': t('سایر', 'Other'),
                      }.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (x) => update(() => sex = x!),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(t('بعداً', 'Later')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(
                  c,
                  p['status'] == 'pending'
                      ? <String, dynamic>{'fields': []}
                      : null,
                ),
                child: Text(
                  p['status'] == 'pending'
                      ? t('رد درخواست', 'Decline')
                      : t('انصراف', 'Cancel'),
                ),
              ),
              FilledButton(
                onPressed:
                    selected.isEmpty ||
                        selected.contains('age') &&
                            (years == null || years < 1 || years > 125) ||
                        selected.contains('sex') && sex.isEmpty
                    ? null
                    : () => Navigator.pop(c, <String, dynamic>{
                        'fields': selected.toList(),
                        if (selected.contains('age')) 'age': years,
                        if (selected.contains('sex')) 'sex': sex,
                      }),
                child: Text(t('اجازه به موارد انتخابی', 'Allow selected')),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null || s.user != owner) return;
    if ((result['fields'] as List).isNotEmpty) {
      await s.monitor.refresh();
      if (!mounted || s.user != owner) return;
      if (!s.monitor.sync ||
          s.monitor.state.value?['error'] == true ||
          s.monitor.state.value?['conflict'] == true) {
        await open(CarePage(s));
        if (!mounted ||
            s.user != owner ||
            !s.monitor.sync ||
            s.monitor.state.value?['conflict'] == true ||
            s.monitor.state.value?['error'] == true)
          return;
      }
    }
    await decide('review_reply', {
      'peer': p['peer'],
      'days': duration,
      'renew': p['status'] != 'pending',
      ...result,
    });
  }

  List<Widget> reviewCards() => [
    for (final p in reviews)
      Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _badge(Icons.verified_user_rounded, Colors.teal),
                title: Text("${p['name']} · ${label(p['role'])}"),
                subtitle: Text(
                  p['status'] == 'pending'
                      ? (role == 'patient'
                            ? t(
                                'اجازه می‌دهید برای بررسی داروها پروندهٔ شما را ببیند؟',
                                'Allow access for medication review?',
                              )
                            : t('در انتظار تصمیم بیمار', 'Awaiting patient'))
                      : (p['fields'] as List).map((x) => fields[x]).join('، '),
                ),
              ),
              const Divider(height: 24),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    {
                          'pending': 'در انتظار',
                          'granted': 'فعال',
                          'revoked': 'لغو شده',
                          'expired': 'منقضی',
                          'denied': 'رد شده',
                          'suspended': 'معلق',
                        }[p['status']] ??
                        '',
                  ),
                  if (p['expires'] != null)
                    Text(
                      "پایان اعتبار • ${DateTime.fromMillisecondsSinceEpoch(p['expires'] * 1000).toLocal().toString().split(' ').first}",
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  if (role != 'patient' &&
                      !['granted', 'pending'].contains(p['status']))
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => decide('review_again', {'peer': p['peer']}),
                      child: const Text('درخواست مجدد'),
                    ),
                  if (role == 'patient' && p['status'] == 'granted')
                    TextButton.icon(
                      icon: const Icon(Icons.pause_circle_outline),
                      onPressed: busy
                          ? null
                          : () => decide('review_suspend', {'peer': p['peer']}),
                      label: const Text('تعلیق دسترسی'),
                    ),
                  if (role == 'patient')
                    FilledButton.tonal(
                      onPressed: busy ? null : () => review(p),
                      child: Text(
                        p['status'] == 'pending'
                            ? t('بررسی و پاسخ', 'Review request')
                            : 'اعطای مجدد یا تمدید',
                      ),
                    ),
                  if (p['status'] == 'granted')
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => role == 'patient'
                                ? decide('review_reply', {
                                    'peer': p['peer'],
                                    'fields': [],
                                    'revoke': true,
                                  })
                                : open(CarePage(s)),
                      child: Text(
                        role == 'patient'
                            ? t(
                                'لغو همهٔ دسترسی‌های این فرد',
                                'Revoke all access',
                              )
                            : t(
                                'مشاهدهٔ پرونده‌های مجاز',
                                'View permitted records',
                              ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
  ];
  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 9),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final groups = _groups.keys.where(
      (k) =>
          !(k == 'patient' && role == 'patient' ||
              k == 'admin' && role == 'admin'),
    );
    final tools = [
      (
        'inbox',
        Icons.history_rounded,
        t('تاریخچهٔ گفت‌وگوها', 'Chat history'),
        Colors.blue,
      ),
      (
        'requests',
        Icons.person_add_alt_1_rounded,
        t('درخواست‌های ارتباط', 'Requests'),
        Colors.teal,
      ),
      if (role != 'admin')
        (
          'medical_permissions',
          Icons.shield_outlined,
          t('مجوزهای پزشکی', 'Medical permissions'),
          Colors.deepPurpleAccent,
        ),
      if (role == 'patient')
        (
          'audit',
          Icons.manage_search_rounded,
          t('سابقهٔ دسترسی', 'Access log'),
          Colors.orange,
        ),
      (
        'blocks',
        Icons.person_off_outlined,
        t('مخاطبان مسدودشده', 'Blocked contacts'),
        Colors.redAccent,
      ),
    ];
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [Color(0xff17499b), Color(0xff087d84)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('گفت‌وگوها', 'Conversations'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        t(
                          'برای جست‌وجو، گروه مخاطب را انتخاب کنید',
                          'Choose a group to find someone',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.forum_rounded,
                  size: 52,
                  color: Colors.white70,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (c, box) => Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final key in groups)
                  SizedBox(
                    width: box.maxWidth < 340
                        ? box.maxWidth
                        : (box.maxWidth - 10) / 2,
                    child: Material(
                      color: Color.alphaBlend(
                        _groups[key]!.tint.withValues(alpha: 0.06),
                        colors.surface,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => open(
                          Scaffold(
                            appBar: AppBar(title: Text(label(key))),
                            body: _People(s, key),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 10,
                          ),
                          child: Row(
                            children: [
                              _badge(_groups[key]!.icon, _groups[key]!.tint),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  label(key),
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              if (box.maxWidth > 410)
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: colors.onSurfaceVariant,
                                  size: 15,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (loading || busy) const LinearProgressIndicator(),
          if (failed)
            TextButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: Text(
                t('به‌روزرسانی نشد، تلاش دوباره', 'Refresh failed. Retry'),
              ),
            ),
          for (final p in incoming)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${p['name']} · ${label(p['role'])}",
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      t(
                        'می‌خواهد با شما گفت‌وگو کند. اجازه می‌دهید؟',
                        'Wants to chat. Allow?',
                      ),
                    ),
                    Wrap(
                      spacing: 12,
                      children: [
                        for (final ok in [true, false])
                          FilledButton.tonalIcon(
                            onPressed: busy
                                ? null
                                : () => decide('respond', {
                                    'peer': p['peer'],
                                    'accept': ok,
                                  }),
                            icon: Icon(ok ? Icons.check : Icons.close),
                            label: Text(
                              ok ? t('قبول', 'Accept') : t('رد', 'Decline'),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ...reviewCards(),
          heading(t('مخاطبان گفت‌وگو', 'Chat contacts')),
          if (contacts.isEmpty && !loading)
            ListTile(
              leading: _badge(Icons.mark_chat_unread_outlined, Colors.blue),
              title: Text(
                t(
                  'اولین گفت‌وگو را شروع کنید',
                  'Start your first conversation',
                ),
              ),
              subtitle: Text(
                t(
                  'بعد از پذیرش درخواست، مخاطب اینجا ظاهر می‌شود.',
                  'Accepted contacts appear here.',
                ),
              ),
            ),
          for (final p in contacts)
            ListTile(
              leading: _badge(
                _groups[p['role']]!.icon,
                _groups[p['role']]!.tint,
              ),
              title: Text(p['name']),
              subtitle: Text(label(p['role'])),
              trailing: const Icon(Icons.chat_bubble_outline_rounded),
              onTap: () async {
                await _openThread(context, s, Map<String, dynamic>.from(p));
                if (mounted) await load();
              },
            ),
          heading(t('مدیریت و حریم خصوصی', 'Manage and protect')),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final item in tools)
                  ListTile(
                    leading: _badge(item.$2, item.$4),
                    title: Text(item.$3),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                    ),
                    onTap: () => open(
                      _RelationshipCenter(
                        s,
                        item.$1,
                        reviewOwner: item.$1 == 'medical_permissions'
                            ? this
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
