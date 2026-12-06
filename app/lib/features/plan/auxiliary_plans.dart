import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

enum AuxiliaryPlanKind { warmup, strength }

String auxiliaryPlanTitle(AppLocalizations l10n, AuxiliaryPlanKind kind) =>
    switch (kind) {
      AuxiliaryPlanKind.warmup => l10n.auxiliaryWarmupTitle,
      AuxiliaryPlanKind.strength => l10n.auxiliaryStrengthTitle,
    };

String auxiliaryPlanDescription(
  AppLocalizations l10n,
  AuxiliaryPlanKind kind,
) => switch (kind) {
  AuxiliaryPlanKind.warmup => l10n.auxiliaryWarmupDescription,
  AuxiliaryPlanKind.strength => l10n.auxiliaryStrengthDescription,
};

PlanDraftDocument buildAuxiliaryWarmup(
  AppLocalizations l10n, {
  DateTime? start,
}) {
  final from = dateOnly(start ?? DateTime.now()).add(const Duration(days: 1));
  final to = from.add(const Duration(days: planHorizonDays - 1));
  final workout = PlanWorkoutDraft(
    date: formatIsoDate(from),
    sport: PlanSport.running,
    variant: PlanVariant.outdoor,
    name: l10n.auxiliaryWarmupTitle,
    focus: l10n.auxiliaryWarmupFocus,
    description: l10n.auxiliaryWarmupDescription,
    steps: [
      PlanStepDraft(
        intensity: PlanIntensity.warmup,
        unit: PlanLengthUnit.minutes,
        amount: 5,
        note: l10n.auxiliaryWarmupEasyJog,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.warmup,
        unit: PlanLengthUnit.minutes,
        amount: 4,
        note: l10n.auxiliaryWarmupMobility,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.active,
        unit: PlanLengthUnit.minutes,
        amount: 3,
        note: l10n.auxiliaryWarmupDrills,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.active,
        unit: PlanLengthUnit.minutes,
        amount: 4,
        note: l10n.auxiliaryWarmupStrides,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.cooldown,
        unit: PlanLengthUnit.minutes,
        amount: 3,
        note: l10n.auxiliaryWarmupCooldown,
      ),
    ],
  );
  return PlanDraftDocument(
    from: formatIsoDate(from),
    to: formatIsoDate(to),
    workouts: {workout.date: workout},
  );
}
