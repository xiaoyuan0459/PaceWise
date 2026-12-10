import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/features/compare/compare_helpers.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 跑力：弧形仪表盘 + 色阶量表 + 本期实线 / 上期虚线趋势。
class ComparePowerPanel extends StatelessWidget {
  const ComparePowerPanel({
    required this.power,
    required this.current,
    required this.previous,
    required this.instant,
    required this.window,
    this.windowPicker,
    super.key,
  });

  final double? power;
  final List<ChartPoint> current;
  final List<ChartPoint> previous;
  final List<ChartPoint> instant;
  final String window;
  final Widget? windowPicker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final labels = powerLevelLabels(l10n);
    final level = powerLevelIndex(power);
    final gap = AppSpace.sectionOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          tone: PanelTone.accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ToneIconBadge(
                              icon: Icons.bolt_rounded,
                              color: AppPalette.power(context),
                              size: 30,
                              iconSize: 17,
                              radius: 8,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.metricPower,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: tones.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (level >= 0) ...[
                          const SizedBox(height: 10),
                          TonePill(
                            label: labels[level],
                            color: AppPalette.level(context, level),
                            compact: true,
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          l10n.powerPercentileTitle,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: tones.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.powerPercentileUnavailable,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tones.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PowerArcGauge(
                    value: power,
                    size: 112,
                    color: level >= 0
                        ? AppPalette.level(context, level)
                        : AppPalette.power(context),
                  ),
                ],
              ),
              if (power != null) ...[
                const SizedBox(height: 12),
                PowerScale(value: power, labels: labels),
              ],
            ],
          ),
        ),
        SizedBox(height: gap),
        Panel(
          header: PanelHeader(
            title: l10n.powerProgressTitle,
            subtitle: window,
            info: (title: l10n.metricPower, body: l10n.metricPowerInfo),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (windowPicker != null) ...[
                windowPicker!,
                const SizedBox(height: 12),
              ],
              current.length < 2
                  ? const ChartEmpty(height: 96)
                  : TrendLineChart(
                      points: current,
                      previousPoints: previous,
                      dots: instant,
                      smooth: true,
                      color: AppPalette.power(context),
                      height: chartHeight(context, compact: 220, wide: 300),
                      valueFormatter: formatDecimal,
                    ),
              if (current.length >= 2) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    LegendDot(
                      color: AppPalette.power(context),
                      label: l10n.thisPeriod,
                    ),
                    LegendDot(
                      color: tones.textSecondary,
                      label: l10n.previousPeriod,
                      dashed: true,
                    ),
                    if (instant.isNotEmpty)
                      LegendDot(
                        color: AppPalette.power(context).withValues(alpha: .50),
                        label: l10n.instantPower,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class CompareDistancePanel extends StatelessWidget {
  const CompareDistancePanel({
    required this.points,
    required this.footer,
    super.key,
  });

  final List<ChartPoint> points;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.metricDistance,
        info: (title: l10n.metricDistance, body: l10n.metricDistanceInfo),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          points.isEmpty
              ? const ChartEmpty()
              : TrendBarChart(
                  points: points,
                  height: chartHeight(context, compact: 168, wide: 200),
                  color: AppPalette.distance(context).withValues(alpha: .75),
                  valueFormatter: (value) => formatDecimal(value),
                ),
          const SizedBox(height: 12),
          ComparePanelFooter(footer),
        ],
      ),
    );
  }
}

class ComparePacePanel extends StatelessWidget {
  const ComparePacePanel({
    required this.current,
    required this.previous,
    required this.footer,
    super.key,
  });

  final List<ChartPoint> current;
  final List<ChartPoint> previous;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.metricPace,
        info: (title: l10n.metricPace, body: l10n.metricPaceInfo),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          current.length < 2
              ? const ChartEmpty()
              : TrendLineChart(
                  points: current,
                  previousPoints: previous,
                  color: AppPalette.pace(context),
                  height: chartHeight(context, compact: 168, wide: 200),
                  valueFormatter: formatPace,
                ),
          const SizedBox(height: 12),
          ComparePeriodLegend(color: AppPalette.pace(context)),
          const SizedBox(height: 8),
          ComparePanelFooter(footer),
        ],
      ),
    );
  }
}

class CompareLoadPanel extends StatelessWidget {
  const CompareLoadPanel({
    required this.points,
    required this.footer,
    super.key,
  });

  final List<ChartPoint> points;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.metricLoad,
        info: (title: l10n.metricLoad, body: l10n.metricLoadInfo),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          points.isEmpty
              ? const ChartEmpty()
              : TrendBarChart(
                  points: points,
                  height: chartHeight(context, compact: 168, wide: 200),
                  valueFormatter: (value) => value.round().toString(),
                ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              LegendDot(
                color: AppPalette.recovery(context),
                label: l10n.loadEasy,
              ),
              LegendDot(
                color: AppPalette.load(context),
                label: l10n.loadModerate,
              ),
              LegendDot(
                color: AppPalette.heartRate(context),
                label: l10n.loadHard,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ComparePanelFooter(footer),
        ],
      ),
    );
  }
}

/// 恢复：一个百分比，加上每天是否充分恢复的刻度条。
class CompareRecoveryPanel extends StatelessWidget {
  const CompareRecoveryPanel({
    required this.ratio,
    required this.delta,
    required this.days,
    required this.footer,
    super.key,
  });

  final double? ratio;
  final DeltaInfo? delta;
  final List<rust.RecoveryDayDto> days;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.metricRecovery,
        info: (title: l10n.metricRecovery, body: l10n.metricRecoveryInfo),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatTile(
            label: l10n.fullyRecovered,
            value: formatPercent(ratio),
            delta: DeltaOrDash(delta: delta),
          ),
          const SizedBox(height: 16),
          RecoveryTickStrip(days: [for (final day in days) day.fullyRecovered]),
          const SizedBox(height: 12),
          ComparePanelFooter(footer),
        ],
      ),
    );
  }
}
