import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show WorkoutRow;
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui.dart';

enum _LogMetric { duration, distance, load }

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
  _LogMetric _metric = _LogMetric.duration;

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
    _LogMetric metric,
  ) {
    final items = _workoutsOn(workouts, day);
    return switch (metric) {
      _LogMetric.duration =>
        items.fold<double>(0, (sum, item) => sum + item.durationSeconds) / 60,
      _LogMetric.distance =>
        items.fold<double>(0, (sum, item) => sum + (item.distanceMeters ?? 0)) /
            1000,
      _LogMetric.load => items.fold<double>(
        0,
        (sum, item) => sum + (item.trainingLoad ?? 0),
      ),
    };
  }

  double _plannedValue(
    PlanDraftDocument? plan,
    DateTime day,
    _LogMetric metric,
  ) {
    final workout = plan?.workoutOn(formatIsoDate(day));
    if (workout == null) return 0;
    return switch (metric) {
      _LogMetric.duration => workout.totalSeconds / 60,
      _LogMetric.distance =>
        workout.steps.fold<double>(
              0,
              (sum, step) => sum + step.distanceMeters,
            ) /
            1000,
      // 课表目前没有独立的预估负荷字段，缺失时不补零。
      _LogMetric.load => 0,
    };
  }

  String _metricLabel(AppLocalizations l10n, _LogMetric metric) =>
      switch (metric) {
        _LogMetric.duration => l10n.detailDuration,
        _LogMetric.distance => l10n.statisticsDistance,
        _LogMetric.load => l10n.detailTrainingLoad,
      };

  String _formatValue(_LogMetric metric, double value) => switch (metric) {
    _LogMetric.duration => '${formatDecimal(value, digits: 0)} min',
    _LogMetric.distance => '${formatDecimal(value)} km',
    _LogMetric.load => formatDecimal(value, digits: 0),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final workouts =
        ref.watch(recentWorkoutsProvider(60)).asData?.value ??
        const <rust.WorkoutSummaryDto>[];
    final plan = ref.watch(planEditorProvider).asData?.value.document;
    final selectedWorkouts = _workoutsOn(workouts, _selected);
    final selectedPlan = plan?.workoutOn(formatIsoDate(_selected));
    final weekStart = _selected.subtract(Duration(days: _selected.weekday - 1));
    final weekDays = [
      for (var index = 0; index < 7; index++)
        weekStart.add(Duration(days: index)),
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
    final recent7Workouts = workouts.where((workout) {
      final date = dateOnly(
        DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
      );
      return isRunningWorkoutType(workout.workoutType) &&
          !date.isBefore(recent7Start) &&
          !date.isAfter(today);
    }).toList();
    final lastCompleteWeekWorkouts = workouts.where((workout) {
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.previousPeriod,
                    onPressed: () => setState(() {
                      _month = DateTime(_month.year, _month.month - 1);
                    }),
                    icon: const Icon(Icons.chevron_left, size: 20),
                  ),
                  Expanded(
                    child: Text(
                      material.formatMonthYear(_month),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: material.nextPageTooltip,
                    onPressed: () => setState(() {
                      _month = DateTime(_month.year, _month.month + 1);
                    }),
                    icon: const Icon(Icons.chevron_right, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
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
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              _MonthGrid(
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
          child: _DayDetails(workouts: selectedWorkouts, plan: selectedPlan),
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
              SegmentedButton<_LogMetric>(
                expandedInsets: EdgeInsets.zero,
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _LogMetric.duration,
                    label: Text(l10n.detailDuration),
                  ),
                  ButtonSegment(
                    value: _LogMetric.distance,
                    label: Text(l10n.statisticsDistance),
                  ),
                  ButtonSegment(
                    value: _LogMetric.load,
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
              _WeekBars(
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
          header: PanelHeader(title: l10n.logAiAnalysis),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (workouts.isEmpty)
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
                    child: Text(l10n.logDayAnalysis),
                  ),
                  OutlinedButton(
                    onPressed: recent7Workouts.isEmpty
                        ? null
                        : () => openHub(context, '/ai?analysis=7d'),
                    child: Text(l10n.logWeekAnalysis),
                  ),
                  OutlinedButton(
                    onPressed: lastCompleteWeekWorkouts.isEmpty
                        ? null
                        : () => openHub(context, '/ai?view=weekly'),
                    child: Text(l10n.logWeeklySummary),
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

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.workouts,
    required this.plan,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final List<rust.WorkoutSummaryDto> workouts;
  final PlanDraftDocument? plan;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final leading = first.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cells = ((leading + daysInMonth + 6) / 7).floor() * 7;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: .9,
      ),
      itemBuilder: (context, index) {
        final dayNumber = index - leading + 1;
        if (dayNumber < 1 || dayNumber > daysInMonth) {
          return const SizedBox.shrink();
        }
        final day = DateTime(month.year, month.month, dayNumber);
        final iso = formatIsoDate(day);
        final hasWorkout = workouts.any(
          (workout) =>
              formatIsoDate(
                DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
              ) ==
              iso,
        );
        final hasPlan = plan?.workoutOn(iso) != null;
        final isSelected = formatIsoDate(day) == formatIsoDate(selected);
        final isToday = formatIsoDate(day) == formatIsoDate(today);
        final tones = AppTones.of(context);
        final emphasized = isSelected || isToday;
        return Semantics(
          button: true,
          selected: isSelected,
          label: MaterialLocalizations.of(context).formatFullDate(day),
          child: Pressable(
            onTap: () => onSelected(day),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? tones.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? tones.accent
                      : isToday
                      ? tones.accent.withValues(alpha: .45)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$dayNumber',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: emphasized ? tones.accentInk : tones.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasWorkout)
                        StatusDot(AppPalette.power(context), size: 5),
                      if (hasWorkout && hasPlan) const SizedBox(width: 3),
                      if (hasPlan) StatusDot(tones.textMuted, size: 5),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayDetails extends StatelessWidget {
  const _DayDetails({required this.workouts, required this.plan});

  final List<rust.WorkoutSummaryDto> workouts;
  final PlanWorkoutDraft? plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (workouts.isEmpty && plan == null) {
      return EmptyState(
        title: l10n.logNoTraining,
        body: l10n.logNoTrainingBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_note_outlined, size: 20),
            title: Text(plan!.name),
            subtitle: Text(
              '${l10n.logPlanned} · ${formatDuration(plan!.totalSeconds)}',
            ),
          ),
        for (final workout in workouts)
          WorkoutRow(
            workout: workout,
            onTap: () => context.push('/workouts/${workout.workoutId}'),
          ),
      ],
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({
    required this.days,
    required this.selected,
    required this.actual,
    required this.planned,
    required this.metric,
    required this.formatValue,
  });

  final List<DateTime> days;
  final DateTime selected;
  final List<double> actual;
  final List<double> planned;
  final _LogMetric metric;
  final String Function(_LogMetric, double) formatValue;

  @override
  Widget build(BuildContext context) {
    final maxValue = [...actual, ...planned].fold<double>(0, math.max);
    if (maxValue <= 0) return const ChartEmpty(height: 180);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final actualColor = AppPalette.power(context);
    final plannedColor = tones.textMuted.withValues(alpha: .35);
    final selectedIndex = days.indexWhere(
      (day) => formatIsoDate(day) == formatIsoDate(selected),
    );
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: tones.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: 44,
              height: 132,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_axisValue(maxValue), style: axisStyle),
                  Text(_axisValue(maxValue / 2), style: axisStyle),
                  Text('0', style: axisStyle),
                ],
              ),
            ),
            Expanded(
              child: Container(
                height: 132,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: tones.hairline)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var index = 0; index < days.length; index++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                width: 9,
                                height: actual[index] <= 0
                                    ? 0
                                    : math.max(
                                        2,
                                        actual[index] / maxValue * 124,
                                      ),
                                decoration: BoxDecoration(
                                  color: index == selectedIndex
                                      ? actualColor
                                      : actualColor.withValues(alpha: .48),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 9,
                                height: planned[index] <= 0
                                    ? 0
                                    : math.max(
                                        2,
                                        planned[index] / maxValue * 124,
                                      ),
                                decoration: BoxDecoration(
                                  color: plannedColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const SizedBox(width: 44),
            Expanded(
              child: Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: Text(
                        _weekday(context, day),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _axisValue(double value) => switch (metric) {
    _LogMetric.duration => formatDecimal(value, digits: 0),
    _LogMetric.distance => formatDecimal(value),
    _LogMetric.load => formatDecimal(value, digits: 0),
  };

  String _weekday(BuildContext context, DateTime day) {
    final l10n = AppLocalizations.of(context);
    return switch (day.weekday) {
      1 => l10n.weekdayMon,
      2 => l10n.weekdayTue,
      3 => l10n.weekdayWed,
      4 => l10n.weekdayThu,
      5 => l10n.weekdayFri,
      6 => l10n.weekdaySat,
      _ => l10n.weekdaySun,
    };
  }
}
