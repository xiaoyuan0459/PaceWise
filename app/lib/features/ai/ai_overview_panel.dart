import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/features/ai/ai_overview_sections.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

class AiOverviewPanel extends ConsumerStatefulWidget {
  const AiOverviewPanel({
    this.autoAnalyzeWeek = false,
    this.maxHeight = 320,
    super.key,
  });

  final bool autoAnalyzeWeek;
  final double maxHeight;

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
      height: widget.maxHeight,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        children: [
          if (showWeekly)
            AiWeeklySummaryCard(
              latest: latest,
              generating: _generating,
              expanded: _expanded,
              error: _error,
              onGenerate: _generate,
              onOpenWeek: _openWeek,
              onToggleExpanded: () => setState(() => _expanded = !_expanded),
              onToggleFavorite: _toggleFavorite,
            ),
          if (showWeekAnalysis) ...[
            if (showWeekly) const SizedBox(height: 12),
            AiWeeklyAnalysisCard(
              latestWeek: latestWeek,
              generatingWeek: _generatingWeek,
              expanded: _weekExpanded,
              error: _weekError,
              onGenerate: _generateWeeklyAnalysis,
              onToggleExpanded: () =>
                  setState(() => _weekExpanded = !_weekExpanded),
              onToggleFavorite: _toggleWeekFavorite,
            ),
          ],
          if ((showWeekly || showWeekAnalysis) && reviews.isNotEmpty)
            const SizedBox(height: 12),
          if (reviews.isNotEmpty) AiRecentReviewsCard(reviews: reviews),
        ],
      ),
    );
  }
}
