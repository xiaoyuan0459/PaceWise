import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';

class ComparePage extends ConsumerStatefulWidget {
  const ComparePage({super.key});

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage> {
  int _windowDays = 90;
  bool _insightExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final summary = ref.watch(metricSummaryProvider(_windowDays)).asData?.value;
    final performance = ref.watch(performanceSummaryProvider).asData?.value;
    final zones = ref.watch(trainingZonesProvider).asData?.value;
    final power = summary?.currentPower;
    final previousPower = summary?.previousPower;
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
    final performanceTrend =
        ref.watch(performancePowerTrendProvider(_windowDays)).asData?.value ??
        const [];
    final races = ref.watch(racePlansProvider).asData?.value ?? const [];
    final upcomingRace = nearestUpcomingRace(races);
    final recentWorkouts =
        ref.watch(recentWorkoutsProvider(50)).asData?.value ?? const [];
    final instantPowerPoints = _instantPowerPoints(recentWorkouts);
    final insight = _buildInsight(l10n, summary, upcomingRace);
    final incomplete = _isIncomplete(distanceTrend);

    final cards = <Widget>[
      _MetricCard(
        title: l10n.metricPower,
        info: l10n.metricPowerInfo,
        accent: AppPalette.power(context),
        value: power == null ? '--' : formatDecimal(power),
        unit: '',
        delta: higherIsBetter(l10n, power, previousPower),
        chart: powerTrend.current.isEmpty
            ? const ChartEmpty()
            : TrendLineChart(
                points: _linePoints(powerTrend.current),
                previousPoints: _linePoints(powerTrend.previous),
                color: AppPalette.power(context),
                valueFormatter: (value) => formatDecimal(value),
              ),
        extra: _SeriesLegend(
          currentColor: theme.colorScheme.primary,
          previousColor: theme.colorScheme.primary.withValues(alpha: .45),
        ),
        footer: _periodFooter(
          l10n,
          power == null ? '--' : formatDecimal(power),
          previousPower == null ? '--' : formatDecimal(previousPower),
        ),
      ),
      _MetricCard(
        title: l10n.metricDistance,
        info: l10n.metricDistanceInfo,
        accent: AppPalette.distance(context),
        value: formatKilometers(summary?.distanceMeters),
        unit: 'km',
        delta: moreIsBetter(
          l10n,
          _kilometers(summary?.distanceMeters),
          _kilometers(summary?.previousDistanceMeters),
          suffix: ' km',
        ),
        chart: distanceTrend.isEmpty
            ? const ChartEmpty()
            : TrendBarChart(
                points: _barPoints(distanceTrend, scale: .001),
                color: AppPalette.distance(context),
                valueFormatter: (value) => formatDecimal(value),
              ),
        footer: _periodFooter(
          l10n,
          formatKilometers(summary?.distanceMeters),
          formatKilometers(summary?.previousDistanceMeters),
        ),
      ),
      _MetricCard(
        title: l10n.metricPace,
        info: l10n.metricPaceInfo,
        accent: AppPalette.pace(context),
        value: formatPace(summary?.avgPaceSecPerKm),
        unit: '/km',
        delta: lowerIsBetter(
          l10n,
          summary?.avgPaceSecPerKm,
          summary?.previousAvgPaceSecPerKm,
        ),
        chart: paceTrend.current.isEmpty
            ? const ChartEmpty()
            : TrendLineChart(
                points: _linePoints(paceTrend.current),
                previousPoints: _linePoints(paceTrend.previous),
                color: AppPalette.pace(context),
                valueFormatter: (value) => formatPace(value),
              ),
        extra: _SeriesLegend(
          currentColor: theme.colorScheme.tertiary,
          previousColor: theme.colorScheme.tertiary.withValues(alpha: .45),
        ),
        footer: _periodFooter(
          l10n,
          formatPace(summary?.avgPaceSecPerKm),
          formatPace(summary?.previousAvgPaceSecPerKm),
        ),
      ),
      _MetricCard(
        title: l10n.metricLoad,
        info: l10n.metricLoadInfo,
        accent: AppPalette.load(context),
        value: summary?.trainingLoadScore == null
            ? '--'
            : '${summary!.trainingLoadScore}',
        unit: '',
        delta: neutralChange(
          l10n,
          summary?.trainingLoadScore,
          summary?.previousTrainingLoadScore,
        ),
        chart: loadDays.every((day) => day.displayLoad == null)
            ? const ChartEmpty()
            : TrendBarChart(
                points: _loadPoints(context, loadDays),
                valueFormatter: (value) => value.round().toString(),
              ),
        footer: '${l10n.weeklyAverage}: ${summary?.trainingLoadScore ?? '--'}',
        extra: _LoadLegend(
          easy: l10n.loadEasy,
          moderate: l10n.loadModerate,
          hard: l10n.loadHard,
        ),
      ),
      _MetricCard(
        title: l10n.metricRecovery,
        info: l10n.metricRecoveryInfo,
        accent: AppPalette.recovery(context),
        value: formatPercent(_ratio(summary?.recoveryRatio)),
        unit: '',
        delta: percentPoints(
          l10n,
          _ratio(summary?.recoveryRatio),
          _ratio(summary?.previousRecoveryRatio),
        ),
        chart: Center(
          child: RecoveryRing(
            ratio: _ratio(summary?.recoveryRatio),
            centerLabel: formatPercent(_ratio(summary?.recoveryRatio)),
            caption: l10n.fullyRecovered,
            color: AppPalette.recovery(context),
          ),
        ),
        footer: _recoveryFooter(l10n, recoveryDays),
      ),
    ];

    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: Text(l10n.navCompare),
          actions: [
            IconButton(
              tooltip: l10n.statisticsTitle,
              onPressed: () => context.push('/statistics'),
              icon: const Icon(Icons.bar_chart),
            ),
            const SizedBox(width: 4),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Center(
                child: SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 30, label: Text(l10n.window30)),
                    ButtonSegment(value: 90, label: Text(l10n.window90)),
                    ButtonSegment(value: 180, label: Text(l10n.window180)),
                  ],
                  selected: {_windowDays},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _windowDays = selection.first;
                      _insightExpanded = false;
                    });
                  },
                ),
              ),
              if (incomplete) ...[
                const SizedBox(height: 12),
                Center(
                  child: DeltaChip(
                    label: l10n.dataIncomplete,
                    tone: DeltaTone.neutral,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _InsightCard(
                sentences: insight,
                expanded: _insightExpanded,
                onToggle: () =>
                    setState(() => _insightExpanded = !_insightExpanded),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;
                  final width = wide
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final card in cards)
                        SizedBox(width: width, child: card),
                    ],
                  );
                },
              ),
              if ((summary?.workouts ?? 0) > 0) ...[
                const SizedBox(height: 16),
                _TrainingStatusCard(points: loadState, fourWeeks: fourWeeks),
              ],
              const SizedBox(height: 16),
              _PowerProgressCard(
                power: power,
                instantPoints: instantPowerPoints,
                currentPoints: _linePoints(powerTrend.current),
              ),
              const SizedBox(height: 16),
              _RacePredictionsCard(
                performance: performance,
                currentPower: power,
                trend: performanceTrend,
              ),
              const SizedBox(height: 16),
              _PaceZonesCard(zones: zones),
              const SizedBox(height: 16),
              _TechnicalCard(stats: technical),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.straighten,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.calibratedUnits,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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
      if (!_isRunType(workout.workoutType)) continue;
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

bool _isRunType(String type) =>
    type == 'run' || type == 'running' || type == 'treadmill';

List<({String label, Color color})> _powerLevels(
  BuildContext context,
  AppLocalizations l10n,
) {
  return [
    (
      label: l10n.powerLevelBeginner,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    (label: l10n.powerLevelBasic, color: AppPalette.distance(context)),
    (label: l10n.powerLevelAdvanced, color: AppPalette.recovery(context)),
    (label: l10n.powerLevelStrong, color: AppPalette.load(context)),
    (label: l10n.powerLevelElite, color: AppPalette.heartRate(context)),
  ];
}

int _powerLevelIndex(double? power) {
  if (power == null) return -1;
  if (power < 30) return 0;
  if (power < 40) return 1;
  if (power < 50) return 2;
  if (power < 60) return 3;
  return 4;
}

class _PowerProgressCard extends StatelessWidget {
  const _PowerProgressCard({
    required this.power,
    required this.instantPoints,
    required this.currentPoints,
  });

  final double? power;
  final List<ChartPoint> instantPoints;
  final List<ChartPoint> currentPoints;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final levels = _powerLevels(context, l10n);
    final levelIndex = _powerLevelIndex(power);
    final series = [
      if (instantPoints.isNotEmpty)
        ChartSeries(
          label: l10n.instantPower,
          color: AppPalette.distance(context),
          points: instantPoints,
        ),
      if (currentPoints.isNotEmpty)
        ChartSeries(
          label: l10n.currentPower,
          color: AppPalette.power(context),
          points: currentPoints,
        ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.show_chart,
                  size: 20,
                  color: AppPalette.power(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.powerProgressTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                MetricInfoButton(
                  title: l10n.powerProgressTitle,
                  body: l10n.powerProgressInfo,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  power == null ? '--' : formatDecimal(power),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: power == null
                        ? scheme.onSurfaceVariant
                        : AppPalette.power(context),
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                if (levelIndex >= 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: _LevelPill(
                      label: levels[levelIndex].label,
                      color: levels[levelIndex].color,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.powerLevel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            _PowerLevelGauge(power: power, levels: levels),
            const SizedBox(height: 12),
            if (series.isEmpty)
              const ChartEmpty()
            else
              MultiSeriesLineChart(
                series: series,
                height: 150,
                valueFormatter: formatDecimal,
              ),
            if (series.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final item in series)
                    _LegendDot(color: item.color, label: item.label),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LevelPill extends StatelessWidget {
  const _LevelPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _PowerLevelGauge extends StatelessWidget {
  const _PowerLevelGauge({required this.power, required this.levels});

  final double? power;
  final List<({String label, Color color})> levels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = power == null ? null : ((power! - 20) / 50).clamp(0.0, 1.0);
    final levelIndex = _powerLevelIndex(power);
    return Column(
      children: [
        SizedBox(
          height: 20,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 7,
                    child: Row(
                      children: [
                        for (var index = 0; index < levels.length; index++) ...[
                          if (index > 0) const SizedBox(width: 2),
                          Expanded(
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color: levels[index].color.withValues(
                                  alpha: levelIndex == index ? 1 : .35,
                                ),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (ratio != null)
                    Positioned(
                      left: (ratio * width - 1.5).clamp(0.0, width - 3),
                      top: 3,
                      child: Container(
                        width: 3,
                        height: 14,
                        decoration: BoxDecoration(
                          color: scheme.onSurface,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var index = 0; index < levels.length; index++)
              Expanded(
                child: Text(
                  levels[index].label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    letterSpacing: 0,
                    color: levelIndex == index
                        ? levels[index].color
                        : scheme.onSurfaceVariant,
                    fontWeight: levelIndex == index
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _RacePredictionsCard extends StatelessWidget {
  const _RacePredictionsCard({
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
    final scheme = theme.colorScheme;
    final predictions = performance?.predictions ?? const [];
    final performancePower = performance?.power;
    final confidence = performance?.confidence;
    final efforts = performance?.efforts ?? const <rust.PerformanceEffortDto>[];
    final hasEvidence = efforts.isNotEmpty || performancePower != null;
    final basisEfforts = _basisEfforts(efforts);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.racePredictions,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (confidence != null && hasEvidence)
                  DeltaChip(
                    label: _confidenceLabel(l10n, confidence),
                    tone: DeltaTone.neutral,
                  ),
                const SizedBox(width: 4),
                MetricInfoButton(
                  title: l10n.racePredictions,
                  body: l10n.racePredictionModelInfo,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (currentPower != null)
                  Expanded(
                    child: _PowerTag(
                      label: l10n.racePowerHr,
                      value: formatDecimal(currentPower),
                      color: AppPalette.power(context),
                    ),
                  ),
                if (performancePower != null)
                  Expanded(
                    child: _PowerTag(
                      label: l10n.racePowerResult,
                      value: formatDecimal(performancePower),
                      color: AppPalette.cadence(context),
                    ),
                  ),
              ],
            ),
            if (hasEvidence) ...[
              const SizedBox(height: 10),
              Text(
                l10n.predictionBasisTitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              if (basisEfforts.isEmpty)
                Text(
                  l10n.racePredictionNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final effort in basisEfforts)
                      _BasisChip(
                        label: _effortDistanceLabel(
                          l10n,
                          effort.distanceMeters,
                        ),
                        value: formatDuration(effort.durationSeconds),
                      ),
                  ],
                ),
            ],
            if (trend.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.performancePowerTrend,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              TrendLineChart(
                points: [
                  for (final point in trend)
                    ChartPoint(
                      date: DateTime.parse(point.date),
                      value: point.value,
                    ),
                ],
                height: 96,
                color: scheme.tertiary,
                valueFormatter: formatDecimal,
              ),
            ],
            const SizedBox(height: 10),
            if (predictions.isEmpty)
              Text(
                l10n.racePredictionEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      l10n.predictionDistanceColumn,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l10n.predictionTimeColumn,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(
                      l10n.predictionPaceColumn,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 58,
                    child: Text(
                      l10n.predictionConfidenceColumn,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              for (var index = 0; index < predictions.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: .45),
                  ),
                _PredictionRow(
                  prediction: predictions[index],
                  distanceLabel: _predictionDistanceLabel(
                    l10n,
                    predictions[index].distanceMeters,
                  ),
                  sourceLabel: _sourceLabel(l10n, predictions[index].source),
                  confidenceLabel: _confidenceLabel(
                    l10n,
                    predictions[index].confidence,
                  ),
                  rangeLabel: l10n.predictionRange(
                    '${formatDuration(predictions[index].lowSeconds)}–'
                    '${formatDuration(predictions[index].highSeconds)}',
                  ),
                ),
              ],
            ],
          ],
        ),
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

  String _confidenceLabel(AppLocalizations l10n, String confidence) {
    return switch (confidence) {
      'high' => l10n.confidenceHigh,
      'medium' => l10n.confidenceMedium,
      _ => l10n.confidenceLow,
    };
  }

  String _sourceLabel(AppLocalizations l10n, String source) {
    return switch (source) {
      'race' => l10n.racePredictionSourceRace,
      'recent' => l10n.racePredictionSourceRecent,
      _ => l10n.racePredictionSourceModel,
    };
  }

  String _effortDistanceLabel(AppLocalizations l10n, double distanceMeters) {
    if ((distanceMeters - 3_000.0).abs() < 1) return '3K';
    if ((distanceMeters - 15_000.0).abs() < 1) return '15K';
    return _predictionDistanceLabel(l10n, distanceMeters);
  }

  String _predictionDistanceLabel(
    AppLocalizations l10n,
    double distanceMeters,
  ) {
    if (distanceMeters > 40_000) return l10n.racePredictionMarathon;
    if (distanceMeters > 20_000) return l10n.racePredictionHalf;
    if (distanceMeters > 9_000) return l10n.racePrediction10K;
    return l10n.racePrediction5K;
  }
}

class _PredictionRow extends StatelessWidget {
  const _PredictionRow({
    required this.prediction,
    required this.distanceLabel,
    required this.sourceLabel,
    required this.confidenceLabel,
    required this.rangeLabel,
  });

  final rust.RacePredictionDto prediction;
  final String distanceLabel;
  final String sourceLabel;
  final String confidenceLabel;
  final String rangeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  distanceLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                _TinyChip(label: sourceLabel),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDuration(prediction.timeSeconds),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  rangeLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    letterSpacing: 0,
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 70,
            child: Text(
              '${formatPace(prediction.paceSecPerKm)} /km',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: Align(
              alignment: Alignment.topRight,
              child: _TinyChip(
                label: confidenceLabel,
                color: _confidenceColor(context, prediction.confidence),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyChip extends StatelessWidget {
  const _TinyChip({required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color == null
            ? theme.colorScheme.surfaceContainerHighest
            : accent.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 10,
          color: color == null ? theme.colorScheme.onSurfaceVariant : accent,
          fontWeight: color == null ? null : FontWeight.w600,
        ),
      ),
    );
  }
}

Color _confidenceColor(BuildContext context, String confidence) {
  return switch (confidence) {
    'high' => AppPalette.recovery(context),
    'medium' => AppPalette.load(context),
    _ => AppPalette.heartRate(context),
  };
}

class _BasisChip extends StatelessWidget {
  const _BasisChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PowerTag extends StatelessWidget {
  const _PowerTag({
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
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _PaceZonesCard extends StatelessWidget {
  const _PaceZonesCard({required this.zones});

  final rust.TrainingZonesDto? zones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = zones?.zones ?? const [];
    final power = zones?.power;
    final basis = power == null
        ? null
        : zones?.source == 'race'
        ? l10n.paceZonesRaceBasis(formatDecimal(power))
        : l10n.paceZonesBasis(formatDecimal(power));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.speed, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.paceZones,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              basis ?? l10n.paceZonesNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Text(
                l10n.paceZonesEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              for (final zone in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: 16,
                        decoration: BoxDecoration(
                          color: _zoneColor(context, zone.key),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 7),
                      SizedBox(
                        width: 101,
                        child: Text(
                          _zoneLabel(l10n, zone.key),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${formatPace(zone.fastSecKm)}–${formatPace(zone.slowSecKm)} /km',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _zoneColor(context, zone.key),
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                l10n.paceZonesNote,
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
}

Color _zoneColor(BuildContext context, String key) => switch (key) {
  'easy' => AppPalette.distance(context),
  'marathon' => AppPalette.recovery(context),
  'threshold' => AppPalette.load(context),
  'anaerobic' => AppPalette.power(context),
  'interval' => AppPalette.heartRate(context),
  'repetition' => AppPalette.cadence(context),
  _ => Theme.of(context).colorScheme.primary,
};

String _zoneLabel(AppLocalizations l10n, String key) => switch (key) {
  'easy' => l10n.paceZoneEasy,
  'marathon' => l10n.paceZoneMarathon,
  'threshold' => l10n.paceZoneThreshold,
  'anaerobic' => l10n.paceZoneAnaerobic,
  'interval' => l10n.paceZoneInterval,
  'repetition' => l10n.paceZoneRepetition,
  _ => key,
};

class _TrainingStatusCard extends StatelessWidget {
  const _TrainingStatusCard({required this.points, required this.fourWeeks});

  final List<rust.LoadStatePointDto> points;
  final rust.MetricSummaryDto? fourWeeks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final latest = points.isEmpty ? null : points.last;
    final form = latest?.form;
    final advice = switch (form) {
      null => l10n.loadStateEmpty,
      > 5 => l10n.trainingAdviceReady,
      < -10 => l10n.trainingAdviceTired,
      _ => l10n.trainingAdviceNormal,
    };

    ChartSeries series(
      String label,
      Color color,
      double? Function(rust.LoadStatePointDto point) select,
    ) {
      final chartPoints = <ChartPoint>[];
      for (final point in points) {
        final value = select(point);
        if (value != null) {
          chartPoints.add(
            ChartPoint(date: DateTime.parse(point.date), value: value),
          );
        }
      }
      return ChartSeries(label: label, color: color, points: chartPoints);
    }

    final seriesList = [
      series(l10n.loadStateFitness, scheme.primary, (point) => point.fitness),
      series(l10n.loadStateFatigue, scheme.error, (point) => point.fatigue),
      series(l10n.loadStateForm, scheme.tertiary, (point) => point.form),
    ];
    final weeklyDistance = fourWeeks?.distanceMeters == null
        ? '--'
        : '${formatKilometers(fourWeeks!.distanceMeters / 4)} km';
    final weeklyLoad = fourWeeks?.trainingLoad == null
        ? '--'
        : formatDecimal(fourWeeks!.trainingLoad! / 4);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.monitor_heart_outlined,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.loadState,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                MetricInfoButton(
                  title: l10n.loadState,
                  body: l10n.loadStateInfo,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: l10n.loadStateForm,
                    value: form == null ? '--' : _signedValue(form),
                    color: AppPalette.distance(context),
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: l10n.loadStateFitness,
                    value: formatDecimal(latest?.fitness),
                    color: AppPalette.recovery(context),
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: l10n.loadStateFatigue,
                    value: formatDecimal(latest?.fatigue),
                    color: AppPalette.heartRate(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.trainingTrend,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            if (points.isEmpty)
              const ChartEmpty(height: 132)
            else
              MultiSeriesLineChart(
                series: seriesList,
                height: 150,
                valueFormatter: formatDecimal,
              ),
            if (points.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final item in seriesList)
                    _LegendDot(color: item.color, label: item.label),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.tips_and_updates_outlined,
                  size: 16,
                  color: scheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    advice,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.trainingTrendNote,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: .5),
            ),
            const SizedBox(height: 12),
            Text(l10n.weeklyTraining, style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              l10n.weeklyAverageNote,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: l10n.weeklyDistance,
                    value: weeklyDistance,
                    color: AppPalette.distance(context),
                  ),
                ),
                Expanded(
                  child: _StatTile(
                    label: l10n.weeklyLoad,
                    value: weeklyLoad,
                    color: AppPalette.load(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _signedValue(double value) {
    final text = formatDecimal(value);
    return value > 0 ? '+$text' : text;
  }
}

class _TechnicalCard extends StatelessWidget {
  const _TechnicalCard({required this.stats});

  final rust.TechnicalStatsDto? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final zones = stats?.zones ?? const <rust.TechnicalZoneStatsDto>[];
    final hasData = zones.any(
      (zone) => zone.cadenceSpm != null || zone.strideCm != null,
    );
    final basis = stats?.power == null
        ? null
        : stats?.source == 'race'
        ? l10n.paceZonesRaceBasis(formatDecimal(stats!.power))
        : l10n.paceZonesBasis(formatDecimal(stats!.power));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_run, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.technicalTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              basis ?? l10n.technicalNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (!hasData)
              Text(
                l10n.technicalEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              _TechnicalTable(
                title: l10n.technicalCadence,
                unit: 'spm',
                zones: zones,
                valueOf: (zone) => zone.cadenceSpm,
              ),
              const SizedBox(height: 14),
              _TechnicalTable(
                title: l10n.technicalStride,
                unit: 'cm',
                zones: zones,
                valueOf: (zone) => zone.strideCm,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.technicalNote,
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
  final double? Function(rust.TechnicalZoneStatsDto zone) valueOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            Text(
              unit,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .5),
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              for (var index = 0; index < zones.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: .4),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      _ZoneBadge(
                        label: _zoneLabel(l10n, zones[index].key),
                        color: _zoneColor(context, zones[index].key),
                      ),
                      const Spacer(),
                      Text(
                        formatDecimal(valueOf(zones[index])),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: valueOf(zones[index]) == null
                              ? scheme.onSurfaceVariant
                              : null,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoneBadge extends StatelessWidget {
  const _ZoneBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            color: value == '--' ? theme.colorScheme.onSurfaceVariant : color,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.info,
    required this.accent,
    required this.value,
    required this.unit,
    required this.delta,
    required this.chart,
    required this.footer,
    this.extra,
  });

  final String title;
  final String info;
  final Color accent;
  final String value;
  final String unit;
  final DeltaInfo? delta;
  final Widget chart;
  final String footer;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                MetricInfoButton(title: title, body: info),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: value == '--'
                          ? theme.colorScheme.onSurfaceVariant
                          : accent,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 3),
                  Text(
                    unit,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              DeltaChip(label: delta!.label, tone: delta!.tone),
            const SizedBox(height: 12),
            chart,
            if (extra != null) ...[const SizedBox(height: 8), extra!],
            const SizedBox(height: 8),
            Text(
              footer,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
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
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.insightTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (sentences.length > 1)
                  TextButton(
                    onPressed: onToggle,
                    child: Text(expanded ? l10n.collapse : l10n.expand),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Text(
                sentences.join(' '),
                maxLines: expanded ? null : 2,
                overflow: expanded ? null : TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeriesLegend extends StatelessWidget {
  const _SeriesLegend({
    required this.currentColor,
    required this.previousColor,
  });

  final Color currentColor;
  final Color previousColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        _LegendDot(color: currentColor, label: l10n.thisPeriod),
        _LegendDot(color: previousColor, label: l10n.previousPeriod),
      ],
    );
  }
}

class _LoadLegend extends StatelessWidget {
  const _LoadLegend({
    required this.easy,
    required this.moderate,
    required this.hard,
  });

  final String easy;
  final String moderate;
  final String hard;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        _LegendDot(color: AppPalette.recovery(context), label: easy),
        _LegendDot(color: AppPalette.load(context), label: moderate),
        _LegendDot(color: AppPalette.heartRate(context), label: hard),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
