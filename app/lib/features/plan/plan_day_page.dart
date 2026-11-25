import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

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
        appBar: AppBar(),
        body: Center(child: Text(AppLocalizations.of(context).planLoadFailed)),
      ),
      _ => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${material.formatMediumDate(date)} · ${planWeekdayShort(l10n, date)}',
        ),
        actions: [
          if (_hadWorkout)
            IconButton(
              tooltip: l10n.planDeleteWorkout,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          TextButton(onPressed: _save, child: Text(l10n.planSave)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.format_list_numbered,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.planSteps,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (draft.timedOnly)
                  Text(
                    formatDuration(draft.totalSeconds),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (draft.steps.isEmpty)
              Text(
                error ? l10n.planStepsRequired : l10n.planNoSteps,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: error ? scheme.error : scheme.onSurfaceVariant,
                ),
              ),
            for (var index = 0; index < draft.steps.length; index++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: switch (draft.steps[index]) {
                  final PlanStepDraft step => _StepEditor(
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
                  final PlanRepeatDraft repeat => _RepeatEditor(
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
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RepeatEditor extends StatelessWidget {
  const _RepeatEditor({
    super.key,
    required this.repeat,
    required this.isSwim,
    required this.onRemove,
    required this.onChanged,
  });

  final PlanRepeatDraft repeat;
  final bool isSwim;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.repeat, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(l10n.planRepeat, style: theme.textTheme.titleSmall),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.planRepeatTimes,
                onPressed: repeat.times <= 1
                    ? null
                    : () {
                        repeat.times -= 1;
                        onChanged();
                      },
                icon: const Icon(Icons.remove_circle_outline, size: 20),
              ),
              Text(
                '×${repeat.times}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.planRepeatTimes,
                onPressed: repeat.times >= 50
                    ? null
                    : () {
                        repeat.times += 1;
                        onChanged();
                      },
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.planStepRemove,
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          for (var index = 0; index < repeat.steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _StepEditor(
                key: ObjectKey(repeat.steps[index]),
                step: repeat.steps[index],
                isSwim: isSwim,
                title: l10n.planStepLabel(index + 1),
                onRemove: () {
                  repeat.steps.removeAt(index);
                  onChanged();
                },
                onChanged: onChanged,
              ),
            ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              repeat.steps.add(
                PlanStepDraft(
                  intensity: PlanIntensity.active,
                  unit: PlanLengthUnit.minutes,
                  amount: 1,
                ),
              );
              onChanged();
            },
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.planAddStep),
          ),
        ],
      ),
    );
  }
}

class _StepEditor extends StatefulWidget {
  const _StepEditor({
    super.key,
    required this.step,
    required this.isSwim,
    required this.title,
    required this.onRemove,
    required this.onChanged,
  });

  final PlanStepDraft step;
  final bool isSwim;
  final String title;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  State<_StepEditor> createState() => _StepEditorState();
}

class _StepEditorState extends State<_StepEditor> {
  late final TextEditingController _amount;
  late final TextEditingController _low;
  late final TextEditingController _high;

  PlanStepDraft get _step => widget.step;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: '${_step.amount}');
    _low = TextEditingController(text: _targetText(_step.targetLow));
    _high = TextEditingController(text: _targetText(_step.targetHigh));
  }

  @override
  void dispose() {
    _amount.dispose();
    _low.dispose();
    _high.dispose();
    super.dispose();
  }

  String _targetText(int value) {
    if (_step.target == PlanTargetKind.pace) return formatPace(value);
    return value <= 0 ? '' : '$value';
  }

  void _applyTarget(PlanTargetKind kind) {
    setState(() {
      _step.target = kind;
      switch (kind) {
        case PlanTargetKind.open:
          _step.targetLow = 0;
          _step.targetHigh = 0;
        case PlanTargetKind.heartRate:
          _step.targetLow = 130;
          _step.targetHigh = 150;
        case PlanTargetKind.pace:
          _step.targetLow = 330;
          _step.targetHigh = 360;
        case PlanTargetKind.power:
          _step.targetLow = 200;
          _step.targetHigh = 220;
      }
      _low.text = _targetText(_step.targetLow);
      _high.text = _targetText(_step.targetHigh);
    });
    widget.onChanged();
  }

  void _applyTargetValues() {
    if (_step.target == PlanTargetKind.pace) {
      final fast = parsePace(_low.text);
      final slow = parsePace(_high.text);
      if (fast != null && slow != null) {
        _step.targetLow = fast < slow ? fast : slow;
        _step.targetHigh = fast < slow ? slow : fast;
      }
    } else {
      _step.targetLow = int.tryParse(_low.text.trim()) ?? 0;
      _step.targetHigh = int.tryParse(_high.text.trim()) ?? 0;
    }
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final targetKinds = widget.isSwim
        ? const [
            PlanTargetKind.open,
            PlanTargetKind.heartRate,
            PlanTargetKind.power,
          ]
        : PlanTargetKind.values;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .35),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title, style: theme.textTheme.titleSmall),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.planStepRemove,
                onPressed: widget.onRemove,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          DropdownButtonFormField<PlanIntensity>(
            initialValue: _step.intensity,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.planStepKind),
            items: [
              for (final item in PlanIntensity.values)
                DropdownMenuItem(
                  value: item,
                  child: Text(_intensityLabel(l10n, item)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              _step.intensity = value;
              widget.onChanged();
            },
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(labelText: l10n.planDuration),
                  validator: (value) {
                    final amount = int.tryParse((value ?? '').trim());
                    return amount == null || amount <= 0
                        ? l10n.planInvalidNumber
                        : null;
                  },
                  onChanged: (value) {
                    _step.amount = int.tryParse(value.trim()) ?? 0;
                    widget.onChanged();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<PlanLengthUnit>(
                  initialValue: _step.unit,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.planUnitLabel),
                  items: [
                    for (final unit in PlanLengthUnit.values)
                      DropdownMenuItem(
                        value: unit,
                        child: Text(_unitLabel(l10n, unit)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    _step.unit = value;
                    widget.onChanged();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<PlanTargetKind>(
            initialValue: targetKinds.contains(_step.target)
                ? _step.target
                : PlanTargetKind.open,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.planTarget),
            items: [
              for (final kind in targetKinds)
                DropdownMenuItem(
                  value: kind,
                  child: Text(_targetLabel(l10n, kind)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              _applyTarget(value);
            },
          ),
          if (_step.target != PlanTargetKind.open) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _low,
                    keyboardType: _step.target == PlanTargetKind.pace
                        ? TextInputType.datetime
                        : TextInputType.number,
                    inputFormatters: _step.target == PlanTargetKind.pace
                        ? null
                        : [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: _lowLabel(l10n, _step.target),
                    ),
                    validator: _step.target == PlanTargetKind.pace
                        ? (value) => parsePace(value ?? '') == null
                              ? l10n.planInvalidPace
                              : null
                        : (value) =>
                              (int.tryParse((value ?? '').trim()) ?? 0) <= 0
                              ? l10n.planInvalidNumber
                              : null,
                    onChanged: (_) => _applyTargetValues(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _high,
                    keyboardType: _step.target == PlanTargetKind.pace
                        ? TextInputType.datetime
                        : TextInputType.number,
                    inputFormatters: _step.target == PlanTargetKind.pace
                        ? null
                        : [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: _highLabel(l10n, _step.target),
                    ),
                    validator: _step.target == PlanTargetKind.pace
                        ? (value) => parsePace(value ?? '') == null
                              ? l10n.planInvalidPace
                              : null
                        : (value) =>
                              (int.tryParse((value ?? '').trim()) ?? 0) <= 0
                              ? l10n.planInvalidNumber
                              : null,
                    onChanged: (_) => _applyTargetValues(),
                  ),
                ),
              ],
            ),
          ],
        ],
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

String _intensityLabel(AppLocalizations l10n, PlanIntensity intensity) =>
    switch (intensity) {
      PlanIntensity.warmup => l10n.planKindWarmup,
      PlanIntensity.active => l10n.planKindActive,
      PlanIntensity.interval => l10n.planKindInterval,
      PlanIntensity.recovery => l10n.planKindRecovery,
      PlanIntensity.rest => l10n.planKindRest,
      PlanIntensity.cooldown => l10n.planKindCooldown,
    };

String _unitLabel(AppLocalizations l10n, PlanLengthUnit unit) => switch (unit) {
  PlanLengthUnit.seconds => l10n.planUnitSeconds,
  PlanLengthUnit.minutes => l10n.planUnitMinutes,
  PlanLengthUnit.hours => l10n.planUnitHours,
  PlanLengthUnit.meters => l10n.planUnitMeters,
  PlanLengthUnit.kilometers => l10n.planUnitKilometers,
};

String _targetLabel(AppLocalizations l10n, PlanTargetKind kind) =>
    switch (kind) {
      PlanTargetKind.open => l10n.planTargetOpen,
      PlanTargetKind.heartRate => l10n.planTargetHeartRate,
      PlanTargetKind.pace => l10n.planTargetPace,
      PlanTargetKind.power => l10n.planTargetPower,
    };

String _lowLabel(AppLocalizations l10n, PlanTargetKind kind) => switch (kind) {
  PlanTargetKind.heartRate => l10n.planHrLow,
  PlanTargetKind.pace => l10n.planPaceFast,
  PlanTargetKind.power => l10n.planPowerLow,
  PlanTargetKind.open => l10n.planTargetOpen,
};

String _highLabel(AppLocalizations l10n, PlanTargetKind kind) => switch (kind) {
  PlanTargetKind.heartRate => l10n.planHrHigh,
  PlanTargetKind.pace => l10n.planPaceSlow,
  PlanTargetKind.power => l10n.planPowerHigh,
  PlanTargetKind.open => l10n.planTargetOpen,
};
