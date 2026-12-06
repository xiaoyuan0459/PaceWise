import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/morning_guidance.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 概览：三个核心数字、训练状态主图、跑力趋势、个人纪录和最近的训练。
///
/// 宽屏上主图在左，赛事倒计时和跑力趋势在右；窄屏按这个顺序往下排。
class OverviewPage extends ConsumerStatefulWidget {
  const OverviewPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  ConsumerState<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends ConsumerState<OverviewPage> {
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPrivacyNoticeIfNeeded();
    });
  }

  Future<void> _showPrivacyNoticeIfNeeded() async {
    final shouldShow = await PrivacyNoticeStore.shouldShow();
    if (!mounted || !shouldShow) return;
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.privacyTitle),
        content: Text(l10n.privacyBody),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.privacyOk),
          ),
        ],
      ),
    );
    await PrivacyNoticeStore.markSeen();
  }

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      _toast(l10n.syncNotAuthorized);
      return;
    }
    setState(() => _syncing = true);
    try {
      final outcome = await performSync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      unawaited(runAutomaticAiAnalyses(ref));
      _toast(
        outcome.success
            ? '${l10n.syncDone} · ${outcome.records}'
            : '${l10n.syncFailed}: ${outcome.message ?? ''}',
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gap = AppSpace.sectionOf(context);
    final summary = ref.watch(metricSummaryProvider(30)).asData?.value;
    final auth = ref.watch(authStatusProvider).asData?.value;
    final powerTrend =
        ref
            .watch(metricTrendProvider((metric: 'power', days: 30)))
            .asData
            ?.value ??
        const [];
    final hasData = summary != null && summary.workouts > 0;
    final recentWorkouts =
        ref.watch(recentWorkoutsProvider(3)).asData?.value ?? const [];
    final records = ref.watch(personalRecordsProvider).asData?.value;
    final hasRecords =
        records?.records.any((record) => record.best != null) ?? false;
    final loadState =
        ref.watch(loadStateProvider(90)).asData?.value ?? const [];
    final racePlans =
        ref.watch(racePlansProvider).asData?.value ?? const <RacePlan>[];
    final upcomingRace = nearestUpcomingRace(racePlans);

    final sections = <Widget>[
      StaggerIn(index: 0, child: _StatPanel(summary: summary)),
      if (hasData || auth?.authorized == true) ...[
        SizedBox(height: gap),
        const MorningGuidancePanel(),
      ],
      if (!hasData) ...[
        SizedBox(height: gap),
        StaggerIn(
          index: 1,
          child: _EmptyPanel(
            authorized: auth?.authorized ?? false,
            onConnect: () => context.push('/settings'),
            onSync: _syncing ? null : _sync,
          ),
        ),
        SizedBox(height: gap),
        if (upcomingRace != null)
          RaceCard(race: upcomingRace)
        else
          _EntryPanel(rows: [_racesRow(l10n, context)]),
      ],
      if (hasData) ...[
        SizedBox(height: gap),
        StaggerIn(
          index: 1,
          child: TwoColumn(
            leftFlex: 8,
            rightFlex: 5,
            left: _FormPanel(points: loadState),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (upcomingRace != null) ...[
                  RaceCard(race: upcomingRace),
                  SizedBox(height: gap),
                ],
                _PowerTrendPanel(points: powerTrend),
              ],
            ),
          ),
        ),
        if (hasRecords) ...[
          SizedBox(height: gap),
          StaggerIn(
            index: 2,
            child: PersonalRecordsPanel(records: records!.records),
          ),
        ],
        if (recentWorkouts.isNotEmpty) ...[
          SizedBox(height: gap),
          StaggerIn(
            index: 3,
            child: _RecentTrainingPanel(workouts: recentWorkouts),
          ),
        ],
        SizedBox(height: gap),
        _EntryPanel(
          rows: [
            LinkRow(
              icon: Icons.bar_chart,
              title: l10n.statisticsTitle,
              subtitle: l10n.statisticsEntryNote,
              onTap: () => context.push('/statistics'),
            ),
            LinkRow(
              icon: Icons.compare_arrows,
              title: l10n.viewComparison,
              onTap: () => openHub(context, '/compare'),
            ),
            LinkRow(
              icon: Icons.forum_outlined,
              title: l10n.aiWeeklySummaryTitle,
              subtitle: l10n.aiWeeklySummaryEmptyBody,
              onTap: () => openHub(
                context,
                '/ai?prompt=${Uri.encodeQueryComponent(l10n.aiWeeklySummaryPrompt)}',
              ),
            ),
            if (upcomingRace == null) _racesRow(l10n, context),
          ],
        ),
      ],
      SizedBox(height: gap),
      const _LocalOnlyNote(),
    ];

    return PageScaffold(
      title: l10n.navOverview,
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: l10n.syncNow,
          onPressed: _syncing ? null : _sync,
          icon: _syncing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync, size: 20),
        ),
        const SizedBox(width: 4),
      ],
      body: PageBody(children: sections),
    );
  }

  LinkRow _racesRow(AppLocalizations l10n, BuildContext context) {
    return LinkRow(
      icon: Icons.flag_outlined,
      title: l10n.navRaces,
      subtitle: l10n.racesEntryNote,
      onTap: () => context.push('/races'),
    );
  }
}

/// 三个核心数字，下面用一行小字说明变化是和谁比的。
class _StatPanel extends StatelessWidget {
  const _StatPanel({required this.summary});

  final rust.MetricSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final power = summary?.currentPower;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatRow(
            children: [
              StatTile(
                label: l10n.currentPower,
                value: power == null ? '--' : formatDecimal(power),
                emphasis: true,
                figureStyle: theme.textTheme.headlineMedium,
                delta: DeltaOrDash(
                  delta: higherIsBetter(l10n, power, summary?.previousPower),
                ),
              ),
              StatTile(
                label: l10n.distance30d,
                value: formatKilometers(summary?.distanceMeters),
                unit: 'km',
                delta: DeltaOrDash(
                  delta: moreIsBetter(
                    l10n,
                    _kilometers(summary?.distanceMeters),
                    _kilometers(summary?.previousDistanceMeters),
                    suffix: ' km',
                  ),
                ),
              ),
              StatTile(
                label: l10n.averagePace,
                value: formatPace(summary?.avgPaceSecPerKm),
                unit: '/km',
                delta: DeltaOrDash(
                  delta: lowerIsBetter(
                    l10n,
                    summary?.avgPaceSecPerKm,
                    summary?.previousAvgPaceSecPerKm,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.overviewDeltaNote,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          ),
        ],
      ),
    );
  }
}

double? _kilometers(num? meters) => meters == null ? null : meters / 1000;

/// 训练状态：体能和疲劳两条曲线，中间的带子就是状况。
class _FormPanel extends StatelessWidget {
  const _FormPanel({required this.points});

  final List<rust.LoadStatePointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final latest = loadStateForDisplay(points);
    final form = latest?.form;
    final (status, tone) = switch (loadBalance(latest)) {
      null => (l10n.loadStateEmpty, DeltaTone.neutral),
      LoadBalance.belowTypical => (l10n.loadStateReady, DeltaTone.neutral),
      LoadBalance.aboveTypical => (l10n.loadStateTired, DeltaTone.negative),
      LoadBalance.balanced => (l10n.loadStateNormal, DeltaTone.neutral),
    };
    final formPoints = [
      for (final point in points)
        FormPoint(
          date: DateTime.parse(point.date),
          fitness: point.fitness,
          fatigue: point.fatigue,
        ),
    ];
    final height = chartHeight(context, compact: 220, wide: 300);
    return Panel(
      header: PanelHeader(
        title: l10n.loadState,
        subtitle: latest?.form == null
            ? l10n.overviewFormWindow
            : l10n.loadStateAsOf(formatShortDate(DateTime.parse(latest!.date))),
        info: (title: l10n.loadState, body: l10n.loadStateInfo),
        trailing: Text(
          status,
          style: theme.textTheme.labelLarge?.copyWith(
            color: switch (tone) {
              DeltaTone.positive => tones.positive,
              DeltaTone.negative => tones.negative,
              DeltaTone.neutral => tones.textSecondary,
            },
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (points.isEmpty)
            Text(
              l10n.loadStateEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: l10n.loadStateFitness,
                    value: formatDecimal(latest?.fitness),
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: l10n.loadStateFatigue,
                    value: formatDecimal(latest?.fatigue),
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: l10n.loadStateForm,
                    value: _signed(form),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          formPoints.length < 2
              ? ChartEmpty(height: height)
              : FormChart(
                  points: formPoints,
                  fitnessLabel: l10n.loadStateFitness,
                  fatigueLabel: l10n.loadStateFatigue,
                  formLabel: l10n.loadStateForm,
                  height: height,
                  valueFormatter: formatDecimal,
                ),
          if (formPoints.length >= 2) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                LegendDot(
                  color: AppPalette.distance(context),
                  label: l10n.loadStateFitness,
                ),
                LegendDot(
                  color: AppPalette.load(context),
                  label: l10n.loadStateFatigue,
                ),
                LegendDot(color: tones.accent, label: l10n.loadStateForm),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _signed(double? value) {
    if (value == null) return '--';
    final text = formatDecimal(value);
    return value > 0 ? '+$text' : text;
  }
}

class _PowerTrendPanel extends StatelessWidget {
  const _PowerTrendPanel({required this.points});

  final List<rust.TrendPointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final chartPoints = [
      for (final point in points)
        ChartPoint(date: DateTime.parse(point.date), value: point.value),
    ];
    return Panel(
      header: PanelHeader(
        title: l10n.powerTrend,
        subtitle: l10n.last30Days,
        trailing: points.isNotEmpty && points.length < 7
            ? Text(
                l10n.dataIncomplete,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: tones.textMuted),
              )
            : null,
      ),
      child: chartPoints.length < 2
          ? const ChartEmpty()
          : TrendLineChart(
              points: chartPoints,
              smooth: true,
              color: AppPalette.power(context),
              height: chartHeight(context, compact: 168, wide: 168),
              valueFormatter: formatDecimal,
            ),
    );
  }
}

/// 个人纪录：距离、成绩、日期和来源，点一行进那次训练。
class PersonalRecordsPanel extends StatelessWidget {
  const PersonalRecordsPanel({required this.records, super.key});

  final List<rust.PersonalRecordDto> records;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: l10n.personalRecords,
        subtitle: l10n.personalRecordsNote,
      ),
      child: RowList(
        children: [
          for (var index = 0; index < records.length; index++)
            StaggerIn(
              index: index,
              child: _RecordRow(record: records[index], l10n: l10n),
            ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.l10n});

  final rust.PersonalRecordDto record;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final best = record.best;
    final workoutId = best?.workoutId;
    final second = record.runnersUp.isEmpty ? null : record.runnersUp.first;
    final meta = <String>[
      if (best != null) _sourceLabel(best),
      if (second != null)
        l10n.personalRecordSecond(formatDuration(second.seconds)),
    ].join(' · ');
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              _distanceLabel(record.key),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  best == null
                      ? l10n.personalRecordEmpty
                      : formatDuration(best.seconds),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: best == null ? tones.textMuted : null,
                  ),
                ),
                if (best != null)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (workoutId != null) ...[
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 16, color: tones.textMuted),
          ],
        ],
      ),
    );
    if (workoutId == null) return row;
    return Pressable(
      onTap: () => context.push('/workouts/$workoutId'),
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }

  String _distanceLabel(String key) => switch (key) {
    '1.6k' => l10n.recordDistance1600,
    '3k' => l10n.recordDistance3K,
    '5k' => l10n.recordDistance5K,
    '10k' => l10n.recordDistance10K,
    'half' => l10n.recordDistanceHalf,
    'marathon' => l10n.recordDistanceMarathon,
    _ => key,
  };

  /// 有比赛名字就写比赛名，否则写「比赛成绩」或「手表记录」；日期用短格式。
  String _sourceLabel(rust.RecordEffortDto effort) {
    final raceName = effort.raceName?.trim();
    final source = raceName != null && raceName.isNotEmpty
        ? raceName
        : effort.method == 'race'
        ? l10n.personalRecordRace
        : l10n.personalRecordWatch;
    return '$source · ${_shortDate(effort.date)}';
  }

  static String _shortDate(String iso) {
    final date = DateTime.tryParse(iso);
    return date == null ? iso : formatShortDate(date);
  }
}

/// 最近三次训练。
class _RecentTrainingPanel extends StatelessWidget {
  const _RecentTrainingPanel({required this.workouts});

  final List<rust.WorkoutSummaryDto> workouts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: l10n.recentTraining,
        subtitle: l10n.recentTrainingNote,
        trailing: TextButton(
          onPressed: () => context.push('/workouts'),
          child: Text(l10n.viewAll),
        ),
      ),
      child: RowList(
        children: [
          for (var index = 0; index < workouts.length; index++)
            StaggerIn(
              index: index,
              child: WorkoutRow(
                workout: workouts[index],
                onTap: () =>
                    context.push('/workouts/${workouts[index].workoutId}'),
              ),
            ),
        ],
      ),
    );
  }
}

/// 一条训练的行：运动类型的圆点、类型和日期、距离和配速。
///
/// 概览、训练列表和详情页共用。
class WorkoutRow extends StatelessWidget {
  const WorkoutRow({
    required this.workout,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final rust.WorkoutSummaryDto workout;

  /// 主从布局里当前选中的那条。
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final distance = workout.distanceMeters;
    final pace = workout.avgPaceSecPerKm;
    final hasDistance = distance != null && distance > 0;
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final typeColor = workoutTypeColor(context, workout.workoutType);
    final meta = [
      formatDuration(workout.durationSeconds),
      if (workout.avgHr != null) '${workout.avgHr} bpm',
      if (workout.trainingLoad != null)
        '${l10n.detailTrainingLoad} ${formatDecimal(workout.trainingLoad, digits: 0)}',
      if (workout.instantPower != null)
        '${l10n.instantPower} ${formatDecimal(workout.instantPower)}',
    ].join(' · ');
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                typeColor.withValues(alpha: .12),
                tones.card,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              workoutTypeIcon(workout.workoutType),
              size: 18,
              color: typeColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workoutTypeLabel(
                    l10n,
                    workout.workoutType,
                    customLabel: workout.customLabel,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatShortDateTime(start),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hasDistance
                    ? '${formatKilometers(distance)} km'
                    : formatDuration(workout.durationSeconds),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (pace != null)
                Text(
                  '${formatPace(pace)}/km',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else if (workout.trainingLoad != null)
                Text(
                  '${l10n.detailTrainingLoad} ${formatDecimal(workout.trainingLoad, digits: 0)}',
                  style: theme.textTheme.labelMedium,
                ),
            ],
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, size: 16, color: tones.textMuted),
        ],
      ),
    );
    final row = selected
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: tones.raised,
              border: Border(left: BorderSide(color: tones.accent, width: 2)),
            ),
            child: content,
          )
        : content;
    if (onTap == null) return row;
    return Pressable(
      onTap: onTap!,
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }
}

class _EntryPanel extends StatelessWidget {
  const _EntryPanel({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: RowList(children: rows),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.authorized,
    required this.onConnect,
    required this.onSync,
  });

  final bool authorized;
  final VoidCallback onConnect;
  final VoidCallback? onSync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      child: EmptyState(
        title: l10n.noTrainingData,
        body: l10n.overviewEmptyBody,
        action: FilledButton.icon(
          onPressed: authorized ? onSync : onConnect,
          icon: Icon(authorized ? Icons.sync : Icons.link, size: 18),
          label: Text(authorized ? l10n.syncNow : l10n.connectZepp),
        ),
      ),
    );
  }
}

class _LocalOnlyNote extends StatelessWidget {
  const _LocalOnlyNote();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: tones.textMuted);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 14, color: tones.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.localOnly,
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
      ],
    );
  }
}
