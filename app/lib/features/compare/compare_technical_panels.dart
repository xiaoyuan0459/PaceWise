import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

class CompareTechnicalModePicker extends StatelessWidget {
  const CompareTechnicalModePicker({
    required this.compare,
    required this.onChanged,
    super.key,
  });

  final bool compare;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<bool>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: false, label: Text(l10n.technicalPeriod)),
        ButtonSegment(value: true, label: Text(l10n.technicalCompare)),
      ],
      selected: {compare},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

/// 八项跑步技术指标，按配速区间列表；宽屏两列，窄屏单列。
class CompareTechnicalPanel extends StatelessWidget {
  const CompareTechnicalPanel({required this.stats, super.key});

  final rust.TechnicalStatsDto? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final zones = stats?.zones ?? const <rust.TechnicalZoneStatsDto>[];
    final hasData = zones.any(_hasTechnicalData);
    final power = stats?.power;
    final basis = power == null
        ? null
        : switch (stats?.source) {
            'race' => l10n.paceZonesRaceBasis(formatDecimal(power)),
            'training' => l10n.paceZonesTrainingBasis(formatDecimal(power)),
            _ => l10n.paceZonesBasis(formatDecimal(power)),
          };
    return Panel(
      header: PanelHeader(
        title: '${l10n.technicalCadence} · ${l10n.technicalStride}',
        subtitle: basis,
      ),
      child: !hasData
          ? Text(
              l10n.technicalEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalCadence,
                    unit: 'spm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.cadenceSpm),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalStride,
                    unit: 'cm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.strideCm),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalGroundContact,
                    unit: 'ms',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.groundContactMs),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalVerticalRatio,
                    unit: '%',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.verticalRatioPct),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalFlightTime,
                    unit: 'ms',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.flightTimeMs),
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalContactFlightRatio,
                    unit: '',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.contactFlightRatio),
                  ),
                ),
                const SizedBox(height: 12),
                TwoColumn(
                  left: _TechnicalTable(
                    title: l10n.technicalBalance,
                    unit: '%',
                    zones: zones,
                    valueOf: _balanceValue,
                  ),
                  right: _TechnicalTable(
                    title: l10n.technicalVerticalOscillation,
                    unit: 'mm',
                    zones: zones,
                    valueOf: (zone) => _metricValue(zone.verticalOscillationMm),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.technicalNote,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
    );
  }
}

bool _hasTechnicalData(rust.TechnicalZoneStatsDto zone) =>
    zone.cadenceSpm != null ||
    zone.strideCm != null ||
    zone.groundContactMs != null ||
    zone.verticalRatioPct != null ||
    zone.flightTimeMs != null ||
    zone.contactFlightRatio != null ||
    zone.groundContactBalanceLeftPct != null ||
    zone.groundContactBalanceRightPct != null ||
    zone.verticalOscillationMm != null;

String _metricValue(double? value) =>
    value == null ? '--' : formatDecimal(value);

String _balanceValue(rust.TechnicalZoneStatsDto zone) {
  final left = zone.groundContactBalanceLeftPct;
  final right = zone.groundContactBalanceRightPct;
  if (left == null && right == null) return '--';
  return '${left == null ? '--' : formatDecimal(left)} : '
      '${right == null ? '--' : formatDecimal(right)}';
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
  final String Function(rust.TechnicalZoneStatsDto zone) valueOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final rawValues = [
      for (final zone in zones) double.tryParse(valueOf(zone)),
    ];
    final validNumbers = rawValues.whereType<double>().toList();
    final maxValue = validNumbers.isEmpty
        ? null
        : validNumbers.reduce((a, b) => a > b ? a : b);
    final minValue = validNumbers.isEmpty
        ? null
        : validNumbers.reduce((a, b) => a < b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (unit.isNotEmpty)
              TonePill(label: unit, color: tones.textSecondary, compact: true),
          ],
        ),
        const SizedBox(height: 6),
        for (final (index, zone) in zones.indexed)
          Builder(
            builder: (context) {
              final text = valueOf(zone);
              final number = rawValues[index];
              final zoneColor = AppPalette.zone(context, index);
              final ratio =
                  number != null && maxValue != null && minValue != null
                  ? (maxValue - minValue).abs() < 1e-6
                        ? 0.72
                        : (0.28 +
                                  0.72 *
                                      ((number - minValue) /
                                          (maxValue - minValue)))
                              .clamp(0.0, 1.0)
                  : null;
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: tones.hairline)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ZoneBadge(
                            label: switch (zone.key) {
                              'easy' => 'E',
                              'marathon' => 'M',
                              'threshold' => 'T',
                              'anaerobic' => 'A',
                              'interval' => 'I',
                              _ => 'R',
                            },
                            color: zoneColor,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              paceZoneLabel(l10n, zone.key),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: text == '--' ? tones.textMuted : null,
                              ),
                            ),
                          ),
                          Text(
                            text,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: text == '--' ? tones.textMuted : zoneColor,
                            ),
                          ),
                        ],
                      ),
                      if (ratio != null) ...[
                        const SizedBox(height: 5),
                        AnimatedProgressBar(
                          value: ratio,
                          color: zoneColor,
                          minHeight: 4,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
