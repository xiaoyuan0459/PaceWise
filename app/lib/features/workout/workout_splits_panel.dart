import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 运动详情分组标题：左侧竖向强调色胶囊条 + 加粗标题，对齐 RQrun 的分区视觉层次。
class DetailSectionHeader extends StatelessWidget {
  const DetailSectionHeader({
    required this.title,
    this.subtitle,
    this.accentColor,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 10),
    super.key,
  });

  final String title;
  final String? subtitle;
  final Color? accentColor;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final pillColor = accentColor ?? tones.accent;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 3.5,
            height: 16,
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tones.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tones.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

String _segmentLabel(AppLocalizations l10n, String segment) =>
    switch (segment) {
      'warmup' => l10n.detailWarmup,
      'main' => l10n.detailMainSet,
      'cooldown' => l10n.detailCooldown,
      _ => l10n.detailUnlabeled,
    };

Color _segmentColor(BuildContext context, String segment) {
  final tones = AppTones.of(context);
  return switch (segment) {
    'main' => tones.accentInk,
    'warmup' => tones.textMuted,
    'cooldown' => tones.textMuted,
    _ => tones.textMuted,
  };
}

Color _chartSegmentColor(
  BuildContext context,
  String? segment,
  Color fallback,
) {
  return switch (segment) {
    'warmup' => AppPalette.recovery(context),
    'main' => fallback,
    'cooldown' => AppPalette.load(context),
    _ => fallback.withValues(alpha: .6),
  };
}

/// 每公里分段：分段、用时、配速（含进度条）、心率与爬升，底部汇总总计行。
class WorkoutSplitsPanel extends StatelessWidget {
  const WorkoutSplitsPanel({
    required this.splits,
    required this.segments,
    required this.showPace,
    required this.showHeartRate,
    required this.showElevation,
    this.totalDurationSeconds,
    this.totalDistanceMeters,
    this.avgPaceSecPerKm,
    this.avgHr,
    this.totalElevationGainM,
    super.key,
  });

  final List<rust.WorkoutSplitDto> splits;
  final Map<int, String> segments;
  final bool showPace;
  final bool showHeartRate;
  final bool showElevation;
  final int? totalDurationSeconds;
  final double? totalDistanceMeters;
  final double? avgPaceSecPerKm;
  final int? avgHr;
  final double? totalElevationGainM;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final paceColor = AppPalette.pace(context);
    if (splits.isEmpty) {
      return Panel(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailSectionHeader(
              title: l10n.detailSplits,
              accentColor: paceColor,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.detailNoSplits,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final full = [
      for (final split in splits)
        if (!split.partial && split.paceSecPerKm != null) split.paceSecPerKm!,
    ];
    final mainFull = [
      for (final split in splits)
        if (segments[split.index] == 'main' &&
            !split.partial &&
            split.paceSecPerKm != null)
          split.paceSecPerKm!,
    ];
    final fastestPool = mainFull.isNotEmpty ? mainFull : full;
    final fastest = fastestPool.isEmpty
        ? null
        : fastestPool.reduce((a, b) => a < b ? a : b);
    final slowest = full.isEmpty ? null : full.reduce((a, b) => a > b ? a : b);
    final headStyle = theme.textTheme.labelSmall?.copyWith(
      color: tones.textMuted,
      fontWeight: FontWeight.w600,
    );
    final cellStyle = theme.textTheme.bodySmall?.copyWith(
      color: tones.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final sumDuration = splits.fold<int>(
      0,
      (sum, split) => sum + split.durationSeconds,
    );
    final sumDistance = splits.fold<double>(
      0,
      (sum, split) => sum + split.distanceMeters,
    );
    final resolvedDuration = totalDurationSeconds ?? sumDuration;
    final resolvedDistance = totalDistanceMeters ?? sumDistance;
    final resolvedAvgPace =
        avgPaceSecPerKm ??
        (resolvedDistance > 0 && resolvedDuration > 0
            ? resolvedDuration / (resolvedDistance / 1000)
            : null);

    var hrDuration = 0;
    var hrWeighted = 0.0;
    for (final split in splits) {
      if (split.avgHr != null && split.durationSeconds > 0) {
        hrDuration += split.durationSeconds;
        hrWeighted += split.avgHr! * split.durationSeconds;
      }
    }
    final resolvedAvgHr =
        avgHr ?? (hrDuration > 0 ? (hrWeighted / hrDuration).round() : null);

    final hasSplitGain = splits.any((split) => split.elevationGainM != null);
    final sumGain = hasSplitGain
        ? splits.fold<double>(
            0,
            (sum, split) => sum + (split.elevationGainM ?? 0),
          )
        : null;
    final resolvedGain = totalElevationGainM ?? sumGain;

    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSectionHeader(title: l10n.detailSplits, accentColor: paceColor),
          Container(
            color: tones.raised,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(l10n.detailSplitColumn, style: headStyle),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(l10n.detailSplitDuration, style: headStyle),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.detailPace,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headStyle,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(l10n.detailAvgHr, style: headStyle),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(l10n.detailElevation, style: headStyle),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < splits.length; i++) ...[
            Builder(
              builder: (context) {
                final split = splits[i];
                final isFastest =
                    !split.partial && split.paceSecPerKm == fastest;
                final rowColor = isFastest
                    ? tones.accentSoft.withValues(alpha: .36)
                    : (i.isOdd ? tones.raised.withValues(alpha: .45) : null);
                return Container(
                  color: rowColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 54,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                split.partial
                                    ? '${formatKilometers(split.distanceMeters, digits: 2)} km'
                                    : l10n.detailSplitLabel(split.index),
                                maxLines: 1,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tones.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (segments[split.index] case final segment?)
                              Text(
                                _segmentLabel(l10n, segment),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _segmentColor(context, segment),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 48,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            formatDuration(split.durationSeconds),
                            style: cellStyle?.copyWith(
                              color: tones.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${formatPace(split.paceSecPerKm)}/km',
                                maxLines: 1,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: isFastest
                                      ? tones.accentInk
                                      : tones.textPrimary,
                                ),
                              ),
                            ),
                            if (split.paceSecPerKm != null &&
                                fastest != null &&
                                slowest != null) ...[
                              const SizedBox(height: 4),
                              AnimatedProgressBar(
                                value: slowest <= fastest
                                    ? 0.72
                                    : (0.28 +
                                              0.72 *
                                                  ((slowest -
                                                          split.paceSecPerKm!) /
                                                      (slowest - fastest)))
                                          .clamp(0.22, 1.0),
                                minHeight: 4,
                                color: isFastest ? tones.accent : paceColor,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 44,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            split.avgHr == null ? '--' : '${split.avgHr}',
                            style: cellStyle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 48,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            split.elevationGainM == null
                                ? '--'
                                : '+${split.elevationGainM!.round()} m',
                            style: cellStyle,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          Divider(height: 1, thickness: 1, color: tones.hairline),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.detailSplitsTotal,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tones.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatDuration(resolvedDuration),
                      style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${formatPace(resolvedAvgPace)}/km',
                      style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      resolvedAvgHr == null ? '--' : '$resolvedAvgHr',
                      style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      resolvedGain == null
                          ? '--'
                          : '+${resolvedGain.round()} m',
                      style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _SplitCharts(
            splits: splits,
            segments: segments,
            showPace: showPace,
            showHeartRate: showHeartRate,
            showElevation: showElevation,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SplitCharts extends StatelessWidget {
  const _SplitCharts({
    required this.splits,
    required this.segments,
    required this.showPace,
    required this.showHeartRate,
    required this.showElevation,
  });

  final List<rust.WorkoutSplitDto> splits;
  final Map<int, String> segments;
  final bool showPace;
  final bool showHeartRate;
  final bool showElevation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final paceSplits = [
      for (final split in splits)
        if (showPace && split.paceSecPerKm != null) split,
    ];
    final hrSplits = [
      for (final split in splits)
        if (showHeartRate && split.avgHr != null) split,
    ];
    final pacePoints = [
      for (final split in paceSplits)
        ChartPoint(
          date: DateTime.fromMillisecondsSinceEpoch(
            split.index * 1000,
            isUtc: true,
          ),
          value: split.paceSecPerKm!,
        ),
    ];
    final hrPoints = [
      for (final split in hrSplits)
        ChartPoint(
          date: DateTime.fromMillisecondsSinceEpoch(
            split.index * 1000,
            isUtc: true,
          ),
          value: split.avgHr!.toDouble(),
        ),
    ];
    final elevationPoints = [
      for (final split in splits)
        if (showElevation)
          if (split.elevationGainM case final gain?)
            ChartPoint(
              date: DateTime.fromMillisecondsSinceEpoch(
                split.index * 1000,
                isUtc: true,
              ),
              value: gain,
            ),
    ];
    if (pacePoints.length < 2 &&
        hrPoints.length < 2 &&
        elevationPoints.isEmpty) {
      return const SizedBox.shrink();
    }
    final hasSegments = segments.isNotEmpty;
    final hasMain = segments.containsValue('main');
    final paceColor = AppPalette.pace(context);
    final hrColor = AppPalette.heartRate(context);
    final paceColors = [
      for (final split in paceSplits)
        _chartSegmentColor(context, segments[split.index], paceColor),
    ];
    final hrColors = [
      for (final split in hrSplits)
        _chartSegmentColor(context, segments[split.index], hrColor),
    ];
    String splitLabel(DateTime date) =>
        l10n.detailSplitLabel(date.millisecondsSinceEpoch ~/ 1000);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasSegments) ...[
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (segments.containsValue('warmup'))
                  LegendDot(
                    color: AppPalette.recovery(context),
                    label: l10n.detailWarmup,
                  ),
                if (hasMain)
                  LegendDot(color: paceColor, label: l10n.detailMainSet),
                if (segments.containsValue('cooldown'))
                  LegendDot(
                    color: AppPalette.load(context),
                    label: l10n.detailCooldown,
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (pacePoints.length >= 2) ...[
            Text(
              hasMain ? l10n.detailMainSetPace : l10n.detailPace,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            TrendLineChart(
              points: pacePoints,
              pointColors: hasSegments ? paceColors : null,
              height: 132,
              invertY: true,
              color: hasSegments
                  ? tones.textSecondary.withValues(alpha: .35)
                  : paceColor,
              valueFormatter: formatPace,
              axisLabelFormatter: splitLabel,
            ),
            const SizedBox(height: 8),
          ],
          if (hrPoints.length >= 2) ...[
            Text(
              hasMain ? l10n.detailMainSetHr : l10n.detailAvgHr,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            TrendLineChart(
              points: hrPoints,
              pointColors: hasSegments ? hrColors : null,
              height: 112,
              color: hasSegments
                  ? tones.textSecondary.withValues(alpha: .35)
                  : hrColor,
              valueFormatter: (value) => '${value.round()} bpm',
              axisLabelFormatter: splitLabel,
            ),
          ],
          if (elevationPoints.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l10n.detailSplitAscent, style: theme.textTheme.labelMedium),
            TrendBarChart(
              points: elevationPoints,
              height: 144,
              color: AppPalette.load(context),
              valueFormatter: (value) => '${value.round()} m',
              axisLabelFormatter: splitLabel,
            ),
          ],
        ],
      ),
    );
  }
}

class WorkoutRecordedChart extends StatelessWidget {
  const WorkoutRecordedChart(
    this.startTimeMs,
    this.metric,
    this.samples, {
    this.avgValue,
    this.maxValue,
    this.bestValue,
    this.elevationGainM,
    this.elevationLossM,
    super.key,
  });

  final int startTimeMs;
  final String metric;
  final List<rust.WorkoutChartPointDto> samples;
  final double? avgValue;
  final double? maxValue;
  final double? bestValue;
  final double? elevationGainM;
  final double? elevationLossM;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final (label, unit, color) = switch (metric) {
      'pace' => (l10n.detailPace, '/km', AppPalette.pace(context)),
      'heart_rate' => (
        l10n.detailHeartRateTrend,
        'bpm',
        AppPalette.heartRate(context),
      ),
      'cadence' => (l10n.detailCadence, 'spm', AppPalette.cadence(context)),
      'stride' => (l10n.detailStride, 'cm', AppPalette.cadence(context)),
      'power' => (l10n.detailRecordedPower, 'W', AppPalette.power(context)),
      'ground_contact' => (
        l10n.detailGroundContact,
        'ms',
        AppPalette.cadence(context),
      ),
      'vertical_oscillation' => (
        l10n.detailVerticalOscillation,
        'mm',
        AppPalette.cadence(context),
      ),
      'vertical_ratio' => (
        l10n.detailVerticalRatio,
        '%',
        AppPalette.cadence(context),
      ),
      _ => (l10n.detailAltitudeTrend, 'm', AppPalette.load(context)),
    };
    final start = DateTime.fromMillisecondsSinceEpoch(startTimeMs, isUtc: true);
    final recorded = <ChartPoint>[];
    for (final sample in samples) {
      final time = DateTime.tryParse(sample.timestamp);
      if (time != null && !time.isBefore(start)) {
        recorded.add(ChartPoint(date: time, value: sample.value));
      }
    }
    if (recorded.length < 2) return const SizedBox.shrink();

    final digits = metric == 'vertical_ratio' ? 1 : 0;
    String formatScalar(double? value) {
      if (value == null || !value.isFinite) return '--';
      if (metric == 'pace') return '${formatPace(value)}/km';
      return '${formatDecimal(value, digits: digits)} $unit';
    }

    final (leftLabel, leftValue, rightLabel, rightValue) = switch (metric) {
      'pace' => () {
        final positive = [
          for (final point in recorded)
            if (point.value.isFinite && point.value > 0) point.value,
        ];
        final resolvedAvg =
            avgValue ??
            (positive.isEmpty
                ? null
                : positive.reduce((a, b) => a + b) / positive.length);
        final resolvedBest =
            bestValue ?? (positive.isEmpty ? null : positive.reduce(math.min));
        return (
          l10n.detailChartAvg,
          formatScalar(resolvedAvg),
          l10n.detailChartBest,
          formatScalar(resolvedBest),
        );
      }(),
      'altitude' => (
        l10n.detailElevationGain,
        elevationGainM == null ? '--' : '+${elevationGainM!.round()} m',
        l10n.detailElevationLoss,
        elevationLossM == null ? '--' : '-${elevationLossM!.round()} m',
      ),
      _ => () {
        final finite = [
          for (final point in recorded)
            if (point.value.isFinite) point.value,
        ];
        final resolvedAvg =
            avgValue ??
            (finite.isEmpty
                ? null
                : finite.reduce((a, b) => a + b) / finite.length);
        final resolvedMax =
            maxValue ?? (finite.isEmpty ? null : finite.reduce(math.max));
        return (
          l10n.detailChartAvg,
          formatScalar(resolvedAvg),
          l10n.detailChartMax,
          formatScalar(resolvedMax),
        );
      }(),
    };

    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSectionHeader(
            title: '$label ($unit)',
            subtitle: l10n.detailRecordedTrend,
            accentColor: color,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tones.raised,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _ChartReadoutCell(
                        label: leftLabel,
                        value: leftValue,
                      ),
                    ),
                    VerticalDivider(
                      width: 24,
                      thickness: 1,
                      color: tones.hairline,
                    ),
                    Expanded(
                      child: _ChartReadoutCell(
                        label: rightLabel,
                        value: rightValue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TrendLineChart(
              points: recorded,
              color: color,
              invertY: metric == 'pace',
              height: chartHeight(context, compact: 164, wide: 200),
              axisLabelFormatter: (time) =>
                  formatDuration(time.difference(start).inSeconds),
              valueFormatter: (value) => metric == 'pace'
                  ? '${formatPace(value)}$unit'
                  : '${formatDecimal(value, digits: digits)} $unit',
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartReadoutCell extends StatelessWidget {
  const _ChartReadoutCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: tones.textMuted),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: tones.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
