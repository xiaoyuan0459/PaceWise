import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/ai/ai_settings_sheet.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

class WorkoutAiReviewPanel extends ConsumerStatefulWidget {
  const WorkoutAiReviewPanel({
    required this.workoutId,
    required this.detail,
    super.key,
  });

  final String workoutId;
  final rust.WorkoutDetailDto detail;

  @override
  ConsumerState<WorkoutAiReviewPanel> createState() =>
      _WorkoutAiReviewPanelState();
}

class _WorkoutAiReviewPanelState extends ConsumerState<WorkoutAiReviewPanel> {
  bool _generating = false;
  bool _showEvidence = false;
  String? _error;

  Future<T> _read<T>(Future<T> future, T fallback) async {
    try {
      return await future;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(aiSettingsProvider).asData?.value;
    if (settings == null || !settings.enabled || !settings.hasKey) return;
    if (!settings.scopes.contains(AiScope.workouts)) {
      setState(() => _error = l10n.aiScopeWorkoutsRequired);
      return;
    }
    final apiKey = await ref.read(aiSettingsProvider.notifier).readKey();
    if (apiKey == null || apiKey.isEmpty) {
      if (mounted) setState(() => _error = l10n.aiKeyRequired);
      return;
    }
    final previous = ref
        .read(workoutReviewProvider(widget.workoutId))
        .asData
        ?.value;
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final lookback = aiLookbackDays(settings);
      final recent = filterAiWorkouts(
        await _read(
          ref.read(recentWorkoutsProvider(60).future),
          const <rust.WorkoutSummaryDto>[],
        ),
        end: dateOnly(DateTime.now()),
        days: lookback,
        runningOnly: true,
      );
      final records = settings.scopes.contains(AiScope.performance)
          ? await _read(ref.read(personalRecordsProvider.future), null)
          : null;
      final recovery = settings.scopes.contains(AiScope.recovery)
          ? await _read(
              ref.read(recoveryDaysProvider(lookback).future),
              const <rust.RecoveryDayDto>[],
            )
          : const <rust.RecoveryDayDto>[];
      final sleep = settings.scopes.contains(AiScope.recovery)
          ? await _read(ref.read(sleepSummaryProvider(lookback).future), null)
          : null;
      final plan = settings.scopes.contains(AiScope.plan)
          ? await _read(ref.read(planEditorProvider.future), null)
          : null;
      final date = formatIsoDate(
        DateTime.fromMillisecondsSinceEpoch(widget.detail.startTimeMs),
      );
      final planned = plan?.document.workoutOn(date);
      final review = await const AiAnalysisService().generateWorkoutReview(
        settings: settings,
        apiKey: apiKey,
        detail: widget.detail,
        variables: {
          'recent_runs': buildRecentRuns(
            recent,
            includeLoad: settings.scopes.contains(AiScope.load),
          ),
          'plan_target': planned == null
              ? ''
              : '${planned.name} · ${planned.focus} · ${planned.description}',
          'recovery_data': settings.scopes.contains(AiScope.recovery)
              ? buildRecoveryData(sleep, recovery)
              : '',
          'personal_records': settings.scopes.contains(AiScope.performance)
              ? buildPersonalRecords(records)
              : '',
        },
      );
      final cached = CachedWorkoutReview(
        workoutId: widget.workoutId,
        generatedAt: DateTime.now(),
        review: review,
        favorite: previous?.favorite ?? false,
      );
      await AiAnalysisStore.saveWorkoutReview(cached);
      if (!mounted) return;
      ref.invalidate(workoutReviewProvider(widget.workoutId));
      ref.invalidate(recentWorkoutReviewsProvider);
      setState(() => _showEvidence = false);
    } catch (error) {
      if (mounted) setState(() => _error = '${l10n.aiReviewFailed}\n$error');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final cached = ref
        .read(workoutReviewProvider(widget.workoutId))
        .asData
        ?.value;
    if (cached == null) return;
    await AiAnalysisStore.setWorkoutReviewFavorite(
      widget.workoutId,
      !cached.favorite,
    );
    if (!mounted) return;
    ref.invalidate(workoutReviewProvider(widget.workoutId));
    ref.invalidate(recentWorkoutReviewsProvider);
  }

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const AiSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final settings = ref.watch(aiSettingsProvider).asData?.value;
    final cached = ref
        .watch(workoutReviewProvider(widget.workoutId))
        .asData
        ?.value;
    if (settings == null) return const SizedBox.shrink();
    final enabled = settings.enabled && settings.hasKey;
    final hasData =
        widget.detail.distanceMeters != null ||
        widget.detail.avgHr != null ||
        widget.detail.instantPower != null ||
        widget.detail.trainingLoad != null;
    return Panel(
      header: PanelHeader(
        title: l10n.aiReviewTitle,
        subtitle: cached == null
            ? null
            : l10n.aiReviewCached(formatShortDateTime(cached.generatedAt)),
      ),
      child: !enabled
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aiReviewDisabledBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _openSettings,
                  child: Text(l10n.aiReviewSettings),
                ),
              ],
            )
          : !hasData
          ? Text(
              l10n.aiReviewDataInsufficient,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          : _generating
          ? Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text(l10n.aiReviewGenerating),
              ],
            )
          : _error != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.negative,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.retry),
                ),
              ],
            )
          : cached == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aiReviewEmptyBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(l10n.aiReviewGenerate),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cached.review.summary, style: theme.textTheme.titleMedium),
                if (cached.review.comparison.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ReviewSection(
                    title: l10n.aiReviewComparison,
                    body: cached.review.comparison,
                  ),
                ],
                if (cached.review.assessment.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ReviewSection(
                    title: l10n.aiReviewAssessment,
                    body: cached.review.assessment,
                  ),
                ],
                if (cached.review.recommendations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ReviewList(
                    title: l10n.aiReviewRecommendations,
                    items: cached.review.recommendations,
                  ),
                ],
                if (_showEvidence) ...[
                  if (cached.review.evidence.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ReviewList(
                      title: l10n.aiReviewEvidence,
                      items: cached.review.evidence,
                    ),
                  ],
                  if (cached.review.limitations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ReviewList(
                      title: l10n.aiReviewLimitations,
                      items: cached.review.limitations,
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _generate,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l10n.aiReviewRegenerate),
                    ),
                    IconButton(
                      tooltip: cached.favorite
                          ? l10n.aiUnfavorite
                          : l10n.aiFavorite,
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        cached.favorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 20,
                        color: cached.favorite
                            ? tones.warning
                            : tones.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _showEvidence = !_showEvidence),
                      child: Text(
                        _showEvidence ? l10n.collapse : l10n.aiReviewEvidence,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(color: tones.textMuted),
        ),
        const SizedBox(height: 4),
        Text(body, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _ReviewList extends StatelessWidget {
  const _ReviewList({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(color: tones.textMuted),
        ),
        const SizedBox(height: 4),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: StatusDot(tones.textMuted, size: 4),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(item, style: theme.textTheme.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
