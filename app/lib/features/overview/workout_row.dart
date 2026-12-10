import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 一条训练的行：运动类型的圆点、类型和日期、距离和配速。
///
/// 概览、训练列表和详情页共用。
class WorkoutRow extends StatelessWidget {
  const WorkoutRow({
    required this.workout,
    this.selected = false,
    this.dense = true,
    this.onTap,
    super.key,
  });

  final rust.WorkoutSummaryDto workout;
  final bool selected;
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final distance = workout.distanceMeters;
    final pace = workout.avgPaceSecPerKm;
    final hasDistance = distance != null && distance > 0;
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final typeColor = workoutTypeColor(context, workout.workoutType);
    final meta = [
      formatDuration(workout.durationSeconds),
      if (workout.avgHr != null) '${workout.avgHr} bpm',
    ].join(' · ');
    final content = Padding(
      padding: EdgeInsets.fromLTRB(16, dense ? 12 : 14, 16, dense ? 12 : 14),
      child: dense
          ? _compactRow(
              context,
              l10n,
              theme,
              tones,
              start,
              typeColor,
              hasDistance,
              distance,
              pace,
              meta,
            )
          : _cardBody(
              l10n,
              theme,
              tones,
              start,
              typeColor,
              hasDistance,
              distance,
              pace,
            ),
    );
    final row = selected
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: tones.accentSoft.withValues(alpha: .42),
              border: Border(left: BorderSide(color: tones.accent, width: 3)),
            ),
            child: content,
          )
        : content;
    if (onTap == null) return row;
    return Pressable(
      onTap: onTap!,
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }

  Widget _compactRow(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    AppTones tones,
    DateTime start,
    Color typeColor,
    bool hasDistance,
    double? distance,
    double? pace,
    String meta,
  ) {
    return Row(
      children: [
        _typeIcon(context, typeColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                workoutTypeLabel(
                  l10n,
                  workout.workoutType,
                  customLabel: workout.customLabel,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatShortDateTime(start),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tones.textMuted,
                ),
              ),
              if (meta.isNotEmpty)
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              hasDistance
                  ? '${formatKilometers(distance)} km'
                  : formatDuration(workout.durationSeconds),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (pace != null)
              Text(
                '${formatPace(pace)}/km',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppPalette.pace(context),
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              )
            else if (workout.trainingLoad != null)
              Text(
                '${l10n.detailTrainingLoad} ${formatDecimal(workout.trainingLoad, digits: 0)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppPalette.load(context),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Icon(LucideIcons.chevronRightDir, size: 16, color: tones.textMuted),
      ],
    );
  }

  Widget _cardBody(
    AppLocalizations l10n,
    ThemeData theme,
    AppTones tones,
    DateTime start,
    Color typeColor,
    bool hasDistance,
    double? distance,
    double? pace,
  ) {
    final kilometers = hasDistance ? formatKilometers(distance) : '--';
    final averagePace = formatPace(pace);
    final duration = formatDuration(workout.durationSeconds.toInt());
    final load = workout.trainingLoad;
    final heartRate = workout.avgHr;
    final power = workout.instantPower;
    final metrics = <({String label, String value, String? unit})>[
      if (kilometers != '--')
        (label: l10n.detailDistance, value: kilometers, unit: 'km'),
      if (averagePace != '--')
        (label: l10n.detailPace, value: averagePace, unit: '/km'),
      if (duration != '--')
        (label: l10n.detailDuration, value: duration, unit: null),
    ];
    final details = <(String, String)>[
      if (load != null && load.isFinite)
        (l10n.detailTrainingLoad, formatDecimal(load, digits: 0)),
      if (power != null && power.isFinite)
        (l10n.instantPower, formatDecimal(power)),
      if (heartRate != null && heartRate > 0)
        (l10n.detailAvgHr, '$heartRate bpm'),
    ];
    const figures = [FontFeature.tabularFigures()];
    final detailStyle = theme.textTheme.labelMedium?.copyWith(
      color: tones.textMuted,
      fontFeatures: figures,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              workoutTypeIcon(workout.workoutType),
              color: typeColor,
              size: 18,
            ),
            const SizedBox(width: AppSpace.unit),
            Expanded(
              child: Text(
                workoutTypeLabel(
                  l10n,
                  workout.workoutType,
                  customLabel: workout.customLabel,
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.unit),
            Text(formatShortDateTime(start), style: detailStyle),
            const SizedBox(width: 4),
            Icon(LucideIcons.chevronRightDir, size: 16, color: tones.textMuted),
          ],
        ),
        if (metrics.isNotEmpty) ...[
          const SizedBox(height: AppSpace.unit),
          LayoutBuilder(
            builder: (context, constraints) {
              final textSize = MediaQuery.textScalerOf(context).scale(24);
              final gap = AppSpace.unit;
              final columns =
                  ((constraints.maxWidth + gap) ~/ (textSize * 3 + gap)).clamp(
                    1,
                    metrics.length,
                  );
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final metric in metrics)
                    SizedBox(
                      width: width,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  metric.value,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontFeatures: figures),
                                ),
                                if (metric.unit case final unit?) ...[
                                  const SizedBox(width: 4),
                                  Text(unit, style: detailStyle),
                                ],
                              ],
                            ),
                          ),
                          Text(metric.label, style: detailStyle),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        if (details.isNotEmpty) ...[
          const SizedBox(height: AppSpace.unit),
          Wrap(
            spacing: AppSpace.card,
            runSpacing: 4,
            children: [
              for (final (label, value) in details)
                Text.rich(
                  TextSpan(
                    text: '$label ',
                    children: [
                      TextSpan(
                        text: value,
                        style: TextStyle(color: tones.textSecondary),
                      ),
                    ],
                  ),
                  style: detailStyle,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _typeIcon(BuildContext context, Color typeColor) {
    return ToneIconBadge(
      icon: workoutTypeIcon(workout.workoutType),
      color: typeColor,
      size: 38,
      iconSize: 19,
      radius: AppRadius.control,
    );
  }
}
