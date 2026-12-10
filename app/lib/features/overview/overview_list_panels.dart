import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/workout_row.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 个人纪录：距离、成绩、日期和来源，点一行进那次训练。
class PersonalRecordsPanel extends StatelessWidget {
  const PersonalRecordsPanel({required this.records, super.key});

  final List<rust.PersonalRecordDto> records;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: l10n.personalRecords,
        subtitle: l10n.personalRecordsNote,
        icon: Icons.emoji_events_outlined,
        iconColor: AppTones.of(context).warning,
      ),
      child: RowList(
        children: [
          for (var index = 0; index < records.length; index++)
            StaggerIn(
              index: index,
              child: _RecordRow(record: records[index], l10n: l10n),
            ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.l10n});

  final rust.PersonalRecordDto record;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final best = record.best;
    final workoutId = best?.workoutId;
    final second = record.runnersUp.isEmpty ? null : record.runnersUp.first;
    final meta = <String>[
      if (best != null) _sourceLabel(best),
      if (second != null)
        l10n.personalRecordSecond(formatDuration(second.seconds)),
    ].join(' · ');
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: best == null
            ? [
                Flexible(
                  child: Text(
                    _distanceLabel(record.key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tones.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.personalRecordEmpty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
                ),
              ]
            : [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _distanceLabel(record.key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tones.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                Text(
                  formatDuration(best.seconds),
                  maxLines: 1,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: tones.textPrimary,
                  ),
                ),
                if (workoutId != null) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right, size: 16, color: tones.textMuted),
                ],
              ],
      ),
    );
    if (workoutId == null) return row;
    return Pressable(
      onTap: () => context.push('/workouts/$workoutId'),
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }

  String _distanceLabel(String key) => switch (key) {
    '1.6k' => l10n.recordDistance1600,
    '3k' => l10n.recordDistance3K,
    '5k' => l10n.recordDistance5K,
    '10k' => l10n.recordDistance10K,
    'half' => l10n.recordDistanceHalf,
    'marathon' => l10n.recordDistanceMarathon,
    _ => key,
  };

  String _sourceLabel(rust.RecordEffortDto effort) {
    final raceName = effort.raceName?.trim();
    final source = raceName != null && raceName.isNotEmpty
        ? raceName
        : effort.method == 'race'
        ? l10n.personalRecordRace
        : l10n.personalRecordWatch;
    return '$source · ${_shortDate(effort.date)}';
  }

  static String _shortDate(String iso) {
    final date = DateTime.tryParse(iso);
    return date == null ? iso : formatShortDate(date);
  }
}

/// 最近三次训练；在「我的状态」展开模式下展示 6 项核心读数与 AI 摘要。
class OverviewRecentTrainingPanel extends ConsumerWidget {
  const OverviewRecentTrainingPanel({
    required this.workouts,
    required this.expanded,
    super.key,
  });

  final List<rust.WorkoutSummaryDto> workouts;
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (expanded && workouts.isNotEmpty) {
      return _LatestTrainingShowcase(workout: workouts.first);
    }
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: expanded ? l10n.latestTraining : l10n.recentTraining,
        subtitle: l10n.recentTrainingNote,
        icon: Icons.directions_run_rounded,
        iconColor: AppPalette.distance(context),
        trailing: TextButton(
          onPressed: () => context.push('/workouts'),
          child: Text(l10n.viewAll),
        ),
      ),
      child: RowList(
        children: [
          for (var index = 0; index < workouts.length; index++)
            StaggerIn(
              index: index,
              child: WorkoutRow(
                workout: workouts[index],
                dense: true,
                onTap: () =>
                    context.push('/workouts/${workouts[index].workoutId}'),
              ),
            ),
        ],
      ),
    );
  }
}

class _LatestTrainingShowcase extends ConsumerWidget {
  const _LatestTrainingShowcase({required this.workout});

  final rust.WorkoutSummaryDto workout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final hasDistance =
        workout.distanceMeters != null && workout.distanceMeters! > 0;
    final duration = formatDuration(workout.durationSeconds);
    final cachedReview = ref
        .watch(workoutReviewProvider(workout.workoutId))
        .asData
        ?.value;
    final reviewSummary = cachedReview?.review.summary.trim() ?? '';

    Widget cell(
      String label,
      String value, {
      Color? valueColor,
      bool hero = false,
    }) {
      return Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style:
                    (hero
                            ? theme.textTheme.headlineSmall
                            : theme.textTheme.titleLarge)
                        ?.copyWith(
                          fontSize: hero ? 22 : 19,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: value == '--'
                              ? tones.textMuted
                              : (valueColor ?? tones.textPrimary),
                        ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tones.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: l10n.latestTraining,
        icon: workoutTypeIcon(workout.workoutType),
        iconColor: tones.accentInk,
        trailing: TextButton(
          onPressed: () => context.push('/workouts'),
          child: Text(l10n.viewAll),
        ),
      ),
      child: Pressable(
        onTap: () => context.push('/workouts/${workout.workoutId}'),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      workoutTypeLabel(
                        l10n,
                        workout.workoutType,
                        customLabel: workout.customLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      formatWorkoutDateTime(
                        start,
                        weekday: weekdayShortLabel(l10n, start.weekday),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tones.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  cell(
                    l10n.instantPower,
                    formatDecimal(workout.instantPower),
                    valueColor: tones.accentInk,
                  ),
                  cell(
                    hasDistance
                        ? '${l10n.statisticsDistance} (km)'
                        : l10n.detailDuration,
                    hasDistance
                        ? formatKilometers(workout.distanceMeters)
                        : duration,
                    hero: true,
                  ),
                  cell(
                    '${l10n.detailPace} (/km)',
                    formatPace(workout.avgPaceSecPerKm),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  cell(
                    l10n.detailTrainingLoad,
                    formatDecimal(workout.trainingLoad, digits: 0),
                  ),
                  cell(l10n.detailDuration, duration),
                  cell(
                    '${l10n.detailAvgHr} (bpm)',
                    workout.avgHr == null ? '--' : '${workout.avgHr}',
                  ),
                ],
              ),
              if (reviewSummary.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.auto_awesome_outlined,
                        size: 15,
                        color: tones.accentInk,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reviewSummary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tones.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OverviewEntryPanel extends StatelessWidget {
  const OverviewEntryPanel({required this.rows, super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: RowList(children: rows),
    );
  }
}

class OverviewEmptyPanel extends StatelessWidget {
  const OverviewEmptyPanel({
    required this.authorized,
    required this.onConnect,
    required this.onSync,
    super.key,
  });

  final bool authorized;
  final VoidCallback onConnect;
  final VoidCallback? onSync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      child: EmptyState(
        icon: authorized ? Icons.cloud_sync_outlined : Icons.watch_outlined,
        iconColor: tones.accentInk,
        title: l10n.noTrainingData,
        body: l10n.overviewEmptyBody,
        action: FilledButton.icon(
          onPressed: authorized ? onSync : onConnect,
          icon: Icon(authorized ? Icons.sync : Icons.link, size: 18),
          label: Text(authorized ? l10n.syncNow : l10n.connectZepp),
        ),
      ),
    );
  }
}

class LocalOnlyNote extends StatelessWidget {
  const LocalOnlyNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: tones.textMuted);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 14, color: tones.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.localOnly,
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
      ],
    );
  }
}
