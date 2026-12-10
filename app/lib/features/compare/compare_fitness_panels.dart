import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 体能页先回答当前训练状态，再提供所选范围中的最好体能。
class CompareTrainingStatusPanel extends StatelessWidget {
  const CompareTrainingStatusPanel({
    required this.points,
    required this.fourWeeks,
    super.key,
  });

  final List<rust.LoadStatePointDto> points;
  final rust.MetricSummaryDto? fourWeeks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final latest = loadStateForDisplay(points);
    final (advice, adviceColor) = switch (loadBalance(latest)) {
      null => (l10n.loadStateEmpty, tones.textMuted),
      LoadBalance.belowTypical => (l10n.loadStateReady, tones.positive),
      LoadBalance.aboveTypical => (l10n.loadStateTired, tones.negative),
      LoadBalance.balanced => (l10n.loadStateNormal, tones.info),
    };
    rust.LoadStatePointDto? peak;
    for (final point in points) {
      final fitness = point.fitness;
      if (fitness != null && (peak == null || fitness >= peak.fitness!)) {
        peak = point;
      }
    }
    final best = peak;
    final distance = fourWeeks?.distanceMeters;
    final load = fourWeeks?.trainingLoad;
    return Panel(
      header: PanelHeader(
        title: l10n.loadState,
        subtitle: latest == null
            ? null
            : l10n.loadStateAsOf(formatShortDate(DateTime.parse(latest.date))),
        icon: Icons.show_chart_rounded,
        iconColor: tones.accentInk,
        info: (title: l10n.loadState, body: l10n.loadStateInfo),
        trailing: TonePill(label: advice, color: adviceColor, compact: true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loadBalance(latest) != null) ...[
            LoadCoachBanner(
              fitness: latest?.fitness,
              fatigue: latest?.fatigue,
              color: adviceColor,
              message: switch (loadBalance(latest)!) {
                LoadBalance.belowTypical => l10n.loadStatusCoachReady,
                LoadBalance.aboveTypical => l10n.loadStatusCoachTired,
                LoadBalance.balanced => l10n.loadStatusCoachBalanced,
              },
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: BentoTile(
                  label: l10n.loadStateForm,
                  value: formatDecimal(latest?.form),
                  color: adviceColor,
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BentoTile(
                  label: l10n.loadStateFitness,
                  value: formatDecimal(latest?.fitness),
                  color: AppPalette.distance(context),
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BentoTile(
                  label: l10n.loadStateFatigue,
                  value: formatDecimal(latest?.fatigue),
                  color: AppPalette.load(context),
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          if (best != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                icon: const Icon(Icons.emoji_events_outlined, size: 16),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l10n.bestFitness),
                    content: Text(
                      '${formatDecimal(best.fitness)} · ${formatShortDate(DateTime.parse(best.date))}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: Text(l10n.planClose),
                      ),
                    ],
                  ),
                ),
                label: Text(l10n.bestFitness),
              ),
            ),
          ],
          const Divider(height: 20),
          Text(
            l10n.weeklyAverageNote,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: BentoTile(
                  label: l10n.weeklyDistance,
                  value: distance == null
                      ? '--'
                      : formatKilometers(distance / 4),
                  unit: distance == null ? null : 'km',
                  icon: Icons.route_rounded,
                  color: AppPalette.distance(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BentoTile(
                  label: l10n.weeklyLoad,
                  value: formatDecimal(load == null ? null : load / 4),
                  icon: Icons.local_fire_department_rounded,
                  color: AppPalette.load(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CompareFitnessTrendPanel extends StatelessWidget {
  const CompareFitnessTrendPanel({required this.points, super.key});

  final List<rust.LoadStatePointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final chart = [
      for (final point in points)
        FormPoint(
          date: DateTime.parse(point.date),
          fitness: point.fitness,
          fatigue: point.fatigue,
        ),
    ];
    final hasTrend =
        chart
            .where((point) => point.fitness != null || point.fatigue != null)
            .length >=
        2;
    return Panel(
      header: PanelHeader(title: l10n.trainingTrend),
      child: !hasTrend
          ? const ChartEmpty(height: 200)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FormChart(
                  points: chart,
                  fitnessLabel: l10n.loadStateFitness,
                  fatigueLabel: l10n.loadStateFatigue,
                  formLabel: l10n.loadStateForm,
                  height: chartHeight(context, compact: 200, wide: 260),
                  valueFormatter: formatDecimal,
                ),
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
                const SizedBox(height: 4),
                Text(
                  l10n.trainingTrendNote,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: tones.textMuted),
                ),
              ],
            ),
    );
  }
}

enum _VolumeMetric { load, distance, duration }

class CompareWeeklyVolumePanel extends ConsumerStatefulWidget {
  const CompareWeeklyVolumePanel({super.key});

  @override
  ConsumerState<CompareWeeklyVolumePanel> createState() =>
      _CompareWeeklyVolumePanelState();
}

class _CompareWeeklyVolumePanelState
    extends ConsumerState<CompareWeeklyVolumePanel> {
  _VolumeMetric _metric = _VolumeMetric.load;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weeks = [
      for (var offset = -3; offset <= 0; offset++)
        ref
            .watch(periodStatsProvider((period: 'week', offset: offset)))
            .asData
            ?.value,
    ];
    final points = <ChartPoint>[];
    for (final week in weeks.nonNulls) {
      final value = switch (_metric) {
        _VolumeMetric.load => week.trainingLoad,
        _VolumeMetric.distance => week.distanceMeters / 1000,
        _VolumeMetric.duration => week.movingSeconds / 60,
      };
      if (value != null) {
        points.add(ChartPoint(date: DateTime.parse(week.start), value: value));
      }
    }
    return Panel(
      header: PanelHeader(
        title: l10n.weeklyRunVolume,
        subtitle: l10n.weeklyRunVolumeNote,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_VolumeMetric>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: _VolumeMetric.load,
                label: Text(l10n.metricLoad),
              ),
              ButtonSegment(
                value: _VolumeMetric.distance,
                label: Text(l10n.statisticsDistance),
              ),
              ButtonSegment(
                value: _VolumeMetric.duration,
                label: Text(l10n.statisticsDuration),
              ),
            ],
            selected: {_metric},
            onSelectionChanged: (values) =>
                setState(() => _metric = values.first),
          ),
          const SizedBox(height: 12),
          AnimatedContentSwap(
            child: points.every((point) => point.value <= 0)
                ? ChartEmpty(key: ValueKey('empty-$_metric'), height: 160)
                : TrendBarChart(
                    key: ValueKey(_metric),
                    points: points,
                    height: 184,
                    axisLabelFormatter: formatShortDate,
                    valueFormatter: (value) => switch (_metric) {
                      _VolumeMetric.load => formatDecimal(value, digits: 0),
                      _VolumeMetric.distance => '${formatDecimal(value)} km',
                      _VolumeMetric.duration => formatDuration(value * 60),
                    },
                    color: AppPalette.power(context),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 配速区间：先看标尺上你的配速落在哪一段，再列每一段的范围。
class ComparePaceZonesPanel extends StatelessWidget {
  const ComparePaceZonesPanel({
    required this.zones,
    required this.markerSec,
    super.key,
  });

  final rust.TrainingZonesDto zones;
  final double? markerSec;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final items = zones.zones;
    final power = zones.power;
    final basis = power == null
        ? null
        : switch (zones.source) {
            'race' => l10n.paceZonesRaceBasis(formatDecimal(power)),
            'training' => l10n.paceZonesTrainingBasis(formatDecimal(power)),
            _ => l10n.paceZonesBasis(formatDecimal(power)),
          };
    return Panel(
      header: PanelHeader(
        title: l10n.paceZones,
        subtitle: basis,
        icon: Icons.speed_rounded,
        iconColor: AppPalette.pace(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (items.isEmpty)
            Text(
              l10n.paceZonesEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else ...[
            PaceRuler(zones: paceZoneMarks(items), markerSec: markerSec),
            const SizedBox(height: 16),
            RowList(
              children: [
                for (final (index, zone) in items.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        ZoneBadge(
                          label: paceZoneMarks([zone]).single.letter,
                          color: AppPalette.zone(context, index),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            paceZoneLabel(l10n, zone.key),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '${formatPace(zone.fastSecKm)}–${formatPace(zone.slowSecKm)}/km',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.paceZonesNote,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
