import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 五维跑力分析面板：雷达图、跑者画像定位与五色维度条。
class CompareAbilityRadarPanel extends StatelessWidget {
  const CompareAbilityRadarPanel({
    required this.profile,
    this.headlinePower,
    super.key,
  });

  final rust.RunningAbilityProfileDto? profile;
  final double? headlinePower;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final data = profile;
    final dimensions = data?.dimensions ?? const <rust.AbilityDimensionDto>[];
    final hasAny = dimensions.any((d) => d.score != null);
    final profileLabel = _profileLabel(
      l10n,
      data?.profileType ?? 'insufficient',
    );
    final centerPower = data?.baselinePower ?? headlinePower;
    final focusKey = data?.limitingDimension;

    final axes = <AbilityAxis>[
      for (final d in dimensions)
        AbilityAxis(
          label: _dimensionLabel(l10n, d.key),
          color: AppPalette.abilityDimension(context, d.key),
          normalized: d.normalized,
          score: d.score,
        ),
    ];

    return Panel(
      header: PanelHeader(
        title: l10n.abilityRadarTitle,
        subtitle: l10n.abilityRadarSubtitle,
        icon: Icons.radar_rounded,
        iconColor: tones.accentInk,
        trailing: TonePill(
          label: profileLabel,
          color: hasAny ? tones.accentInk : tones.textMuted,
          compact: true,
        ),
      ),
      child: !hasAny
          ? Text(
              l10n.metricNoData,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = constraints.maxWidth >= 560;
                    final radar = Center(
                      child: AbilityRadarChart(
                        axes: axes,
                        size: sideBySide ? 188 : 172,
                        centerValue: centerPower == null
                            ? null
                            : formatDecimal(centerPower),
                      ),
                    );
                    final bars = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final d in dimensions) ...[
                          _DimensionBar(
                            label: _dimensionLabel(l10n, d.key),
                            score: d.score,
                            color: AppPalette.abilityDimension(context, d.key),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    );
                    if (sideBySide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          radar,
                          const SizedBox(width: 20),
                          Expanded(child: bars),
                        ],
                      );
                    }
                    return Column(
                      children: [radar, const SizedBox(height: 14), bars],
                    );
                  },
                ),
                if (focusKey != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.softSurface(
                        context,
                        AppPalette.abilityDimension(context, focusKey),
                        alpha: .10,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(
                        color: AppPalette.abilityDimension(
                          context,
                          focusKey,
                        ).withValues(alpha: .28),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates_outlined,
                          size: 16,
                          color: AppPalette.abilityDimension(context, focusKey),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.abilityFocusHint(
                              _dimensionLabel(l10n, focusKey),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tones.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _DimensionBar extends StatelessWidget {
  const _DimensionBar({
    required this.label,
    required this.score,
    required this.color,
  });

  final String label;
  final double? score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final val = score;
    return Row(
      children: [
        StatusDot(color, size: 7),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: val == null ? tones.textMuted : tones.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedProgressBar(
            value: val == null ? 0 : (val / 100).clamp(0.0, 1.0),
            color: color,
            minHeight: 7,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 34,
          child: Text(
            val == null ? '--' : '${val.round()}',
            textAlign: TextAlign.end,
            style: theme.textTheme.labelLarge?.copyWith(
              color: val == null ? tones.textMuted : color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

String _dimensionLabel(AppLocalizations l10n, String key) => switch (key) {
  'endurance' => l10n.abilityDimEndurance,
  'speed' => l10n.abilityDimSpeed,
  'threshold' => l10n.abilityDimThreshold,
  'stability' => l10n.abilityDimStability,
  _ => l10n.abilityDimEconomy,
};

String _profileLabel(AppLocalizations l10n, String type) => switch (type) {
  'balanced' => l10n.abilityProfileBalanced,
  'aerobic' => l10n.abilityProfileAerobic,
  'speed' => l10n.abilityProfileSpeed,
  'threshold' => l10n.abilityProfileThreshold,
  'steady' => l10n.abilityProfileSteady,
  'economical' => l10n.abilityProfileEconomical,
  _ => l10n.abilityProfileInsufficient,
};
