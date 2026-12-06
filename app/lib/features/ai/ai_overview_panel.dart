import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AiOverviewPanel extends ConsumerStatefulWidget {
  const AiOverviewPanel({this.autoAnalyzeWeek = false, super.key});

  final bool autoAnalyzeWeek;

  @override
  ConsumerState<AiOverviewPanel> createState() => _AiOverviewPanelState();
}

class _AiOverviewPanelState extends ConsumerState<AiOverviewPanel> {
  bool _generating = false;
  bool _expanded = true;
  bool _generatingWeek = false;
  bool _weekExpanded = true;
  bool _autoWeekRequested = false;
  String? _error;
  String? _weekError;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant AiOverviewPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.autoAnalyzeWeek && widget.autoAnalyzeWeek) {
      _scheduleWeekAnalysis();
    }
  }

  void _scheduleWeekAnalysis() {
    if (!widget.autoAnalyzeWeek || _autoWeekRequested) return;
    _autoWeekRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final cached = await ref.read(latestWeeklyAnalysisProvider.future);
      if (!mounted || cached != null) return;
      _generateWeeklyAnalysis();
    });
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
    if (!mounted || _generating) return;
    final weekStart = previousCompletedWeekStart(DateTime.now());
    final weekKey = formatIsoDate(weekStart);
    final previous = ref.read(latestWeeklySummaryProvider).asData?.value;
    final keepFavorite =
        previous?.weekStart == weekKey && (previous?.favorite ?? false);
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final data = await loadWeeklyTrainingData(settings, weekStart);
      if (!mounted) return;
      if (data.workouts.isEmpty) {
        setState(() => _error = l10n.aiWeeklySummaryNoData);
        return;
      }
      final result = await const AiAnalysisService().generateWeeklySummary(
        settings: settings,
        apiKey: apiKey,
        variables: buildWeeklySummaryVariables(data, settings),
      );
      final cached = CachedWeeklySummary(
        weekStart: weekKey,
        generatedAt: DateTime.now(),
        summary: result,
        favorite: keepFavorite,
      );
      await AiAnalysisStore.saveWeeklySummary(cached);
      if (!mounted) return;
      ref.invalidate(latestWeeklySummaryProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = '${l10n.aiWeeklySummaryFailed}\n$error');
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _generateWeeklyAnalysis() async {
    if (_generatingWeek) return;
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(aiSettingsProvider).asData?.value;
    if (settings == null || !settings.enabled || !settings.hasKey) return;
    if (!settings.scopes.contains(AiScope.workouts)) {
      setState(() => _weekError = l10n.aiScopeWorkoutsRequired);
      return;
    }
    final apiKey = await ref.read(aiSettingsProvider.notifier).readKey();
    if (apiKey == null || apiKey.isEmpty) {
      if (mounted) setState(() => _weekError = l10n.aiKeyRequired);
      return;
    }
    if (!mounted || _generatingWeek) return;
    final today = dateOnly(DateTime.now());
    final start = DateTime(today.year, today.month, today.day - 6);
    final endKey = formatIsoDate(today);
    final previous = ref.read(latestWeeklyAnalysisProvider).asData?.value;
    final keepFavorite =
        previous?.endDate == endKey && (previous?.favorite ?? false);
    setState(() {
      _generatingWeek = true;
      _weekError = null;
    });
    try {
      final data = await loadWeeklyTrainingData(settings, start);
      if (!mounted) return;
      if (data.workouts.isEmpty) {
        setState(() => _weekError = l10n.aiWeeklyAnalysisNoData);
        return;
      }
      final result = await const AiAnalysisService().generateWeeklyAnalysis(
        settings: settings,
        apiKey: apiKey,
        variables: {
          'recent_data': buildRecentRuns(
            data.workouts,
            includeLoad: settings.scopes.contains(AiScope.load),
          ),
          'load_data': buildBaselineData(data.summary, settings),
          'recovery_data': settings.scopes.contains(AiScope.recovery)
              ? buildRecoveryData(data.sleep, data.recovery)
              : '',
          'plan_adherence': weeklyPlanAdherence(data.planReviewJson, settings),
          'running_evidence': buildAuthorizedRunningEvidence(
            data.runningReviewJson,
            settings,
          ),
        },
      );
      await AiAnalysisStore.saveWeeklyAnalysis(
        CachedWeeklyAnalysis(
          endDate: endKey,
          generatedAt: DateTime.now(),
          analysis: result,
          favorite: keepFavorite,
        ),
      );
      if (!mounted) return;
      ref.invalidate(latestWeeklyAnalysisProvider);
      ref.invalidate(weeklyAnalysisProvider(endKey));
    } catch (error) {
      if (mounted) {
        setState(() => _weekError = '${l10n.aiWeeklyAnalysisFailed}\n$error');
      }
    } finally {
      if (mounted) setState(() => _generatingWeek = false);
    }
  }

  Future<void> _toggleWeekFavorite() async {
    final cached = ref.read(latestWeeklyAnalysisProvider).asData?.value;
    if (cached == null) return;
    await AiAnalysisStore.setWeeklyAnalysisFavorite(
      cached.endDate,
      !cached.favorite,
    );
    if (!mounted) return;
    ref.invalidate(latestWeeklyAnalysisProvider);
  }

  void _openWeek(String weekStart) {
    openHub(
      context,
      '/plan?tab=log&date=${Uri.encodeQueryComponent(weekStart)}',
    );
  }

  Future<void> _toggleFavorite() async {
    final cached = ref.read(latestWeeklySummaryProvider).asData?.value;
    if (cached == null) return;
    await AiAnalysisStore.setWeeklySummaryFavorite(
      cached.weekStart,
      !cached.favorite,
    );
    if (!mounted) return;
    ref.invalidate(latestWeeklySummaryProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(aiSettingsProvider).asData?.value;
    final latest = ref.watch(latestWeeklySummaryProvider).asData?.value;
    final latestWeek = ref.watch(latestWeeklyAnalysisProvider).asData?.value;
    final reviews =
        ref.watch(recentWorkoutReviewsProvider).asData?.value ?? const [];
    if (settings == null || !settings.enabled || !settings.hasKey) {
      return const SizedBox.shrink();
    }
    if (widget.autoAnalyzeWeek && settings.ready) _scheduleWeekAnalysis();
    final showWeekly = settings.weeklySummaryEnabled;
    final showWeekAnalysis = latestWeek != null || widget.autoAnalyzeWeek;
    if (!showWeekly && !showWeekAnalysis && reviews.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 320,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        children: [
          if (showWeekly)
            Panel(
              header: PanelHeader(
                title: l10n.aiWeeklySummaryTitle,
                subtitle: latest == null
                    ? null
                    : '${formatShortDate(DateTime.parse(latest.weekStart))} – '
                          '${formatShortDate(DateTime.parse(latest.weekStart).add(const Duration(days: 6)))}',
              ),
              child: _generating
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
                  : _error != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _error!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTones.of(context).negative),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _generate,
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
                              ?.copyWith(
                                color: AppTones.of(context).textSecondary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _generate,
                          icon: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.aiWeeklySummaryGenerate),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          latest.summary.overview,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_expanded) ...[
                          if (latest.summary.keySessions.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryKeySessions,
                              items: latest.summary.keySessions,
                            ),
                          ],
                          const SizedBox(height: 12),
                          _SummaryText(
                            title: l10n.aiSummaryRecovery,
                            body: latest.summary.recovery,
                          ),
                          const SizedBox(height: 12),
                          _SummaryText(
                            title: l10n.aiSummaryAdherence,
                            body: latest.summary.adherence,
                          ),
                          if (latest.summary.progressRisks.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryProgressRisks,
                              items: latest.summary.progressRisks,
                            ),
                          ],
                          if (latest.summary.nextWeekFocus.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryNextWeek,
                              items: latest.summary.nextWeekFocus,
                            ),
                          ],
                          if (latest.summary.limitations.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryLimitations,
                              items: latest.summary.limitations,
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
                              label: Text(l10n.aiWeeklySummaryRegenerate),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _openWeek(latest.weekStart),
                              icon: const Icon(
                                Icons.calendar_month_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.aiViewWeek),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _expanded = !_expanded),
                              icon: Icon(
                                _expanded
                                    ? Icons.unfold_less
                                    : Icons.unfold_more,
                                size: 18,
                              ),
                              label: Text(
                                _expanded ? l10n.collapse : l10n.expand,
                              ),
                            ),
                            IconButton(
                              tooltip: latest.favorite
                                  ? l10n.aiUnfavorite
                                  : l10n.aiFavorite,
                              onPressed: _toggleFavorite,
                              icon: Icon(
                                latest.favorite
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 20,
                                color: latest.favorite
                                    ? AppTones.of(context).warning
                                    : AppTones.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          if (showWeekAnalysis) ...[
            if (showWeekly) const SizedBox(height: 12),
            Panel(
              header: PanelHeader(
                title: l10n.aiWeeklyAnalysisTitle,
                subtitle: latestWeek == null
                    ? null
                    : '${formatShortDate(DateTime.parse(latestWeek.endDate).subtract(const Duration(days: 6)))} – '
                          '${formatShortDate(DateTime.parse(latestWeek.endDate))}',
              ),
              child: _generatingWeek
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
                  : _weekError != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _weekError!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTones.of(context).negative),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _generateWeeklyAnalysis,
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
                              ?.copyWith(
                                color: AppTones.of(context).textSecondary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _generateWeeklyAnalysis,
                          icon: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.aiWeeklyAnalysisGenerate),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          latestWeek.analysis.overview,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_weekExpanded) ...[
                          const SizedBox(height: 12),
                          _SummaryText(
                            title: l10n.aiWeeklyAnalysisVolume,
                            body: latestWeek.analysis.volume,
                          ),
                          const SizedBox(height: 12),
                          _SummaryText(
                            title: l10n.aiWeeklyAnalysisLoad,
                            body: latestWeek.analysis.load,
                          ),
                          const SizedBox(height: 12),
                          _SummaryText(
                            title: l10n.aiSummaryRecovery,
                            body: latestWeek.analysis.recovery,
                          ),
                          if (latestWeek.analysis.progressRisks.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryProgressRisks,
                              items: latestWeek.analysis.progressRisks,
                            ),
                          ],
                          if (latestWeek.analysis.nextSteps.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiWeeklyAnalysisNextSteps,
                              items: latestWeek.analysis.nextSteps,
                            ),
                          ],
                          if (latestWeek.analysis.limitations.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _SummaryList(
                              title: l10n.aiSummaryLimitations,
                              items: latestWeek.analysis.limitations,
                            ),
                          ],
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _generateWeeklyAnalysis,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: Text(l10n.aiWeeklyAnalysisRegenerate),
                            ),
                            TextButton.icon(
                              onPressed: () => setState(
                                () => _weekExpanded = !_weekExpanded,
                              ),
                              icon: Icon(
                                _weekExpanded
                                    ? Icons.unfold_less
                                    : Icons.unfold_more,
                                size: 18,
                              ),
                              label: Text(
                                _weekExpanded ? l10n.collapse : l10n.expand,
                              ),
                            ),
                            IconButton(
                              tooltip: latestWeek.favorite
                                  ? l10n.aiUnfavorite
                                  : l10n.aiFavorite,
                              onPressed: _toggleWeekFavorite,
                              icon: Icon(
                                latestWeek.favorite
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 20,
                                color: latestWeek.favorite
                                    ? AppTones.of(context).warning
                                    : AppTones.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
          if ((showWeekly || showWeekAnalysis) && reviews.isNotEmpty)
            const SizedBox(height: 12),
          if (reviews.isNotEmpty)
            Panel(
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
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppTones.of(context).warning,
                            ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right, size: 16),
                        ],
                      ),
                      onTap: () =>
                          context.push('/workouts/${cached.workoutId}'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryText extends StatelessWidget {
  const _SummaryText({required this.title, required this.body});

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

class _SummaryList extends StatelessWidget {
  const _SummaryList({required this.title, required this.items});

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
