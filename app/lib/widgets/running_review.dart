import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart' show ChartEmpty;
import 'package:pacebridge/widgets/ui.dart';

class RunningReviewPanel extends ConsumerWidget {
  const RunningReviewPanel({
    required this.range,
    this.showIntensity = true,
    super.key,
  });

  final RunningReviewRange range;
  final bool showIntensity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(runningReviewProvider(range));
    return Panel(
      header: PanelHeader(
        title: l10n.runningReviewTitle,
        subtitle: '${range.from} – ${range.to}',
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
        data: (review) =>
            _RunningReviewBody(review: review, showIntensity: showIntensity),
      ),
    );
  }
}

class _RunningReviewBody extends StatelessWidget {
  const _RunningReviewBody({required this.review, required this.showIntensity});

  final RunningReview review;
  final bool showIntensity;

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
        if (showIntensity) ...[
          const Divider(height: 24),
          Text(l10n.runningReviewPaceZones, style: style),
          const SizedBox(height: 6),
          if (review.paceSeconds == 0)
            Text(l10n.runningReviewNoData)
          else ...[
            Text(l10n.runningReviewCoverage(paceSource, coverage)),
            for (final zone in review.paceZones)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(_zoneName(l10n, zone.key)),
                subtitle: zone.measuredTrimp == null
                    ? null
                    : Text(
                        l10n.runningReviewLoad(
                          formatDecimal(zone.measuredTrimp),
                          formatDuration(zone.heartRateSeconds),
                        ),
                      ),
                trailing: Text(formatDuration(zone.seconds)),
              ),
          ],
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
            ),
            for (final (index, label) in ['<90%', '90–<100%', '≥100%'].indexed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: Text(formatDuration(fromThreshold[index])),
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

String _zoneName(AppLocalizations l10n, String key) => switch (key) {
  'easy' => l10n.paceZoneEasy,
  'marathon' => l10n.paceZoneMarathon,
  'threshold' => l10n.paceZoneThreshold,
  'anaerobic' => l10n.paceZoneAnaerobic,
  'interval' => l10n.paceZoneInterval,
  'repetition' => l10n.paceZoneRepetition,
  _ => key,
};
