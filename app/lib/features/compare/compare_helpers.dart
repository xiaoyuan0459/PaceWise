import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

List<String> powerLevelLabels(AppLocalizations l10n) => [
  l10n.powerLevelBeginner,
  l10n.powerLevelBasic,
  l10n.powerLevelAdvanced,
  l10n.powerLevelStrong,
  l10n.powerLevelElite,
];

int powerLevelIndex(double? power) {
  if (power == null) return -1;
  if (power < 30) return 0;
  if (power < 40) return 1;
  if (power < 50) return 2;
  if (power < 60) return 3;
  return 4;
}

String confidenceLabel(AppLocalizations l10n, String confidence) {
  return switch (confidence) {
    'high' => l10n.confidenceHigh,
    'medium' => l10n.confidenceMedium,
    _ => l10n.confidenceLow,
  };
}

Color confidenceColor(BuildContext context, String confidence) {
  final tones = AppTones.of(context);
  return switch (confidence) {
    'high' => tones.positive,
    'medium' => tones.warning,
    _ => tones.negative,
  };
}

String predictionDistanceLabel(AppLocalizations l10n, double distanceMeters) {
  if (distanceMeters > 40_000) return l10n.racePredictionMarathon;
  if (distanceMeters > 20_000) return l10n.racePredictionHalf;
  if (distanceMeters > 9_000) return l10n.racePrediction10K;
  return l10n.racePrediction5K;
}

String predictionSourceLabel(AppLocalizations l10n, String source) {
  return switch (source) {
    'race' => l10n.racePredictionSourceRace,
    'recent' => l10n.racePredictionSourceRecent,
    'power' => l10n.racePredictionSourcePower,
    _ => l10n.racePredictionSourceModel,
  };
}

/// 本期对上期的图例。
class ComparePeriodLegend extends StatelessWidget {
  const ComparePeriodLegend({required this.color, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        LegendDot(color: color, label: l10n.thisPeriod),
        LegendDot(
          color: AppTones.of(context).textSecondary,
          label: l10n.previousPeriod,
          dashed: true,
        ),
      ],
    );
  }
}

class ComparePanelFooter extends StatelessWidget {
  const ComparePanelFooter(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: tones.textMuted),
    );
  }
}
