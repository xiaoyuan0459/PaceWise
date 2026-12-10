import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

class CompareTechnicalComparisonPanel extends ConsumerStatefulWidget {
  const CompareTechnicalComparisonPanel({super.key});

  @override
  ConsumerState<CompareTechnicalComparisonPanel> createState() =>
      _CompareTechnicalComparisonPanelState();
}

class CompareTechnicalPeriodComparison extends ConsumerStatefulWidget {
  const CompareTechnicalPeriodComparison({super.key});

  @override
  ConsumerState<CompareTechnicalPeriodComparison> createState() =>
      _CompareTechnicalPeriodComparisonState();
}

class _CompareTechnicalPeriodComparisonState
    extends ConsumerState<CompareTechnicalPeriodComparison> {
  int _leftDays = 30;
  int _rightDays = 90;
  String? _zone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final widths = {30: l10n.window30, 90: l10n.window90, 180: l10n.window180};
    final left = ref.watch(technicalStatsProvider(_leftDays)).asData?.value;
    final right = ref.watch(technicalStatsProvider(_rightDays)).asData?.value;
    final leftZones = {
      for (final zone in left?.zones ?? const <rust.TechnicalZoneStatsDto>[])
        zone.key: zone,
    };
    final rightZones = {
      for (final zone in right?.zones ?? const <rust.TechnicalZoneStatsDto>[])
        zone.key: zone,
    };
    final zones = {...leftZones.keys, ...rightZones.keys};
    final active = zones.contains(_zone) ? _zone : zones.firstOrNull;
    final first = leftZones[active];
    final second = rightZones[active];
    String value(double? number, String unit) =>
        number == null ? '--' : '${formatDecimal(number)} $unit';
    String balance(rust.TechnicalZoneStatsDto? zone) {
      final leftPct = zone?.groundContactBalanceLeftPct;
      final rightPct = zone?.groundContactBalanceRightPct;
      return leftPct == null || rightPct == null
          ? '--'
          : '${formatDecimal(leftPct)}% : ${formatDecimal(rightPct)}%';
    }

    return Panel(
      header: PanelHeader(
        title: l10n.technicalPeriodCompare,
        subtitle: l10n.technicalPeriodNote,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TwoColumn(
            left: _selector(
              label: l10n.technicalSelectFirstPeriod,
              selected: _leftDays,
              options: {
                for (final entry in widths.entries)
                  if (entry.key != _rightDays) entry.key: entry.value,
              },
              onChanged: (days) => setState(() => _leftDays = days),
            ),
            right: _selector(
              label: l10n.technicalSelectSecondPeriod,
              selected: _rightDays,
              options: {
                for (final entry in widths.entries)
                  if (entry.key != _leftDays) entry.key: entry.value,
              },
              onChanged: (days) => setState(() => _rightDays = days),
            ),
          ),
          const SizedBox(height: 12),
          if (active == null)
            Text(l10n.metricNoData)
          else ...[
            _selector(
              label: l10n.technicalPickPaceZone,
              selected: active,
              options: {
                for (final zone in zones) zone: paceZoneLabel(l10n, zone),
              },
              onChanged: (zone) => setState(() => _zone = zone),
            ),
            const SizedBox(height: 12),
            _ComparisonHeader(
              leftLabel: widths[_leftDays],
              rightLabel: widths[_rightDays],
            ),
            for (final (label, a, b, unit) in [
              (
                l10n.technicalCadence,
                first?.cadenceSpm,
                second?.cadenceSpm,
                'spm',
              ),
              (l10n.technicalStride, first?.strideCm, second?.strideCm, 'cm'),
              (
                l10n.technicalGroundContact,
                first?.groundContactMs,
                second?.groundContactMs,
                'ms',
              ),
              (
                l10n.technicalVerticalRatio,
                first?.verticalRatioPct,
                second?.verticalRatioPct,
                '%',
              ),
              (
                l10n.technicalFlightTime,
                first?.flightTimeMs,
                second?.flightTimeMs,
                'ms',
              ),
              (
                l10n.technicalContactFlightRatio,
                first?.contactFlightRatio,
                second?.contactFlightRatio,
                '',
              ),
              (
                l10n.technicalVerticalOscillation,
                first?.verticalOscillationMm,
                second?.verticalOscillationMm,
                'mm',
              ),
            ])
              _ComparisonRow(
                label: label,
                left: value(a, unit),
                right: value(b, unit),
              ),
            _ComparisonRow(
              label: l10n.technicalBalance,
              left: balance(first),
              right: balance(second),
            ),
          ],
        ],
      ),
    );
  }

  Widget _selector<T>({
    required String label,
    required T selected,
    required Map<T, String> options,
    required ValueChanged<T> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: selected,
          isDense: true,
          isExpanded: true,
          items: [
            for (final entry in options.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _CompareTechnicalComparisonPanelState
    extends ConsumerState<CompareTechnicalComparisonPanel> {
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
  const _ComparisonHeader({this.leftLabel, this.rightLabel});

  final String? leftLabel;
  final String? rightLabel;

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
          Expanded(
            child: Text(leftLabel ?? l10n.technicalWorkoutA, style: style),
          ),
          Expanded(
            child: Text(rightLabel ?? l10n.technicalWorkoutB, style: style),
          ),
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
