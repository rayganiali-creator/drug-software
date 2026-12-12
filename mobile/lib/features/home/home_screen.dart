import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../components/app_icon.dart';
import '../../components/buttons.dart';
import '../../components/containers.dart';
import '../../components/display.dart';
import '../../components/health.dart';
import '../../components/screen.dart';
import '../../components/surface3d.dart';
import '../../components/tone.dart';
import '../../core/app_scope.dart';
import '../../core/formatters.dart';
import '../../core/l10n.dart';
import '../../components/sample_notice.dart';
import '../../core/models.dart';
import '../../design/theme.dart';
import '../../design/tokens.g.dart';

class _HomeData {
  const _HomeData(
    this.patient,
    this.doses,
    this.alerts,
    this.activity,
    this.quick,
    this.series,
    this.checkedIn,
  );
  final Patient patient;
  final List<Dose> doses;
  final List<HealthAlert> alerts;
  final List<ActivityItem> activity;
  final List<Localized> quick;
  final List<int> series;
  final bool checkedIn;
}

Future<_HomeData> _load(BuildContext context) async {
  final s = context.services;
  final id = context.app.data.currentPatientId;
  final r = await Future.wait<Object>([
    s.patients.current(),
    s.medications.todaysDoses(id),
    s.notifications.alerts(id),
    s.notifications.activity(id),
    s.ai.quickQuestions(),
    s.analytics.adherenceSeries(id),
    s.patients.hasCheckedInToday(),
  ]);
  return _HomeData(
    r[0] as Patient,
    r[1] as List<Dose>,
    r[2] as List<HealthAlert>,
    r[3] as List<ActivityItem>,
    r[4] as List<Localized>,
    r[5] as List<int>,
    r[6] as bool,
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: context.t('nav.home'),
      visuallyHiddenTitle: true,
      children: [
        const SampleDataNotice(
          realRoute: '/profile/taking',
          realLabelKey: 'sample.real.taking',
        ),
        AsyncView<_HomeData>(
          load: () => _load(context),
          loadingRows: 3,
          builder: (context, d, update) => _HomeBody(
            data: d,
            onDosesChanged: (doses) => update(
              _HomeData(
                d.patient,
                doses,
                d.alerts,
                d.activity,
                d.quick,
                d.series,
                d.checkedIn,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAction {
  const _QuickAction(this.icon, this.labelKey, this.route);
  final String icon;
  final String labelKey;
  final String route;
}

const _quickActions = [
  _QuickAction('pill', 'nav.medications', '/medications'),
  _QuickAction('sparkles', 'nav.assistant', '/assistant'),
  _QuickAction('checkCircle', 'nav.checkin', '/checkin'),
];

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.action, required this.onTap});
  final _QuickAction action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Press3D(
      onTap: onTap,
      radius: 16,
      depth: 4,
      glass: true,
      semanticLabel: context.t(action.labelKey),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s2,
        vertical: Space.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: AppIcon(
                action.icon,
                size: IconSizes.sm,
                color: c.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: Space.s2),
          Text(
            context.t(action.labelKey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.label.copyWith(
              fontSize: 12.5,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.data, required this.onDosesChanged});
  final _HomeData data;
  final ValueChanged<List<Dose>> onDosesChanged;

  Future<void> _take(BuildContext context, Dose d) async {
    final svc = context.services;
    HapticFeedback.lightImpact();
    onDosesChanged(await svc.medications.setDose(d.id, DoseStatus.taken));
    if (!context.mounted) return;
    showAppToast(
      context,
      context.t('home.doseRecorded', {'name': context.loc(d.drug.name)}),
      tone: Tone.success,
      actionLabel: context.t('common.undo'),
      onAction: () async => onDosesChanged(
        await svc.medications.setDose(d.id, DoseStatus.upcoming),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final now = context.app.clock();
    final first = context.loc(data.patient.name).split(' ').first;
    final greetKey = now.hour < 12
        ? 'home.goodMorning'
        : now.hour < 18
        ? 'home.goodAfternoon'
        : 'home.goodEvening';

    final greeting = Row(
      children: [
        AppAvatar(name: context.loc(data.patient.name), size: 54),
        const SizedBox(width: Space.s4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.t(greetKey, {'name': first}),
                  style: context.text.h2.copyWith(letterSpacing: -0.3),
                ),
              ),
              Text(
                '${fmt.weekday(now)}، ${fmt.date(now)}',
                style: context.text.bodySmall.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final alerts = data.alerts.take(2).toList();
    final timeline = [for (final d in data.doses.where((d) => !d.tomorrow)) d];

    final next = NextDoseHero(
      doses: data.doses,
      onTake: (d) => _take(context, d),
      onLater: () => showAppToast(context, context.t('home.laterToast')),
    );
    final alertsW = Column(
      children: [
        for (final a in alerts)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s3),
            child: AlertCard(
              tone: a.severity == 'warning' ? Tone.warning : Tone.info,
              title: context.loc(a.title),
              body: context.loc(a.body),
              actions: [
                AppButton(
                  label: context.t('home.viewMedications'),
                  onPressed: () => context.go('/medications'),
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                ),
              ],
            ),
          ),
        if (data.alerts.length > alerts.length)
          AppButton(
            label: context.t('home.allAlerts'),
            variant: ButtonVariant.ghost,
            size: ButtonSize.sm,
            onPressed: () => showAppBottomSheet<void>(
              context,
              title: context.t('home.alerts'),
              closeLabel: context.t('common.close'),
              body: Column(
                children: [
                  for (final a in data.alerts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.s3),
                      child: AlertCard(
                        tone: a.severity == 'warning'
                            ? Tone.warning
                            : Tone.info,
                        title: context.loc(a.title),
                        body: context.loc(a.body),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );

    final quick = Row(
      children: [
        for (final a in _quickActions)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s1),
              child: _QuickTile(action: a, onTap: () => context.go(a.route)),
            ),
          ),
      ],
    );

    final ai = Press3D(
      radius: 18,
      depth: 4,
      glass: true,
      padding: const EdgeInsets.all(Space.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.colors.accentContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: AppIcon(
                    'sparkles',
                    size: IconSizes.sm,
                    color: context.colors.onAccentContainer,
                  ),
                ),
              ),
              const SizedBox(width: Space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('home.askTitle'), style: context.text.h4),
                    Text(
                      context.t('home.askBody'),
                      style: context.text.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s3),
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            children: [
              for (final q in data.quick.take(3))
                AppChip(
                  label: context.loc(q),
                  icon: 'sparkles',
                  ai: true,
                  onTap: () => context.go(
                    '/assistant?q=${Uri.encodeComponent(context.loc(q))}',
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s3),
          AppButton(
            label: context.t('home.openAssistant'),
            variant: ButtonVariant.ai,
            iconStart: 'sparkles',
            block: true,
            onPressed: () => context.go('/assistant'),
          ),
        ],
      ),
    );

    final today = AppCard(
      title: context.t('home.today'),
      subtitle: context.t('home.todaySub', {'n': fmt.number(timeline.length)}),
      child: timeline.isEmpty
          ? Text(context.t('home.noDoses'), style: context.text.bodySmall)
          : AppTimeline(
              entries: [
                for (final d in timeline)
                  TimelineEntry(
                    title:
                        '${context.loc(d.drug.name)} ${isolateLtr(d.drug.strength)}',
                    meta:
                        '${fmt.time(d.time)} · ${d.status == DoseStatus.taken
                            ? context.t('dose.taken')
                            : d.status == DoseStatus.missed
                            ? context.t('dose.missed')
                            : context.t('dose.upcoming')}',
                    icon: d.status == DoseStatus.taken
                        ? 'check'
                        : d.status == DoseStatus.missed
                        ? 'alertTriangle'
                        : 'clock',
                    tone: d.status == DoseStatus.taken
                        ? Tone.success
                        : d.status == DoseStatus.missed
                        ? Tone.warning
                        : Tone.neutral,
                    current: d.isNext,
                    trailing: d.status == DoseStatus.missed
                        ? AppButton(
                            label: context.t('dose.markTaken'),
                            variant: ButtonVariant.ghost,
                            size: ButtonSize.sm,
                            onPressed: () => _take(context, d),
                          )
                        : null,
                  ),
              ],
            ),
    );
    final checkin = CheckInCard(
      done: data.checkedIn,
      onStart: () => context.go('/checkin'),
    );
    final adherence = AdherenceCard(
      value: data.patient.adherence,
      series: data.series.length > 14
          ? data.series.sublist(data.series.length - 14)
          : data.series,
    );
    final activity = AppCard(
      title: context.t('home.recent'),
      flush: true,
      child: Column(
        children: [
          for (final a in data.activity)
            AppListTile(
              title: context.loc(a.text),
              meta: fmt.relativeMinutes(
                a.minutesAgo,
                (k, p) => context.t(k, p),
              ),
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: context.colors.surfaceSunken,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: AppIcon(
                    {
                          'dose': 'check',
                          'checkin': 'checkCircle',
                          'ai': 'sparkles',
                          'review': 'clipboard',
                        }[a.kind] ??
                        'info',
                    size: IconSizes.xs,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final twoCol = box.maxWidth >= 860;
        const gap = SizedBox(height: Space.s4);
        if (!twoCol) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              greeting,
              gap,
              next,
              gap,
              quick,
              if (alerts.isNotEmpty) gap,
              alertsW,
              if (alerts.isNotEmpty) gap,
              today,
              gap,
              ai,
              gap,
              adherence,
              gap,
              checkin,
              gap,
              activity,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            greeting,
            gap,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 13,
                  child: Column(
                    children: [
                      next,
                      gap,
                      quick,
                      if (alerts.isNotEmpty) gap,
                      alertsW,
                      if (alerts.isNotEmpty) gap,
                      today,
                    ],
                  ),
                ),
                const SizedBox(width: Space.s5),
                Expanded(
                  flex: 10,
                  child: Column(
                    children: [adherence, gap, ai, gap, checkin, gap, activity],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The signature panel: the next dose reads as one calm, high-contrast block.
class NextDoseHero extends StatelessWidget {
  const NextDoseHero({
    super.key,
    required this.doses,
    required this.onTake,
    required this.onLater,
  });
  final List<Dose> doses;
  final ValueChanged<Dose> onTake;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = context.fmt;
    final next = doses.where((d) => d.isNext).firstOrNull;
    final done = next == null;
    final on = done ? c.onSuccess : c.onPrimary;
    final start = done ? c.success : c.primary;
    final end = done
        ? Color.lerp(c.success, c.secondary, 0.55)!
        : Color.lerp(c.primary, c.secondary, 0.45)!;
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: start.withValues(alpha: 0.28),
          offset: const Offset(0, 10),
          blurRadius: 26,
          spreadRadius: -8,
        ),
      ],
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [start, end],
      ),
    );

    if (done) {
      return Container(
        decoration: decoration,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(Space.s5),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: AppIcon('checkCircle', color: on, size: 24),
                  ),
                ),
                const SizedBox(width: Space.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('home.allDone'),
                        style: context.text.h3.copyWith(color: on),
                      ),
                      Text(
                        context.t('home.allDoneBody'),
                        style: context.text.bodySmall.copyWith(
                          color: on.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final now = context.app.clock();
    final mins =
        (int.parse(next.time.substring(0, 2)) * 60 +
            int.parse(next.time.substring(3)) +
            (next.tomorrow ? 1440 : 0)) -
        (now.hour * 60 + now.minute);
    final count = mins <= 0
        ? context.t('home.dueNow')
        : mins < 60
        ? context.t('home.inMinutes', {'n': fmt.number(mins)})
        : context.t('home.inHours', {
            'h': fmt.number(mins ~/ 60),
            'm': fmt.number(mins % 60),
          });

    return Semantics(
      container: true,
      label: context.t('med.nextDose'),
      child: Container(
        decoration: decoration,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              PositionedDirectional(
                top: -70,
                end: -40,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: Space.s2,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon('clock', size: IconSizes.xs, color: on),
                                const SizedBox(width: Space.s1),
                                Flexible(
                                  child: Text(
                                    '${context.t('med.nextDose')}${next.tomorrow ? ' · ${context.t('home.tomorrow')}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.text.caption.copyWith(
                                      color: on,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.s2),
                        Text(
                          count,
                          style: context.text.caption.copyWith(
                            color: on.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s3),
                    Text(
                      fmt.time(next.time),
                      style: context.text.display.copyWith(
                        color: on,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        fontSize: 44,
                      ),
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(height: Space.s1),
                    Text(
                      '${context.loc(next.drug.name)} ${isolateLtr(next.drug.strength)}',
                      style: context.text.h3.copyWith(color: on),
                    ),
                    Text(
                      '${context.loc(next.drug.form)} · ${context.loc(next.drug.instructions)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall.copyWith(
                        color: on.withValues(alpha: 0.82),
                      ),
                    ),
                    const SizedBox(height: Space.s5),
                    Row(
                      children: [
                        Flexible(
                          flex: 3,
                          child: SizedBox(
                            height: ControlHeights.lg,
                            child: FilledButton(
                              onPressed: next.tomorrow
                                  ? null
                                  : () => onTake(next),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: start,
                                elevation: 0,
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: Space.s4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: context.text.button,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppIcon(
                                    'check',
                                    size: IconSizes.sm,
                                    color: start,
                                  ),
                                  const SizedBox(width: Space.s2),
                                  Flexible(
                                    child: Text(
                                      context.t('home.tookIt'),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.s2),
                        Flexible(
                          flex: 2,
                          child: SizedBox(
                            height: ControlHeights.lg,
                            child: OutlinedButton(
                              onPressed: onLater,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: on,
                                side: BorderSide(
                                  color: on.withValues(alpha: 0.45),
                                ),
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: Space.s3,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                textStyle: context.text.button.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                              child: Text(
                                context.t('home.remindLater'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
