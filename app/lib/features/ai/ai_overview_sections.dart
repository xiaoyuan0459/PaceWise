import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AiWeeklySummaryCard extends StatelessWidget {
  const AiWeeklySummaryCard({
    required this.latest,
    required this.generating,
    required this.expanded,
    required this.error,
    required this.onGenerate,
    required this.onOpenWeek,
    required this.onToggleExpanded,
    required this.onToggleFavorite,
    super.key,
  });

  final CachedWeeklySummary? latest;
  final bool generating;
  final bool expanded;
  final String? error;
  final VoidCallback onGenerate;
  final ValueChanged<String> onOpenWeek;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.aiWeeklySummaryTitle,
        icon: Icons.auto_awesome_outlined,
        iconColor: tones.accentInk,
        subtitle: latest == null
            ? null
            : '${formatShortDate(DateTime.parse(latest!.weekStart))} – '
                  '${formatShortDate(DateTime.parse(latest!.weekStart).add(const Duration(days: 6)))}',
      ),
      child: generating
          ? Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text(l10n.aiWeeklySummaryGenerating),
              ],
            )
          : error != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: tones.negative),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: onGenerate,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.retry),
                ),
              ],
            )
          : latest == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aiWeeklySummaryEmptyBody,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: tones.textSecondary),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onGenerate,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(l10n.aiWeeklySummaryGenerate),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latest!.summary.overview,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (expanded) ...[
                  if (latest!.summary.keySessions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryKeySessions,
                      items: latest!.summary.keySessions,
                    ),
                  ],
                  const SizedBox(height: 12),
                  AiSummaryText(
                    title: l10n.aiSummaryRecovery,
                    body: latest!.summary.recovery,
                  ),
                  const SizedBox(height: 12),
                  AiSummaryText(
                    title: l10n.aiSummaryAdherence,
                    body: latest!.summary.adherence,
                  ),
                  if (latest!.summary.progressRisks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryProgressRisks,
                      items: latest!.summary.progressRisks,
                    ),
                  ],
                  if (latest!.summary.nextWeekFocus.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryNextWeek,
                      items: latest!.summary.nextWeekFocus,
                    ),
                  ],
                  if (latest!.summary.limitations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryLimitations,
                      items: latest!.summary.limitations,
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onGenerate,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l10n.aiWeeklySummaryRegenerate),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => onOpenWeek(latest!.weekStart),
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(l10n.aiViewWeek),
                    ),
                    TextButton.icon(
                      onPressed: onToggleExpanded,
                      icon: Icon(
                        expanded ? Icons.unfold_less : Icons.unfold_more,
                        size: 18,
                      ),
                      label: Text(expanded ? l10n.collapse : l10n.expand),
                    ),
                    IconButton(
                      tooltip: latest!.favorite
                          ? l10n.aiUnfavorite
                          : l10n.aiFavorite,
                      onPressed: onToggleFavorite,
                      icon: Icon(
                        latest!.favorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 20,
                        color: latest!.favorite
                            ? tones.warning
                            : tones.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class AiWeeklyAnalysisCard extends StatelessWidget {
  const AiWeeklyAnalysisCard({
    required this.latestWeek,
    required this.generatingWeek,
    required this.expanded,
    required this.error,
    required this.onGenerate,
    required this.onToggleExpanded,
    required this.onToggleFavorite,
    super.key,
  });

  final CachedWeeklyAnalysis? latestWeek;
  final bool generatingWeek;
  final bool expanded;
  final String? error;
  final VoidCallback onGenerate;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.aiWeeklyAnalysisTitle,
        subtitle: latestWeek == null
            ? null
            : '${formatShortDate(DateTime.parse(latestWeek!.endDate).subtract(const Duration(days: 6)))} – '
                  '${formatShortDate(DateTime.parse(latestWeek!.endDate))}',
      ),
      child: generatingWeek
          ? Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text(l10n.aiWeeklyAnalysisGenerating),
              ],
            )
          : error != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: tones.negative),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: onGenerate,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.retry),
                ),
              ],
            )
          : latestWeek == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.aiWeeklyAnalysisEmptyBody,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: tones.textSecondary),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onGenerate,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: Text(l10n.aiWeeklyAnalysisGenerate),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latestWeek!.analysis.overview,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (expanded) ...[
                  const SizedBox(height: 12),
                  AiSummaryText(
                    title: l10n.aiWeeklyAnalysisVolume,
                    body: latestWeek!.analysis.volume,
                  ),
                  const SizedBox(height: 12),
                  AiSummaryText(
                    title: l10n.aiWeeklyAnalysisLoad,
                    body: latestWeek!.analysis.load,
                  ),
                  const SizedBox(height: 12),
                  AiSummaryText(
                    title: l10n.aiSummaryRecovery,
                    body: latestWeek!.analysis.recovery,
                  ),
                  if (latestWeek!.analysis.progressRisks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryProgressRisks,
                      items: latestWeek!.analysis.progressRisks,
                    ),
                  ],
                  if (latestWeek!.analysis.nextSteps.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiWeeklyAnalysisNextSteps,
                      items: latestWeek!.analysis.nextSteps,
                    ),
                  ],
                  if (latestWeek!.analysis.limitations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AiSummaryList(
                      title: l10n.aiSummaryLimitations,
                      items: latestWeek!.analysis.limitations,
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onGenerate,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l10n.aiWeeklyAnalysisRegenerate),
                    ),
                    TextButton.icon(
                      onPressed: onToggleExpanded,
                      icon: Icon(
                        expanded ? Icons.unfold_less : Icons.unfold_more,
                        size: 18,
                      ),
                      label: Text(expanded ? l10n.collapse : l10n.expand),
                    ),
                    IconButton(
                      tooltip: latestWeek!.favorite
                          ? l10n.aiUnfavorite
                          : l10n.aiFavorite,
                      onPressed: onToggleFavorite,
                      icon: Icon(
                        latestWeek!.favorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 20,
                        color: latestWeek!.favorite
                            ? tones.warning
                            : tones.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class AiRecentReviewsCard extends StatelessWidget {
  const AiRecentReviewsCard({required this.reviews, super.key});

  final List<CachedWorkoutReview> reviews;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      header: PanelHeader(title: l10n.aiRecentReviewsTitle),
      padding: EdgeInsets.zero,
      child: RowList(
        children: [
          for (final cached in reviews.take(3))
            ListTile(
              title: Text(
                cached.review.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(formatShortDateTime(cached.generatedAt)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cached.favorite)
                    Icon(Icons.star_rounded, size: 16, color: tones.warning),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, size: 16),
                ],
              ),
              onTap: () => context.push('/workouts/${cached.workoutId}'),
            ),
        ],
      ),
    );
  }
}

class AiSummaryText extends StatelessWidget {
  const AiSummaryText({required this.title, required this.body, super.key});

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

class AiSummaryList extends StatelessWidget {
  const AiSummaryList({required this.title, required this.items, super.key});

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
