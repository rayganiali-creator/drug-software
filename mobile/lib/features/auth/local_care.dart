import '../../ui/field_frame.dart';
import '../../components/glass_surface.dart';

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

const _modePrefix = 'local.doseMode.';
const _intervalPrefix = 'local.doseInterval.';
const _startPrefix = 'local.doseStart.';
const _daysPrefix = 'local.doseDays.';
const _endPrefix = 'local.doseEnd.';

bool doseUsesInterval(SharedPreferences? prefs, String medicine) =>
    prefs?.getString('$_modePrefix$medicine') == 'interval';

int doseIntervalHours(SharedPreferences? prefs, String medicine) =>
    (prefs?.getInt('$_intervalPrefix$medicine') ?? 8).clamp(1, 24);

int doseStartMinutes(SharedPreferences? prefs, String medicine) =>
    (prefs?.getInt('$_startPrefix$medicine') ?? 480).clamp(0, 1439);

List<int> doseWeekdays(SharedPreferences? prefs, String medicine) {
  final stored = prefs?.getStringList('$_daysPrefix$medicine');
  final days =
      (stored ?? const ['1', '2', '3', '4', '5', '6', '7'])
          .map(int.tryParse)
          .whereType<int>()
          .where((day) => day >= 1 && day <= 7)
          .toSet()
          .toList()
        ..sort();
  return days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days;
}

DateTime? doseEndDate(SharedPreferences? prefs, String medicine) =>
    DateTime.tryParse(prefs?.getString('$_endPrefix$medicine') ?? '');

String doseDateValue(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

bool isDoseActiveOn(SharedPreferences? prefs, String medicine, DateTime day) {
  if (!doseWeekdays(prefs, medicine).contains(day.weekday)) return false;
  final begin = prefs?.getString('local.doseBegin.$medicine');
  if (begin != null && begin.compareTo(doseDateValue(day)) > 0) return false;
  final end = doseEndDate(prefs, medicine);
  if (end == null) return true;
  final last = DateTime(end.year, end.month, end.day);
  return !DateTime(day.year, day.month, day.day).isAfter(last);
}

/// The dose times that apply on [day]: the explicit times, or a generated series for "every N hours".
List<int> doseMinutesOn(
  SharedPreferences? prefs,
  String medicine,
  DateTime day,
) {
  if (!isDoseActiveOn(prefs, medicine, day)) return const [];
  if (!doseUsesInterval(prefs, medicine)) return doseMinutes(prefs, medicine);
  final step = doseIntervalHours(prefs, medicine) * 60;
  final minutes = <int>[];
  for (
    var time = doseStartMinutes(prefs, medicine);
    time < 1440 && minutes.length < 24;
    time += step
  ) {
    minutes.add(time);
  }
  return minutes;
}

String? scheduledDoseTimes(
  BuildContext context,
  SharedPreferences? prefs,
  String medicine,
) {
  final times = doseMinutesOn(prefs, medicine, DateTime.now());
  if (times.isEmpty) return null;
  final parts = <String>[
    if (doseUsesInterval(prefs, medicine))
      _text(
        context,
        'Every ${doseIntervalHours(prefs, medicine)} hours',
        'هر ${doseIntervalHours(prefs, medicine)} ساعت',
      )
    else
      times.map((value) => _time(value).format(context)).join(' · '),
  ];
  final days = doseWeekdays(prefs, medicine);
  if (days.length < 7) {
    final names = MaterialLocalizations.of(context).narrowWeekdays;
    parts.add(days.map((day) => names[day % 7]).join('، '));
  }
  if (doseEndDate(prefs, medicine) case final DateTime end) {
    parts.add(
      _text(
        context,
        'until ${MaterialLocalizations.of(context).formatShortDate(end)}',
        'تا ${MaterialLocalizations.of(context).formatShortDate(end)}',
      ),
    );
  }
  return parts.join(' · ');
}

const doseLogPrefix = 'local.doses.';

const _alarmChannel = MethodChannel('medsmarter/dose_alerts');

// Rebuild a rolling four-week window on startup, schedule edits and recorded doses.
List<String> pendingAlerts(SharedPreferences? prefs, DateTime now) {
  final times = <String>{};
  for (var offset = -1; offset < 28; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    final logs =
        prefs?.getStringList('$doseLogPrefix${doseDateValue(day)}') ?? [];
    final taken = logs.map((row) => row.split('\t').first).toSet();
    for (final medicine
        in prefs?.getStringList('local.medications') ?? <String>[]) {
      if (prefs?.getBool(doseAlertsKey(medicine)) == false) continue;
      for (final minute in doseMinutesOn(prefs, medicine, day)) {
        if (prefs
                ?.getStringList('local.muted.$medicine')
                ?.contains('$minute') ==
            true)
          continue;
        if (taken.contains('${Uri.encodeComponent(medicine)}:$minute'))
          continue;
        final at = DateTime(
          day.year,
          day.month,
          day.day,
          minute ~/ 60,
          minute % 60,
        ).add(const Duration(minutes: 30));
        if (at.isAfter(now))
          times.add(
            '${doseDateValue(at)} ${at.hour.toString().padLeft(2, "0")}:${at.minute.toString().padLeft(2, "0")}',
          );
      }
    }
  }
  return times.toList()..sort();
}

Future<bool> syncDoseAlerts(
  SharedPreferences? prefs,
  bool english, {
  bool request = false,
}) async {
  final medicines = prefs?.getStringList('local.medications') ?? [];
  try {
    final allowed =
        await _alarmChannel.invokeMethod<bool>('sync', {
          'lateTimes': pendingAlerts(prefs, DateTime.now()),
          'minutes': {
            for (final medicine in medicines)
              if (prefs?.getBool(doseAlertsKey(medicine)) != false)
                ...doseMinutesOn(prefs, medicine, DateTime.now()).where(
                  (v) =>
                      prefs
                          ?.getStringList('local.muted.$medicine')
                          ?.contains('$v') !=
                      true,
                ),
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

Future<void> clearDoseSchedule(
  SharedPreferences? prefs,
  String medicine,
) async {
  for (final prefix in const [
    _modePrefix,
    _intervalPrefix,
    _startPrefix,
    _daysPrefix,
    _endPrefix,
  ]) {
    await prefs?.remove('$prefix$medicine');
  }
}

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
  late final muted =
      (widget.prefs?.getStringList('local.muted.${widget.medicine}') ?? [])
          .toSet();
  late String begin =
      widget.prefs?.getString('local.doseBegin.${widget.medicine}') ?? '';
  late final _minutes = doseMinutes(widget.prefs, widget.medicine);
  late final _amount = TextEditingController(
    text: doseAmount(widget.prefs, widget.medicine),
  );
  late bool _alerts =
      widget.prefs?.getBool(doseAlertsKey(widget.medicine)) ?? true;
  late bool _interval = doseUsesInterval(widget.prefs, widget.medicine);
  late int _hours = doseIntervalHours(widget.prefs, widget.medicine);
  late int _startAt = doseStartMinutes(widget.prefs, widget.medicine);
  late final Set<int> _days = doseWeekdays(
    widget.prefs,
    widget.medicine,
  ).toSet();
  late DateTime? _end = doseEndDate(widget.prefs, widget.medicine);

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  bool _saving = false;

  Future<void> _add() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time(_startAt),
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
    if (_end != null && begin.compareTo(doseDateValue(_end!)) > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پایان نمی‌تواند پیش از شروع باشد.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final saved =
          await widget.prefs?.setStringList(
            '$_schedulePrefix${widget.medicine}',
            _minutes.map((time) => '$time').toList(),
          ) ??
          false;
      if (saved) {
        await widget.prefs?.setString(
          '$_modePrefix${widget.medicine}',
          _interval ? 'interval' : 'times',
        );
        await widget.prefs?.setInt(
          '$_intervalPrefix${widget.medicine}',
          _hours,
        );
        await widget.prefs?.setInt('$_startPrefix${widget.medicine}', _startAt);
        await widget.prefs?.setStringList(
          '$_daysPrefix${widget.medicine}',
          (_days.toList()..sort()).map((day) => '$day').toList(),
        );
        await widget.prefs?.setString(
          'local.doseBegin.${widget.medicine}',
          begin,
        );
        await widget.prefs?.setStringList(
          'local.muted.${widget.medicine}',
          muted.toList(),
        );
        if (_end case final DateTime end) {
          await widget.prefs?.setString(
            '$_endPrefix${widget.medicine}',
            doseDateValue(end),
          );
        } else {
          await widget.prefs?.remove('$_endPrefix${widget.medicine}');
        }
      }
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
          request: _alerts && (_minutes.isNotEmpty || _interval),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _doseCard(
          context,
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _doseIcon(context, Icons.medication_outlined),
            title: Text(widget.medicine),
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
        FieldFrame(
          label: _text(context, 'Dose amount', 'مقدار مصرف'),
          child: TextField(
            controller: _amount,
            enabled: !_saving,
            maxLength: 60,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.medication_outlined),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: Theme.of(context)
                .colorScheme
                .primaryContainer,
            selectedForegroundColor: Theme.of(context)
                .colorScheme
                .onPrimaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          segments: [
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.schedule),
              label: Text(_text(context, 'Fixed times', 'ساعت‌های مشخص')),
            ),
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.timelapse),
              label: Text(_text(context, 'Every N hours', 'هر چند ساعت')),
            ),
          ],
          selected: {_interval},
          onSelectionChanged: _saving
              ? null
              : (value) => setState(() => _interval = value.first),
        ),
        const SizedBox(height: 12),
        if (_interval) ...[
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _hours,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.timelapse),
                    labelText: _text(
                      context,
                      'Hours between doses',
                      'فاصلهٔ بین دوزها',
                    ),
                  ),
                  items: [
                    for (var hour = 1; hour <= 24; hour++)
                      DropdownMenuItem(
                        value: hour,
                        child: Text(
                          _text(context, '$hour hours', '$hour ساعت'),
                        ),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _hours = value);
                        },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _time(_startAt),
                          );
                          if (picked == null) return;
                          setState(
                            () => _startAt = picked.hour * 60 + picked.minute,
                          );
                        },
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(
                    _text(
                      context,
                      'First dose ${_time(_startAt).format(context)}',
                      'دوز اول ${_time(_startAt).format(context)}',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _text(
              context,
              'Doses are generated from the first dose until the end of the day.',
              'دوزها از ساعت دوز اول تا پایان روز ساخته می‌شوند.',
            ),
            style: context.text.bodySmall,
          ),
        ] else ...[
          Text(
            _text(context, 'Daily schedule', 'برنامهٔ روزانه'),
            style: context.text.h3,
          ),
          ListTile(
            title: Text(begin.isEmpty ? 'تاریخ شروع' : begin),
            leading: const Icon(Icons.today),
            trailing: IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () => setState(() => begin = ''),
            ),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                firstDate: DateTime(1900),
                lastDate: DateTime(2150),
              );
              if (d != null && mounted)
                setState(() => begin = doseDateValue(d));
            },
          ),
          for (final minutes in _minutes)
            GlassCard(
              child: ListTile(
                leading: IconButton(
                  tooltip: 'یادآوری این نوبت',
                  icon: Icon(
                    muted.contains('$minutes')
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_active_outlined,
                  ),
                  onPressed: () => setState(() {
                    if (!muted.remove('$minutes')) muted.add('$minutes');
                  }),
                ),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _time(minutes),
                  );
                  if (t == null || !mounted) return;
                  final n = t.hour * 60 + t.minute;
                  if (_minutes.contains(n)) return;
                  setState(() {
                    _minutes.remove(minutes);
                    _minutes.add(n);
                    _minutes.sort();
                    if (muted.remove('$minutes')) muted.add('$n');
                  });
                },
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
        ],
        const SizedBox(height: 12),
        Text(
          _text(context, 'Dose days', 'روزهای مصرف'),
          style: context.text.h3,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var day = 1; day <= 7; day++)
              FilterChip(
                label: Text(
                  MaterialLocalizations.of(context).narrowWeekdays[day % 7],
                ),
                selected: _days.contains(day),
                onSelected: _saving
                    ? null
                    : (selected) => setState(() {
                        if (selected) {
                          _days.add(day);
                        } else if (_days.length > 1) {
                          _days.remove(day);
                        }
                      }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GlassCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: const Icon(Icons.event_outlined),
            title: Text(_text(context, 'End date', 'تاریخ پایان')),
            subtitle: Text(
              _end == null
                  ? _text(
                      context,
                      'No end date (continues)',
                      'بدون پایان (ادامه دارد)',
                    )
                  : MaterialLocalizations.of(context).formatShortDate(_end!),
            ),
            trailing: _end == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: _text(
                      context,
                      'Clear end date',
                      'حذف تاریخ پایان',
                    ),
                    onPressed: _saving
                        ? null
                        : () => setState(() => _end = null),
                  ),
            onTap: _saving
                ? null
                : () async {
                    final today = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _end ?? today,
                      firstDate: today,
                      lastDate: DateTime(today.year + 3),
                    );
                    if (picked == null) return;
                    setState(() => _end = picked);
                  },
          ),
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
        await syncDoseAlerts(
          widget.prefs,
          Directionality.of(context) == TextDirection.ltr,
        );
        if (!mounted) return;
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
        for (final minutes in doseMinutesOn(
          widget.prefs,
          medicine,
          DateTime.now(),
        ))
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
                        style: context.text.h3.copyWith(color: colors.primary),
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

Widget _doseCard(BuildContext context, Widget child, {Color? tint}) =>
    GlassCard(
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
          GlassCard(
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
                        FieldFrame(
                          label: _text(
                            context,
                            'Message draft',
                            'پیش‌نویس پیام',
                          ),
                          child: TextFormField(
                            initialValue: drafts[label],
                            onChanged: (value) => drafts[label] = value,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 500,
                            decoration: InputDecoration(),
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
