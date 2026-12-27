import 'dart:convert';

import 'package:flutter/material.dart';

import 'session.dart';

class CarePage extends StatefulWidget {
  const CarePage(this.session, {super.key});
  final PilotSession session;
  @override
  State<CarePage> createState() => _CarePageState();
}

class _CarePageState extends State<CarePage> {
  late final s = widget.session;
  late final m = s.monitor;
  late final me = s.user;
  bool busy = false;
  String t(String fa, String en) =>
      Directionality.of(context) == TextDirection.rtl ? fa : en;
  @override
  void initState() {
    super.initState();
    m.refresh();
  }

  Future<void> act(String route, JsonMap args, String? question) async {
    if (busy) return;
    if (question != null &&
        await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                content: Text(question),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(t('انصراف', 'Cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(t('اجازه می‌دهم', 'Allow')),
                  ),
                ],
              ),
            ) !=
            true)
      return;
    if (!mounted || me != s.user) return;
    setState(() => busy = true);
    try {
      if (route == 'consent') {
        m.sync = false;

        m.revision++;
      }
      if (me != s.user) return;
      await s.call(route, args);
      if (route == 'consent') m.sync = args['allow'];
      await m.refresh();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'تغییر تأیید نشد. دوباره بررسی کنید.',
                'Change not confirmed. Refresh.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(t('دسترسی و هشدارها', 'Access & alerts')),
      actions: [
        IconButton(onPressed: m.refresh, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: ValueListenableBuilder<JsonMap?>(
      valueListenable: m.state,
      builder: (c, d, _) {
        if (s.user != me) return const SizedBox();
        if (d == null) return const LinearProgressIndicator();
        final patient = me?['role'] == 'patient';
        final active = d['enabled'] == true;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (patient && (active || d['error'] == true))
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => act('consent', {'allow': false}, null),
                child: Text(
                  t(
                    'لغو دسترسی و حذف نسخه سرور',
                    'Revoke and erase server copy',
                  ),
                ),
              ),
            if (d['error'] == true)
              Text(
                t(
                  'به‌روزرسانی نشد. اتصال و اندازه پرونده را بررسی کنید.',
                  'Refresh failed. Check network and record size.',
                ),
              )
            else ...[
              Text(
                d['rules'] == 0
                    ? t(
                        'بانک تداخل فعال نیست.',
                        'Interaction database unavailable.',
                      )
                    : t(
                        'تطبیق محدود نام داروهاست. نبود هشدار به معنی ایمنی نیست.',
                        'Limited name matching. No alert does not establish safety.',
                      ),
              ),
              for (final a in d['alerts'])
                ListTile(
                  leading: Icon(
                    Icons.warning_amber,
                    color: a['level'] == 'danger'
                        ? Theme.of(c).colorScheme.error
                        : null,
                  ),
                  title: Text(a['name']),
                  subtitle: Text(a['text']),
                ),
              if (patient) ...[
                if (d['conflict'] == true) ...[
                  Text(
                    t(
                      'نسخه‌های گوشی و سرور متفاوت‌اند. نسخه انتخابی جایگزین دیگری می‌شود.',
                      'The selected copy will replace the other one.',
                    ),
                  ),
                  for (final server in [true, false])
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setState(() => busy = true);
                              await m.refresh(useServer: server);
                              if (mounted) setState(() => busy = false);
                            },
                      child: Text(
                        server
                            ? t('استفاده از نسخه سرور', 'Use server copy')
                            : t('نگه داشتن نسخه دستگاه', 'Keep device copy'),
                      ),
                    ),
                ] else if (active && !m.sync)
                  Text(t('سرور نیاز به به‌روزرسانی دارد', 'Update the server'))
                else if (!active)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => act(
                            'consent',
                            {'allow': true},
                            t(
                              'بیماری‌ها، حساسیت‌ها، علائم، نام، داروها، برنامه، سوابق مصرف و وضعیت‌های روزانه این گوشی برای دستیار روی سرور ذخیره شود؟ فقط داده ساختگی وارد کنید. ',
                              'Store conditions, allergies, symptoms, name, medications, schedules, logs and daily notes on the assistant server? Synthetic data only.',
                            ),
                          ),
                    child: Text(
                      t(
                        'اجازه به دستیار و همگام‌سازی',
                        'Allow assistant and sync',
                      ),
                    ),
                  )
                else
                  Text(
                    t(
                      'همگام‌سازی در این نشست فعال است.',
                      'Sync active for this session.',
                    ),
                  ),
                Text(
                  t(
                    'برای تأیید یا لغو دسترسی متخصص، در گفت‌وگوها بخش مجوزهای پزشکی را باز کنید.',
                    'Review or revoke clinician access under Conversations → Medical permissions.',
                  ),
                ),
              ],
              for (final r in d['records'])
                ExpansionTile(
                  title: Text(r['name']),
                  subtitle: Text(
                    DateTime.fromMillisecondsSinceEpoch(r['updated'] * 1000)
                        .toLocal()
                        .toString()
                        .split('.')
                        .first,
                  ),
                  children: [
                    FutureBuilder<JsonMap>(
                      key: UniqueKey(),
                      future: s.call('care', {'patient': r['id']}),
                      builder: (c, snap) {
                        final p = snap.data?['profile'];
                        if (p == null)
                          return Text(
                            snap.hasError
                                ? t('در دسترس نیست', 'Unavailable')
                                : '…',
                          );
                        return Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            [
                              if (p['name'] != null) p['name'],
                              if (p['age'] != null)
                                "${t('سن', 'Age')} · ${p['age']}",
                              if (p['sex'] != null)
                                "${t('جنسیت', 'Sex')} · ${{'female': t('زن', 'Female'), 'male': t('مرد', 'Male'), 'other': t('سایر', 'Other')}[p['sex']]}",
                              for (final entry in {
                                'Conditions': t('بیماری‌ها', 'Conditions'),
                                'Allergies': t('حساسیت‌ها', 'Allergies'),
                                'Symptoms': t('علائم', 'Symptoms'),
                              }.entries)
                                if (p['clinical'] != null) ...[
                                  entry.value,
                                  for (final row in p['clinical'][entry.key])
                                    "${row['name'] ?? row['substance'] ?? row['text']} · ${({'Mild': t('خفیف', 'Mild'), 'Moderate': t('متوسط', 'Moderate'), 'Severe': t('شدید', 'Severe')})[row['severity']] ?? t('فعال', 'Active')}",
                                ],
                              for (final drug
                                  in p['medications'] as List? ?? const [])
                                "${drug['drug']} · ${(jsonDecode(drug['details']) as Map).entries.map((e) => '${e.key}: ${e.value}').join(' · ')}",
                              if (p['history'] != null) ...[
                                t('سابقه مصرف', 'Dose log'),
                                p['history'],
                              ],
                              if (p['status'] != null) ...[
                                t('وضعیت روزانه', 'Daily notes'),
                                p['status'],
                              ],
                            ].join('\n'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              if (['physician', 'pharmacist'].contains(s.user?['role']))
                SwitchListTile(
                  title: Text(
                    t(
                      'هشدار پس‌زمینه برای ۳۰ روز',
                      'Background alerts for 30 days',
                    ),
                  ),
                  subtitle: Text(
                    t(
                      'ابتدا مجوز اعلان گوشی را فعال کنید.',
                      'Allow device notifications first.',
                    ),
                  ),
                  value: d['subscribed'] == true,
                  onChanged: busy
                      ? null
                      : (v) async {
                          setState(() => busy = true);
                          try {
                            await s.setAlerts(
                              v,
                              Directionality.of(context) == TextDirection.ltr,
                            );
                          } catch (_) {
                            if (v) {
                              try {
                                await s.setAlerts(false, false);
                              } catch (_) {}
                            }
                            if (mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    t(
                                      'مجوز اعلان یا اتصال را بررسی کنید',
                                      'Check notification permission and connection',
                                    ),
                                  ),
                                ),
                              );
                          } finally {
                            await m.refresh();
                            if (mounted) setState(() => busy = false);
                          }
                        },
                ),
              TextButton.icon(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => notification('request', m.english),
                label: Text(t('مجوز اعلان گوشی', 'Allow device notifications')),
              ),
              Text(
                t(
                  'بررسی پس‌زمینه در اندروید تقریباً هر ۱۵ دقیقه انجام می‌شود و ممکن است دیرتر برسد. برای فوریت پزشکی به آن تکیه نکنید.',
                  'Android background checks run about every 15 minutes and may be delayed. Not for emergencies.',
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}
