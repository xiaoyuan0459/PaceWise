import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

class PlanRepeatEditor extends StatelessWidget {
  const PlanRepeatEditor({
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
    final tones = AppTones.of(context);
    return Container(
      decoration: BoxDecoration(
        color: tones.sunken.withValues(alpha: tones.isDark ? .42 : .65),
        border: Border.all(color: tones.hairline),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: AnimatedSize(
        duration: AppMotion.resolve(context, AppMotion.base),
        curve: AppMotion.curve,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.repeat, size: 18, color: tones.accentInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.planRepeat,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
                    fontWeight: FontWeight.w700,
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
                child: PlanStepEditor(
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
      ),
    );
  }
}

class PlanStepEditor extends StatefulWidget {
  const PlanStepEditor({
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
  State<PlanStepEditor> createState() => _PlanStepEditorState();
}

class _PlanStepEditorState extends State<PlanStepEditor> {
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
    final tones = AppTones.of(context);
    final targetKinds = widget.isSwim
        ? const [
            PlanTargetKind.open,
            PlanTargetKind.heartRate,
            PlanTargetKind.power,
          ]
        : PlanTargetKind.values;
    return Container(
      decoration: BoxDecoration(
        color: tones.sunken,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: tones.hairline),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
