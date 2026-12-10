import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show WorkoutRow;
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui.dart';

enum LogMetric { duration, distance, load }

/// 训练日历月份网格：标记实际记录点与课表条，高亮今日与选中日。
class LogMonthGrid extends StatelessWidget {
  const LogMonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.workouts,
    required this.plan,
    required this.onSelected,
    super.key,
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
        childAspectRatio: 1.08,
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
          label: [
            MaterialLocalizations.of(context).formatFullDate(day),
            if (hasWorkout) AppLocalizations.of(context).logActual,
            if (hasPlan) AppLocalizations.of(context).logPlanned,
          ].join(' · '),
          child: Pressable(
            onTap: () => onSelected(day),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: AppMotion.resolve(context, AppMotion.fast),
              curve: AppMotion.curve,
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
                  SizedBox(
                    height: 5,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasWorkout)
                          StatusDot(AppPalette.power(context), size: 5),
                        if (hasWorkout && hasPlan) const SizedBox(width: 4),
                        if (hasPlan)
                          Container(
                            width: 9,
                            height: 3,
                            decoration: BoxDecoration(
                              color: tones.info,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ],
                    ),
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

/// 选中日期的计划项与实际记录卡片。
class LogDayDetails extends StatelessWidget {
  const LogDayDetails({required this.workouts, required this.plan, super.key});

  final List<rust.WorkoutSummaryDto> workouts;
  final PlanWorkoutDraft? plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    if (workouts.isEmpty && plan == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tones.raised,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: tones.hairline),
        ),
        child: Row(
          children: [
            ToneIconBadge(
              icon: Icons.event_note_outlined,
              color: tones.textMuted,
              size: 32,
              iconSize: 17,
              radius: 9,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.logNoTraining,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    l10n.logNoTrainingBody,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: tones.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan != null)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tones.infoSoft,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: tones.info.withValues(alpha: .25)),
            ),
            child: Row(
              children: [
                ToneIconBadge(
                  icon: Icons.event_available_outlined,
                  color: tones.info,
                  size: 32,
                  iconSize: 17,
                  radius: 9,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan!.name,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${l10n.logPlanned} · ${formatDuration(plan!.totalSeconds)}',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: tones.info),
                      ),
                    ],
                  ),
                ),
              ],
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

/// 当周 7 天实际 / 计划对比柱状图，指标切换时柱高平滑过渡。
class LogWeekBars extends StatelessWidget {
  const LogWeekBars({
    required this.days,
    required this.selected,
    required this.actual,
    required this.planned,
    required this.metric,
    required this.formatValue,
    super.key,
  });

  final List<DateTime> days;
  final DateTime selected;
  final List<double> actual;
  final List<double> planned;
  final LogMetric metric;
  final String Function(LogMetric, double) formatValue;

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
    final barAnimDuration = AppMotion.resolve(context, AppMotion.chart);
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
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: index == selectedIndex
                                ? tones.accentSoft.withValues(alpha: .36)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Container(
                                    width: 9,
                                    height: 124,
                                    decoration: BoxDecoration(
                                      color: tones.sunken.withValues(
                                        alpha: .55,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: barAnimDuration,
                                    curve: AppMotion.curve,
                                    width: 9,
                                    height: actual[index] <= 0
                                        ? 0
                                        : math.max(
                                            3,
                                            actual[index] / maxValue * 124,
                                          ),
                                    decoration: BoxDecoration(
                                      color: index == selectedIndex
                                          ? actualColor
                                          : actualColor.withValues(alpha: .72),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 4),
                              Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Container(
                                    width: 9,
                                    height: 124,
                                    decoration: BoxDecoration(
                                      color: tones.sunken.withValues(
                                        alpha: .55,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: barAnimDuration,
                                    curve: AppMotion.curve,
                                    width: 9,
                                    height: planned[index] <= 0
                                        ? 0
                                        : math.max(
                                            3,
                                            planned[index] / maxValue * 124,
                                          ),
                                    decoration: BoxDecoration(
                                      color: plannedColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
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
    LogMetric.duration => formatDecimal(value, digits: 0),
    LogMetric.distance => formatDecimal(value),
    LogMetric.load => formatDecimal(value, digits: 0),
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
