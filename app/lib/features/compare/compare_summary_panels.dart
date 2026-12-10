import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 窗口切换。数据不完整时在旁边用一行小字说明，不做胶囊。
class CompareWindowPicker extends StatelessWidget {
  const CompareWindowPicker({
    required this.selected,
    required this.incomplete,
    required this.onChanged,
    super.key,
  });

  final int selected;
  final bool incomplete;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final note = incomplete
        ? Text(
            l10n.dataIncomplete,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: tones.textMuted),
          )
        : null;
    final picker = SegmentedButton<int>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: 30, label: Text(l10n.window30)),
        ButtonSegment(value: 90, label: Text(l10n.window90)),
        ButtonSegment(value: 180, label: Text(l10n.window180)),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 480) {
          return Row(
            children: [
              SizedBox(width: 360, child: picker),
              const SizedBox(width: 16),
              Expanded(child: note ?? const SizedBox.shrink()),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            picker,
            if (note != null) ...[const SizedBox(height: 8), note],
          ],
        );
      },
    );
  }
}

/// 五个核心数字和上一期的变化，按运动语义着色展示。
class CompareStatStrip extends StatelessWidget {
  const CompareStatStrip({required this.summary, super.key});

  final rust.MetricSummaryDto? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final score = summary?.trainingLoadScore;
    final ratio = summary?.recoveryRatio;
    final data = summary;
    return Panel(
      tone: PanelTone.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 400;
              final tiles = [
                BentoTile(
                  label: l10n.metricPower,
                  value: summary?.currentPower == null
                      ? '--'
                      : formatDecimal(summary!.currentPower),
                  icon: Icons.bolt_rounded,
                  color: AppPalette.power(context),
                  figureStyle: theme.textTheme.titleLarge,
                  delta: DeltaOrDash(
                    delta: higherIsBetter(
                      l10n,
                      summary?.currentPower,
                      summary?.previousPower,
                    ),
                    badge: true,
                  ),
                ),
                BentoTile(
                  label: l10n.metricDistance,
                  value: formatKilometers(summary?.distanceMeters),
                  unit: 'km',
                  icon: Icons.route_rounded,
                  color: AppPalette.distance(context),
                  figureStyle: theme.textTheme.titleLarge,
                  delta: DeltaOrDash(
                    delta: moreIsBetter(
                      l10n,
                      data == null ? null : data.distanceMeters / 1000,
                      data == null ? null : data.previousDistanceMeters / 1000,
                      suffix: ' km',
                    ),
                    badge: true,
                  ),
                ),
                BentoTile(
                  label: l10n.metricPace,
                  value: formatPace(summary?.avgPaceSecPerKm),
                  unit: '/km',
                  icon: Icons.speed_rounded,
                  color: AppPalette.pace(context),
                  figureStyle: theme.textTheme.titleLarge,
                  delta: DeltaOrDash(
                    delta: lowerIsBetter(
                      l10n,
                      summary?.avgPaceSecPerKm,
                      summary?.previousAvgPaceSecPerKm,
                    ),
                    badge: true,
                  ),
                ),
              ];
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    tiles[0],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: tiles[1]),
                        const SizedBox(width: 8),
                        Expanded(child: tiles[2]),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[1]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[2]),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BentoTile(
                  label: '${l10n.metricLoad} · ${l10n.weeklyAverage}',
                  value: score == null ? '--' : '$score',
                  icon: Icons.local_fire_department_rounded,
                  color: AppPalette.load(context),
                  figureStyle: theme.textTheme.titleMedium,
                  delta: DeltaOrDash(
                    delta: neutralChange(
                      l10n,
                      score,
                      summary?.previousTrainingLoadScore,
                    ),
                    badge: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BentoTile(
                  label: l10n.metricRecovery,
                  value: formatPercent(_ratio(ratio)),
                  icon: Icons.favorite_outline_rounded,
                  color: AppPalette.recovery(context),
                  figureStyle: theme.textTheme.titleMedium,
                  delta: DeltaOrDash(
                    delta: percentPoints(
                      l10n,
                      _ratio(ratio),
                      _ratio(summary?.previousRecoveryRatio),
                    ),
                    badge: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 内核的恢复占比是 0–100。
  double? _ratio(num? percent) => percent == null ? null : percent / 100;
}

/// 本期和上期比，一句话一句话地说。可展开看全部。
class CompareInsightPanel extends StatelessWidget {
  const CompareInsightPanel({
    required this.sentences,
    required this.expanded,
    required this.onToggle,
    super.key,
  });

  final List<String> sentences;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          tones.accent.withValues(alpha: tones.isDark ? .12 : .07),
          tones.raised,
        ),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: tones.accent.withValues(alpha: .22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ToneIconBadge(
                icon: Icons.lightbulb_outline_rounded,
                color: tones.accentInk,
                size: 26,
                iconSize: 15,
                radius: 7,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.insightTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: tones.accentInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: AppMotion.resolve(context, AppMotion.base),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: Text(
              sentences.join(' '),
              maxLines: expanded ? null : 3,
              overflow: expanded ? null : TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tones.textPrimary, height: 1.55),
            ),
          ),
          if (sentences.length > 1)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onToggle,
                child: Text(expanded ? l10n.collapse : l10n.expand),
              ),
            ),
        ],
      ),
    );
  }
}
