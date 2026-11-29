import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../design/theme.dart';

String _text(BuildContext context, String en, String fa) =>
    context.isRtl ? fa : en;

const _schedulePrefix = 'local.reminder.';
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
            for (final medicine in medicines) ..._times(prefs, medicine),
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

List<int> _times(SharedPreferences? prefs, String medicine) =>
    (prefs?.getStringList('$_schedulePrefix$medicine') ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((time) => time >= 0 && time < 1440)
        .toSet()
        .toList()
      ..sort();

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
  late final _minutes = _times(widget.prefs, widget.medicine);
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
      if (saved)
        await syncDoseAlerts(
          widget.prefs,
          english,
          request: _minutes.isNotEmpty,
        );
      if (!mounted) return;
      if (saved) {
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
    appBar: AppBar(title: Text(_text(context, 'Dose times', 'زمان‌های مصرف'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(widget.medicine, style: context.text.h1),
        const SizedBox(height: 16),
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
        for (final minutes in _times(widget.prefs, medicine))
          (minutes, medicine),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final outstanding = doses.where(
      (dose) => !recorded.containsKey(_doseKey(dose.$2, dose.$1)),
    );
    final visible = widget.compact ? outstanding.take(1) : doses;
    final now = TimeOfDay.now();
    final currentMinute = now.hour * 60 + now.minute;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.compact
              ? _text(context, 'Next unrecorded dose', 'نوبت ثبت‌نشدهٔ بعدی')
              : _text(context, 'Today’s schedule', 'برنامهٔ مصرف امروز'),
          style: context.text.h2,
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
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
        for (final (minutes, medicine) in visible)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(medicine, style: context.text.h3),
                  Text(
                    _time(minutes).format(context),
                    style: context.text.body,
                  ),
                  if (recorded[_doseKey(medicine, minutes)]
                      case final String time)
                    Text(
                      _text(context, 'Recorded at $time', 'ثبت مصرف در $time'),
                    )
                  else ...[
                    if (currentMinute > minutes)
                      Text(
                        _text(context, 'No intake recorded', 'مصرف ثبت نشده'),
                      ),
                    FilledButton(
                      onPressed: _saving
                          ? null
                          : () => _record(medicine, minutes),
                      child: Text(_text(context, 'Record intake', 'ثبت مصرف')),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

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
        Text(
          _text(context, 'No connected contacts', 'هنوز مخاطبی متصل نشده است'),
          style: context.text.h2,
        ),
        const SizedBox(height: 10),
        Text(
          _text(
            context,
            'Messaging requires a connected account and an eligible recipient.',
            'ارسال پیام به حساب متصل و گیرندهٔ مجاز نیاز دارد.',
          ),
        ),
        const SizedBox(height: 12),
        for (final (label, icon) in contacts)
          Card(
            child: ListTile(
              leading: Icon(icon, color: context.colors.accent),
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
