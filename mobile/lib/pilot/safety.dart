import 'dart:async';

import 'package:flutter/material.dart';

import 'session.dart';

class SafetyButton extends StatelessWidget {
  final PilotSession s;
  final bool wide;
  const SafetyButton(this.s, {super.key, this.wide = false});
  @override
  Widget build(BuildContext context) {
    void open() =>
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => SafetyPage(s)));
    const icon = Icon(Icons.shield_outlined);
    return wide
        ? FilledButton.tonalIcon(
            onPressed: open,
            icon: icon,
            label: const Text('ایمنی دارو و پیگیری'),
          )
        : IconButton(
            onPressed: open,
            icon: icon,
            tooltip: 'ایمنی و بررسی منابع',
          );
  }
}

class SafetyPage extends StatefulWidget {
  final PilotSession s;
  final bool inline;
  final VoidCallback? onHistory;
  const SafetyPage(this.s, {super.key, this.inline = false, this.onHistory});
  @override
  State<SafetyPage> createState() => _Safety();
}

class _Safety extends State<SafetyPage> {
  final input = TextEditingController();
  late final owner = widget.s.user?['id'];
  JsonMap? data, report;
  bool busy = false;
  String? error;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    widget.s.addListener(check);
    run();
    timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => run(silent: true),
    );
  }

  void check() {
    if (mounted && widget.s.user?['id'] != owner) {
      setState(() {
        data = null;
        report = null;
      });
      timer?.cancel();
      if (!widget.inline) Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    widget.s.removeListener(check);
    input.dispose();
    super.dispose();
  }

  Future<void> run({
    JsonMap? body,
    bool verify = false,
    bool silent = false,
  }) async {
    if (busy || widget.s.user?['id'] != owner) return;
    setState(() {
      busy = true;
      if (!silent) error = null;
      if (verify) report = null;
    });
    try {
      final res = await widget.s.call(
        verify ? 'verify_content' : 'safety',
        body ?? {},
      );
      if (!mounted || widget.s.user?['id'] != owner) return;
      setState(() {
        if (verify) {
          report = res;
          data?['quota'] = res['quota'];
        } else {
          data = res;
        }
      });
    } catch (e) {
      if (mounted)
        setState(() {
          if (!verify) data = null;
          error = switch (e is PilotError ? e.status : 0) {
            429 => 'سقف مصرف یا سرعت درخواست‌ها تکمیل شده است.',
            403 => 'مجوز معتبر نیست.',
            400 => 'ورودی را بررسی کنید.',
            _ => 'اتصال یا پردازش ناموفق بود. دوباره تلاش کنید.',
          };
        });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> respond(dynamic a, String state) async {
    final field = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(state),
        content: TextField(
          controller: field,
          maxLength: 400,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'پیام برای بیمار'),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c, field.text.trim()),
            child: const Text('ارسال'),
          ),
        ],
      ),
    );
    if (mounted && text != null && text.isNotEmpty)
      run(
        body: {
          'action': 'respond',
          'id': a['id'],
          'state': state,
          'text': text,
        },
      );
  }

  Widget section(String title, IconData icon, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final d = data ?? {},
        q = d['quota'],
        patient = widget.s.user?['role'] == 'patient';
    final colors = Theme.of(context).colorScheme;
    final code = error == null ? d['interaction'] : null;
    final ink = code == 'alert'
        ? colors.error
        : code == 'clear'
        ? (colors.brightness == Brightness.dark
              ? Colors.greenAccent
              : const Color(0xff087651))
        : colors.onSurface;
    final views = <Widget>[
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        Text(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (patient) ...[
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          color: Color.alphaBlend(
            ink.withValues(
              alpha: code == 'alert' || code == 'clear' ? 0.08 : 0,
            ),
            colors.surface,
          ),
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  code == 'alert'
                      ? Icons.warning_amber_rounded
                      : code == 'clear'
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  color: ink,
                ),
                title: Text(
                  code == 'alert'
                      ? 'تداخل یافت شد'
                      : code == 'clear'
                      ? 'تداخلی یافت نشد'
                      : 'هنوز اطلاعات کافی نیست',
                  style: TextStyle(color: ink, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  code == 'clear'
                      ? 'در بانک فعلی • ایمنی قطعی نیست'
                      : d['status'] ?? 'بررسی آخرین فهرست همگام‌شده',
                ),
                trailing: IconButton(
                  tooltip: 'بررسی دوباره',
                  onPressed: busy ? null : () => run(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
              for (final m in d['findings'] ?? [])
                ExpansionTile(
                  title: Text(m['title']),
                  childrenPadding: const EdgeInsets.all(14),
                  children: [SelectableText(m['detail'])],
                ),
            ],
          ),
        ),
        if (data != null)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ExpansionTile(
              leading: Icon(
                Icons.notifications_active_rounded,
                color: colors.primary,
              ),
              title: const Text('ارسال خودکار هشدار'),
              subtitle: Text(
                'متخصصان فعال • ' +
                    (d['peers'] as List)
                        .where((p) => p['allow'] == true)
                        .length
                        .toString(),
              ),
              childrenPadding: const EdgeInsets.all(14),
              children: [
                const Text(
                  'با فعال‌سازی، هشدار تداخل و عدم مصرف مکرر همراه نام دارو برای متخصص مجاز نمایش داده می‌شود. هر زمان می‌توانید قطع کنید.',
                ),
                if ((d['peers'] ?? []).isEmpty)
                  const Text('متخصص دارای مجوز داروها یافت نشد.'),
                for (final p in d['peers'] ?? [])
                  SwitchListTile(
                    title: Text(p['name']),
                    value: p['allow'],
                    onChanged: busy
                        ? null
                        : (v) => run(
                            body: {
                              'action': 'consent',
                              'peer': p['id'],
                              'allow': v,
                            },
                          ),
                  ),
              ],
            ),
          ),

        if (widget.onHistory != null)
          TextButton.icon(
            onPressed: widget.onHistory,
            icon: const Icon(Icons.history),
            label: const Text('تاریخچه داروها'),
          ),
      ],
    ];
    final details = <Widget>[
      if (q != null)
        section('مصرف هوش مصنوعی', Icons.data_usage, [
          Text(
            "${q['remaining']} از ${q['cap']} باقی مانده • مصرف ${q['used']}",
          ),
          Text(
            "${q['start']} — ${q['renew']} UTC",
            textDirection: TextDirection.ltr,
          ),
          if (q['global_left'] == 0)
            const Text('بودجه مشترک سرویس تمام شده است.'),
          if (widget.s.user?['role'] == 'admin')
            TextButton(
              onPressed: () async {
                final f = TextEditingController();
                final n = await showDialog<int>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('سقف هر حساب در ماه'),
                    content: TextField(
                      controller: f,
                      keyboardType: TextInputType.number,
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => Navigator.pop(c, int.tryParse(f.text)),
                        child: const Text('ثبت'),
                      ),
                    ],
                  ),
                );
                if (mounted && n != null)
                  run(body: {'action': 'cap', 'value': n});
              },
              child: const Text('تنظیم سقف حساب‌ها'),
            ),
        ]),
      if (patient && data != null) ...[
        section('نوبت‌های ثبت‌شده • ساعت تهران', Icons.schedule, [
          Text(d['summary'] ?? 'برنامه‌ای ثبت نشده است.'),
          for (final m in d['doses'] ?? []) ...[
            const Divider(),
            Text("${m['label']} • ${m['status']}"),
            if (m['open'] == true)
              Wrap(
                children: [
                  for (final k in ['مصرف شد', 'مصرف نشد', 'بعداً'])
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => run(
                              body: {
                                'action': 'dose',
                                'id': m['id'],
                                'state': k,
                              },
                            ),
                      child: Text(k),
                    ),
                ],
              ),
          ],
          const Text(
            'در صورت فراموشی، دوز را خودسرانه دو برابر نکنید. راهنمای همان دارو را از داروساز بخواهید.',
          ),
        ]),
      ],
      if ((d['alerts'] ?? []).isNotEmpty)
        section('پیگیری متخصص', Icons.notifications_active_outlined, [
          for (final a in d['alerts'])
            ExpansionTile(
              title: Text("${a['name']} • ${a['priority']}"),
              subtitle: Text(a['state']),
              children: [
                SelectableText(a['text']),
                Text(a['reply']),
                if (!patient)
                  Wrap(
                    children: [
                      for (final k in [
                        'بررسی شد',
                        'رد شد',
                        'اطلاعات بیشتر',
                        'پاسخ',
                      ])
                        TextButton(
                          onPressed: busy ? null : () => respond(a, k),
                          child: Text(k),
                        ),
                    ],
                  ),
              ],
            ),
        ]),
      section('راستی‌آزمایی محتوای عمومی', Icons.fact_check_outlined, [
        const Text(
          'لینک عمومی منابع پشتیبانی‌شده یا متن کوتاه را وارد کنید. برای ارزیابی، گزیدهٔ متن به مدل ارسال می‌شود. اطلاعات شخصی وارد نکنید.',
        ),
        TextField(
          controller: input,
          minLines: 2,
          maxLines: 5,
          maxLength: 3000,
          decoration: const InputDecoration(hintText: 'https://… یا متن عمومی'),
        ),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () => run(verify: true, body: {'content': input.text.trim()}),
          icon: const Icon(Icons.search),
          label: const Text('بررسی شواهد'),
        ),
        if (report != null) SelectableText(report!['answer']),
      ]),
    ];
    if (widget.inline) {
      views.add(
        ExpansionTile(
          leading: const Icon(Icons.event_note_rounded),
          title: const Text('گزارش‌ها و پیگیری مصرف'),
          children: details,
        ),
      );
    } else {
      views.addAll(details);
    }
    if (widget.inline)
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: views,
        ),
      );
    return Scaffold(
      appBar: AppBar(
        title: const Text('مرکز ایمنی'),
        actions: [
          IconButton(
            onPressed: busy ? null : () => run(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(padding: const EdgeInsets.all(14), children: views),
        ),
      ),
    );
  }
}
