import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/plan/auxiliary_plan_library.dart';
import 'package:pacebridge/features/plan/plan_templates.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class PlanTemplateLibrary extends StatelessWidget {
  const PlanTemplateLibrary({
    required this.onSelected,
    required this.onUseWarmup,
    super.key,
  });

  final ValueChanged<PlanTemplateKind> onSelected;
  final ValueChanged<PlanDraftDocument> onUseWarmup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (
          var index = 0;
          index < planTemplateDefinitions.length;
          index++
        ) ...[
          if (index > 0) const SizedBox(height: AppSpace.section),
          StaggerIn(
            index: index,
            child: _TemplateCard(
              template: planTemplateDefinitions[index],
              onTap: () => onSelected(planTemplateDefinitions[index].kind),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.section),
        Text(
          l10n.planTemplateLoadNote,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppTones.of(context).textMuted),
        ),
        const SizedBox(height: AppSpace.section),
        AuxiliaryPlanLibrary(onUseWarmup: onUseWarmup),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onTap});

  final PlanTemplateDefinition template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final (icon, color) = switch (template.kind) {
      PlanTemplateKind.single => (
        Icons.directions_run_rounded,
        AppPalette.pace(context),
      ),
      PlanTemplateKind.short => (
        Icons.speed_rounded,
        AppPalette.distance(context),
      ),
      PlanTemplateKind.half => (
        Icons.timer_outlined,
        AppPalette.power(context),
      ),
      PlanTemplateKind.full => (Icons.emoji_events_outlined, tones.warning),
    };
    return Panel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ToneIconBadge(icon: icon, color: color, size: 38, iconSize: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      planTemplateTitle(l10n, template.kind),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      planTemplateDescription(l10n, template.kind),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: tones.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              TonePill(
                label:
                    '${l10n.planTemplatePeriod} · ${planTemplatePeriod(l10n, template)}',
                color: color,
                compact: true,
              ),
              TonePill(
                label: l10n.workoutsCount(template.sessionsPerWeek),
                color: tones.textSecondary,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<bool?> showPlanTemplateSheet(
  BuildContext context,
  PlanTemplateKind kind,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => PlanTemplateSheet(kind: kind),
  );
}

class PlanTemplateSheet extends StatelessWidget {
  const PlanTemplateSheet({required this.kind, super.key});

  final PlanTemplateKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final template = planTemplateDefinitions.firstWhere(
      (item) => item.kind == kind,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height:
            MediaQuery.sizeOf(context).height *
            (kind == PlanTemplateKind.single ? .61 : .9),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      planTemplateTitle(l10n, kind),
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
                    planTemplateDescription(l10n, kind),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tones.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MetaRow(
                          label: l10n.planTemplatePeriod,
                          value: planTemplatePeriod(l10n, template),
                        ),
                        if (kind != PlanTemplateKind.single) ...[
                          const SizedBox(height: 8),
                          _MetaRow(
                            label: l10n.planTemplateTarget,
                            value: planTemplateTarget(l10n, kind),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.planTemplateWeekStructure,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (var week = 1; week <= template.weeks; week++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.planTemplateWeek(week)),
                      subtitle: kind == PlanTemplateKind.single
                          ? Text(l10n.planTemplateEasy)
                          : Text(
                              [
                                l10n.planTemplateEasy,
                                l10n.planTemplateTempo,
                                l10n.planTemplateLong,
                              ].join(' · '),
                            ),
                    ),
                  if (template.weeks * 7 > planHorizonDays) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.planTemplateLoadNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textMuted,
                      ),
                    ),
                  ],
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
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(l10n.planTemplateUse),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tones.textMuted),
          ),
        ),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
