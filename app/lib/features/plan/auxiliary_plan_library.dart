import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/plan/auxiliary_plans.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AuxiliaryPlanLibrary extends StatelessWidget {
  const AuxiliaryPlanLibrary({required this.onUseWarmup, super.key});

  final ValueChanged<PlanDraftDocument> onUseWarmup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.auxiliaryPlansTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final kind in AuxiliaryPlanKind.values) ...[
          if (kind != AuxiliaryPlanKind.warmup) const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final isWarmup = kind == AuxiliaryPlanKind.warmup;
              final color = isWarmup ? tones.warning : AppPalette.pace(context);
              final icon = isWarmup
                  ? Icons.wb_sunny_outlined
                  : Icons.fitness_center_rounded;
              return Panel(
                onTap: () => _open(context, kind),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ToneIconBadge(
                          icon: icon,
                          color: color,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auxiliaryPlanTitle(l10n, kind),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                auxiliaryPlanDescription(l10n, kind),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tones.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TonePill(
                        label: isWarmup
                            ? l10n.auxiliaryWarmupPreview
                            : l10n.auxiliaryStrengthPreview,
                        color: color,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Future<void> _open(BuildContext context, AuxiliaryPlanKind kind) async {
    final use = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AuxiliaryPlanSheet(kind: kind),
    );
    if (use != true || !context.mounted) return;
    final l10n = AppLocalizations.of(context);
    onUseWarmup(buildAuxiliaryWarmup(l10n));
  }
}

class AuxiliaryPlanSheet extends StatelessWidget {
  const AuxiliaryPlanSheet({required this.kind, super.key});

  final AuxiliaryPlanKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final warmup = buildAuxiliaryWarmup(l10n);
    final workout = warmup.workouts.values.single;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    auxiliaryPlanTitle(l10n, kind),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(
                  auxiliaryPlanDescription(l10n, kind),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                if (kind == AuxiliaryPlanKind.warmup)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (
                          var index = 0;
                          index < workout.steps.length;
                          index++
                        )
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(switch (workout.steps[index]) {
                              PlanStepDraft(:final note) => note ?? '',
                              _ => '',
                            }),
                            trailing: Text(
                              formatDuration(workout.steps[index].seconds),
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in [
                          l10n.auxiliaryStrengthSquats,
                          l10n.auxiliaryStrengthCalfRaises,
                          l10n.auxiliaryStrengthSingleLegDeadlift,
                          l10n.auxiliaryStrengthGluteBridge,
                          l10n.auxiliaryStrengthPlank,
                          l10n.auxiliaryStrengthSidePlank,
                        ])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.auxiliaryStrengthReferenceOnly,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tones.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: kind == AuxiliaryPlanKind.warmup
                    ? FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text(l10n.auxiliaryUseWarmup),
                      )
                    : TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(l10n.close),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
