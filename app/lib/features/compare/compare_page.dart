import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/compare/compare_ability_panel.dart';
import 'package:pacebridge/features/compare/compare_advanced_prediction_panel.dart';
import 'package:pacebridge/features/compare/compare_fitness_panels.dart';
import 'package:pacebridge/features/compare/compare_predictions_panels.dart';
import 'package:pacebridge/features/compare/compare_recovery_panels.dart';
import 'package:pacebridge/features/compare/compare_summary_panels.dart';
import 'package:pacebridge/features/compare/compare_technical_comparison.dart';
import 'package:pacebridge/features/compare/compare_technical_panels.dart';
import 'package:pacebridge/features/compare/compare_trend_panels.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show PersonalRecordsPanel;
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/running_review.dart';
import 'package:pacebridge/widgets/ui.dart';

enum AnalysisSection { all, fitness, power, technical }

/// 对比与分析主页面：协调体能、跑力、技术指标和周期对比面板。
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
  bool _compareTechnicalPeriods = false;
  bool _powerHistoryChart = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gap = AppSpace.sectionOf(context);
    final summary = ref.watch(metricSummaryProvider(_windowDays)).asData?.value;
    final performance = ref.watch(performanceSummaryProvider).asData?.value;
    final ability = ref
        .watch(abilityProfileProvider(_windowDays))
        .asData
        ?.value;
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
    final combined = widget.section == AnalysisSection.all;
    final sections = <Widget>[];
    void add(Widget child) {
      if (sections.isNotEmpty) sections.add(SizedBox(height: gap));
      sections.add(child);
    }

    void addRunningReview() {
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

    if (showTechnical) {
      add(
        CompareTechnicalModePicker(
          compare: _technicalCompare,
          onChanged: (value) => setState(() => _technicalCompare = value),
        ),
      );
    }
    final windowPicker = CompareWindowPicker(
      selected: _windowDays,
      incomplete: showFitness && incomplete,
      onChanged: (days) => setState(() {
        _windowDays = days;
        _insightExpanded = false;
      }),
    );
    if (combined || (technicalOnly && !_technicalCompare)) {
      add(windowPicker);
    }
    if (showFitness) {
      if (!combined) {
        add(
          CompareTrainingStatusPanel(points: loadState, fourWeeks: fourWeeks),
        );
        add(CompareRaceAdjustmentPanel(race: upcomingRace));
        add(windowPicker);
        add(CompareFitnessTrendPanel(points: loadState));
        add(CompareSleepPanel(summary: sleepSummary));
        add(const CompareWeeklyVolumePanel());
        addRunningReview();
      }
      add(StaggerIn(index: 2, child: CompareStatStrip(summary: summary)));
      add(
        StaggerIn(
          index: 3,
          child: CompareInsightPanel(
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
        CompareAbilityRadarPanel(
          profile: ability,
          headlinePower:
              performance?.predictionPower ?? performance?.power ?? power,
        ),
      );
      add(
        ComparePowerPanel(
          power: power,
          current: _linePoints(powerTrend.current),
          previous: _linePoints(powerTrend.previous),
          instant: instantPowerPoints,
          window: _windowLabel(l10n),
          windowPicker: showFitness ? null : windowPicker,
        ),
      );
      if (!combined && zones != null) {
        add(
          ComparePaceZonesPanel(
            zones: zones,
            markerSec: summary?.avgPaceSecPerKm?.toDouble(),
          ),
        );
      }
      add(CompareLactateThresholdPanel(threshold: lactateThreshold));
    }
    if (showFitness) {
      if (combined && loadState.isNotEmpty) {
        add(
          CompareTrainingStatusPanel(points: loadState, fourWeeks: fourWeeks),
        );
        add(CompareFitnessTrendPanel(points: loadState));
      }
      add(
        TwoColumn(
          left: CompareDistancePanel(
            points: _barPoints(distanceTrend, scale: .001),
            footer: _periodFooter(
              l10n,
              formatKilometers(summary?.distanceMeters),
              formatKilometers(summary?.previousDistanceMeters),
            ),
          ),
          right: ComparePacePanel(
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
          left: CompareLoadPanel(
            points: _loadPoints(context, loadDays),
            footer:
                '${l10n.weeklyAverage}: ${summary?.trainingLoadScore ?? '--'}',
          ),
          right: CompareRecoveryPanel(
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
      if (combined) {
        add(CompareRaceAdjustmentPanel(race: upcomingRace));
        add(CompareSleepPanel(summary: sleepSummary));
        addRunningReview();
      }
    }
    if (showPower) {
      add(
        CompareRacePredictionsPanel(
          performance: performance,
          currentPower: power,
          trend: performanceTrend,
        ),
      );
      if (combined && zones != null) {
        add(
          ComparePaceZonesPanel(
            zones: zones,
            markerSec: summary?.avgPaceSecPerKm,
          ),
        );
      }
      add(
        CompareAdvancedPredictionPanel(
          predictions: performance?.predictions ?? const [],
        ),
      );
      add(
        ComparePowerHistoryPanel(
          points: sixMonthPowerTrend,
          showChart: _powerHistoryChart,
          onChanged: (value) => setState(() => _powerHistoryChart = value),
        ),
      );
      if (records != null) add(PersonalRecordsPanel(records: records.records));
    }
    if (showTechnical) {
      if (_technicalCompare) {
        add(
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l10n.technicalByWorkout)),
              ButtonSegment(
                value: true,
                label: Text(l10n.technicalPeriodCompare),
              ),
            ],
            selected: {_compareTechnicalPeriods},
            onSelectionChanged: (selection) =>
                setState(() => _compareTechnicalPeriods = selection.first),
          ),
        );
        add(
          AnimatedSwitcher(
            duration: AppMotion.resolve(context, AppMotion.switchContent),
            child: _compareTechnicalPeriods
                ? const CompareTechnicalPeriodComparison(
                    key: ValueKey('periods'),
                  )
                : const CompareTechnicalComparisonPanel(
                    key: ValueKey('workouts'),
                  ),
          ),
        );
      } else {
        add(CompareTechnicalPanel(stats: technical));
      }
    }
    add(const CalibratedNote());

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

  ({List<rust.TrendPointDto> current, List<rust.TrendPointDto> previous})
  _periodTrend(String metric) {
    final points =
        ref
            .watch(metricTrendProvider((metric: metric, days: _windowDays * 2)))
            .asData
            ?.value ??
        const <rust.TrendPointDto>[];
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
  double? _ratio(num? percent) => percent == null ? null : percent / 100;

  List<ChartPoint> _linePoints(List<rust.TrendPointDto> points) => [
    for (final point in points)
      ChartPoint(date: DateTime.parse(point.date), value: point.value),
  ];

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
  }) => [
    for (final point in points)
      ChartPoint(date: DateTime.parse(point.date), value: point.value * scale),
  ];

  List<ChartPoint> _loadPoints(
    BuildContext context,
    List<rust.LoadDayDto> days,
  ) => [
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

  String _windowLabel(AppLocalizations l10n) => switch (_windowDays) {
    30 => l10n.window30,
    90 => l10n.window90,
    _ => l10n.window180,
  };

  String _periodFooter(
    AppLocalizations l10n,
    String current,
    String previous,
  ) => '${l10n.thisPeriod} $current · ${l10n.previousPeriod} $previous';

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
