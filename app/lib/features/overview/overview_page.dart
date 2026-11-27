import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';

class OverviewPage extends ConsumerStatefulWidget {
  const OverviewPage({super.key});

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
        icon: const Icon(Icons.lock_outline),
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

    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: Text(l10n.navOverview),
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
                  : const Icon(Icons.sync),
            ),
            const SizedBox(width: 4),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _MetricsCard(summary: summary),
              if (!hasData) ...[
                const SizedBox(height: 16),
                _EmptyCard(
                  authorized: auth?.authorized ?? false,
                  onConnect: () => context.go('/settings'),
                  onSync: _syncing ? null : _sync,
                ),
                const SizedBox(height: 16),
                _RacesEntry(upcoming: upcomingRace),
              ],
              if (hasData) ...[
                const SizedBox(height: 16),
                _PowerTrendCard(points: powerTrend),
                const SizedBox(height: 16),
                _LoadStateCard(points: loadState),
                if (hasRecords) ...[
                  const SizedBox(height: 16),
                  _PersonalRecordsCard(records: records!.records),
                ],
                if (recentWorkouts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _RecentTrainingCard(workouts: recentWorkouts),
                ],
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.bar_chart,
                      color: AppPalette.distance(context),
                    ),
                    title: Text(l10n.statisticsTitle),
                    subtitle: Text(l10n.statisticsEntryNote),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/statistics'),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.compare_arrows,
                      color: AppPalette.pace(context),
                    ),
                    title: Text(l10n.viewComparison),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/compare'),
                  ),
                ),
                const SizedBox(height: 12),
                _RacesEntry(upcoming: upcomingRace),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.localOnly,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _MetricsCard extends StatelessWidget {
  const _MetricsCard({required this.summary});

  final rust.MetricSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = this.summary;

    final power = summary?.currentPower;
    final powerDelta = higherIsBetter(l10n, power, summary?.previousPower);
    final distanceDelta = moreIsBetter(
      l10n,
      _kilometers(summary?.distanceMeters),
      _kilometers(summary?.previousDistanceMeters),
      suffix: ' km',
    );
    final paceDelta = lowerIsBetter(
      l10n,
      summary?.avgPaceSecPerKm,
      summary?.previousAvgPaceSecPerKm,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MetricTile(
                  label: l10n.currentPower,
                  value: power == null ? '--' : formatDecimal(power),
                  unit: '',
                  delta: powerDelta,
                  accent: AppPalette.power(context),
                ),
              ),
              const VerticalDivider(width: 12),
              Expanded(
                child: _MetricTile(
                  label: l10n.distance30d,
                  value: formatKilometers(summary?.distanceMeters),
                  unit: 'km',
                  delta: distanceDelta,
                  accent: AppPalette.distance(context),
                ),
              ),
              const VerticalDivider(width: 12),
              Expanded(
                child: _MetricTile(
                  label: l10n.averagePace,
                  value: formatPace(summary?.avgPaceSecPerKm),
                  unit: '/km',
                  delta: paceDelta,
                  accent: AppPalette.pace(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.delta,
    required this.accent,
  });

  final String label;
  final String value;
  final String unit;
  final ({String label, DeltaTone tone})? delta;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 12,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(
                unit,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        if (delta == null)
          Text(
            '—',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          DeltaChip(label: delta!.label, tone: delta!.tone),
      ],
    );
  }
}

class _RacesEntry extends StatelessWidget {
  const _RacesEntry({required this.upcoming});

  final RacePlan? upcoming;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final race = upcoming;
    final subtitle = race == null
        ? l10n.racesEntryNote
        : '${race.name} · ${race.dateIso} · '
              '${race.daysLeft == 0 ? l10n.raceToday : l10n.raceDaysLeft(race.daysLeft)}';
    return Card(
      child: ListTile(
        leading: Icon(Icons.flag_outlined, color: AppPalette.power(context)),
        title: Text(l10n.navRaces),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/races'),
      ),
    );
  }
}

class _PowerTrendCard extends StatelessWidget {
  const _PowerTrendCard({required this.points});

  final List<rust.TrendPointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chartPoints = [
      for (final point in points)
        ChartPoint(date: DateTime.parse(point.date), value: point.value),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.show_chart,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.powerTrend, style: theme.textTheme.titleMedium),
                      Text(
                        l10n.last30Days,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (points.isNotEmpty && points.length < 7)
                  DeltaChip(
                    label: l10n.dataIncomplete,
                    tone: DeltaTone.neutral,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (chartPoints.isEmpty)
              const ChartEmpty()
            else
              TrendLineChart(
                points: chartPoints,
                color: AppPalette.power(context),
                valueFormatter: (value) => formatDecimal(value),
              ),
          ],
        ),
      ),
    );
  }
}

class _LoadStateCard extends StatelessWidget {
  const _LoadStateCard({required this.points});

  final List<rust.LoadStatePointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final latest = points.isEmpty ? null : points.last;
    final form = latest?.form;
    final (status, tone) = switch (form) {
      null => (null, DeltaTone.neutral),
      > 5 => (l10n.loadStateReady, DeltaTone.positive),
      < -10 => (l10n.loadStateTired, DeltaTone.negative),
      _ => (l10n.loadStateNormal, DeltaTone.neutral),
    };
    final formPoints = [
      for (final point in points)
        if (point.form != null)
          ChartPoint(date: DateTime.parse(point.date), value: point.form!),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.loadState,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (status != null) DeltaChip(label: status, tone: tone),
              ],
            ),
            const SizedBox(height: 12),
            if (points.isEmpty)
              Text(
                l10n.loadStateEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _LoadTile(
                      label: l10n.loadStateFitness,
                      value: formatDecimal(latest?.fitness),
                      color: AppPalette.recovery(context),
                    ),
                  ),
                  Expanded(
                    child: _LoadTile(
                      label: l10n.loadStateFatigue,
                      value: formatDecimal(latest?.fatigue),
                      color: AppPalette.heartRate(context),
                    ),
                  ),
                  Expanded(
                    child: _LoadTile(
                      label: l10n.loadStateForm,
                      value: _signed(form),
                      color: AppPalette.distance(context),
                    ),
                  ),
                ],
              ),
              if (formPoints.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.formTrend,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                TrendLineChart(
                  points: formPoints,
                  height: 96,
                  color: AppPalette.distance(context),
                  valueFormatter: (value) => formatDecimal(value),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                l10n.loadStateInfo,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _signed(double? value) {
    if (value == null) return '--';
    final text = formatDecimal(value);
    return value > 0 ? '+$text' : text;
  }
}

class _LoadTile extends StatelessWidget {
  const _LoadTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _PersonalRecordsCard extends StatelessWidget {
  const _PersonalRecordsCard({required this.records});

  final List<rust.PersonalRecordDto> records;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              Icons.emoji_events_outlined,
              color: AppPalette.load(context),
            ),
            title: Text(l10n.personalRecords),
            subtitle: Text(l10n.personalRecordsNote),
          ),
          const Divider(height: 1),
          for (final record in records) _recordTile(context, theme, record),
        ],
      ),
    );
  }

  Widget _recordTile(
    BuildContext context,
    ThemeData theme,
    rust.PersonalRecordDto record,
  ) {
    final l10n = AppLocalizations.of(context);
    final best = record.best;
    final workoutId = best?.workoutId;
    final second = record.runnersUp.isEmpty ? null : record.runnersUp.first;
    final subtitleParts = <String>[
      if (best != null) _sourceLabel(l10n, best),
      if (second != null)
        l10n.personalRecordSecond(formatDuration(second.seconds)),
    ];
    return ListTile(
      dense: true,
      leading: SizedBox(
        width: 76,
        child: Text(
          _distanceLabel(l10n, record.key),
          style: theme.textTheme.bodyMedium,
        ),
      ),
      title: Text(
        best == null ? l10n.personalRecordEmpty : formatDuration(best.seconds),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      subtitle: subtitleParts.isEmpty ? null : Text(subtitleParts.join(' · ')),
      trailing: workoutId == null
          ? null
          : const Icon(Icons.chevron_right, size: 18),
      onTap: workoutId == null
          ? null
          : () => context.push('/workouts/$workoutId'),
    );
  }

  String _distanceLabel(AppLocalizations l10n, String key) => switch (key) {
    '5k' => l10n.recordDistance5K,
    '10k' => l10n.recordDistance10K,
    'half' => l10n.recordDistanceHalf,
    'marathon' => l10n.recordDistanceMarathon,
    _ => key,
  };

  String _sourceLabel(AppLocalizations l10n, rust.RecordEffortDto effort) {
    final raceName = effort.raceName?.trim();
    if (raceName != null && raceName.isNotEmpty) {
      return '$raceName · ${effort.date}';
    }
    final source = effort.method == 'race'
        ? l10n.personalRecordRace
        : l10n.personalRecordWatch;
    return '$source · ${effort.date}';
  }
}

class _RecentTrainingCard extends StatelessWidget {
  const _RecentTrainingCard({required this.workouts});

  final List<rust.WorkoutSummaryDto> workouts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.history, color: theme.colorScheme.primary),
            title: Text(l10n.recentTraining),
            subtitle: Text(l10n.recentTrainingNote),
            trailing: TextButton(
              onPressed: () => context.push('/workouts'),
              child: Text(l10n.viewAll),
            ),
          ),
          const Divider(height: 1),
          for (final workout in workouts) _workoutTile(context, theme, workout),
        ],
      ),
    );
  }

  Widget _workoutTile(
    BuildContext context,
    ThemeData theme,
    rust.WorkoutSummaryDto workout,
  ) {
    final l10n = AppLocalizations.of(context);
    final distance = workout.distanceMeters;
    final pace = workout.avgPaceSecPerKm;
    final hasDistance = distance != null && distance > 0;
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    return ListTile(
      dense: true,
      leading: Icon(
        workoutTypeIcon(workout.workoutType),
        size: 20,
        color: workoutTypeColor(context, workout.workoutType),
      ),
      title: Text(
        workoutTypeLabel(
          l10n,
          workout.workoutType,
          customLabel: workout.customLabel,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(formatShortDateTime(start)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hasDistance
                    ? '${formatKilometers(distance)} km'
                    : formatDuration(workout.durationSeconds),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                pace != null
                    ? '${formatPace(pace)} /km'
                    : hasDistance
                    ? formatDuration(workout.durationSeconds)
                    : '',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
      onTap: () => context.push('/workouts/${workout.workoutId}'),
    );
  }
}

double? _kilometers(num? meters) => meters == null ? null : meters / 1000;

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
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
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.directions_run,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(l10n.noTrainingData, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.localOnly,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: authorized ? onSync : onConnect,
              icon: Icon(authorized ? Icons.sync : Icons.link),
              label: Text(authorized ? l10n.syncNow : l10n.connectZepp),
            ),
          ],
        ),
      ),
    );
  }
}
