import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../design/theme.dart';

String _text(BuildContext context, String en, String fa) =>
    context.isRtl ? fa : en;

const _schedulePrefix = 'local.reminder.';
String doseAmountKey(String medicine) => 'local.doseAmount.$medicine';
String doseAlertsKey(String medicine) => 'local.doseAlerts.$medicine';

String? doseAmount(SharedPreferences? prefs, String medicine) {
  final amount = prefs?.getString(doseAmountKey(medicine));
  return amount == null || amount.isEmpty ? null : amount;
}

String? scheduledDoseTimes(
  BuildContext context,
  SharedPreferences? prefs,
  String medicine,
) {
  final times = doseMinutes(prefs, medicine);
  return times.isEmpty
      ? null
      : times.map((value) => _time(value).format(context)).join(' · ');
}

const doseLogPrefix = 'local.doses.';

const _alarmChannel = MethodChannel('medsmarter/dose_alerts');

Future<bool> syncDoseAlerts(
  SharedPreferences? prefs,
  bool english, {
  bool request = false,
}) async {
  final medicines = prefs?.getStringList('local.medications') ?? [];
  try {
    final allowed =
        await _alarmChannel.invokeMethod<bool>('sync', {
          'minutes': {
            for (final medicine in medicines)
              if (prefs?.getBool(doseAlertsKey(medicine)) != false)
                ...doseMinutes(prefs, medicine),
          }.toList(),
          'english': english,
        }) ??
        false;
    if (!allowed && request) await _alarmChannel.invokeMethod<void>('request');
    return allowed;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

List<String> doseHistory(SharedPreferences? prefs, String day) => [
  for (final entry in prefs?.getStringList('$doseLogPrefix$day') ?? <String>[])
    if (entry.split('\t') case [final key, final scheduled, final recorded])
      '${Uri.decodeComponent(key.substring(0, key.lastIndexOf(':')))} · $scheduled → $recorded',
];

List<int> doseMinutes(SharedPreferences? prefs, String medicine) =>
    (prefs?.getStringList('$_schedulePrefix$medicine') ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((time) => time >= 0 && time < 1440)
        .toSet()
        .toList()
      ..sort();

bool hasDoseSchedule(SharedPreferences? prefs, List<String> medicines) =>
    medicines.any((medicine) => doseMinutes(prefs, medicine).isNotEmpty);

List<String> unscheduledMedicines(
  SharedPreferences? prefs,
  List<String> medicines,
) => medicines
    .where((medicine) => doseMinutes(prefs, medicine).isEmpty)
    .toList();

TimeOfDay _time(int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

class DoseScheduleScreen extends StatefulWidget {
  const DoseScheduleScreen({
    super.key,
    required this.medicine,
    required this.prefs,
  });
  final String medicine;
  final SharedPreferences? prefs;

  @override
  State<DoseScheduleScreen> createState() => _DoseScheduleScreenState();
}

class _DoseScheduleScreenState extends State<DoseScheduleScreen> {
  late final _minutes = doseMinutes(widget.prefs, widget.medicine);
  late final _amount = TextEditingController(
    text: doseAmount(widget.prefs, widget.medicine),
  );
  late bool _alerts =
      widget.prefs?.getBool(doseAlertsKey(widget.medicine)) ?? true;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  bool _saving = false;

  Future<void> _add() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (selected == null || !mounted) return;
    final minutes = selected.hour * 60 + selected.minute;
    if (_minutes.contains(minutes)) return;
    setState(
      () => _minutes
        ..add(minutes)
        ..sort(),
    );
  }

  Future<void> _save() async {
    final english = !context.isRtl;
    setState(() => _saving = true);
    try {
      final saved =
          await widget.prefs?.setStringList(
            '$_schedulePrefix${widget.medicine}',
            _minutes.map((time) => '$time').toList(),
          ) ??
          false;
      final savedDetails =
          saved &&
          (await widget.prefs?.setString(
                doseAmountKey(widget.medicine),
                _amount.text.trim(),
              ) ??
              false) &&
          (await widget.prefs?.setBool(
                doseAlertsKey(widget.medicine),
                _alerts,
              ) ??
              false);
      if (saved) {
        await syncDoseAlerts(
          widget.prefs,
          english,
          request: _alerts && _minutes.isNotEmpty,
        );
      }
      if (!mounted) return;
      if (savedDetails) {
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _text(
                context,
                'Schedule could not be saved.',
                'ذخیرهٔ زمان‌بندی انجام نشد.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_text(context, 'Dose and reminders', 'جزئیات دوز و یادآوری')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _doseCard(
          context,
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _doseIcon(context, Icons.medication_outlined),
            title: Text(widget.medicine, style: context.text.h3),
            subtitle: Text(
              _text(
                context,
                'Edit the existing schedule',
                'ویرایش برنامهٔ مصرف',
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _amount,
          enabled: !_saving,
          maxLength: 60,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.medication_outlined),
            labelText: _text(context, 'Dose amount', 'مقدار مصرف'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _text(context, 'Daily schedule', 'برنامهٔ روزانه'),
          style: context.text.h3,
        ),
        for (final minutes in _minutes)
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(_time(minutes).format(context)),
              trailing: IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                tooltip: _text(context, 'Remove time', 'حذف زمان'),
                onPressed: _saving
                    ? null
                    : () => setState(() => _minutes.remove(minutes)),
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: _saving ? null : _add,
          icon: const Icon(Icons.add),
          label: Text(_text(context, 'Add time', 'افزودن ساعت')),
        ),
        const SizedBox(height: 12),
        _doseCard(
          context,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_none_rounded),
            value: _alerts,
            onChanged: _saving
                ? null
                : (value) => setState(() => _alerts = value),
            title: Text(
              _text(context, 'Reminder notification', 'اعلان یادآوری'),
            ),
          ),
        ),
        Text(
          _text(
            context,
            'Allow notifications when asked. Android may delay alerts to save battery.',
            'برای دریافت اعلان، هنگام درخواست اجازه بدهید. اندروید ممکن است برای ذخیرهٔ باتری اعلان را با تأخیر نمایش دهد.',
          ),
          style: context.text.bodySmall,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_text(context, 'Save schedule', 'ذخیرهٔ برنامه')),
        ),
      ],
    ),
  );
}

class PatientDoseTimeline extends StatefulWidget {
  const PatientDoseTimeline({
    super.key,
    required this.prefs,
    required this.medicines,
    required this.today,
    required this.onChanged,
    this.compact = false,
  });

  final SharedPreferences? prefs;
  final List<String> medicines;
  final String today;
  final VoidCallback onChanged;
  final bool compact;

  @override
  State<PatientDoseTimeline> createState() => _PatientDoseTimelineState();
}

class _PatientDoseTimelineState extends State<PatientDoseTimeline> {
  bool _saving = false;

  Future<void> _record(String medicine, int minutes) async {
    setState(() => _saving = true);
    try {
      final keys = '$_logPrefix${widget.today}';
      final scheduled = _time(minutes).format(context);
      final now = TimeOfDay.now();
      final entries = widget.prefs?.getStringList(keys) ?? [];
      final saved =
          await widget.prefs?.setStringList(keys, [
            ...entries,
            '${_doseKey(medicine, minutes)}\t$scheduled\t${now.format(context)}',
          ]) ??
          false;
      if (!mounted) return;
      if (saved) {
        widget.onChanged();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _text(context, 'Dose could not be saved.', 'ثبت مصرف انجام نشد.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _logPrefix = doseLogPrefix;

  String _doseKey(String medicine, int minutes) =>
      '${Uri.encodeComponent(medicine)}:$minutes';

  @override
  Widget build(BuildContext context) {
    final entries =
        (widget.prefs?.getStringList('$_logPrefix${widget.today}') ?? [])
            .map((row) => row.split('\t'))
            .where((row) => row.length == 3);
    final recorded = {for (final row in entries) row[0]: row[2]};
    final doses = [
      for (final medicine in widget.medicines)
        for (final minutes in doseMinutes(widget.prefs, medicine))
          (minutes, medicine),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final outstanding = doses.where(
      (dose) => !recorded.containsKey(_doseKey(dose.$2, dose.$1)),
    );
    final next = outstanding.firstOrNull;
    final now = TimeOfDay.now();
    final currentMinute = now.hour * 60 + now.minute;
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.compact)
          _doseCard(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _text(context, 'Next unrecorded dose', 'نوبت ثبت‌نشدهٔ بعدی'),
                  style: context.text.h3,
                ),
                const SizedBox(height: 9),
                if (next case (final minutes, final medicine)) ...[
                  Row(
                    children: [
                      _doseIcon(context, Icons.medication_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(medicine, style: context.text.h4),
                            if (doseAmount(widget.prefs, medicine)
                                case final String amount)
                              Text(amount, style: context.text.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _time(minutes).format(context),
                        style: context.text.label,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _record(medicine, minutes),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(_text(context, 'Record intake', 'ثبت مصرف')),
                  ),
                ] else
                  Text(
                    doses.isEmpty
                        ? _text(
                            context,
                            'Set dose times from the medication list.',
                            'زمان مصرف را در بخش داروها تنظیم کنید.',
                          )
                        : _text(
                            context,
                            'All scheduled doses were recorded.',
                            'همهٔ نوبت‌های امروز ثبت شده‌اند.',
                          ),
                  ),
              ],
            ),
          ),
        if (doses.isNotEmpty || !widget.compact) ...[
          if (widget.compact) const SizedBox(height: 16),
          Text(
            widget.compact
                ? _text(context, 'Today’s plan', 'برنامهٔ امروز')
                : _text(context, 'Reminders', 'یادآوری‌ها'),
            style: widget.compact ? context.text.h3 : context.text.h1,
          ),
          const SizedBox(height: 10),
          if (!widget.compact)
            _doseCard(
              context,
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, color: colors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      MaterialLocalizations.of(context)
                          .formatFullDate(DateTime.now()),
                      style: context.text.label,
                    ),
                  ),
                ],
              ),
            ),
          if (doses.isEmpty)
            _doseCard(
              context,
              Text(
                _text(
                  context,
                  'Set dose times from the medication list.',
                  'زمان مصرف را در بخش داروها تنظیم کنید.',
                ),
              ),
            ),
          for (var i = 0; i < doses.length; i++)
            _timelineRow(
              context,
              doses[i],
              recorded,
              currentMinute,
              last: i == doses.length - 1,
            ),
        ],
      ],
    );
  }

  Widget _timelineRow(
    BuildContext context,
    (int, String) dose,
    Map<String, String> recorded,
    int now, {
    required bool last,
  }) {
    final (minutes, medicine) = dose;
    final colors = context.colors;
    final entry = recorded[_doseKey(medicine, minutes)];
    final late = entry == null && now > minutes;
    final color = entry != null
        ? colors.success
        : late
        ? colors.warning
        : colors.accent;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Icon(
                  entry != null
                      ? Icons.check_circle
                      : late
                      ? Icons.schedule
                      : Icons.radio_button_unchecked,
                  color: color,
                  size: 21,
                ),
                if (!last)
                  Expanded(
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: colors.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _doseCard(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(medicine, style: context.text.label),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _time(minutes).format(context),
                        style: context.text.label,
                      ),
                    ],
                  ),
                  if (entry != null)
                    Text(
                      _text(
                        context,
                        'Recorded at $entry',
                        'ثبت مصرف در $entry',
                      ),
                      style: context.text.bodySmall.copyWith(
                        color: colors.success,
                      ),
                    )
                  else if (late)
                    Text(
                      _text(context, 'No intake recorded', 'مصرف ثبت نشده'),
                      style: context.text.bodySmall.copyWith(
                        color: colors.warning,
                      ),
                    ),
                  if (!widget.compact && entry == null) ...[
                    const SizedBox(height: 9),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _record(medicine, minutes),
                        child: Text(
                          _text(context, 'Record intake', 'ثبت مصرف'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              tint: entry != null
                  ? colors.successContainer
                  : late
                  ? colors.warningContainer
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _doseIcon(BuildContext context, IconData icon) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: context.colors.primaryContainer,
    borderRadius: BorderRadius.circular(13),
  ),
  child: Icon(icon, color: context.colors.accent),
);

Widget _doseCard(BuildContext context, Widget child, {Color? tint}) => Card(
  margin: const EdgeInsets.only(bottom: 8),
  color: tint ?? context.colors.surface,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(15),
    side: BorderSide(color: context.colors.border),
  ),
  child: Padding(padding: const EdgeInsets.all(13), child: child),
);

class CareMessagesScreen extends StatelessWidget {
  const CareMessagesScreen({
    super.key,
    required this.contacts,
    required this.drafts,
  });
  final List<(String, IconData)> contacts;
  final Map<String, String> drafts;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_text(context, 'Care team messages', 'گفت‌وگو با تیم درمان')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(_text(context, 'Messages', 'پیام‌ها'), style: context.text.h1),
        const SizedBox(height: 10),
        _doseCard(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _doseIcon(context, Icons.mail_outline),
              const SizedBox(height: 8),
              Text(
                _text(
                  context,
                  'No connected contacts',
                  'هنوز مخاطبی متصل نشده است',
                ),
                style: context.text.h3,
              ),
              const SizedBox(height: 6),
              Text(
                _text(
                  context,
                  'Messaging requires a connected account and an eligible recipient.',
                  'ارسال پیام به حساب متصل و گیرندهٔ مجاز نیاز دارد.',
                ),
              ),
            ],
          ),
          tint: context.colors.primaryContainer,
        ),
        const SizedBox(height: 12),
        for (final (label, icon) in contacts)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: context.colors.border),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: context.colors.primaryContainer,
                child: Icon(icon, color: context.colors.accent),
              ),
              trailing: const Icon(Icons.chevron_right),
              title: Text(label),
              subtitle: Text(
                _text(context, 'Open message draft', 'باز کردن پیش‌نویس پیام'),
              ),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: Text(label)),
                    body: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          _text(
                            context,
                            'Draft only. Messages cannot be sent without a connected recipient.',
                            'پیش‌نویس. برای ارسال پیام باید گیرندهٔ مجاز متصل باشد.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: drafts[label],
                          onChanged: (value) => drafts[label] = value,
                          minLines: 3,
                          maxLines: 6,
                          maxLength: 500,
                          decoration: InputDecoration(
                            labelText: _text(
                              context,
                              'Message draft',
                              'پیش‌نویس پیام',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
