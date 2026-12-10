import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

class CompareRaceAdjustmentPanel extends ConsumerWidget {
  const CompareRaceAdjustmentPanel({required this.race, super.key});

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
        icon: Icons.flag_outlined,
        iconColor: tones.accentInk,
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

class CompareSleepPanel extends StatelessWidget {
  const CompareSleepPanel({required this.summary, super.key});

  final rust.SleepSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final data = summary;
    final hasData = data != null && data.nights > 0;
    final sleepColor = AppPalette.sleep(context);
    final sleepMetrics = [
      (
        l10n.sleepAverageDuration,
        data?.averageDurationMinutes == null
            ? '--'
            : formatDuration(data!.averageDurationMinutes! * 60),
        Icons.bedtime_outlined,
      ),
      (
        l10n.sleepAverageBedtime,
        formatClockMinutes(data?.averageBedtimeMinutes),
        Icons.nights_stay_outlined,
      ),
      (
        l10n.sleepAverageWake,
        formatClockMinutes(data?.averageWakeMinutes),
        Icons.wb_twilight_outlined,
      ),
      (
        l10n.sleepRegularity,
        data?.regularityScore == null
            ? '--'
            : formatPercent(data!.regularityScore! / 100),
        Icons.verified_outlined,
      ),
    ];
    return Panel(
      header: PanelHeader(
        title: l10n.sleepTitle,
        subtitle: hasData ? l10n.sleepNights(data.nights) : null,
        icon: Icons.bedtime_outlined,
        iconColor: sleepColor,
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 480 ? 4 : 2;
                    const spacing = 8.0;
                    final width =
                        (constraints.maxWidth - (columns - 1) * spacing) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final item in sleepMetrics)
                          SizedBox(
                            width: width,
                            child: BentoTile(
                              label: item.$1,
                              value: item.$2,
                              icon: item.$3,
                              color: sleepColor,
                              figureStyle: theme.textTheme.titleMedium,
                            ),
                          ),
                      ],
                    );
                  },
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
                    color: AppPalette.load(context),
                    valueFormatter: (value) => '${value.round()} min',
                    axisLabelFormatter: formatShortDate,
                  ),
                ],
              ],
            ),
    );
  }
}

class CompareLactateThresholdPanel extends StatelessWidget {
  const CompareLactateThresholdPanel({required this.threshold, super.key});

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
        icon: Icons.monitor_heart_outlined,
        iconColor: AppPalette.heartRate(context),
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
                  child: BentoTile(
                    label: l10n.thresholdHeartRate,
                    value: hr == null
                        ? '--'
                        : formatDecimal(hr.value, digits: 0),
                    unit: 'bpm',
                    icon: Icons.favorite_rounded,
                    color: AppPalette.heartRate(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BentoTile(
                    label: l10n.thresholdPace,
                    value: formatPace(pace?.value),
                    unit: '/km',
                    icon: Icons.speed_rounded,
                    color: AppPalette.pace(context),
                  ),
                ),
              ],
            ),
    );
  }
}
