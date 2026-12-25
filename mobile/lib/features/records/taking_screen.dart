import 'package:flutter/material.dart';

import '../../api/records_client.dart';
import '../../components/app_icon.dart';
import '../../components/buttons.dart';
import '../../components/containers.dart';
import '../../components/display.dart';
import '../../components/health.dart';
import '../../components/inputs.dart';
import '../../components/screen.dart';
import '../../components/tone.dart';
import '../../core/app_scope.dart';
import '../../core/offline_queue.dart';
import '../../design/theme.dart';
import '../../design/tokens.g.dart';
import 'common.dart';

/// "Medicines I take": today's doses with Taken/Skipped, the current list, and adding a medicine by typing its name.
/// A medicine that is not in the reference is kept as typed and clearly marked; it is never guessed or auto-matched.
class TakingScreen extends StatefulWidget {
  const TakingScreen({super.key});
  @override
  State<TakingScreen> createState() => _TakingScreenState();
}

class _TakingScreenState extends State<TakingScreen> {
  int _gen = 0;
  bool _started = false;
  void _refresh() => setState(() => _gen++);

  /// Binds the offline queue to this account and tries to send what is waiting. The queue is also sent on demand ("Send now").
  Future<void> _syncQueue() async {
    final app = context.app;
    app.offlineQueue.bind(app.records.selfId);
    await app.offlineQueue.sync(app.records);
    if (mounted) _refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      context.app.offlineQueue.bind(context.app.records.selfId);
      if (context.app.offlineQueue.pendingCount > 0) _syncQueue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = context.app.records;
    return ScreenScaffold(
      title: context.t('rec.taking.title'),
      screenIcon: Icons.event_note_outlined,
      children: [
        if (api.selfId == null)
          RecordsErrorPanel(
            const RecordsException(RecordsErrorKind.notConnected),
            _refresh,
          )
        else ...[
          _QueuePanel(onSync: _syncQueue),
          RecordsLoader<List<Json>>(
            key: ValueKey('doses$_gen'),
            load: () => api.doses(DateTime.now()),
            builder: (context, slots, _) => RecSection(
              title: context.t('rec.doses.title'),
              icon: 'clock',
              child: slots.isEmpty
                  ? EmptyState(
                      icon: 'clock',
                      title: context.t('rec.doses.empty'),
                      body: context.t('rec.doses.emptyBody'),
                    )
                  : Column(
                      children: [
                        for (final s in slots)
                          _DoseRow(slot: s, onDone: _refresh),
                      ],
                    ),
            ),
          ),
          RecordsLoader<List<Json>>(
            key: ValueKey('meds$_gen'),
            load: api.medications,
            builder: (context, meds, _) => RecSection(
              title: context.t('rec.meds.title'),
              icon: 'clipboard',
              child: meds.isEmpty
                  ? EmptyState(
                      icon: 'clipboard',
                      title: context.t('rec.meds.empty'),
                      body: context.t('rec.meds.emptyBody'),
                    )
                  : Column(
                      children: [
                        for (final m in meds)
                          _MedRow(med: m, onChanged: _refresh),
                      ],
                    ),
            ),
          ),
          RecordsLoader<Json>(
            key: ValueKey('adh$_gen'),
            load: api.adherenceSummary,
            builder: (context, s, _) => RecSection(
              title: context.t('adh.title'),
              subtitle: context.t('adh.sub', {'n': context.fmt.number(14)}),
              child: _AdherenceView(summary: s),
            ),
          ),
          _AddMedicine(onAdded: _refresh),
        ],
      ],
    );
  }
}

class _DoseRow extends StatefulWidget {
  const _DoseRow({required this.slot, required this.onDone});
  final Json slot;
  final VoidCallback onDone;
  @override
  State<_DoseRow> createState() => _DoseRowState();
}

class _DoseRowState extends State<_DoseRow> with ActionRunner {
  @override
  Widget build(BuildContext context) {
    final s = widget.slot;
    final status = s['status'] as String?;
    final time = '${s['localTime']}'.padRight(5).substring(0, 5);
    final queue = context.app.offlineQueue;
    return ListenableBuilder(
      listenable: queue,
      builder: (context, _) =>
          _build(context, s, status, time, queue.forSlot(s)),
    );
  }

  Future<Object?> _report(Json s, String status) async {
    final result = await context.app.offlineQueue.submitIntake(
      context.app.records,
      s,
      status,
    );
    if (result == SubmitResult.queued && mounted) {
      setState(() => failure = null);
    }
    return result;
  }

  Widget _build(
    BuildContext context,
    Json s,
    String? status,
    String time,
    QueuedOp? queued,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppListTile(
          title: '${s['medicationName']}',
          meta: context.fmt.time(time),
          leading: const AppIcon('clock', size: 20),
          trailing: queued != null && queued.state != QueueState.synced
              ? AppBadge(
                  text: context.t('off.state.${queued.state.name}'),
                  tone: queued.state == QueueState.pending
                      ? Tone.warning
                      : Tone.danger,
                  icon: queued.state == QueueState.pending
                      ? 'clock'
                      : 'alertTriangle',
                )
              : status == null
              ? null
              : AppBadge(
                  text: context.t('rec.intake.$status'),
                  tone: switch (status) {
                    'Taken' => Tone.success,
                    'Missed' => Tone.warning,
                    _ => Tone.neutral,
                  },
                  icon: switch (status) {
                    'Taken' => 'check',
                    'Missed' => 'clock',
                    _ => 'minus',
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: Space.s4,
            end: Space.s4,
            bottom: Space.s3,
          ),
          child: Wrap(
            spacing: Space.s2,
            runSpacing: Space.s1,
            children: [
              AppButton(
                label: context.t('rec.intake.markTaken'),
                compactLabel: true,
                size: ButtonSize.sm,
                variant: ButtonVariant.secondary,
                loading: busy,
                onPressed: () => act(() => _report(s, 'Taken'), widget.onDone),
              ),
              AppButton(
                label: context.t('rec.intake.markSkipped'),
                compactLabel: true,
                size: ButtonSize.sm,
                variant: ButtonVariant.ghost,
                onPressed: busy
                    ? null
                    : () => act(() => _report(s, 'Skipped'), widget.onDone),
              ),
              if ((DateTime.tryParse('${s['scheduledFor']}') ?? DateTime.now())
                  .isBefore(DateTime.now()))
                AppButton(
                  label: context.t('rec.intake.markMissed'),
                  compactLabel: true,
                  size: ButtonSize.sm,
                  variant: ButtonVariant.ghost,
                  onPressed: busy
                      ? null
                      : () => act(() => _report(s, 'Missed'), widget.onDone),
                ),
            ],
          ),
        ),
        if (status == 'Missed')
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Space.s4,
              bottom: Space.s2,
            ),
            child: Text(
              context.t('adh.missedDose.short'),
              style: context.text.caption,
            ),
          ),
        failureAlert(),
      ],
    );
  }
}

/// Reports made without a connection: what is waiting, what failed, what needs a decision. Nothing here is "saved" until sent.
class _QueuePanel extends StatelessWidget {
  const _QueuePanel({required this.onSync});
  final Future<void> Function() onSync;

  @override
  Widget build(BuildContext context) {
    final queue = context.app.offlineQueue;
    return ListenableBuilder(
      listenable: queue,
      builder: (context, _) {
        final ops = [
          for (final o in queue.ops)
            if (o.state != QueueState.synced) o,
        ];
        if (ops.isEmpty) return const SizedBox.shrink();
        return RecSection(
          title: context.t('off.title'),
          icon: 'refresh',
          inset: true,
          subtitle: context.t('off.body'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final o in ops)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppBadge(
                        text:
                            '${context.t('off.state.${o.state.name}')} · ${context.t('rec.intake.${o.status}')}',
                        tone: o.state == QueueState.pending
                            ? Tone.warning
                            : Tone.danger,
                        icon: o.state == QueueState.pending
                            ? 'clock'
                            : 'alertTriangle',
                      ),
                      if (o.state == QueueState.pending)
                        Text(
                          context.t('off.pendingNote'),
                          style: context.text.caption,
                        ),
                      if (o.state == QueueState.conflict)
                        Text(
                          context.t('off.conflictBody'),
                          style: context.text.caption,
                        ),
                      if (o.state == QueueState.failed)
                        Text(
                          context.t('off.failedBody'),
                          style: context.text.caption,
                        ),
                      Wrap(
                        spacing: Space.s2,
                        children: [
                          if (o.state == QueueState.failed)
                            AppButton(
                              label: context.t('off.retry'),
                              size: ButtonSize.sm,
                              variant: ButtonVariant.secondary,
                              onPressed: () {
                                queue.retry(o.id);
                                onSync();
                              },
                            ),
                          if (o.state != QueueState.pending)
                            AppButton(
                              label: context.t(
                                o.state == QueueState.conflict
                                    ? 'off.keepServer'
                                    : 'off.discard',
                              ),
                              size: ButtonSize.sm,
                              variant: ButtonVariant.ghost,
                              onPressed: () => queue.discard(o.id),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (queue.pendingCount > 0)
                AppButton(
                  label: context.t('off.syncNow'),
                  size: ButtonSize.sm,
                  iconStart: 'send',
                  loading: queue.syncing,
                  onPressed: onSync,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MedRow extends StatefulWidget {
  const _MedRow({required this.med, required this.onChanged});
  final Json med;
  final VoidCallback onChanged;
  @override
  State<_MedRow> createState() => _MedRowState();
}

class _MedRowState extends State<_MedRow> with ActionRunner {
  @override
  Widget build(BuildContext context) {
    final m = widget.med;
    final registered = m['isRegistered'] == true;
    final n = (m['frequencyValue'] as num?) ?? 0;
    final freq = context.t('rec.freq.${m['frequency']}', {
      'n': context.fmt.number(n),
    });
    final dose = (m['doseText'] as String?) ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppListTile(
          title: '${m['displayName']}',
          meta: [if (dose.isNotEmpty) dose, freq].join(' · '),
          trailing: Wrap(
            spacing: Space.s2,
            children: [
              AppBadge(
                text: registered
                    ? context.t('rec.meds.registered')
                    : context.t('rec.meds.unregistered'),
                tone: registered ? Tone.info : Tone.warning,
                icon: registered ? 'check' : 'alertTriangle',
              ),
              if (m['referenceIsDemo'] == true) const DemoBadge(),
            ],
          ),
        ),
        if (!registered)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: Space.s4,
            ),
            child: Text(
              context.t('rec.meds.unregisteredNote'),
              style: context.text.caption,
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: Space.s4),
          child: AppButton(
            label: context.t('rec.meds.stop'),
            size: ButtonSize.sm,
            variant: ButtonVariant.ghost,
            loading: busy,
            onPressed: () => act(
              () => context.app.records.stopMedication(
                '${m['id']}',
                (m['version'] as num).toInt(),
              ),
              widget.onChanged,
            ),
          ),
        ),
        failureAlert(),
      ],
    );
  }
}

class _AddMedicine extends StatefulWidget {
  const _AddMedicine({required this.onAdded});
  final VoidCallback onAdded;
  @override
  State<_AddMedicine> createState() => _AddMedicineState();
}

class _AddMedicineState extends State<_AddMedicine> with ActionRunner {
  final _name = TextEditingController();
  final _dose = TextEditingController();
  final _times = TextEditingController(text: '1');
  String _freq = 'TimesPerDay';

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _times.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCard(
    title: context.t('rec.add.title'),
    subtitle: context.t('rec.add.sub'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          label: context.t('rec.add.typedName'),
          hint: context.t('rec.add.typedHint'),
          controller: _name,
        ),
        const SizedBox(height: Space.s3),
        AppTextField(label: context.t('rec.add.dose'), controller: _dose),
        const SizedBox(height: Space.s3),
        AppSelect<String>(
          label: context.t('rec.add.frequency'),
          value: _freq,
          items: {
            for (final f in ['TimesPerDay', 'EveryNHours', 'AsNeeded', 'Other'])
              f: context.t('rec.freqName.$f'),
          },
          onChanged: (v) => setState(() => _freq = v),
        ),
        if (_freq == 'TimesPerDay' || _freq == 'EveryNHours') ...[
          const SizedBox(height: Space.s3),
          AppTextField(
            label: context.t('rec.add.times'),
            controller: _times,
            keyboardType: TextInputType.number,
          ),
        ],
        const SizedBox(height: Space.s3),
        AppButton(
          label: context.t('rec.add'),
          iconStart: 'plus',
          loading: busy,
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) return;
            act(
              () => context.app.records.addMedication(
                name: name,
                dose: _dose.text.trim().isEmpty ? null : _dose.text.trim(),
                frequency: _freq,
                frequencyValue: int.tryParse(_times.text.trim()),
              ),
              () {
                _name.clear();
                _dose.clear();
                widget.onAdded();
              },
            );
          },
        ),
        failureAlert(),
      ],
    ),
  );
}

/// What the patient reported, per medicine. Unknown instructions are listed (never guessed); a planned dose with no record is "not recorded", never "missed".
class _AdherenceView extends StatelessWidget {
  const _AdherenceView({required this.summary});
  final Json summary;

  String _gap(BuildContext context, String g) {
    final key = 'adh.gap.${g.replaceAll('.', '_')}';
    return context.app.strings.has(key) ? context.t(key) : g;
  }

  @override
  Widget build(BuildContext context) {
    final meds = [
      for (final m in (summary['medications'] as List? ?? const [])) m as Json,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.s2,
          children: [
            AppBadge(
              text: context.t('adh.patientReported'),
              tone: Tone.info,
              icon: 'user',
            ),
            if (summary['intakeStale'] == true)
              AppBadge(
                text: context.t('adh.stale'),
                tone: Tone.warning,
                icon: 'clock',
              ),
          ],
        ),
        const SizedBox(height: Space.s2),
        Text(context.t('adh.notice'), style: context.text.caption),
        const SizedBox(height: Space.s3),
        if (meds.isEmpty)
          EmptyState(
            icon: 'pill',
            title: context.t('adh.none'),
            body: context.t('adh.noneBody'),
          )
        else
          for (final m in meds)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${m['medicationName']}', style: context.text.label),
                  if (m['recordingAllowed'] != true)
                    AppBadge(
                      text: context.t('adh.cannotRecord'),
                      tone: Tone.warning,
                      icon: 'alertTriangle',
                    ),
                  Text(
                    '${context.t('adh.planned')}: ${context.fmt.number((m['plannedDoses'] as num?) ?? 0)} · '
                    '${context.t('adh.taken')}: ${context.fmt.number((m['taken'] as num?) ?? 0)} · '
                    '${context.t('adh.skipped')}: ${context.fmt.number((m['skipped'] as num?) ?? 0)} · '
                    '${context.t('adh.missed')}: ${context.fmt.number((m['missed'] as num?) ?? 0)} · '
                    '${context.t('adh.notRecorded')}: ${context.fmt.number((m['notRecorded'] as num?) ?? 0)}',
                    style: context.text.bodySmall,
                  ),
                  if (((m['instructionGaps'] as List?) ?? const [])
                      .isNotEmpty) ...[
                    Text(context.t('adh.gaps'), style: context.text.caption),
                    for (final g in (m['instructionGaps'] as List))
                      Text(
                        '• ${_gap(context, '$g')}',
                        style: context.text.bodySmall,
                      ),
                  ],
                ],
              ),
            ),
        AlertCard(
          title: context.t('adh.missedDose.title'),
          body: context.t('adh.missedDose.body'),
          tone: Tone.info,
        ),
      ],
    );
  }
}
