import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart' show ChartEmpty;
import 'package:pacebridge/widgets/ui.dart';

class RunningReviewPanel extends ConsumerWidget {
  const RunningReviewPanel({required this.range, super.key});

  final RunningReviewRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(runningReviewProvider(range));
    return Panel(
      header: PanelHeader(
        title: l10n.runningReviewTitle,
        subtitle: '${range.from} – ${range.to}',
        icon: Icons.directions_run_rounded,
        iconColor: AppTones.of(context).accentInk,
      ),
      child: data.when(
        loading: () => const ChartEmpty(height: 48),
        error: (_, _) => Row(
          children: [
            Expanded(child: Text(l10n.runningReviewUnavailable)),
            TextButton(
              onPressed: () => ref.invalidate(runningReviewProvider(range)),
              child: Text(l10n.retry),
            ),
          ],
        ),
        data: (review) => _RunningReviewBody(review: review),
      ),
    );
  }
}

class _RunningReviewBody extends StatelessWidget {
  const _RunningReviewBody({required this.review});

  final RunningReview review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.titleSmall;
    final fromThreshold = review.heartRateSeconds;
    final coverage = review.roadMovingSeconds == 0
        ? '--'
        : formatPercent(review.paceSeconds / review.roadMovingSeconds);
    final paceSource = switch (review.paceReference) {
      'race' => l10n.runningReviewRaceSource,
      'training' => l10n.runningReviewTrainingSource,
      'current' => l10n.runningReviewHeartRateSource,
      _ => '--',
    };
    if (review.roadRuns + review.treadmillRuns == 0) {
      return Text(l10n.runningReviewNoData);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.runningReviewStability, style: style),
        const SizedBox(height: 6),
        Text(l10n.runningReviewStabilityNote),
        if (review.roadStability.isNotEmpty)
          _StabilityTrend(
            title: l10n.runningReviewRoad,
            weeks: review.roadStability,
          ),
        if (review.treadmillStability.isNotEmpty)
          _StabilityTrend(
            title: l10n.runningReviewTreadmill,
            weeks: review.treadmillStability,
          ),
        if (review.roadStability.isEmpty && review.treadmillStability.isEmpty)
          Text(l10n.runningReviewNoData),
        ...[
          const Divider(height: 24),
          Text(l10n.runningReviewPaceZones, style: style),
          const SizedBox(height: 6),
          if (review.paceSeconds == 0)
            Text(l10n.runningReviewNoData)
          else ...[
            Text(l10n.runningReviewCoverage(paceSource, coverage)),
            for (final (index, zone) in review.paceZones.indexed)
              _DistributionRow(
                label: paceZoneLabel(l10n, zone.key),
                badge: zone.key.toUpperCase(),
                color: AppPalette.zone(context, index),
                value: formatDuration(zone.seconds),
                fraction: zone.seconds / review.paceSeconds,
              ),
          ],
          const Divider(height: 24),
          Text(l10n.runningReviewZoneLoad, style: style),
          const SizedBox(height: 6),
          if (review.paceZones.every((zone) => zone.measuredTrimp == null))
            Text(l10n.runningReviewNoData)
          else
            for (final (index, zone) in review.paceZones.indexed)
              if (zone.measuredTrimp case final trimp?)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      ZoneBadge(
                        label: zone.key.toUpperCase(),
                        color: AppPalette.zone(context, index),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              paceZoneLabel(l10n, zone.key),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                            Text(
                              l10n.runningReviewLoad(
                                formatDecimal(trimp),
                                formatDuration(zone.heartRateSeconds),
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppTones.of(context).textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          const Divider(height: 24),
          Text(l10n.runningReviewHr, style: style),
          const SizedBox(height: 6),
          if (fromThreshold == null)
            Text(l10n.runningReviewNoThreshold)
          else ...[
            Text(
              l10n.runningReviewHrBasis(
                formatDecimal(review.thresholdHr, digits: 0),
                review.thresholdHrDate ?? '--',
              ),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppTones.of(context).textSecondary),
            ),
            for (final (index, label) in ['<90%', '90–<100%', '≥100%'].indexed)
              _DistributionRow(
                label: label,
                color: [
                  AppTones.of(context).info,
                  AppTones.of(context).warning,
                  AppTones.of(context).negative,
                ][index],
                value: formatDuration(fromThreshold[index]),
                fraction: _share(fromThreshold[index], fromThreshold),
              ),
          ],
          const Divider(height: 24),
          Text(l10n.runningReviewDurability, style: style),
          const SizedBox(height: 6),
          Text(
            review.medianDecouplingPct == null
                ? l10n.runningReviewDurabilityEmpty
                : l10n.runningReviewDurabilityValue(
                    formatDecimal(review.medianDecouplingPct),
                    review.durabilitySamples,
                  ),
          ),
        ],
      ],
    );
  }

  double _share(int part, List<int> values) {
    final total = values.fold(0, (sum, seconds) => sum + seconds);
    return total == 0 ? 0 : part / total;
  }
}

class _DistributionRow extends StatelessWidget {
  const _DistributionRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
    this.badge,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Row(
            children: [
              if (badge != null) ...[
                ZoneBadge(label: badge!, color: color),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                value,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedProgressBar(value: fraction, minHeight: 7, color: color),
        ],
      ),
    );
  }
}

class _StabilityTrend extends StatelessWidget {
  const _StabilityTrend({required this.title, required this.weeks});

  final String title;
  final List<StabilityWeek> weeks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latest = weeks.last;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title · ${l10n.runningReviewStabilityValue(formatDecimal(latest.cvPct), latest.workouts)}',
          ),
          if (weeks.length > 1)
            TrendLineChart(
              points: [
                for (final week in weeks)
                  ChartPoint(date: week.week, value: week.cvPct),
              ],
              height: 168,
              valueFormatter: (value) => '${formatDecimal(value)}%',
            ),
        ],
      ),
    );
  }
}
