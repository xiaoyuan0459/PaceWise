import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show PersonalRecordsPanel;
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/running_review.dart';
import 'package:pacebridge/widgets/ui.dart';

enum AnalysisSection { all, fitness, power, technical }

/// 对比：选一个窗口，看五个核心指标和上一期的变化。
///
/// 跑力是最大的那张图；跑量、配速、负荷、恢复成对排在下面，各比它小一半。
/// 分析 Hub 复用同一套面板，只显示对应子标签的内容。
class ComparePage extends ConsumerStatefulWidget {
  const ComparePage({
    this.section = AnalysisSection.all,
    this.embedded = false,
    super.key,
  });

  final AnalysisSection section;
  final bool embedded;

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage> {
  int _windowDays = 90;
  bool _insightExpanded = false;
  bool _technicalCompare = false;
  bool _powerHistoryChart = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gap = AppSpace.sectionOf(context);
    final summary = ref.watch(metricSummaryProvider(_windowDays)).asData?.value;
    final performance = ref.watch(performanceSummaryProvider).asData?.value;
    final zones = ref.watch(trainingZonesProvider).asData?.value;
    final power = summary?.currentPower;
    final powerTrend = _periodTrend('power');
    final distanceTrend = _trend('distance');
    final paceTrend = _periodTrend('pace');
    final loadDays =
        ref.watch(loadDistributionProvider(_windowDays)).asData?.value ??
        const [];
    final recoveryDays =
        ref.watch(recoveryDaysProvider(_windowDays)).asData?.value ?? const [];
    final loadState =
        ref.watch(loadStateProvider(_windowDays)).asData?.value ?? const [];
    final fourWeeks = ref.watch(metricSummaryProvider(28)).asData?.value;
    final technical = ref
        .watch(technicalStatsProvider(_windowDays))
        .asData
        ?.value;
    final sleepSummary = ref
        .watch(sleepSummaryProvider(_windowDays))
        .asData
        ?.value;
    final lactateThreshold = ref.watch(lactateThresholdProvider).asData?.value;
    final performanceTrend =
        ref.watch(performancePowerTrendProvider(_windowDays)).asData?.value ??
        const [];
    final sixMonthPowerTrend =
        ref.watch(performancePowerTrendProvider(180)).asData?.value ?? const [];
    final records = ref.watch(personalRecordsProvider).asData?.value;
    final races = ref.watch(racePlansProvider).asData?.value ?? const [];
    final upcomingRace = nearestUpcomingRace(races);
    final recentWorkouts =
        ref.watch(recentWorkoutsProvider(50)).asData?.value ?? const [];
    final instantPowerPoints = _instantPowerPoints(recentWorkouts);
    final insight = _buildInsight(l10n, summary, upcomingRace);
    final incomplete = _isIncomplete(distanceTrend);

    final showFitness =
        widget.section == AnalysisSection.all ||
        widget.section == AnalysisSection.fitness;
    final showPower =
        widget.section == AnalysisSection.all ||
        widget.section == AnalysisSection.power;
    final showTechnical =
        widget.section == AnalysisSection.all ||
        widget.section == AnalysisSection.technical;
    final technicalOnly = widget.section == AnalysisSection.technical;
    final sections = <Widget>[];
    void add(Widget child) {
      if (sections.isNotEmpty) sections.add(SizedBox(height: gap));
      sections.add(child);
    }

    if (showTechnical) {
      add(
        _TechnicalModePicker(
          compare: _technicalCompare,
          onChanged: (value) => setState(() => _technicalCompare = value),
        ),
      );
    }
    if (!technicalOnly || !_technicalCompare) {
      add(
        StaggerIn(
          index: 0,
          child: _WindowPicker(
            selected: _windowDays,
            incomplete: incomplete,
            onChanged: (days) => setState(() {
              _windowDays = days;
              _insightExpanded = false;
            }),
          ),
        ),
      );
    }
    if (showFitness) {
      add(StaggerIn(index: 1, child: _StatStrip(summary: summary)));
      add(
        StaggerIn(
          index: 2,
          child: _InsightPanel(
            sentences: insight,
            expanded: _insightExpanded,
            onToggle: () =>
                setState(() => _insightExpanded = !_insightExpanded),
          ),
        ),
      );
    }
    if (showPower) {
      add(
        _PowerPanel(
          power: power,
          current: _linePoints(powerTrend.current),
          previous: _linePoints(powerTrend.previous),
          instant: instantPowerPoints,
          window: _windowLabel(l10n),
        ),
      );
      add(_LactateThresholdPanel(threshold: lactateThreshold));
    }
    if (showFitness) {
      add(
        TwoColumn(
          left: _DistancePanel(
            points: _barPoints(distanceTrend, scale: .001),
            footer: _periodFooter(
              l10n,
              formatKilometers(summary?.distanceMeters),
              formatKilometers(summary?.previousDistanceMeters),
            ),
          ),
          right: _PacePanel(
            current: _linePoints(paceTrend.current),
            previous: _linePoints(paceTrend.previous),
            footer: _periodFooter(
              l10n,
              formatPace(summary?.avgPaceSecPerKm),
              formatPace(summary?.previousAvgPaceSecPerKm),
            ),
          ),
        ),
      );
      add(
        TwoColumn(
          left: _LoadPanel(
            points: _loadPoints(context, loadDays),
            footer:
                '${l10n.weeklyAverage}: ${summary?.trainingLoadScore ?? '--'}',
          ),
          right: _RecoveryPanel(
            ratio: _ratio(summary?.recoveryRatio),
            delta: percentPoints(
              l10n,
              _ratio(summary?.recoveryRatio),
              _ratio(summary?.previousRecoveryRatio),
            ),
            days: recoveryDays,
            footer: _recoveryFooter(l10n, recoveryDays),
          ),
        ),
      );
      if ((summary?.workouts ?? 0) > 0) {
        add(_TrainingStatusPanel(points: loadState, fourWeeks: fourWeeks));
      }
      add(_RaceAdjustmentPanel(race: upcomingRace));
      add(_SleepPanel(summary: sleepSummary));
      final now = DateTime.now();
      add(
        RunningReviewPanel(
          range: (
            from: formatIsoDate(
              DateTime(now.year, now.month, now.day - _windowDays + 1),
            ),
            to: formatIsoDate(now),
          ),
        ),
      );
    }
    if (showPower) {
      add(
        TwoColumn(
          leftFlex: 7,
          rightFlex: 5,
          left: _RacePredictionsPanel(
            performance: performance,
            currentPower: power,
            trend: performanceTrend,
          ),
          right: zones == null
              ? const SizedBox.shrink()
              : _PaceZonesPanel(
                  zones: zones,
                  markerSec: summary?.avgPaceSecPerKm?.toDouble(),
                ),
        ),
      );
      add(const _AdvancedPredictionPanel());
      add(
        _PowerHistoryPanel(
          points: sixMonthPowerTrend,
          showChart: _powerHistoryChart,
          onChanged: (value) => setState(() => _powerHistoryChart = value),
        ),
      );
      if (records != null) add(PersonalRecordsPanel(records: records.records));
    }
    if (showTechnical) {
      if (_technicalCompare) {
        add(const _TechnicalComparisonPanel());
      } else {
        add(_TechnicalPanel(stats: technical));
      }
    }
    add(const _CalibratedNote());

    return PageScaffold(
      title: l10n.navCompare,
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: l10n.statisticsTitle,
          onPressed: () => context.push('/statistics'),
          icon: const Icon(Icons.bar_chart, size: 20),
        ),
        const SizedBox(width: 4),
      ],
      body: PageBody(children: sections),
    );
  }

  List<rust.TrendPointDto> _trend(String metric) {
    return ref
            .watch(metricTrendProvider((metric: metric, days: _windowDays)))
            .asData
            ?.value ??
        const [];
  }

  /// 一次取两期数据，按当前周期起点拆成本期和上期，用于折线对比。
  ({List<rust.TrendPointDto> current, List<rust.TrendPointDto> previous})
  _periodTrend(String metric) {
    final points =
        ref
            .watch(metricTrendProvider((metric: metric, days: _windowDays * 2)))
            .asData
            ?.value ??
        const <rust.TrendPointDto>[];
    return _splitPeriod(points);
  }

  /// 按当前周期把折线拆成本期和上期。
  ({List<rust.TrendPointDto> current, List<rust.TrendPointDto> previous})
  _splitPeriod(List<rust.TrendPointDto> points) {
    final windowStart = dateOnly(DateTime.now())
        .subtract(Duration(days: _windowDays - 1));
    final current = <rust.TrendPointDto>[];
    final previous = <rust.TrendPointDto>[];
    for (final point in points) {
      if (DateTime.parse(point.date).isBefore(windowStart)) {
        previous.add(point);
      } else {
        current.add(point);
      }
    }
    return (current: current, previous: previous);
  }

  double? _kilometers(num? meters) => meters == null ? null : meters / 1000;

  /// 内核的恢复占比是 0–100，UI 统一按 0–1 使用。
  double? _ratio(num? percent) => percent == null ? null : percent / 100;

  List<ChartPoint> _linePoints(List<rust.TrendPointDto> points) {
    return [
      for (final point in points)
        ChartPoint(date: DateTime.parse(point.date), value: point.value),
    ];
  }

  /// 每次跑步的即时跑力，按当前窗口过滤后按日期排好。
  List<ChartPoint> _instantPowerPoints(List<rust.WorkoutSummaryDto> workouts) {
    final windowStart = dateOnly(DateTime.now())
        .subtract(Duration(days: _windowDays - 1));
    final points = <ChartPoint>[];
    for (final workout in workouts) {
      if (!isRunningWorkoutType(workout.workoutType)) continue;
      final value = workout.instantPower;
      if (value == null) continue;
      final date = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
      if (dateOnly(date).isBefore(windowStart)) continue;
      points.add(ChartPoint(date: date, value: value));
    }
    points.sort((left, right) => left.date.compareTo(right.date));
    return points;
  }

  List<ChartPoint> _barPoints(
    List<rust.TrendPointDto> points, {
    double scale = 1,
  }) {
    return [
      for (final point in points)
        ChartPoint(
          date: DateTime.parse(point.date),
          value: point.value * scale,
        ),
    ];
  }

  /// 负荷按轻 / 中 / 重分三档上色，每种颜色代表一个强度档。
  List<ChartPoint> _loadPoints(
    BuildContext context,
    List<rust.LoadDayDto> days,
  ) {
    return [
      for (final day in days)
        if (day.displayLoad != null)
          ChartPoint(
            date: DateTime.parse(day.date),
            value: day.displayLoad!.toDouble(),
            color: day.displayLoad! <= 200
                ? AppPalette.recovery(context)
                : day.displayLoad! <= 500
                ? AppPalette.load(context)
                : AppPalette.heartRate(context),
          ),
    ];
  }

  String _windowLabel(AppLocalizations l10n) => switch (_windowDays) {
    30 => l10n.window30,
    90 => l10n.window90,
    _ => l10n.window180,
  };

  String _periodFooter(AppLocalizations l10n, String current, String previous) {
    return '${l10n.thisPeriod} $current · ${l10n.previousPeriod} $previous';
  }

  String _recoveryFooter(
    AppLocalizations l10n,
    List<rust.RecoveryDayDto> days,
  ) {
    final measured = days.where((day) => day.fullyRecovered != null).length;
    final recovered = days.where((day) => day.fullyRecovered == true).length;
    if (measured == 0) return l10n.metricNoData;
    return '${l10n.fullyRecovered}: $recovered/$measured';
  }

  bool _isIncomplete(List<rust.TrendPointDto> points) {
    if (points.isEmpty) return false;
    final windowStart = dateOnly(DateTime.now())
        .subtract(Duration(days: _windowDays - 1));
    final earliest = DateTime.parse(points.first.date);
    return earliest.difference(windowStart).inDays > 7;
  }

  List<String> _buildInsight(
    AppLocalizations l10n,
    rust.MetricSummaryDto? summary,
    RacePlan? upcomingRace,
  ) {
    final sentences = <String>[];
    if (summary == null || summary.workouts == 0) {
      sentences.add(l10n.insightEmpty);
    } else {
      final power = summary.currentPower;
      if (power != null) {
        final change = higherIsBetter(l10n, power, summary.previousPower);
        sentences.add(
          l10n.insightPower(
            formatDecimal(power),
            change?.label ?? l10n.deltaUnknown,
          ),
        );
      }
      final distanceChange = moreIsBetter(
        l10n,
        _kilometers(summary.distanceMeters),
        _kilometers(summary.previousDistanceMeters),
        suffix: ' km',
      );
      sentences.add(
        l10n.insightDistance(
          formatKilometers(summary.distanceMeters),
          distanceChange?.label ?? l10n.deltaUnknown,
        ),
      );
      if (summary.avgPaceSecPerKm != null) {
        final paceChange = lowerIsBetter(
          l10n,
          summary.avgPaceSecPerKm,
          summary.previousAvgPaceSecPerKm,
        );
        sentences.add(
          l10n.insightPace(
            formatPace(summary.avgPaceSecPerKm),
            paceChange?.label ?? l10n.deltaUnknown,
          ),
        );
      }
    }
    if (upcomingRace != null) {
      sentences.add(
        l10n.insightRace(
          upcomingRace.daysLeft,
          upcomingRace.name,
          upcomingRace.targetPaceLabel,
        ),
      );
    } else {
      sentences.add(l10n.insightNoRace);
    }
    return sentences;
  }
}

List<String> _powerLevelLabels(AppLocalizations l10n) => [
  l10n.powerLevelBeginner,
  l10n.powerLevelBasic,
  l10n.powerLevelAdvanced,
  l10n.powerLevelStrong,
  l10n.powerLevelElite,
];

int _powerLevelIndex(double? power) {
  if (power == null) return -1;
  if (power < 30) return 0;
  if (power < 40) return 1;
  if (power < 50) return 2;
  if (power < 60) return 3;
  return 4;
}

String _confidenceLabel(AppLocalizations l10n, String confidence) {
  return switch (confidence) {
    'high' => l10n.confidenceHigh,
    'medium' => l10n.confidenceMedium,
    _ => l10n.confidenceLow,
  };
}

Color _confidenceColor(BuildContext context, String confidence) {
  final tones = AppTones.of(context);
  return switch (confidence) {
    'high' => tones.positive,
    'medium' => tones.warning,
    _ => tones.negative,
  };
}

/// 窗口切换。数据不完整时在旁边用一行小字说明，不做胶囊。
class _WindowPicker extends StatelessWidget {
  const _WindowPicker({
    required this.selected,
    required this.incomplete,
    required this.onChanged,
  });

  final int selected;
  final bool incomplete;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final note = incomplete
        ? Text(
            l10n.dataIncomplete,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          )
        : null;
    final picker = SegmentedButton<int>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: 30, label: Text(l10n.window30)),
        ButtonSegment(value: 90, label: Text(l10n.window90)),
        ButtonSegment(value: 180, label: Text(l10n.window180)),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // 分段按钮按可用宽度均分，窄屏和大字号下都不会溢出。
        // 宽屏上不铺满，留出固定的 360。
        if (constraints.maxWidth > 480) {
          return Row(
            children: [
              SizedBox(width: 360, child: picker),
              const SizedBox(width: 16),
              Expanded(child: note ?? const SizedBox.shrink()),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            picker,
            if (note != null) ...[const SizedBox(height: 8), note],
          ],
        );
      },
    );
  }
}

/// 五个核心数字和上一期的变化。
class _StatStrip extends StatelessWidget {
  const _StatStrip({required this.summary});

  final rust.MetricSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final score = summary?.trainingLoadScore;
    final ratio = summary?.recoveryRatio;
    final data = summary;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatRow(
            perRow: 5,
            children: [
              StatTile(
                label: l10n.metricPower,
                value: summary?.currentPower == null
                    ? '--'
                    : formatDecimal(summary!.currentPower),
                emphasis: true,
                delta: DeltaOrDash(
                  delta: higherIsBetter(
                    l10n,
                    summary?.currentPower,
                    summary?.previousPower,
                  ),
                ),
              ),
              StatTile(
                label: l10n.metricDistance,
                value: formatKilometers(summary?.distanceMeters),
                unit: 'km',
                delta: DeltaOrDash(
                  delta: moreIsBetter(
                    l10n,
                    data == null ? null : data.distanceMeters / 1000,
                    data == null ? null : data.previousDistanceMeters / 1000,
                    suffix: ' km',
                  ),
                ),
              ),
              StatTile(
                label: l10n.metricPace,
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
              StatTile(
                label: '${l10n.metricLoad} · ${l10n.weeklyAverage}',
                value: score == null ? '--' : '$score',
                delta: DeltaOrDash(
                  delta: neutralChange(
                    l10n,
                    score,
                    summary?.previousTrainingLoadScore,
                  ),
                ),
              ),
              StatTile(
                label: l10n.metricRecovery,
                value: formatPercent(_ratio(ratio)),
                delta: DeltaOrDash(
                  delta: percentPoints(
                    l10n,
                    _ratio(ratio),
                    _ratio(summary?.previousRecoveryRatio),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.vsPrevious,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          ),
        ],
      ),
    );
  }

  /// 内核的恢复占比是 0–100。
  double? _ratio(num? percent) => percent == null ? null : percent / 100;
}

/// 本期和上期比，一句话一句话地说。可展开看全部。
class _InsightPanel extends StatelessWidget {
  const _InsightPanel({
    required this.sentences,
    required this.expanded,
    required this.onToggle,
  });

  final List<String> sentences;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.insightTitle,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            sentences.join(' '),
            maxLines: expanded ? null : 3,
            overflow: expanded ? null : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: tones.textSecondary, height: 1.6),
          ),
          // 展开按钮放在文字下面，不夹在句子中间。
          if (sentences.length > 1)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onToggle,
                child: Text(expanded ? l10n.collapse : l10n.expand),
              ),
            ),
        ],
      ),
    );
  }
}

/// 本期对上期的图例。
class _PeriodLegend extends StatelessWidget {
  const _PeriodLegend({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        LegendDot(color: color, label: l10n.thisPeriod),
        LegendDot(
          color: AppTones.of(context).textSecondary,
          label: l10n.previousPeriod,
          dashed: true,
        ),
      ],
    );
  }
}

class _PanelFooter extends StatelessWidget {
  const _PanelFooter(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: tones.textMuted),
    );
  }
}

/// 跑力：本期实线、上期虚线、每次训练的即时跑力是散点，下面标出水平。
class _PowerPanel extends StatelessWidget {
  const _PowerPanel({
    required this.power,
    required this.current,
    required this.previous,
    required this.instant,
    required this.window,
  });

  final double? power;
  final List<ChartPoint> current;
  final List<ChartPoint> previous;
  final List<ChartPoint> instant;
  final String window;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final labels = _powerLevelLabels(l10n);
    final level = _powerLevelIndex(power);
    final small = chartHeight(context, compact: 12, wide: 12);
    return Panel(
      header: PanelHeader(
        title: l10n.powerProgressTitle,
        subtitle: window,
        info: (title: l10n.metricPower, body: l10n.metricPowerInfo),
        trailing: level < 0
            ? null
            : Text(
                labels[level],
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tones.accentInk,
                ),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          current.length < 2
              ? const ChartEmpty(height: 240)
              : TrendLineChart(
                  points: current,
                  previousPoints: previous,
                  dots: instant,
                  smooth: true,
                  color: AppPalette.power(context),
                  height: chartHeight(context, compact: 220, wide: 300),
                  valueFormatter: formatDecimal,
                ),
          const SizedBox(height: 16),
          Text(
            l10n.powerLevel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
          SizedBox(height: small),
          PowerScale(value: power, labels: labels),
          const SizedBox(height: 12),
          Text(
            l10n.powerPercentileTitle,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.powerPercentileUnavailable,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tones.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              LegendDot(color: tones.accent, label: l10n.thisPeriod),
              LegendDot(
                color: tones.textSecondary,
                label: l10n.previousPeriod,
                dashed: true,
              ),
              if (instant.isNotEmpty)
                LegendDot(
                  color: tones.accent.withValues(alpha: .45),
                  label: l10n.instantPower,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DistancePanel extends StatelessWidget {
  const _DistancePanel({required this.points, required this.footer});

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
          _PanelFooter(footer),
        ],
      ),
    );
  }
}

class _PacePanel extends StatelessWidget {
  const _PacePanel({
    required this.current,
    required this.previous,
    required this.footer,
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
          _PeriodLegend(color: AppPalette.pace(context)),
          const SizedBox(height: 8),
          _PanelFooter(footer),
        ],
      ),
    );
  }
}

class _LoadPanel extends StatelessWidget {
  const _LoadPanel({required this.points, required this.footer});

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
          _PanelFooter(footer),
        ],
      ),
    );
  }
}

/// 恢复：一个百分比，加上每天是否充分恢复的刻度条。
class _RecoveryPanel extends StatelessWidget {
  const _RecoveryPanel({
    required this.ratio,
    required this.delta,
    required this.days,
    required this.footer,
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
          _PanelFooter(footer),
        ],
      ),
    );
  }
}

/// 训练状态：体能 / 疲劳夹出的状况带，加一句本周怎么练的建议。
class _TrainingStatusPanel extends StatelessWidget {
  const _TrainingStatusPanel({required this.points, required this.fourWeeks});

  final List<rust.LoadStatePointDto> points;
  final rust.MetricSummaryDto? fourWeeks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final latest = loadStateForDisplay(points);
    final form = latest?.form;
    final (advice, tone) = switch (loadBalance(latest)) {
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
    final weeklyDistance = fourWeeks?.distanceMeters == null
        ? '--'
        : '${formatKilometers(fourWeeks!.distanceMeters / 4)} km';
    final weeklyLoad = fourWeeks?.trainingLoad == null
        ? '--'
        : formatDecimal(fourWeeks!.trainingLoad! / 4);
    return Panel(
      header: PanelHeader(
        title: l10n.loadState,
        subtitle: l10n.trainingTrend,
        info: (title: l10n.loadState, body: l10n.loadStateInfo),
        trailing: Text(
          advice,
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
          if (latest?.form != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.loadStateAsOf(
                  formatShortDate(DateTime.parse(latest!.date)),
                ),
                style: theme.textTheme.labelMedium,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.loadStateForm,
                  value: _signed(form),
                ),
              ),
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
            ],
          ),
          const SizedBox(height: 16),
          formPoints.length < 2
              ? const ChartEmpty(height: 200)
              : FormChart(
                  points: formPoints,
                  fitnessLabel: l10n.loadStateFitness,
                  fatigueLabel: l10n.loadStateFatigue,
                  formLabel: l10n.loadStateForm,
                  height: chartHeight(context, compact: 200, wide: 260),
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
                Text(
                  l10n.trainingTrendNote,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 1),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.weeklyDistance,
                  value: weeklyDistance,
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: l10n.weeklyLoad,
                  value: weeklyLoad,
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.weeklyAverageNote,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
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

/// 成绩预测：依据、成绩跑力趋势和四个距离的推算成绩。
class _RacePredictionsPanel extends StatelessWidget {
  const _RacePredictionsPanel({
    required this.performance,
    required this.currentPower,
    required this.trend,
  });

  final rust.PerformanceSummaryDto? performance;
  final double? currentPower;
  final List<rust.TrendPointDto> trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final predictions = performance?.predictions ?? const [];
    final performancePower = performance?.power;
    final confidence = performance?.confidence;
    final efforts = performance?.efforts ?? const <rust.PerformanceEffortDto>[];
    final hasEvidence = efforts.isNotEmpty || performancePower != null;
    final basisEfforts = _basisEfforts(efforts);
    return Panel(
      header: PanelHeader(
        title: l10n.racePredictions,
        info: (title: l10n.racePredictions, body: l10n.racePredictionModelInfo),
        trailing: confidence != null && hasEvidence
            ? Text(
                '${l10n.predictionConfidenceColumn} ${_confidenceLabel(l10n, confidence)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: _confidenceColor(context, confidence),
                ),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (currentPower != null)
                Expanded(
                  child: StatTile(
                    label: l10n.racePowerHr,
                    value: formatDecimal(currentPower),
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
              if (performancePower != null)
                Expanded(
                  child: StatTile(
                    label: l10n.racePowerResult,
                    value: formatDecimal(performancePower),
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
            ],
          ),
          if (hasEvidence) ...[
            const SizedBox(height: 16),
            Text(
              l10n.predictionBasisTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            if (basisEfforts.isEmpty)
              Text(
                l10n.racePredictionNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tones.textSecondary,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final effort in basisEfforts)
                    _Tag(
                      '${_effortDistanceLabel(l10n, effort.distanceMeters)} '
                      '${formatDuration(effort.durationSeconds)}',
                    ),
                ],
              ),
          ],
          if (trend.length > 1) ...[
            const SizedBox(height: 16),
            Text(
              l10n.performancePowerTrend,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            TrendLineChart(
              points: [
                for (final point in trend)
                  ChartPoint(
                    date: DateTime.parse(point.date),
                    value: point.value,
                  ),
              ],
              smooth: true,
              height: chartHeight(context, compact: 132, wide: 168),
              color: AppPalette.cadence(context),
              valueFormatter: formatDecimal,
            ),
          ],
          const SizedBox(height: 16),
          if (predictions.isEmpty)
            Text(
              l10n.racePredictionEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else
            RowList(
              children: [
                const SizedBox(height: 12),
                _PredictionHeader(),
                for (final prediction in predictions)
                  _PredictionRow(prediction: prediction),
              ],
            ),
        ],
      ),
    );
  }

  List<rust.PerformanceEffortDto> _basisEfforts(
    List<rust.PerformanceEffortDto> efforts,
  ) {
    final sorted = [...efforts]
      ..sort(
        (left, right) => left.distanceMeters.compareTo(right.distanceMeters),
      );
    final selected = <rust.PerformanceEffortDto>[];
    for (final target in const [5_000.0, 10_000.0, 21_097.5, 42_195.0]) {
      for (final effort in sorted) {
        if ((effort.distanceMeters - target).abs() <= target * 0.01 &&
            !selected.contains(effort)) {
          selected.add(effort);
        }
      }
    }
    for (final effort in sorted) {
      if (selected.length >= 4) break;
      if (!selected.contains(effort)) selected.add(effort);
    }
    selected.sort(
      (left, right) => left.distanceMeters.compareTo(right.distanceMeters),
    );
    return selected;
  }

  String _effortDistanceLabel(AppLocalizations l10n, double distanceMeters) {
    if ((distanceMeters - 3_000.0).abs() < 1) return '3K';
    if ((distanceMeters - 15_000.0).abs() < 1) return '15K';
    return _predictionDistanceLabel(l10n, distanceMeters);
  }
}

String _predictionDistanceLabel(AppLocalizations l10n, double distanceMeters) {
  if (distanceMeters > 40_000) return l10n.racePredictionMarathon;
  if (distanceMeters > 20_000) return l10n.racePredictionHalf;
  if (distanceMeters > 9_000) return l10n.racePrediction10K;
  return l10n.racePrediction5K;
}

String _sourceLabel(AppLocalizations l10n, String source) {
  return switch (source) {
    'race' => l10n.racePredictionSourceRace,
    'recent' => l10n.racePredictionSourceRecent,
    _ => l10n.racePredictionSourceModel,
  };
}

/// 小标签：圆角 6，只用来放「依据」这类短文本。
class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tones.raised,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(color: tones.textPrimary),
      ),
    );
  }
}

class _PredictionHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 72, child: _Head(l10n.predictionDistanceColumn)),
          Expanded(child: _Head(l10n.predictionTimeColumn)),
          SizedBox(
            width: 72,
            child: _Head(l10n.predictionPaceColumn, align: TextAlign.end),
          ),
          SizedBox(
            width: 48,
            child: _Head(l10n.predictionConfidenceColumn, align: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text, {this.align = TextAlign.start});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppTones.of(context).textMuted),
    );
  }
}

class _PredictionRow extends StatelessWidget {
  const _PredictionRow({required this.prediction});

  final rust.RacePredictionDto prediction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final tabular = theme.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _predictionDistanceLabel(l10n, prediction.distanceMeters),
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  _sourceLabel(l10n, prediction.source),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatDuration(prediction.timeSeconds), style: tabular),
                Text(
                  l10n.predictionRange(
                    '${formatDuration(prediction.lowSeconds)}–${formatDuration(prediction.highSeconds)}',
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            child: Text(
              '${formatPace(prediction.paceSecPerKm)}/km',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tones.textSecondary,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              _confidenceLabel(l10n, prediction.confidence),
              textAlign: TextAlign.end,
              style: theme.textTheme.labelMedium?.copyWith(
                color: _confidenceColor(context, prediction.confidence),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 配速区间：先看标尺上你的配速落在哪一段，再列每一段的范围。
class _PaceZonesPanel extends StatelessWidget {
  const _PaceZonesPanel({required this.zones, required this.markerSec});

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
      header: PanelHeader(title: l10n.paceZones, subtitle: basis),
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
                for (final zone in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            paceZoneMarks([zone]).single.letter,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tones.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _zoneLabel(l10n, zone.key),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '${formatPace(zone.fastSecKm)}–${formatPace(zone.slowSecKm)}/km',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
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

String _zoneLabel(AppLocalizations l10n, String key) => switch (key) {
  'easy' => l10n.paceZoneEasy,
  'marathon' => l10n.paceZoneMarathon,
  'threshold' => l10n.paceZoneThreshold,
  'anaerobic' => l10n.paceZoneAnaerobic,
  'interval' => l10n.paceZoneInterval,
  'repetition' => l10n.paceZoneRepetition,
  _ => key,
};

class _TechnicalModePicker extends StatelessWidget {
  const _TechnicalModePicker({required this.compare, required this.onChanged});

  final bool compare;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<bool>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: false, label: Text(l10n.technicalPeriod)),
        ButtonSegment(value: true, label: Text(l10n.technicalCompare)),
      ],
      selected: {compare},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _TechnicalComparisonPanel extends ConsumerStatefulWidget {
  const _TechnicalComparisonPanel();

  @override
  ConsumerState<_TechnicalComparisonPanel> createState() =>
      _TechnicalComparisonPanelState();
}

class _TechnicalComparisonPanelState
    extends ConsumerState<_TechnicalComparisonPanel> {
  String? _leftId;
  String? _rightId;

  String _workoutLabel(AppLocalizations l10n, rust.WorkoutSummaryDto workout) {
    final date = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final distance = workout.distanceMeters;
    final measure = distance != null && distance > 0
        ? '${formatKilometers(distance)} km'
        : formatDuration(workout.durationSeconds);
    return '${workoutTypeLabel(l10n, workout.workoutType, customLabel: workout.customLabel)} · '
        '${formatShortDateTime(date)} · $measure';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final workouts =
        ref
            .watch(recentWorkoutsProvider(50))
            .asData
            ?.value
            .where((workout) => isRunningWorkoutType(workout.workoutType))
            .toList() ??
        const <rust.WorkoutSummaryDto>[];
    if (workouts.length < 2) {
      return Panel(
        header: PanelHeader(title: l10n.technicalCompareTitle),
        child: Text(
          l10n.technicalCompareEmpty,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tones.textSecondary,
          ),
        ),
      );
    }
    final leftId = workouts.any((workout) => workout.workoutId == _leftId)
        ? _leftId!
        : workouts.first.workoutId;
    final rightId = workouts.any((workout) => workout.workoutId == _rightId)
        ? _rightId!
        : workouts[1].workoutId;
    final left = ref.watch(workoutDetailProvider(leftId)).asData?.value;
    final right = ref.watch(workoutDetailProvider(rightId)).asData?.value;
    return Panel(
      header: PanelHeader(title: l10n.technicalCompareTitle),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TwoColumn(
            left: DropdownButtonFormField<String>(
              initialValue: leftId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.technicalSelectFirst,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final workout in workouts)
                  DropdownMenuItem(
                    value: workout.workoutId,
                    child: Text(
                      _workoutLabel(l10n, workout),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _leftId = value),
            ),
            right: DropdownButtonFormField<String>(
              initialValue: rightId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.technicalSelectSecond,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final workout in workouts)
                  DropdownMenuItem(
                    value: workout.workoutId,
                    child: Text(
                      _workoutLabel(l10n, workout),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _rightId = value),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const _ComparisonHeader(),
          _ComparisonRow(
            label: l10n.technicalCadence,
            left: _metric(left?.avgCadenceSpm, 'spm'),
            right: _metric(right?.avgCadenceSpm, 'spm'),
          ),
          _ComparisonRow(
            label: l10n.technicalStride,
            left: _metric(left?.avgStrideCm, 'cm'),
            right: _metric(right?.avgStrideCm, 'cm'),
          ),
          _ComparisonRow(
            label: l10n.technicalGroundContact,
            left: _metric(left?.avgGroundContactMs, 'ms'),
            right: _metric(right?.avgGroundContactMs, 'ms'),
          ),
          _ComparisonRow(
            label: l10n.technicalVerticalRatio,
            left: _metric(left?.avgVerticalRatioPct, '%'),
            right: _metric(right?.avgVerticalRatioPct, '%'),
          ),
          _ComparisonRow(
            label: l10n.technicalFlightTime,
            left: '--',
            right: '--',
          ),
          _ComparisonRow(
            label: l10n.technicalContactFlightRatio,
            left: '--',
            right: '--',
          ),
          _ComparisonRow(label: l10n.technicalBalance, left: '--', right: '--'),
          _ComparisonRow(
            label: l10n.technicalVerticalOscillation,
            left: _metric(left?.avgVerticalOscillationMm, 'mm'),
            right: _metric(right?.avgVerticalOscillationMm, 'mm'),
          ),
        ],
      ),
    );
  }

  String _metric(double? value, String unit) =>
      value == null ? '--' : '${formatDecimal(value)} $unit';
}

class _ComparisonHeader extends StatelessWidget {
  const _ComparisonHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppTones.of(context).textMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(l10n.technicalMetric, style: style)),
          Expanded(child: Text(l10n.technicalWorkoutA, style: style)),
          Expanded(child: Text(l10n.technicalWorkoutB, style: style)),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.left,
    required this.right,
  });

  final String label;
  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tones.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
            Expanded(
              child: Text(
                left,
                style: valueStyle?.copyWith(
                  color: left == '--' ? tones.textMuted : null,
                ),
              ),
            ),
            Expanded(
              child: Text(
                right,
                style: valueStyle?.copyWith(
                  color: right == '--' ? tones.textMuted : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RaceAdjustmentPanel extends ConsumerWidget {
  const _RaceAdjustmentPanel({required this.race});

  final RacePlan? race;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final reference = race == null
        ? null
        : ref.watch(taperReferenceProvider).asData?.value;
    final baseline = reference?.baselineMeters;
    return Panel(
      header: PanelHeader(
        title: l10n.raceAdjustmentTitle,
        subtitle: race == null
            ? null
            : '${race!.name} · ${l10n.raceDaysLeft(race!.daysLeft)}',
      ),
      child: race == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.raceAdjustmentNoRace,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.push('/races'),
                  child: Text(l10n.raceAdd),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RowList(
                  children: [
                    for (final (label, fraction) in [
                      (l10n.raceAdjustmentFullRest, 0.0),
                      (l10n.raceAdjustmentReduce50, 0.5),
                      (l10n.raceAdjustmentReduce20, 0.8),
                    ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(label),
                        trailing: Text(
                          baseline == null
                              ? l10n.raceAdjustmentPending
                              : '${formatKilometers(baseline * fraction)} km',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: tones.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (baseline != null && reference != null)
                  Text(
                    l10n.raceAdjustmentVolumeBasis(
                      formatKilometers(baseline),
                      formatKilometers(reference.recentMeters),
                    ),
                  ),
                Text(
                  l10n.raceAdjustmentUnavailable,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _SleepPanel extends StatelessWidget {
  const _SleepPanel({required this.summary});

  final rust.SleepSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final data = summary;
    final hasData = data != null && data.nights > 0;
    return Panel(
      header: PanelHeader(
        title: l10n.sleepTitle,
        subtitle: hasData ? l10n.sleepNights(data.nights) : null,
      ),
      child: !hasData
          ? Text(
              l10n.sleepEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatGrid(
                  items: [
                    (
                      l10n.sleepAverageDuration,
                      data.averageDurationMinutes == null
                          ? '--'
                          : formatDuration(data.averageDurationMinutes! * 60),
                    ),
                    (
                      l10n.sleepAverageBedtime,
                      formatClockMinutes(data.averageBedtimeMinutes),
                    ),
                    (
                      l10n.sleepAverageWake,
                      formatClockMinutes(data.averageWakeMinutes),
                    ),
                    (
                      l10n.sleepRegularity,
                      data.regularityScore == null
                          ? '--'
                          : formatPercent(data.regularityScore! / 100),
                    ),
                  ],
                ),
                if (data.days.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.sleepDurationChart,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TrendBarChart(
                    points: [
                      for (final day in data.days)
                        ChartPoint(
                          date: DateTime.parse(day.date),
                          value: day.durationMinutes.toDouble(),
                        ),
                    ],
                    height: 160,
                    color: AppPalette.recovery(context),
                    valueFormatter: (value) => '${value.round()} min',
                    axisLabelFormatter: formatShortDate,
                  ),
                ],
              ],
            ),
    );
  }
}

class _LactateThresholdPanel extends StatelessWidget {
  const _LactateThresholdPanel({required this.threshold});

  final rust.LactateThresholdDto? threshold;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final hr = threshold?.hr;
    final pace = threshold?.pace;
    final hasData = hr != null || pace != null;
    final date = hr?.date ?? pace?.date;
    return Panel(
      header: PanelHeader(
        title: l10n.thresholdTitle,
        subtitle: date == null ? null : l10n.thresholdMeasuredOn(date),
      ),
      child: !hasData
          ? Text(
              l10n.thresholdEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: l10n.thresholdHeartRate,
                    value: hr == null
                        ? '--'
                        : formatDecimal(hr.value, digits: 0),
                    unit: 'bpm',
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: l10n.thresholdPace,
                    value: formatPace(pace?.value),
                    unit: '/km',
                  ),
                ),
              ],
            ),
    );
  }
}

/// 八项跑步技术指标，按配速区间列表；宽屏两列，窄屏单列。
class _TechnicalPanel extends StatelessWidget {
  const _TechnicalPanel({required this.stats});

  final rust.TechnicalStatsDto? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final zones = stats?.zones ?? const <rust.TechnicalZoneStatsDto>[];
    final hasData = zones.any(_hasTechnicalData);
    final basis = switch ((stats?.power, stats?.source)) {
      (null, _) => null,
      (final power, 'race') => l10n.paceZonesRaceBasis(formatDecimal(power)),
      (final power, 'training') => l10n.paceZonesTrainingBasis(
        formatDecimal(power),
      ),
      (final power, _) => l10n.paceZonesBasis(formatDecimal(power)),
    };
    return Panel(
      header: PanelHeader(title: l10n.technicalTitle, subtitle: basis),
      child: !hasData
          ? Text(
              l10n.technicalEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalCadence,
                    unit: 'spm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.cadenceSpm),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalStride,
                    unit: 'cm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.strideCm),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalGroundContact,
                    unit: 'ms',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.groundContactMs),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalVerticalRatio,
                    unit: '%',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.verticalRatioPct),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalFlightTime,
                    unit: 'ms',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.flightTimeMs),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalContactFlightRatio,
                    unit: '',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.contactFlightRatio),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalBalance,
                    unit: '%',
                    zones: zones,
                    valueOf: _balanceValue,
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalVerticalOscillation,
                    unit: 'mm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.verticalOscillationMm),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.technicalNote,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
    );
  }
}

bool _hasTechnicalData(rust.TechnicalZoneStatsDto zone) =>
    zone.cadenceSpm != null ||
    zone.strideCm != null ||
    zone.groundContactMs != null ||
    zone.verticalRatioPct != null ||
    zone.flightTimeMs != null ||
    zone.contactFlightRatio != null ||
    zone.groundContactBalanceLeftPct != null ||
    zone.groundContactBalanceRightPct != null ||
    zone.verticalOscillationMm != null;

String _metricValue(double? value) =>
    value == null ? '--' : formatDecimal(value);

String _balanceValue(rust.TechnicalZoneStatsDto zone) {
  final left = zone.groundContactBalanceLeftPct;
  final right = zone.groundContactBalanceRightPct;
  if (left == null && right == null) return '--';
  return '${left == null ? '--' : formatDecimal(left)} : '
      '${right == null ? '--' : formatDecimal(right)}';
}

class _TechnicalTable extends StatelessWidget {
  const _TechnicalTable({
    required this.title,
    required this.unit,
    required this.zones,
    required this.valueOf,
  });

  final String title;
  final String unit;
  final List<rust.TechnicalZoneStatsDto> zones;
  final String Function(rust.TechnicalZoneStatsDto zone) valueOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            if (unit.isNotEmpty) Text(unit, style: theme.textTheme.labelMedium),
          ],
        ),
        const SizedBox(height: 4),
        for (final zone in zones)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tones.hairline)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _zoneLabel(l10n, zone.key),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: valueOf(zone) == '--' ? tones.textMuted : null,
                      ),
                    ),
                  ),
                  Text(
                    valueOf(zone),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: valueOf(zone) == '--' ? tones.textMuted : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PowerHistoryPanel extends StatelessWidget {
  const _PowerHistoryPanel({
    required this.points,
    required this.showChart,
    required this.onChanged,
  });

  final List<rust.TrendPointDto> points;
  final bool showChart;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final material = MaterialLocalizations.of(context);
    final monthly = _monthlyAverages(points);
    return Panel(
      header: PanelHeader(
        title: l10n.powerHistoryTitle,
        subtitle: l10n.powerHistoryNote,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: true, label: Text(l10n.powerHistoryChart)),
                ButtonSegment(value: false, label: Text(l10n.powerHistoryList)),
              ],
              selected: {showChart},
              onSelectionChanged: (value) => onChanged(value.first),
            ),
          ),
          const SizedBox(height: 12),
          if (points.length < 2)
            Text(
              l10n.powerHistoryEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else if (showChart)
            TrendLineChart(
              points: [
                for (final point in points)
                  ChartPoint(
                    date: DateTime.parse(point.date),
                    value: point.value,
                  ),
              ],
              smooth: true,
              height: chartHeight(context, compact: 180, wide: 220),
              color: AppPalette.power(context),
              valueFormatter: formatDecimal,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.powerHistoryMonthlyAverage,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                RowList(
                  children: [
                    for (final item in monthly)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          material.formatMonthYear(
                            DateTime(item.month.year, item.month.month),
                          ),
                        ),
                        trailing: Text(
                          formatDecimal(item.value),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  List<({DateTime month, double value})> _monthlyAverages(
    List<rust.TrendPointDto> source,
  ) {
    final grouped = <String, List<double>>{};
    for (final point in source) {
      final date = DateTime.parse(point.date);
      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []).add(point.value);
    }
    final keys = grouped.keys.toList()..sort();
    return [
      for (final key in keys)
        (
          month: DateTime.parse('$key-01'),
          value:
              grouped[key]!.fold<double>(0, (sum, value) => sum + value) /
              grouped[key]!.length,
        ),
    ];
  }
}

class _AdvancedPredictionPanel extends StatelessWidget {
  const _AdvancedPredictionPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.advancedPredictionTitle,
        trailing: Text(
          l10n.advancedPredictionStatus,
          style: theme.textTheme.labelLarge?.copyWith(
            color: tones.textSecondary,
          ),
        ),
      ),
      child: Text(
        l10n.advancedPredictionBody,
        style: theme.textTheme.bodyMedium?.copyWith(color: tones.textSecondary),
      ),
    );
  }
}

class _CalibratedNote extends StatelessWidget {
  const _CalibratedNote();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.straighten, size: 14, color: tones.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.calibratedUnits,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          ),
        ),
      ],
    );
  }
}
