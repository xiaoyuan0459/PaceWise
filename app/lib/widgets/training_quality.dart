import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/training_quality.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/charts.dart' show ScoreRing;
import 'package:pacebridge/widgets/ui.dart';

/// 单次训练的质量分卡片。分数为空时只解释缺什么，不给假分数。
class WorkoutQualityPanel extends ConsumerWidget {
  const WorkoutQualityPanel({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(workoutQualityProvider(workoutId));
    final quality = async.asData?.value;
    final score = quality?.score;
    final tones = AppTones.of(context);
    final gradeColor = quality == null
        ? tones.textMuted
        : _gradeColor(context, quality.grade);
    return Panel(
      header: PanelHeader(
        title: l10n.qualityTitle,
        subtitle: quality?.plannedName,
        icon: Icons.verified_outlined,
        iconColor: tones.positive,
        info: (title: l10n.qualityTitle, body: l10n.qualityInfo),
        trailing: score == null
            ? null
            : TonePill(
                label: _gradeLabel(l10n, quality!.grade),
                color: gradeColor,
                compact: true,
              ),
      ),
      child: async.isLoading && !async.hasValue
          ? const SizedBox(height: 28, child: LinearProgressIndicator())
          : quality == null || score == null
          ? Text(
              l10n.qualityNoData,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tones.textSecondary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tones.raised,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(color: tones.hairline),
                  ),
                  child: Row(
                    children: [
                      ScoreRing(
                        score: score.toDouble(),
                        color: gradeColor,
                        size: 72,
                        caption: l10n.qualityScore,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                TonePill(
                                  label:
                                      '${l10n.qualityConfidence} · ${_confidenceLabel(l10n, quality.confidence)}',
                                  color: tones.info,
                                  compact: true,
                                ),
                                if (quality.completion != null)
                                  TonePill(
                                    label: l10n.qualityCompletionValue(
                                      formatPercent(quality.completion),
                                    ),
                                    color: gradeColor,
                                    compact: true,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _paceBasisLabel(l10n, quality.paceCvBasis),
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: tones.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final component in quality.components) ...[
                  _ComponentRow(component: component),
                  const SizedBox(height: 8),
                ],
                if (quality.suggestions.isNotEmpty) ...[
                  const Divider(height: 20),
                  for (final suggestion in quality.suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 5, right: 8),
                            child: Icon(Icons.checklist_rtl, size: 14),
                          ),
                          Expanded(
                            child: Text(
                              _suggestionLabel(l10n, suggestion),
                              style: Theme.of(context).textTheme.bodySmall,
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

class _ComponentRow extends StatelessWidget {
  const _ComponentRow({required this.component});

  final QualityComponentDraft component;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (component.key) {
      'completion' => l10n.qualityCompletion,
      'pacing' => l10n.qualityPacing,
      'heart_rate' => l10n.qualityHeartRate,
      'load_recovery' => l10n.qualityLoadRecovery,
      'feedback' => l10n.qualityFeedback,
      _ => component.key,
    };
    return Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AnimatedProgressBar(
            value: component.score / 100,
            minHeight: 7,
            color: _scoreColor(context, component.score),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 32,
          child: Text(
            '${component.score}',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: _scoreColor(context, component.score),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// 课表页顶部的周期复盘。只统计账本确认送达过的计划。
class PlanReviewPanel extends ConsumerWidget {
  const PlanReviewPanel({super.key, this.days = 28});

  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(planReviewProvider(days));
    final review = async.asData?.value;
    final empty = review == null || review.plannedDays == 0;
    final tones = AppTones.of(context);
    final gradeColor = review == null
        ? tones.textMuted
        : _gradeColor(context, review.grade);
    return Panel(
      header: PanelHeader(
        title: l10n.planReviewTitle,
        subtitle: l10n.planReviewSubtitle(days),
        icon: Icons.assessment_outlined,
        iconColor: tones.accentInk,
        trailing: review?.score == null
            ? null
            : TonePill(
                label: _gradeLabel(l10n, review!.grade),
                color: gradeColor,
                compact: true,
              ),
      ),
      child: async.isLoading && !async.hasValue
          ? const SizedBox(height: 28, child: LinearProgressIndicator())
          : empty
          ? Text(
              review == null
                  ? l10n.planReviewInsufficient
                  : l10n.planReviewEmpty,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tones.textSecondary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ScoreRing(
                      score: review.score?.toDouble(),
                      color: gradeColor,
                      size: 76,
                      caption: l10n.planReviewScore,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          BentoTile(
                            label: l10n.planReviewCompletion,
                            value: formatPercent(
                              review.completionRate == null
                                  ? null
                                  : review.completionRate! / 100,
                            ),
                            color: tones.positive,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                          BentoTile(
                            label: l10n.planReviewVolume,
                            value: formatPercent(
                              review.volumeCompletion == null
                                  ? null
                                  : review.volumeCompletion! / 100,
                            ),
                            color: tones.info,
                            icon: Icons.straighten_rounded,
                          ),
                          BentoTile(
                            label: l10n.planReviewAvgQuality,
                            value: formatDecimal(
                              review.averageQuality,
                              digits: 0,
                            ),
                            color: tones.accentInk,
                            icon: Icons.star_outline_rounded,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TonePill(
                      label: l10n.planReviewCompleted(review.completedDays),
                      color: tones.positive,
                      compact: true,
                    ),
                    TonePill(
                      label: l10n.planReviewMissed(review.missedDays),
                      color: review.missedDays > 0
                          ? tones.negative
                          : tones.textMuted,
                      compact: true,
                    ),
                    if (review.partialDays > 0)
                      TonePill(
                        label: l10n.planReviewPartial(review.partialDays),
                        color: tones.warning,
                        compact: true,
                      ),
                    if (review.unverifiedDays > 0)
                      TonePill(
                        label: l10n.planReviewUnverified(review.unverifiedDays),
                        color: tones.textSecondary,
                        compact: true,
                      ),
                    if (review.extraDays > 0)
                      TonePill(
                        label: l10n.planReviewExtra(review.extraDays),
                        color: tones.info,
                        compact: true,
                      ),
                  ],
                ),
                if (review.insights.isNotEmpty ||
                    review.suggestions.isNotEmpty) ...[
                  const Divider(height: 20),
                  for (final insight in review.insights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        _insightLabel(l10n, insight),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  for (final suggestion in review.suggestions)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _reviewSuggestionLabel(l10n, suggestion),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTones.of(context).textSecondary,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _showDays(context, review),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(l10n.planReviewDetails),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showDays(BuildContext context, PlanReviewDraft review) {
    final l10n = AppLocalizations.of(context);
    final rows = review.days.where((day) => day.verdict != 'none').toList();
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.planReviewTitle),
        content: SizedBox(
          width: 520,
          child: rows.isEmpty
              ? Text(l10n.planReviewEmpty)
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final day in rows)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${formatShortDate(DateTime.parse(day.date))} · ${_verdictLabel(l10n, day.verdict)}',
                          ),
                          subtitle: Text(
                            [
                              if (day.plannedName != null) day.plannedName!,
                              if (day.completion != null)
                                l10n.qualityCompletionValue(
                                  formatPercent(day.completion),
                                ),
                              if (day.qualityScore != null)
                                '${l10n.qualityScore} ${day.qualityScore}',
                            ].join(' · '),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.planClose),
          ),
        ],
      ),
    );
  }
}

String _paceBasisLabel(AppLocalizations l10n, String basis) => switch (basis) {
  'main_set' => l10n.qualityPaceBasisMainSet,
  'whole_run' => l10n.qualityPaceBasisWholeRun,
  'variable_session' => l10n.qualityPaceBasisVariableSession,
  'interval_plan' => l10n.qualityPaceBasisInterval,
  _ => l10n.qualityPaceBasisUnavailable,
};

String _gradeLabel(AppLocalizations l10n, String grade) => switch (grade) {
  'excellent' => l10n.gradeExcellent,
  'good' => l10n.gradeGood,
  'fair' => l10n.gradeFair,
  'poor' => l10n.gradePoor,
  _ => l10n.gradeUnknown,
};

String _confidenceLabel(AppLocalizations l10n, String confidence) =>
    switch (confidence) {
      'high' => l10n.confidenceHigh,
      'medium' => l10n.confidenceMedium,
      _ => l10n.confidenceLow,
    };

String _verdictLabel(AppLocalizations l10n, String verdict) =>
    switch (verdict) {
      'done' => l10n.reviewDone,
      'missed' => l10n.reviewMissed,
      'partial' => l10n.reviewPartial,
      'unverified' => l10n.reviewUnverified,
      'extra' => l10n.reviewExtra,
      _ => l10n.reviewNone,
    };

String _suggestionLabel(AppLocalizations l10n, String code) => switch (code) {
  'short_session' => l10n.suggestionShortSession,
  'over_session' => l10n.suggestionOverSession,
  'pacing_variable' => l10n.suggestionPacingVariable,
  'hr_off_target' => l10n.suggestionHrOffTarget,
  'subjective_fatigue' => l10n.suggestionSubjectiveFatigue,
  'recovery_needed' => l10n.suggestionRecoveryNeeded,
  'maintain_progress' => l10n.suggestionMaintainProgress,
  _ => l10n.suggestionMoreData,
};

String _insightLabel(AppLocalizations l10n, String code) => switch (code) {
  'adherence_strong' => l10n.insightAdherenceStrong,
  'adherence_ok' => l10n.insightAdherenceOk,
  'adherence_low' => l10n.insightAdherenceLow,
  'extra_sessions' => l10n.insightExtraSessions,
  'quality_low' => l10n.insightQualityLow,
  'volume_low' => l10n.insightVolumeLow,
  'plan_effective' => l10n.insightPlanEffective,
  _ => l10n.insightInsufficientData,
};

String _reviewSuggestionLabel(AppLocalizations l10n, String code) =>
    switch (code) {
      'keep_regular_schedule' => l10n.reviewSuggestionKeepRegularSchedule,
      'review_extra_load' => l10n.reviewSuggestionReviewExtraLoad,
      'reduce_intensity_or_recover' =>
        l10n.reviewSuggestionReduceIntensityOrRecover,
      'adjust_plan_to_time' => l10n.reviewSuggestionAdjustPlanToTime,
      'progress_gradually' => l10n.reviewSuggestionProgressGradually,
      _ => l10n.reviewSuggestionMoreData,
    };

Color _gradeColor(BuildContext context, String grade) {
  final tones = AppTones.of(context);
  return switch (grade) {
    'excellent' => tones.positive,
    'good' => tones.accent,
    'fair' => tones.warning,
    'poor' => tones.negative,
    _ => tones.textMuted,
  };
}

Color _scoreColor(BuildContext context, int score) {
  final tones = AppTones.of(context);
  if (score >= 85) return tones.positive;
  if (score >= 70) return tones.accent;
  if (score >= 55) return tones.warning;
  return tones.negative;
}
