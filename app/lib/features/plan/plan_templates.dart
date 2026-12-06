import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

enum PlanTemplateKind { single, short, half, full }

class PlanTemplateDefinition {
  const PlanTemplateDefinition({
    required this.kind,
    required this.weeks,
    required this.sessionsPerWeek,
  });

  final PlanTemplateKind kind;
  final int weeks;
  final int sessionsPerWeek;
}

const planTemplateDefinitions = [
  PlanTemplateDefinition(
    kind: PlanTemplateKind.single,
    weeks: 1,
    sessionsPerWeek: 1,
  ),
  PlanTemplateDefinition(
    kind: PlanTemplateKind.short,
    weeks: 4,
    sessionsPerWeek: 3,
  ),
  PlanTemplateDefinition(
    kind: PlanTemplateKind.half,
    weeks: 13,
    sessionsPerWeek: 4,
  ),
  PlanTemplateDefinition(
    kind: PlanTemplateKind.full,
    weeks: 15,
    sessionsPerWeek: 4,
  ),
];

String planTemplateTitle(AppLocalizations l10n, PlanTemplateKind kind) =>
    switch (kind) {
      PlanTemplateKind.single => l10n.planTemplateSingle,
      PlanTemplateKind.short => l10n.planTemplateShort,
      PlanTemplateKind.half => l10n.planTemplateHalf,
      PlanTemplateKind.full => l10n.planTemplateFull,
    };

String planTemplateDescription(AppLocalizations l10n, PlanTemplateKind kind) =>
    switch (kind) {
      PlanTemplateKind.single => l10n.planTemplateSingleDesc,
      PlanTemplateKind.short => l10n.planTemplateShortDesc,
      PlanTemplateKind.half => l10n.planTemplateHalfDesc,
      PlanTemplateKind.full => l10n.planTemplateFullDesc,
    };

String planTemplateTarget(AppLocalizations l10n, PlanTemplateKind kind) =>
    switch (kind) {
      PlanTemplateKind.single => l10n.planTemplateSingleTarget,
      PlanTemplateKind.short => l10n.planTemplateShortTarget,
      PlanTemplateKind.half => l10n.planTemplateHalfTarget,
      PlanTemplateKind.full => l10n.planTemplateFullTarget,
    };

String planTemplatePeriod(
  AppLocalizations l10n,
  PlanTemplateDefinition template,
) => template.kind == PlanTemplateKind.single
    ? l10n.planTemplateSingleTarget
    : '${template.weeks} ${l10n.planTemplateWeeks}';

/// 生成当前编辑器窗口内的模板副本。长周期模板保留完整预览，但受内核
/// 56 天上限和当前 28 天编辑器约束，先载入前 4 周。
PlanDraftDocument buildPlanTemplate(
  PlanTemplateKind kind,
  AppLocalizations l10n, {
  DateTime? start,
}) {
  final today = dateOnly(start ?? DateTime.now());
  final from = today.add(const Duration(days: 1));
  final to = from.add(const Duration(days: planHorizonDays - 1));
  final workouts = <String, PlanWorkoutDraft>{};

  if (kind == PlanTemplateKind.single) {
    final workout = _workout(
      date: from,
      name: l10n.planTemplateEasy,
      focus: l10n.planTemplateEasyFocus,
      description: l10n.planTemplateSingleDescLong,
      mainMinutes: 35,
    );
    workouts[workout.date] = workout;
  } else {
    for (var week = 0; week < 4; week++) {
      final weekStart = from.add(Duration(days: week * 7));
      final sessions =
          <
            ({
              int offset,
              String name,
              String focus,
              String description,
              int minutes,
            })
          >[
            (
              offset: 1,
              name: l10n.planTemplateEasy,
              focus: l10n.planTemplateEasyFocus,
              description: l10n.planTemplateEasyDesc,
              minutes: 30 + week * 5,
            ),
            (
              offset: 3,
              name: l10n.planTemplateTempo,
              focus: l10n.planTemplateTempoFocus,
              description: l10n.planTemplateTempoDesc,
              minutes: 20 + week * 5,
            ),
            (
              offset: 6,
              name: l10n.planTemplateLong,
              focus: l10n.planTemplateLongFocus,
              description: l10n.planTemplateLongDesc,
              minutes: 40 + week * 10,
            ),
          ];
      if (kind == PlanTemplateKind.half || kind == PlanTemplateKind.full) {
        sessions.add((
          offset: 5,
          name: l10n.planTemplateEasy,
          focus: l10n.planTemplateEasyFocus,
          description: l10n.planTemplateEasyDesc,
          minutes: 25 + week * 5,
        ));
      }
      for (final session in sessions) {
        final date = weekStart.add(Duration(days: session.offset));
        if (date.isAfter(to)) continue;
        final workout = _workout(
          date: date,
          name: session.name,
          focus: session.focus,
          description: session.description,
          mainMinutes: session.minutes,
        );
        workouts[workout.date] = workout;
      }
    }
  }

  return PlanDraftDocument(
    from: formatIsoDate(from),
    to: formatIsoDate(to),
    workouts: workouts,
  );
}

PlanWorkoutDraft _workout({
  required DateTime date,
  required String name,
  required String focus,
  required String description,
  required int mainMinutes,
}) {
  return PlanWorkoutDraft(
    date: formatIsoDate(date),
    sport: PlanSport.running,
    variant: PlanVariant.outdoor,
    name: name,
    focus: focus,
    description: description,
    steps: [
      PlanStepDraft(
        intensity: PlanIntensity.warmup,
        unit: PlanLengthUnit.minutes,
        amount: 10,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.active,
        unit: PlanLengthUnit.minutes,
        amount: mainMinutes,
      ),
      PlanStepDraft(
        intensity: PlanIntensity.cooldown,
        unit: PlanLengthUnit.minutes,
        amount: 5,
      ),
    ],
  );
}
