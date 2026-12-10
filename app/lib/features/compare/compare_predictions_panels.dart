import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/features/compare/compare_helpers.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 成绩预测：依据、成绩跑力趋势和四个距离的推算成绩。
class CompareRacePredictionsPanel extends StatelessWidget {
  const CompareRacePredictionsPanel({
    required this.performance,
    required this.currentPower,
    required this.trend,
    super.key,
  });

  final rust.PerformanceSummaryDto? performance;
  final double? currentPower;
  final List<rust.TrendPointDto> trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final predictions = performance?.predictions ?? const [];
    final performancePower = performance?.power;
    final predictionPower = performance?.predictionPower;
    final confidence = performance?.confidence;
    final efforts = performance?.efforts ?? const <rust.PerformanceEffortDto>[];
    final hasEvidence =
        efforts.isNotEmpty ||
        performancePower != null ||
        predictionPower != null;
    final basisEfforts = _basisEfforts(efforts);
    return Panel(
      header: PanelHeader(
        title: l10n.racePredictions,
        icon: Icons.emoji_events_outlined,
        iconColor: AppPalette.medal(context),
        info: (title: l10n.racePredictions, body: l10n.racePredictionModelInfo),
        trailing: predictionPower != null
            ? TonePill(
                label: l10n.predictionPowerBasis(
                  formatDecimal(predictionPower),
                ),
                color: tones.accentInk,
                compact: true,
              )
            : confidence != null && hasEvidence
            ? TonePill(
                label:
                    '${l10n.predictionConfidenceColumn} ${confidenceLabel(l10n, confidence)}',
                color: confidenceColor(context, confidence),
                compact: true,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (currentPower != null)
                Expanded(
                  child: BentoTile(
                    label: l10n.racePowerHr,
                    value: formatDecimal(currentPower),
                    color: AppPalette.power(context),
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
              if (currentPower != null && performancePower != null)
                const SizedBox(width: 8),
              if (performancePower != null)
                Expanded(
                  child: BentoTile(
                    label: l10n.racePowerResult,
                    value: formatDecimal(performancePower),
                    color: AppPalette.cadence(context),
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
            ],
          ),
          if (hasEvidence) ...[
            const SizedBox(height: 16),
            Text(
              l10n.predictionBasisTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            if (basisEfforts.isEmpty)
              Text(
                l10n.racePredictionNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tones.textSecondary,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final effort in basisEfforts)
                    _Tag(
                      '${_effortDistanceLabel(l10n, effort.distanceMeters)} '
                      '${formatDuration(effort.durationSeconds)}',
                    ),
                ],
              ),
          ],
          if (trend.length > 1) ...[
            const SizedBox(height: 16),
            Text(
              l10n.performancePowerTrend,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            TrendLineChart(
              points: [
                for (final point in trend)
                  ChartPoint(
                    date: DateTime.parse(point.date),
                    value: point.value,
                  ),
              ],
              smooth: true,
              height: chartHeight(context, compact: 132, wide: 168),
              color: AppPalette.cadence(context),
              valueFormatter: formatDecimal,
            ),
          ],
          const SizedBox(height: 16),
          if (predictions.isEmpty)
            Text(
              l10n.racePredictionEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else
            RowList(
              children: [
                const SizedBox(height: 12),
                const _PredictionHeader(),
                for (final prediction in predictions)
                  ComparePredictionRow(prediction: prediction),
              ],
            ),
        ],
      ),
    );
  }

  List<rust.PerformanceEffortDto> _basisEfforts(
    List<rust.PerformanceEffortDto> efforts,
  ) {
    final sorted = [...efforts]
      ..sort(
        (left, right) => left.distanceMeters.compareTo(right.distanceMeters),
      );
    final selected = <rust.PerformanceEffortDto>[];
    for (final target in const [5_000.0, 10_000.0, 21_097.5, 42_195.0]) {
      for (final effort in sorted) {
        if ((effort.distanceMeters - target).abs() <= target * 0.01 &&
            !selected.contains(effort)) {
          selected.add(effort);
        }
      }
    }
    for (final effort in sorted) {
      if (selected.length >= 4) break;
      if (!selected.contains(effort)) selected.add(effort);
    }
    selected.sort(
      (left, right) => left.distanceMeters.compareTo(right.distanceMeters),
    );
    return selected;
  }

  String _effortDistanceLabel(AppLocalizations l10n, double distanceMeters) {
    if ((distanceMeters - 3_000.0).abs() < 1) return '3K';
    if ((distanceMeters - 15_000.0).abs() < 1) return '15K';
    return predictionDistanceLabel(l10n, distanceMeters);
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tones.raised,
        borderRadius: BorderRadius.circular(AppRadius.tag),
        border: Border.all(color: tones.hairline),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(color: tones.textPrimary),
      ),
    );
  }
}

class _PredictionHeader extends StatelessWidget {
  const _PredictionHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 72, child: _Head(l10n.predictionDistanceColumn)),
          Expanded(child: _Head(l10n.predictionTimeColumn)),
          SizedBox(
            width: 80,
            child: _Head(l10n.predictionPaceColumn, align: TextAlign.end),
          ),
          SizedBox(
            width: 54,
            child: _Head(l10n.predictionConfidenceColumn, align: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text, {this.align = TextAlign.start});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppTones.of(context).textMuted),
    );
  }
}

class ComparePredictionRow extends StatelessWidget {
  const ComparePredictionRow({required this.prediction, super.key});

  final rust.RacePredictionDto prediction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final distColor = _distanceColor(context, prediction.distanceMeters);
    final tabular = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusDot(distColor, size: 7),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        predictionDistanceLabel(
                          l10n,
                          prediction.distanceMeters,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 13),
                  child: Text(
                    predictionSourceLabel(l10n, prediction.source),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatDuration(prediction.timeSeconds), style: tabular),
                Text(
                  l10n.predictionRange(
                    '${formatDuration(prediction.lowSeconds)}–${formatDuration(prediction.highSeconds)}',
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${formatPace(prediction.paceSecPerKm)}/km',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: distColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TonePill(
                label: confidenceLabel(l10n, prediction.confidence),
                color: confidenceColor(context, prediction.confidence),
                compact: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _distanceColor(BuildContext context, double meters) {
    if (meters > 40_000) return AppPalette.load(context);
    if (meters > 20_000) return AppPalette.distance(context);
    if (meters > 9_000) return AppPalette.pace(context);
    return AppPalette.power(context);
  }
}

class CalibratedNote extends StatelessWidget {
  const CalibratedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.straighten, size: 14, color: tones.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.calibratedUnits,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          ),
        ),
      ],
    );
  }
}
