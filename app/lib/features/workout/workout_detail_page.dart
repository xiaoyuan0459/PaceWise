import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/training_quality.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/workout/workout_ai_review_panel.dart';
import 'package:pacebridge/features/workout/workout_detail_header_panel.dart';
import 'package:pacebridge/features/workout/workout_route_card.dart';
import 'package:pacebridge/features/workout/workout_splits_panel.dart';
import 'package:pacebridge/features/workout/workout_zones_panel.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/training_quality.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 单条训练详情：全出血轨迹地图 + 深色指标面板 + 每公里分段 + 实时 Telemetry 图表。
///
/// 地图瓦片来自 OpenStreetMap，只有在用户点击「显示地图」后才开始加载，
/// 避免打开页面就向第三方暴露查看区域。
class WorkoutDetailPage extends StatelessWidget {
  const WorkoutDetailPage({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context) {
    return _WorkoutDetailPane(workoutId: workoutId, embeddedPane: false);
  }
}

/// 只渲染详情内容，不带悬浮顶栏；宽屏主从布局的右栏用它。
class WorkoutDetailPane extends StatelessWidget {
  const WorkoutDetailPane({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context) {
    return _WorkoutDetailPane(workoutId: workoutId, embeddedPane: true);
  }
}

class _WorkoutDetailPane extends ConsumerWidget {
  const _WorkoutDetailPane({
    required this.workoutId,
    required this.embeddedPane,
  });

  final String workoutId;
  final bool embeddedPane;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(workoutDetailProvider(workoutId));
    final detail = async.asData?.value;
    final tones = AppTones.of(context);
    if (async.isLoading && !async.hasValue) {
      const loader = Center(child: CircularProgressIndicator());
      return embeddedPane
          ? loader
          : PageScaffold(title: l10n.workoutDetailTitle, body: loader);
    }
    if (detail == null) {
      final empty = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.detailNotFound,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: tones.textSecondary),
          ),
        ),
      );
      return embeddedPane
          ? empty
          : PageScaffold(title: l10n.workoutDetailTitle, body: empty);
    }
    final view = WorkoutDetailView(detail: detail, embeddedPane: embeddedPane);
    if (embeddedPane) return view;
    return Scaffold(backgroundColor: tones.page, body: view);
  }
}

class WorkoutDetailView extends ConsumerStatefulWidget {
  const WorkoutDetailView({
    super.key,
    required this.detail,
    this.embeddedPane = false,
  });

  final rust.WorkoutDetailDto detail;
  final bool embeddedPane;

  @override
  ConsumerState<WorkoutDetailView> createState() => _WorkoutDetailViewState();
}

class _WorkoutDetailViewState extends ConsumerState<WorkoutDetailView> {
  late final ScrollController _scroll;
  final _toolbarOpacity = ValueNotifier<double>(0);
  final GlobalKey _analysisKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _toolbarOpacity.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || widget.embeddedPane) return;
    _toolbarOpacity.value = (_scroll.offset / 180).clamp(0.0, 1.0);
  }

  Future<void> _jumpToAnalysis() async {
    final ctx = _analysisKey.currentContext;
    final duration = AppMotion.resolve(context, AppMotion.base);
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        duration: duration,
        curve: AppMotion.curve,
        alignment: 0.08,
      );
      return;
    }
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    await _scroll.animateTo(
      (max - 260).clamp(0.0, max),
      duration: duration,
      curve: AppMotion.curve,
    );
    if (!mounted) return;
    final mountedCtx = _analysisKey.currentContext;
    if (mountedCtx != null && mountedCtx.mounted) {
      await Scrollable.ensureVisible(
        mountedCtx,
        duration: duration,
        curve: AppMotion.curve,
        alignment: 0.08,
      );
    }
  }

  Widget _buildRecordedChart(
    String metric,
    List<rust.WorkoutChartPointDto> points,
  ) {
    final detail = widget.detail;
    return switch (metric) {
      'pace' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgPaceSecPerKm,
      ),
      'heart_rate' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgHr?.toDouble(),
        maxValue: detail.maxHr?.toDouble(),
      ),
      'cadence' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgCadenceSpm,
      ),
      'stride' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgStrideCm,
      ),
      'ground_contact' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgGroundContactMs,
      ),
      'vertical_oscillation' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgVerticalOscillationMm,
      ),
      'vertical_ratio' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        avgValue: detail.avgVerticalRatioPct,
      ),
      'altitude' => WorkoutRecordedChart(
        detail.startTimeMs,
        metric,
        points,
        elevationGainM: detail.elevationGainM,
        elevationLossM: detail.elevationLossM,
      ),
      _ => WorkoutRecordedChart(detail.startTimeMs, metric, points),
    };
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final theme = Theme.of(context);
    final inset = AppSpace.pageOf(context);
    final gap = AppSpace.sectionOf(context);
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar;
    final topPadding = MediaQuery.paddingOf(context).top;
    final barHeight = wide ? 64.0 : 56.0;
    final zones =
        ref.watch(trainingZonesProvider).asData?.value?.zones ?? const [];
    final quality = ref
        .watch(workoutQualityProvider(detail.workoutId))
        .asData
        ?.value;
    final splitSegments = <int, String>{
      for (final segment in quality?.splitSegments ?? const [])
        segment.index: segment.segment,
    };
    final recorded = {
      for (final series
          in detail.chartSeries ?? const <rust.WorkoutChartSeriesDto>[])
        series.metric: series.points,
    };
    final isRun = isRunningWorkoutType(detail.workoutType);
    final hasRoute = detail.route.isNotEmpty;

    final splits = WorkoutSplitsPanel(
      splits: detail.splits,
      segments: splitSegments,
      showPace: !recorded.containsKey('pace'),
      showHeartRate: !recorded.containsKey('heart_rate'),
      showElevation: !recorded.containsKey('altitude'),
      totalDurationSeconds: detail.movingSeconds ?? detail.durationSeconds,
      totalDistanceMeters: detail.distanceMeters,
      avgPaceSecPerKm: detail.avgPaceSecPerKm,
      avgHr: detail.avgHr,
      totalElevationGainM: detail.elevationGainM,
    );
    final heartRate = WorkoutHeartRateZonesPanel(zones: detail.hrZones);
    final pace = WorkoutPaceDistributionPanel(
      zones: zones,
      splits: detail.splits,
    );

    Widget sectionWrap(Widget child) => widget.embeddedPane
        ? child
        : Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: child,
          );

    final hero = widget.embeddedPane
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasRoute)
                WorkoutRouteHero(
                  key: ValueKey(detail.workoutId),
                  route: detail.route,
                  topInset: 0,
                  rounded: true,
                ),
              if (hasRoute)
                WorkoutHeroMetricsSheet(
                  detail: detail,
                  isRun: isRun,
                  roundedBottom: true,
                  onJumpToAnalysis: isRun ? _jumpToAnalysis : null,
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.panel),
                  child: WorkoutHeroMetricsSheet(
                    detail: detail,
                    isRun: isRun,
                    onJumpToAnalysis: isRun ? _jumpToAnalysis : null,
                  ),
                ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasRoute)
                WorkoutRouteHero(
                  key: ValueKey(detail.workoutId),
                  route: detail.route,
                  topInset: topPadding + barHeight,
                ),
              WorkoutHeroMetricsSheet(
                detail: detail,
                isRun: isRun,
                topPadding: hasRoute ? 0 : topPadding + barHeight,
                onJumpToAnalysis: isRun ? _jumpToAnalysis : null,
              ),
            ],
          );

    final list = ListView(
      key: PageStorageKey(detail.workoutId),
      controller: _scroll,
      padding: widget.embeddedPane
          ? EdgeInsets.fromLTRB(inset, gap, inset, 32)
          : const EdgeInsets.only(bottom: 32),
      children: [
        hero,
        if (isRun && zones.isNotEmpty) ...[
          SizedBox(height: gap),
          sectionWrap(
            WorkoutPaceRulerCard(
              zones: zones,
              avgPaceSecPerKm: detail.avgPaceSecPerKm,
            ),
          ),
        ],
        SizedBox(height: gap),
        sectionWrap(splits),
        if (recorded['pace'] case final pacePoints?) ...[
          SizedBox(height: gap),
          sectionWrap(_buildRecordedChart('pace', pacePoints)),
        ],
        if (isRun && !wide) ...[SizedBox(height: gap), sectionWrap(pace)],
        if (recorded['heart_rate'] case final hrPoints?) ...[
          SizedBox(height: gap),
          sectionWrap(_buildRecordedChart('heart_rate', hrPoints)),
        ],
        SizedBox(height: gap),
        if (isRun && wide)
          sectionWrap(TwoColumn(left: pace, right: heartRate))
        else
          sectionWrap(heartRate),
        for (final metric in [
          'cadence',
          'stride',
          'power',
          'ground_contact',
          'vertical_oscillation',
          'vertical_ratio',
          'altitude',
        ])
          if (recorded[metric] case final points?) ...[
            SizedBox(height: gap),
            sectionWrap(_buildRecordedChart(metric, points)),
          ],
        if (isRun) ...[
          SizedBox(height: gap),
          sectionWrap(
            KeyedSubtree(
              key: _analysisKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WorkoutAiReviewPanel(
                    workoutId: detail.workoutId,
                    detail: detail,
                  ),
                  SizedBox(height: gap),
                  WorkoutQualityPanel(workoutId: detail.workoutId),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          sectionWrap(
            PerformanceToggleCard(
              workoutId: detail.workoutId,
              included: detail.performanceIncluded,
            ),
          ),
        ],
      ],
    );

    if (widget.embeddedPane) return list;

    final router = GoRouter.maybeOf(context);
    final canPop = router?.canPop() ?? Navigator.of(context).canPop();
    void goBack() {
      if (router != null) {
        if (router.canPop()) router.pop();
        return;
      }
      Navigator.of(context).maybePop();
    }

    final shell = AppShellScope.maybeOf(context);
    return Stack(
      children: [
        list,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ValueListenableBuilder(
            valueListenable: _toolbarOpacity,
            builder: (context, opacity, _) {
              final barBg = tones.card.withValues(alpha: opacity);
              final pillColor = tones.card.withValues(
                alpha: .94 * (1 - opacity),
              );
              final fgColor = tones.textPrimary;
              final borderColor = tones.hairlineStrong.withValues(
                alpha: tones.hairlineStrong.a * (1 - opacity),
              );
              return Container(
                height: topPadding + barHeight,
                padding: EdgeInsets.only(top: topPadding, left: 10, right: 12),
                decoration: BoxDecoration(
                  color: barBg,
                  border: opacity > 0.05
                      ? Border(
                          bottom: BorderSide(
                            color: tones.hairline.withValues(
                              alpha: tones.hairline.a * opacity,
                            ),
                          ),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    if (canPop && shell?.primary != true) ...[
                      Material(
                        color: pillColor,
                        shape: CircleBorder(
                          side: BorderSide(color: borderColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: goBack,
                          icon: Icon(
                            LucideIcons.arrowLeftDir,
                            size: 20,
                            color: fgColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (shell != null && !shell.hasSidebar) ...[
                      Material(
                        color: pillColor,
                        shape: CircleBorder(
                          side: BorderSide(color: borderColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .openAppDrawerTooltip,
                          onPressed: shell.openDrawer,
                          icon: Icon(
                            LucideIcons.menu,
                            size: 20,
                            color: fgColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: BorderRadius.circular(999),
                          border: opacity < 0.95
                              ? Border.all(color: borderColor)
                              : null,
                        ),
                        child: Text(
                          l10n.workoutDetailTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: fgColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
