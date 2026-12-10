import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/plan/log_calendar_and_bars.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 训练日志：月历、当日课表与实际训练、周实际/预估对比和 AI 分析入口。
class TrainingLogPage extends ConsumerStatefulWidget {
  const TrainingLogPage({this.initialDate, super.key});

  final DateTime? initialDate;

  @override
  ConsumerState<TrainingLogPage> createState() => _TrainingLogPageState();
}

class _TrainingLogPageState extends ConsumerState<TrainingLogPage> {
  late DateTime _month;
  late DateTime _selected;
  LogMetric _metric = LogMetric.load;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(widget.initialDate ?? DateTime.now());
    _month = DateTime(today.year, today.month);
    _selected = today;
  }

  @override
  void didUpdateWidget(covariant TrainingLogPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final initial = widget.initialDate;
    if (initial != null && initial != oldWidget.initialDate) {
      final day = dateOnly(initial);
      _month = DateTime(day.year, day.month);
      _selected = day;
    }
  }

  bool _sameDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  void _moveMonth(int offset) => setState(() {
    _month = DateTime(_month.year, _month.month + offset);
    final lastDay = DateTime(_month.year, _month.month + 1, 0).day;
    _selected = DateTime(
      _month.year,
      _month.month,
      math.min(_selected.day, lastDay),
    );
  });

  List<rust.WorkoutSummaryDto> _workoutsOn(
    List<rust.WorkoutSummaryDto> workouts,
    DateTime day,
  ) {
    return [
      for (final workout in workouts)
        if (_sameDay(
          DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
          day,
        ))
          workout,
    ];
  }

  double _actualValue(
    List<rust.WorkoutSummaryDto> workouts,
    DateTime day,
    LogMetric metric,
  ) {
    final items = _workoutsOn(workouts, day);
    return switch (metric) {
      LogMetric.duration =>
        items.fold<double>(0, (sum, item) => sum + item.durationSeconds) / 60,
      LogMetric.distance =>
        items.fold<double>(0, (sum, item) => sum + (item.distanceMeters ?? 0)) /
            1000,
      LogMetric.load => items.fold<double>(
        0,
        (sum, item) => sum + (item.trainingLoad ?? 0),
      ),
    };
  }

  double _plannedValue(
    PlanDraftDocument? plan,
    DateTime day,
    LogMetric metric,
  ) {
    final workout = plan?.workoutOn(formatIsoDate(day));
    if (workout == null) return 0;
    return switch (metric) {
      LogMetric.duration => workout.totalSeconds / 60,
      LogMetric.distance =>
        workout.steps.fold<double>(
              0,
              (sum, step) => sum + step.distanceMeters,
            ) /
            1000,
      // 课表目前没有独立的预估负荷字段，缺失时不补零。
      LogMetric.load => 0,
    };
  }

  String _metricLabel(AppLocalizations l10n, LogMetric metric) =>
      switch (metric) {
        LogMetric.duration => l10n.detailDuration,
        LogMetric.distance => l10n.statisticsDistance,
        LogMetric.load => l10n.detailTrainingLoad,
      };

  String _formatValue(LogMetric metric, double value) => switch (metric) {
    LogMetric.duration => '${formatDecimal(value, digits: 0)} min',
    LogMetric.distance => '${formatDecimal(value)} km',
    LogMetric.load => formatDecimal(value, digits: 0),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0);
    final monthStart = DateTime(_month.year, _month.month, 2 - _month.weekday);
    final calendarEnd = DateTime(
      monthEnd.year,
      monthEnd.month,
      monthEnd.day + 7 - monthEnd.weekday,
    );
    final calendar = ref.watch(
      workoutsInRangeProvider((
        from: formatIsoDate(monthStart),
        to: formatIsoDate(calendarEnd),
      )),
    );
    final workouts = calendar.asData?.value ?? const <rust.WorkoutSummaryDto>[];
    final plan = ref.watch(planEditorProvider).asData?.value.document;
    final selectedWorkouts = _workoutsOn(workouts, _selected);
    final selectedPlan = plan?.workoutOn(formatIsoDate(_selected));
    final weekStart = DateTime(
      _selected.year,
      _selected.month,
      _selected.day + 1 - _selected.weekday,
    );
    final weekDays = [
      for (var index = 0; index < 7; index++)
        DateTime(weekStart.year, weekStart.month, weekStart.day + index),
    ];
    final actual = [
      for (final day in weekDays) _actualValue(workouts, day, _metric),
    ];
    final planned = [
      for (final day in weekDays) _plannedValue(plan, day, _metric),
    ];
    final today = dateOnly(DateTime.now());
    final recent7Start = today.subtract(const Duration(days: 6));
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final lastWeekStart = thisMonday.subtract(const Duration(days: 7));
    final lastWeekEnd = thisMonday.subtract(const Duration(days: 1));
    final recent =
        ref.watch(recentWorkoutsProvider(60)).asData?.value ??
        const <rust.WorkoutSummaryDto>[];
    final recent7Workouts = recent.where((workout) {
      final date = dateOnly(
        DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
      );
      return isRunningWorkoutType(workout.workoutType) &&
          !date.isBefore(recent7Start) &&
          !date.isAfter(today);
    }).toList();
    final lastCompleteWeekWorkouts = recent.where((workout) {
      final date = dateOnly(
        DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
      );
      return isRunningWorkoutType(workout.workoutType) &&
          !date.isBefore(lastWeekStart) &&
          !date.isAfter(lastWeekEnd);
    }).toList();

    return PageBody(
      children: [
        Panel(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTones.of(context).raised,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(color: AppTones.of(context).hairline),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l10n.previousPeriod,
                      onPressed: () => _moveMonth(-1),
                      icon: const Icon(Icons.chevron_left, size: 20),
                    ),
                    Expanded(
                      child: Text(
                        material.formatMonthYear(_month),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: material.nextPageTooltip,
                      onPressed: () => _moveMonth(1),
                      icon: const Icon(Icons.chevron_right, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final label in const [
                    'weekdayMon',
                    'weekdayTue',
                    'weekdayWed',
                    'weekdayThu',
                    'weekdayFri',
                    'weekdaySat',
                    'weekdaySun',
                  ])
                    Expanded(
                      child: Text(
                        _weekdayLabel(l10n, label),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTones.of(context).textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              LogMonthGrid(
                month: _month,
                selected: _selected,
                today: today,
                workouts: workouts,
                plan: plan,
                onSelected: (day) => setState(() => _selected = day),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.section),
        Panel(
          header: PanelHeader(
            title: material.formatMediumDate(_selected),
            subtitle: selectedPlan == null
                ? l10n.logNoPlan
                : '${l10n.logPlanned} · ${selectedPlan.name}',
          ),
          child: calendar.isLoading
              ? const Center(child: CircularProgressIndicator())
              : AnimatedSwitcher(
                  duration: AppMotion.resolve(context, AppMotion.switchContent),
                  child: LogDayDetails(
                    key: ValueKey(formatIsoDate(_selected)),
                    workouts: selectedWorkouts,
                    plan: selectedPlan,
                  ),
                ),
        ),
        const SizedBox(height: AppSpace.section),
        Panel(
          header: PanelHeader(
            title: l10n.logActualVsPlanned,
            subtitle: _metricLabel(l10n, _metric),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<LogMetric>(
                expandedInsets: EdgeInsets.zero,
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: LogMetric.duration,
                    label: Text(l10n.detailDuration),
                  ),
                  ButtonSegment(
                    value: LogMetric.distance,
                    label: Text(l10n.statisticsDistance),
                  ),
                  ButtonSegment(
                    value: LogMetric.load,
                    label: Text(l10n.detailTrainingLoad),
                  ),
                ],
                selected: {_metric},
                onSelectionChanged: (selection) =>
                    setState(() => _metric = selection.first),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  LegendDot(
                    color: AppPalette.power(context),
                    label: l10n.logActual,
                  ),
                  LegendDot(
                    color: AppTones.of(context).textMuted
                        .withValues(alpha: .35),
                    label: l10n.logPlanned,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LogWeekBars(
                days: weekDays,
                selected: _selected,
                actual: actual,
                planned: planned,
                metric: _metric,
                formatValue: _formatValue,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.section),
        Panel(
          header: PanelHeader(
            title: l10n.logAiAnalysis,
            icon: Icons.auto_awesome_outlined,
            iconColor: AppTones.of(context).accentInk,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectedWorkouts.isEmpty &&
                  recent7Workouts.isEmpty &&
                  lastCompleteWeekWorkouts.isEmpty)
                Text(
                  l10n.logAnalyzeDisabled,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppTones.of(context).textMuted),
                )
              else ...[
                if (selectedWorkouts.length != 1)
                  Text(
                    l10n.logDayAnalysisDisabled,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppTones.of(context).textMuted),
                  ),
                if (recent7Workouts.isEmpty)
                  Text(
                    l10n.logWeekAnalysisDisabled,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppTones.of(context).textMuted),
                  ),
                if (lastCompleteWeekWorkouts.isEmpty)
                  Text(
                    l10n.logWeeklySummaryDisabled,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppTones.of(context).textMuted),
                  ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed:
                        selectedWorkouts.length == 1 &&
                            isRunningWorkoutType(
                              selectedWorkouts.first.workoutType,
                            )
                        ? () => context.push(
                            '/workouts/${selectedWorkouts.first.workoutId}',
                          )
                        : null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_run_rounded, size: 16),
                        const SizedBox(width: 6),
                        Text(l10n.logDayAnalysis),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: recent7Workouts.isEmpty
                        ? null
                        : () => openHub(context, '/ai?analysis=7d'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.date_range_outlined, size: 16),
                        const SizedBox(width: 6),
                        Text(l10n.logWeekAnalysis),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: lastCompleteWeekWorkouts.isEmpty
                        ? null
                        : () => openHub(context, '/ai?view=weekly'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.summarize_outlined, size: 16),
                        const SizedBox(width: 6),
                        Text(l10n.logWeeklySummary),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _weekdayLabel(AppLocalizations l10n, String key) => switch (key) {
    'weekdayMon' => l10n.weekdayMon,
    'weekdayTue' => l10n.weekdayTue,
    'weekdayWed' => l10n.weekdayWed,
    'weekdayThu' => l10n.weekdayThu,
    'weekdayFri' => l10n.weekdayFri,
    'weekdaySat' => l10n.weekdaySat,
    _ => l10n.weekdaySun,
  };
}
