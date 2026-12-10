import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/power_level.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui.dart';

double? _kilometers(num? meters) => meters == null ? null : meters / 1000;

/// 三个核心数字：上方即时跑力仪表，下方近 30 天跑量与平均配速。
class OverviewStatPanel extends StatelessWidget {
  const OverviewStatPanel({required this.summary, super.key});

  final rust.MetricSummaryDto? summary;

  @override
  Widget build(BuildContext context) => TrainingSurface(builder: _summary);

  Widget _summary(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final power = summary?.currentPower;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpace.unit,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.currentPower,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (power != null)
                        TonePill(
                          label: powerLevelLabel(l10n, power),
                          color: tones.accentInk,
                          compact: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DeltaOrDash(
                    delta: higherIsBetter(l10n, power, summary?.previousPower),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.overviewDeltaNote,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            PowerArcGauge(value: power, size: 108, color: tones.accent),
          ],
        ),
        const Divider(height: 24),
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.distance30d,
                  value: formatKilometers(summary?.distanceMeters),
                  unit: 'km',
                  figureStyle: theme.textTheme.titleLarge,
                  delta: DeltaOrDash(
                    delta: moreIsBetter(
                      l10n,
                      _kilometers(summary?.distanceMeters),
                      _kilometers(summary?.previousDistanceMeters),
                      suffix: ' km',
                    ),
                  ),
                ),
              ),
              VerticalDivider(width: 24, thickness: 1, color: tones.hairline),
              Expanded(
                child: StatTile(
                  label: l10n.averagePace,
                  value: formatPace(summary?.avgPaceSecPerKm),
                  unit: '/km',
                  figureStyle: theme.textTheme.titleLarge,
                  delta: DeltaOrDash(
                    delta: lowerIsBetter(
                      l10n,
                      summary?.avgPaceSecPerKm,
                      summary?.previousAvgPaceSecPerKm,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 训练状态：体能和疲劳两条曲线，中间的带子就是状况。
class OverviewFormPanel extends StatelessWidget {
  const OverviewFormPanel({required this.points, super.key});

  final List<rust.LoadStatePointDto> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final latest = loadStateForDisplay(points);
    final form = latest?.form;
    final (status, statusColor, statusIcon) = switch (loadBalance(latest)) {
      null => (l10n.loadStateEmpty, tones.textMuted, LucideIcons.hourglass),
      LoadBalance.belowTypical => (
        l10n.loadStateReady,
        tones.positive,
        LucideIcons.circleCheck,
      ),
      LoadBalance.aboveTypical => (
        l10n.loadStateTired,
        tones.negative,
        LucideIcons.triangleAlert,
      ),
      LoadBalance.balanced => (
        l10n.loadStateNormal,
        tones.info,
        LucideIcons.slidersHorizontal,
      ),
    };
    final fitnessColor = AppPalette.distance(context);
    final fatigueColor = AppPalette.load(context);
    final formColor = form == null
        ? tones.textMuted
        : form >= 0
        ? tones.positive
        : tones.warning;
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
        icon: LucideIcons.chartNoAxesCombined,
        iconColor: tones.accentInk,
        info: (title: l10n.loadState, body: l10n.loadStateInfo),
        trailing: TonePill(
          label: status,
          color: statusColor,
          icon: statusIcon,
          compact: true,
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
            if (loadBalance(latest) != null) ...[
              LoadCoachBanner(
                fitness: latest?.fitness,
                fatigue: latest?.fatigue,
                color: statusColor,
                message: switch (loadBalance(latest)!) {
                  LoadBalance.belowTypical => l10n.loadStatusCoachReady,
                  LoadBalance.aboveTypical => l10n.loadStatusCoachTired,
                  LoadBalance.balanced => l10n.loadStatusCoachBalanced,
                },
              ),
              const SizedBox(height: 10),
            ],
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _FormMetricCell(
                      label: l10n.loadStateForm,
                      value: _signed(form),
                      color: formColor,
                    ),
                  ),
                  VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: tones.hairline,
                  ),
                  Expanded(
                    child: _FormMetricCell(
                      label: l10n.loadStateFitness,
                      value: formatDecimal(latest?.fitness),
                      color: fitnessColor,
                    ),
                  ),
                  VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: tones.hairline,
                  ),
                  Expanded(
                    child: _FormMetricCell(
                      label: l10n.loadStateFatigue,
                      value: formatDecimal(latest?.fatigue),
                      color: fatigueColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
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
                LegendDot(color: fitnessColor, label: l10n.loadStateFitness),
                LegendDot(color: fatigueColor, label: l10n.loadStateFatigue),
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

class _FormMetricCell extends StatelessWidget {
  const _FormMetricCell({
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
    final tones = AppTones.of(context);
    final muted = value == '--';
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: muted ? tones.textMuted : color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: tones.textMuted),
        ),
      ],
    );
  }
}

class OverviewPowerTrendPanel extends StatelessWidget {
  const OverviewPowerTrendPanel({required this.points, super.key});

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
        icon: Icons.trending_up_rounded,
        iconColor: AppPalette.power(context),
        trailing: points.isNotEmpty && points.length < 7
            ? TonePill(
                label: l10n.dataIncomplete,
                color: tones.warning,
                compact: true,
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
