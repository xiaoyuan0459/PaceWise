import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/workout/workout_splits_panel.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

String _paceZoneCode(String key) => switch (key.toLowerCase()) {
  'easy' => 'E',
  'marathon' => 'M',
  'threshold' => 'T',
  'anaerobic' => 'A',
  'interval' => 'I',
  'repetition' => 'R',
  _ => key.toUpperCase(),
};

Widget _zoneSwatchRow({
  required BuildContext context,
  required Color color,
  required String code,
  required String label,
  required String duration,
  required String percentage,
}) {
  final theme = Theme.of(context);
  final tones = AppTones.of(context);
  final tabular = theme.textTheme.bodySmall?.copyWith(
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 28,
          child: Text(
            code,
            maxLines: 1,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tones.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tones.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 56,
          child: Text(
            duration,
            textAlign: TextAlign.end,
            style: tabular?.copyWith(
              color: tones.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 42,
          child: Text(
            percentage,
            textAlign: TextAlign.end,
            style: tabular?.copyWith(color: tones.textSecondary),
          ),
        ),
      ],
    ),
  );
}

/// 按分段平均配速归入现有训练区间，保留区间之外的时长。
class WorkoutPaceDistributionPanel extends StatelessWidget {
  const WorkoutPaceDistributionPanel({
    required this.zones,
    required this.splits,
    super.key,
  });

  final List<rust.TrainingPaceZoneDto> zones;
  final List<rust.WorkoutSplitDto> splits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final paceColor = AppPalette.pace(context);
    final seconds = List.filled(zones.length + 1, 0);
    if (zones.isNotEmpty) {
      for (final split in splits) {
        final pace = split.paceSecPerKm;
        if (pace == null ||
            !pace.isFinite ||
            pace <= 0 ||
            split.durationSeconds <= 0) {
          continue;
        }
        final zone = zones.indexWhere(
          (zone) => pace >= zone.fastSecKm && pace <= zone.slowSecKm,
        );
        seconds[zone == -1 ? zones.length : zone] += split.durationSeconds;
      }
    }
    final total = seconds.fold(0, (sum, value) => sum + value);
    Color color(int index) => index == zones.length
        ? tones.textMuted
        : AppPalette.zone(context, index);
    final activeIndices = [
      for (final (index, time) in seconds.indexed)
        if (time > 0) index,
    ];

    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSectionHeader(
            title: l10n.paceZones,
            subtitle: total > 0 ? l10n.detailPaceZonesEstimate : null,
            accentColor: paceColor,
          ),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                zones.isEmpty ? l10n.paceZonesEmpty : l10n.detailNoSplits,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 12,
                      child: Row(
                        children: [
                          for (var i = 0; i < activeIndices.length; i++)
                            Expanded(
                              flex: seconds[activeIndices[i]],
                              child: Container(
                                color: color(activeIndices[i]),
                                margin: i == activeIndices.length - 1
                                    ? EdgeInsets.zero
                                    : const EdgeInsets.only(right: 1.5),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final index in activeIndices)
                    _zoneSwatchRow(
                      context: context,
                      color: color(index),
                      code: index == zones.length
                          ? '--'
                          : _paceZoneCode(zones[index].key),
                      label: index == zones.length
                          ? l10n.detailPaceOutsideZones
                          : paceZoneLabel(l10n, zones[index].key),
                      duration: formatDuration(seconds[index]),
                      percentage: '${(seconds[index] / total * 100).round()}%',
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 心率区间：按时间比例分段的横条，下面是每个区间的时长与占比。
class WorkoutHeartRateZonesPanel extends StatelessWidget {
  const WorkoutHeartRateZonesPanel({required this.zones, super.key});

  final List<rust.HeartRateZoneDto> zones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final hrColor = AppPalette.heartRate(context);
    if (zones.isEmpty) {
      return Panel(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailSectionHeader(title: l10n.hrZones, accentColor: hrColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.hrZonesEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final totalSeconds = zones.fold<int>(
      0,
      (current, zone) => current + zone.seconds,
    );
    final activeZones = [
      for (final zone in zones)
        if (zone.seconds > 0) zone,
    ];
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailSectionHeader(title: l10n.hrZones, accentColor: hrColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (totalSeconds > 0 && activeZones.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 12,
                      child: Row(
                        children: [
                          for (var i = 0; i < activeZones.length; i++)
                            Expanded(
                              flex: activeZones[i].seconds,
                              child: Container(
                                color: AppPalette.zone(
                                  context,
                                  activeZones[i].index,
                                ),
                                margin: i == activeZones.length - 1
                                    ? EdgeInsets.zero
                                    : const EdgeInsets.only(right: 1.5),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                for (final zone in zones)
                  _zoneSwatchRow(
                    context: context,
                    color: AppPalette.zone(context, zone.index),
                    code: 'Z${zone.index + 1}',
                    label: '≤ ${zone.upperBoundBpm} bpm',
                    duration: zone.seconds <= 0
                        ? '0:00'
                        : formatDuration(zone.seconds),
                    percentage: totalSeconds > 0
                        ? '${(zone.seconds / totalSeconds * 100).round()}%'
                        : '--',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
