import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_prompts.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AiModelAndEndpointCard extends StatelessWidget {
  const AiModelAndEndpointCard({
    required this.baseUrl,
    required this.model,
    required this.lookback,
    required this.disabled,
    required this.onLookbackChanged,
    super.key,
  });

  final TextEditingController baseUrl;
  final TextEditingController model;
  final int lookback;
  final bool disabled;
  final ValueChanged<int> onLookbackChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      child: Column(
        children: [
          TextField(
            controller: baseUrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.aiBaseUrl,
              hintText: l10n.aiBaseUrlHint,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: model,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.aiModel,
              hintText: l10n.aiModelHint,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: lookback,
            decoration: InputDecoration(labelText: l10n.aiLookback),
            items: [
              for (final days in const [14, 28, 56, 90])
                DropdownMenuItem(
                  value: days,
                  child: Text('$days ${l10n.aiDays}'),
                ),
            ],
            onChanged: disabled
                ? null
                : (value) {
                    if (value != null) onLookbackChanged(value);
                  },
          ),
        ],
      ),
    );
  }
}

class AiScopesCard extends StatelessWidget {
  const AiScopesCard({
    required this.scopes,
    required this.disabled,
    required this.onToggle,
    super.key,
  });

  final Set<AiScope> scopes;
  final bool disabled;
  final void Function(AiScope scope, bool enabled) onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.aiDataScopes,
        subtitle: l10n.aiDataScopesHint,
      ),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var index = 0; index < AiScope.values.length; index++) ...[
            if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(aiScopeLabel(l10n, AiScope.values[index])),
              value: scopes.contains(AiScope.values[index]),
              onChanged: disabled
                  ? null
                  : (value) => onToggle(AiScope.values[index], value),
            ),
          ],
        ],
      ),
    );
  }
}

class AiPersonalPromptsCard extends StatelessWidget {
  const AiPersonalPromptsCard({
    required this.goal,
    required this.custom,
    required this.expert,
    super.key,
  });

  final TextEditingController goal;
  final TextEditingController custom;
  final AiExpert expert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      child: Column(
        children: [
          TextField(
            controller: goal,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: l10n.aiGoal,
              hintText: l10n.aiGoalHint,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: custom,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: '${l10n.aiCustom} · ${aiExpertLabel(l10n, expert)}',
              hintText: l10n.aiCustomHint,
            ),
          ),
        ],
      ),
    );
  }
}

class AiAutomationCard extends StatelessWidget {
  const AiAutomationCard({
    required this.autoAnalyzeWorkouts,
    required this.weeklySummaryEnabled,
    required this.disabled,
    required this.onAutoAnalyzeChanged,
    required this.onWeeklySummaryChanged,
    super.key,
  });

  final bool autoAnalyzeWorkouts;
  final bool weeklySummaryEnabled;
  final bool disabled;
  final ValueChanged<bool> onAutoAnalyzeChanged;
  final ValueChanged<bool> onWeeklySummaryChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Text(l10n.aiAutoWorkoutReview),
            subtitle: Text(l10n.aiAutoWorkoutReviewHint),
            value: autoAnalyzeWorkouts,
            onChanged: disabled ? null : onAutoAnalyzeChanged,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: Text(l10n.aiWeeklySummary),
            subtitle: Text(l10n.aiWeeklySummaryHint),
            value: weeklySummaryEnabled,
            onChanged: disabled ? null : onWeeklySummaryChanged,
          ),
        ],
      ),
    );
  }
}

class AiPromptTemplatesCard extends StatelessWidget {
  const AiPromptTemplatesCard({
    required this.workoutReviewPrompt,
    required this.weeklySummaryPrompt,
    required this.disabled,
    super.key,
  });

  final TextEditingController workoutReviewPrompt;
  final TextEditingController weeklySummaryPrompt;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: workoutReviewPrompt,
            minLines: 6,
            maxLines: 12,
            decoration: InputDecoration(labelText: l10n.aiWorkoutReviewPrompt),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: disabled
                  ? null
                  : () => workoutReviewPrompt.text = defaultWorkoutReviewPrompt,
              child: Text(l10n.aiResetDefault),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: weeklySummaryPrompt,
            minLines: 6,
            maxLines: 12,
            decoration: InputDecoration(labelText: l10n.aiWeeklySummaryPrompt),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: disabled
                  ? null
                  : () => weeklySummaryPrompt.text = defaultWeeklySummaryPrompt,
              child: Text(l10n.aiResetDefault),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.aiDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(color: tones.textMuted),
          ),
        ],
      ),
    );
  }
}

String aiExpertLabel(AppLocalizations l10n, AiExpert expert) =>
    switch (expert) {
      AiExpert.coach => l10n.expertCoach,
      AiExpert.planner => l10n.expertPlanner,
      AiExpert.analyst => l10n.expertAnalyst,
      AiExpert.race => l10n.expertRace,
    };

String aiScopeLabel(AppLocalizations l10n, AiScope scope) => switch (scope) {
  AiScope.workouts => l10n.aiScopeWorkouts,
  AiScope.heartRate => l10n.aiScopeHeartRate,
  AiScope.load => l10n.aiScopeLoad,
  AiScope.recovery => l10n.aiScopeRecovery,
  AiScope.performance => l10n.aiScopePerformance,
  AiScope.plan => l10n.aiScopePlan,
  AiScope.races => l10n.aiScopeRaces,
  AiScope.goal => l10n.aiScopeGoal,
};
