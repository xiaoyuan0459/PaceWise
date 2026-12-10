import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/plan/plan_step_editors.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 单天课表编辑：运动、名称、目的、要点和步骤。
///
/// 改动只在点「保存」时写回编辑器；校验在课表页统一做，避免每敲一个字都过内核。
class PlanDayPage extends ConsumerWidget {
  const PlanDayPage({super.key, required this.date});

  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(planEditorProvider);
    return switch (async) {
      AsyncData(:final value) => _PlanDayBody(
        date: date,
        existing: value.document.workoutOn(date),
      ),
      AsyncError() => Scaffold(
        body: Center(child: Text(AppLocalizations.of(context).planLoadFailed)),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _PlanDayBody extends ConsumerStatefulWidget {
  const _PlanDayBody({required this.date, required this.existing});

  final String date;
  final PlanWorkoutDraft? existing;

  @override
  ConsumerState<_PlanDayBody> createState() => _PlanDayPageState();
}

class _PlanDayPageState extends ConsumerState<_PlanDayBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _focus;
  late final TextEditingController _description;
  late PlanWorkoutDraft _draft;
  late bool _hadWorkout;
  bool _stepsError = false;

  @override
  void initState() {
    super.initState();
    _hadWorkout = widget.existing != null;
    _draft = (widget.existing ?? PlanWorkoutDraft.empty(widget.date)).copy();
    _normalizeVariant();
    _name = TextEditingController(text: _draft.name);
    _focus = TextEditingController(text: _draft.focus);
    _description = TextEditingController(text: _draft.description);
  }

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    _description.dispose();
    super.dispose();
  }

  void _normalizeVariant() {
    final variants = planVariantsFor(_draft.sport);
    if (variants.isEmpty) {
      _draft.variant = null;
    } else if (!variants.contains(_draft.variant)) {
      _draft.variant = variants.first;
    }
  }

  void _setSport(PlanSport sport) {
    setState(() {
      _draft.sport = sport;
      _normalizeVariant();
      if (sport.isSwim) {
        for (final node in _draft.steps) {
          for (final step in _stepsOf(node)) {
            if (step.target == PlanTargetKind.pace) {
              step.target = PlanTargetKind.open;
            }
          }
        }
      }
    });
  }

  Iterable<PlanStepDraft> _stepsOf(PlanStepNodeDraft node) sync* {
    if (node is PlanStepDraft) {
      yield node;
    } else if (node is PlanRepeatDraft) {
      yield* node.steps;
    }
  }

  bool _stepsValid() {
    if (_draft.steps.isEmpty) return false;
    for (final node in _draft.steps) {
      if (node is PlanRepeatDraft && node.steps.isEmpty) return false;
    }
    return true;
  }

  void _save() {
    final formOk = _formKey.currentState?.validate() ?? false;
    final stepsOk = _stepsValid();
    if (!formOk || !stepsOk) {
      setState(() => _stepsError = !stepsOk);
      if (!stepsOk) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).planStepsRequired),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    _draft.name = _name.text.trim();
    _draft.focus = _focus.text.trim();
    _draft.description = _description.text.trim();
    ref.read(planEditorProvider.notifier).setWorkout(_draft.copy());
    context.pop();
  }

  void _delete() {
    ref.read(planEditorProvider.notifier).removeWorkout(widget.date);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = DateTime.parse(widget.date);
    final material = MaterialLocalizations.of(context);
    return PageScaffold(
      title:
          '${material.formatMediumDate(date)} · ${planWeekdayShort(l10n, date)}',
      actions: [
        if (_hadWorkout)
          IconButton(
            tooltip: l10n.planDeleteWorkout,
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        TextButton(onPressed: _save, child: Text(l10n.planSave)),
      ],
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpace.pageOf(context),
            AppSpace.sectionOf(context),
            AppSpace.pageOf(context),
            32,
          ),
          children: [
            _SportCard(
              sport: _draft.sport,
              variant: _draft.variant,
              onSport: _setSport,
              onVariant: (variant) => setState(() => _draft.variant = variant),
            ),
            const SizedBox(height: 12),
            _DetailsCard(name: _name, focus: _focus, description: _description),
            const SizedBox(height: 12),
            _StepsCard(
              draft: _draft,
              error: _stepsError,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}

class _SportCard extends StatelessWidget {
  const _SportCard({
    required this.sport,
    required this.variant,
    required this.onSport,
    required this.onVariant,
  });

  final PlanSport sport;
  final PlanVariant? variant;
  final ValueChanged<PlanSport> onSport;
  final ValueChanged<PlanVariant> onVariant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final variants = planVariantsFor(sport);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.planSport, style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final item in PlanSport.values)
                ChoiceChip(
                  label: Text(_sportLabel(l10n, item)),
                  selected: sport == item,
                  onSelected: (_) => onSport(item),
                ),
            ],
          ),
          if (variants.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.planVariant, style: theme.textTheme.labelLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item in variants)
                  ChoiceChip(
                    label: Text(_variantLabel(l10n, item)),
                    selected: variant == item,
                    onSelected: (_) => onVariant(item),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.name,
    required this.focus,
    required this.description,
  });

  final TextEditingController name;
  final TextEditingController focus;
  final TextEditingController description;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        children: [
          TextFormField(
            controller: name,
            textInputAction: TextInputAction.next,
            maxLength: 60,
            decoration: InputDecoration(labelText: l10n.planName),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? l10n.planNameRequired : null,
          ),
          TextFormField(
            controller: focus,
            textInputAction: TextInputAction.next,
            maxLength: 20,
            decoration: InputDecoration(
              labelText: l10n.planFocus,
              hintText: l10n.planFocusHint,
            ),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? l10n.planFocusRequired : null,
          ),
          TextFormField(
            controller: description,
            minLines: 2,
            maxLines: 4,
            maxLength: 200,
            decoration: InputDecoration(labelText: l10n.planDescription),
            validator: (value) => (value ?? '').trim().isEmpty
                ? l10n.planDescriptionRequired
                : null,
          ),
        ],
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.draft,
    required this.error,
    required this.onChanged,
  });

  final PlanWorkoutDraft draft;
  final bool error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      child: AnimatedSize(
        duration: AppMotion.resolve(context, AppMotion.base),
        curve: AppMotion.curve,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.planSteps,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (draft.timedOnly)
                  TonePill(
                    label: formatDuration(draft.totalSeconds),
                    color: tones.accentInk,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (draft.steps.isEmpty)
              Text(
                error ? l10n.planStepsRequired : l10n.planNoSteps,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: error ? tones.negative : tones.textSecondary,
                ),
              ),
            for (var index = 0; index < draft.steps.length; index++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: switch (draft.steps[index]) {
                  final PlanStepDraft step => PlanStepEditor(
                    key: ObjectKey(step),
                    step: step,
                    isSwim: draft.sport.isSwim,
                    title: l10n.planStepLabel(index + 1),
                    onRemove: () {
                      draft.steps.removeAt(index);
                      onChanged();
                    },
                    onChanged: onChanged,
                  ),
                  final PlanRepeatDraft repeat => PlanRepeatEditor(
                    key: ObjectKey(repeat),
                    repeat: repeat,
                    isSwim: draft.sport.isSwim,
                    onRemove: () {
                      draft.steps.removeAt(index);
                      onChanged();
                    },
                    onChanged: onChanged,
                  ),
                },
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    draft.steps.add(
                      PlanStepDraft(
                        intensity: PlanIntensity.active,
                        unit: PlanLengthUnit.minutes,
                        amount: 10,
                      ),
                    );
                    onChanged();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.planAddStep),
                ),
                TextButton.icon(
                  onPressed: () {
                    draft.steps.add(
                      PlanRepeatDraft(
                        times: 3,
                        steps: [
                          PlanStepDraft(
                            intensity: PlanIntensity.interval,
                            unit: PlanLengthUnit.minutes,
                            amount: 1,
                          ),
                          PlanStepDraft(
                            intensity: PlanIntensity.recovery,
                            unit: PlanLengthUnit.minutes,
                            amount: 2,
                          ),
                        ],
                      ),
                    );
                    onChanged();
                  },
                  icon: const Icon(Icons.repeat, size: 18),
                  label: Text(l10n.planAddRepeat),
                ),
              ],
            ),
            if (draft.sport.isSwim)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.planSwimNoPace,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _sportLabel(AppLocalizations l10n, PlanSport sport) => switch (sport) {
  PlanSport.running => l10n.planSportRunning,
  PlanSport.cycling => l10n.planSportCycling,
  PlanSport.poolSwim => l10n.planSportPoolSwim,
  PlanSport.openWaterSwim => l10n.planSportOpenWater,
};

String _variantLabel(AppLocalizations l10n, PlanVariant variant) =>
    switch (variant) {
      PlanVariant.outdoor => l10n.planVariantOutdoor,
      PlanVariant.indoor => l10n.planVariantIndoor,
      PlanVariant.treadmill => l10n.planVariantTreadmill,
      PlanVariant.track => l10n.planVariantTrack,
      PlanVariant.trail => l10n.planVariantTrail,
      PlanVariant.mountain => l10n.planVariantMountain,
    };
