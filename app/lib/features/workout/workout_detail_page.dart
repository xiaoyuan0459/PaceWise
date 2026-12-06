import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/training_quality.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/features/workout/workout_ai_review_panel.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/training_quality.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 单条训练详情：摘要、每公里分段和轨迹地图。
///
/// 地图瓦片来自 OpenStreetMap，只有在用户点击「显示地图」后才开始加载，
/// 避免打开页面就向第三方暴露查看区域。
class WorkoutDetailPage extends StatelessWidget {
  const WorkoutDetailPage({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageScaffold(
      title: l10n.workoutDetailTitle,
      body: _WorkoutDetailPane(workoutId: workoutId),
    );
  }
}

/// 只渲染详情内容，不带 Scaffold；宽屏主从布局的右栏用它。
class WorkoutDetailPane extends StatelessWidget {
  const WorkoutDetailPane({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context) {
    return _WorkoutDetailPane(workoutId: workoutId);
  }
}

class _WorkoutDetailPane extends ConsumerWidget {
  const _WorkoutDetailPane({required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(workoutDetailProvider(workoutId));
    final detail = async.asData?.value;
    final tones = AppTones.of(context);
    return async.isLoading && !async.hasValue
        ? const Center(child: CircularProgressIndicator())
        : detail == null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.detailNotFound,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: tones.textSecondary),
              ),
            ),
          )
        : WorkoutDetailView(detail: detail);
  }
}

class WorkoutDetailView extends ConsumerWidget {
  const WorkoutDetailView({super.key, required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inset = AppSpace.pageOf(context);
    final gap = AppSpace.sectionOf(context);
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar;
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
    final splits = _SplitsPanel(splits: detail.splits, segments: splitSegments);
    final heartRate = _HeartRateZonesPanel(zones: detail.hrZones);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        inset,
        AppSpace.sectionOf(context),
        inset,
        32,
      ),
      children: [
        _HeaderPanel(detail: detail, zones: zones),
        SizedBox(height: gap),
        _StatsPanel(detail: detail),
        if (isRunningWorkoutType(detail.workoutType)) ...[
          SizedBox(height: gap),
          WorkoutAiReviewPanel(workoutId: detail.workoutId, detail: detail),
          SizedBox(height: gap),
          WorkoutQualityPanel(workoutId: detail.workoutId),
        ],
        if (isRunningWorkoutType(detail.workoutType)) ...[
          SizedBox(height: gap),
          _PerformanceToggleCard(
            workoutId: detail.workoutId,
            included: detail.performanceIncluded,
          ),
        ],
        SizedBox(height: gap),
        _RouteCard(route: detail.route),
        SizedBox(height: gap),
        if (wide)
          TwoColumn(left: splits, right: heartRate)
        else ...[
          splits,
          SizedBox(height: gap),
          heartRate,
        ],
      ],
    );
  }
}

String _segmentLabel(AppLocalizations l10n, String segment) =>
    switch (segment) {
      'warmup' => l10n.detailWarmup,
      'main' => l10n.detailMainSet,
      'cooldown' => l10n.detailCooldown,
      _ => l10n.detailUnlabeled,
    };

Color _segmentColor(BuildContext context, String segment) {
  final tones = AppTones.of(context);
  return switch (segment) {
    'main' => tones.accentInk,
    'warmup' => tones.textMuted,
    'cooldown' => tones.textMuted,
    _ => tones.textMuted,
  };
}

/// 这次训练的大数字：距离、时长、配速，加上即时跑力和它在配速标尺上的位置。
class _HeaderPanel extends StatelessWidget {
  const _HeaderPanel({required this.detail, required this.zones});

  final rust.WorkoutDetailDto detail;
  final List<rust.TrainingPaceZoneDto> zones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final start = DateTime.fromMillisecondsSinceEpoch(detail.startTimeMs);
    final distance = detail.distanceMeters;
    final hasDistance = distance != null && distance > 0;
    final pace = detail.avgPaceSecPerKm;
    final power = detail.instantPower;
    final confidence = switch (detail.powerConfidence) {
      'high' => l10n.confidenceHigh,
      'medium' => l10n.confidenceMedium,
      _ => l10n.confidenceLow,
    };
    return Panel(
      header: PanelHeader(
        title: workoutTypeLabel(
          l10n,
          detail.workoutType,
          customLabel: detail.customLabel,
        ),
        subtitle: formatShortDateTime(start),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 距离和时长各占一头；窄屏放不下时自动换行，不挤在一起。
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    hasDistance ? formatKilometers(distance) : '--',
                    style: theme.textTheme.displaySmall,
                  ),
                  if (hasDistance) ...[
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'km',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tones.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatDuration(
                      detail.movingSeconds ?? detail.durationSeconds,
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasDistance)
                    Text(
                      '${formatPace(pace)}/km',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.instantPower,
                  value: formatDecimal(power),
                  figureStyle: theme.textTheme.titleMedium,
                ),
              ),
              if (detail.gapPaceSecPerKm != null)
                Expanded(
                  child: StatTile(
                    label: 'GAP',
                    value: '${formatPace(detail.gapPaceSecPerKm)}/km',
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
              if (detail.powerStableSeconds > 0)
                Expanded(
                  child: StatTile(
                    label: l10n.detailStableSegment,
                    value: formatDuration(detail.powerStableSeconds),
                    figureStyle: theme.textTheme.titleMedium,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            power == null
                ? l10n.instantPowerEmpty
                : '${l10n.instantPowerConfidence(confidence)} · ${l10n.instantPowerInfo}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: tones.textMuted,
            ),
          ),
          if (hasDistance && zones.isNotEmpty) ...[
            const SizedBox(height: 16),
            PaceRuler(zones: paceZoneMarks(zones), markerSec: pace?.toDouble()),
          ],
        ],
      ),
    );
  }
}

/// 训练摘要：两到六列的标签和数值，都是文字色，不上彩色。
class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = <({String label, String value})>[
      (
        label: l10n.detailMovingTime,
        value: formatDuration(detail.movingSeconds),
      ),
      (
        label: l10n.detailAvgHr,
        value: detail.avgHr == null ? '--' : '${detail.avgHr} bpm',
      ),
      (
        label: l10n.detailMaxHr,
        value: detail.maxHr == null ? '--' : '${detail.maxHr} bpm',
      ),
      (
        label: l10n.detailCadence,
        value: detail.avgCadenceSpm == null
            ? '--'
            : '${detail.avgCadenceSpm!.round()} spm',
      ),
      if (detail.avgStrideCm != null)
        (label: l10n.detailStride, value: '${detail.avgStrideCm!.round()} cm'),
      if (detail.avgGroundContactMs != null)
        (
          label: l10n.detailGroundContact,
          value: '${detail.avgGroundContactMs!.round()} ms',
        ),
      if (detail.avgVerticalOscillationMm != null)
        (
          label: l10n.detailVerticalOscillation,
          value: '${detail.avgVerticalOscillationMm!.round()} mm',
        ),
      if (detail.avgVerticalRatioPct != null)
        (
          label: l10n.detailVerticalRatio,
          value: '${detail.avgVerticalRatioPct!.toStringAsFixed(1)}%',
        ),
      (
        label: l10n.detailElevation,
        value: detail.elevationGainM == null
            ? '--'
            : '${detail.elevationGainM!.round()} m',
      ),
      (
        label: l10n.detailCalories,
        value: detail.calories == null ? '--' : '${detail.calories} kcal',
      ),
      (
        label: l10n.detailTrainingLoad,
        value: formatDecimal(detail.trainingLoad, digits: 0),
      ),
    ];
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      header: PanelHeader(title: l10n.detailSummary),
      child: StatGrid(
        items: [for (final stat in stats) (stat.label, stat.value)],
      ),
    );
  }
}

class _PerformanceToggleCard extends ConsumerStatefulWidget {
  const _PerformanceToggleCard({
    required this.workoutId,
    required this.included,
  });

  final String workoutId;
  final bool included;

  @override
  ConsumerState<_PerformanceToggleCard> createState() =>
      _PerformanceToggleCardState();
}

class _PerformanceToggleCardState
    extends ConsumerState<_PerformanceToggleCard> {
  late bool _included = widget.included;
  bool _saving = false;

  Future<void> _toggle(bool value) async {
    final previous = _included;
    setState(() {
      _included = value;
      _saving = true;
    });
    try {
      rust.setWorkoutPerformanceIncluded(
        workoutId: widget.workoutId,
        included: value,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _included = previous;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).performanceIncludedFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ref.invalidate(workoutDetailProvider(widget.workoutId));
    invalidateAnalytics(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        title: Text(l10n.performanceIncluded),
        subtitle: Text(l10n.performanceIncludedNote),
        value: _included,
        onChanged: _saving ? null : _toggle,
      ),
    );
  }
}

class _RouteCard extends StatefulWidget {
  const _RouteCard({required this.route});

  final List<rust.RoutePointDto> route;

  @override
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard> {
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(
        title: l10n.detailRoute,
        trailing: widget.route.isEmpty || _showMap
            ? null
            : OutlinedButton(
                onPressed: () => setState(() => _showMap = true),
                child: Text(l10n.detailShowMap),
              ),
      ),
      child: widget.route.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.detailNoRoute,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            )
          : !_showMap
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.detailMapPrivacy,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            )
          : Column(
              children: [
                const SizedBox(height: 4),
                SizedBox(height: 280, child: _RouteMap(route: widget.route)),
              ],
            ),
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.route});

  final List<rust.RoutePointDto> route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final points = [
      for (final point in route) LatLng(point.latitude, point.longitude),
    ];
    final segments = <List<LatLng>>[];
    for (var index = 0; index < route.length; index++) {
      if (route[index].segmentStart || segments.isEmpty) {
        segments.add([]);
      }
      segments.last.add(points[index]);
    }
    final bounds = points.length > 1 ? LatLngBounds.fromPoints(points) : null;
    // GPS 卡在一个点时包围盒是零面积，直接 fit 会算出无效的缩放级别。
    final hasSpread =
        bounds != null &&
        ((bounds.north - bounds.south).abs() > 1e-7 ||
            (bounds.east - bounds.west).abs() > 1e-7);
    final options = bounds != null && hasSpread
        ? MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(24),
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          )
        : MapOptions(initialCenter: points.first, initialZoom: 15);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
      child: Stack(
        children: [
          FlutterMap(
            options: options,
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.zeppbridge.pacebridge',
              ),
              PolylineLayer(
                polylines: [
                  for (final segment in segments)
                    if (segment.length > 1)
                      Polyline(
                        points: segment,
                        strokeWidth: 4,
                        color: tones.accent,
                      ),
                ],
              ),
            ],
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tones.card.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  '© OpenStreetMap contributors',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 每公里分段：配速、心率、爬升。最快的一公里用强调色。
class _SplitsPanel extends StatelessWidget {
  const _SplitsPanel({required this.splits, this.segments = const {}});

  final List<rust.WorkoutSplitDto> splits;
  final Map<int, String> segments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    if (splits.isEmpty) {
      return Panel(
        header: PanelHeader(title: l10n.detailSplits),
        child: Text(
          l10n.detailNoSplits,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tones.textSecondary,
          ),
        ),
      );
    }
    final full = [
      for (final split in splits)
        if (!split.partial && split.paceSecPerKm != null) split.paceSecPerKm!,
    ];
    final mainFull = [
      for (final split in splits)
        if (segments[split.index] == 'main' &&
            !split.partial &&
            split.paceSecPerKm != null)
          split.paceSecPerKm!,
    ];
    final fastestPool = mainFull.isNotEmpty ? mainFull : full;
    final fastest = fastestPool.isEmpty
        ? null
        : fastestPool.reduce((a, b) => a < b ? a : b);
    final head = theme.textTheme.labelMedium?.copyWith(color: tones.textMuted);
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(title: l10n.detailSplits),
      // 先看配速与心率趋势，再逐公里核对；列标题和行用同一套列宽。
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SplitCharts(splits: splits, segments: segments),
          RowList(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 72),
                    Expanded(child: Text(l10n.detailPace, style: head)),
                    SizedBox(
                      width: 56,
                      child: Text(
                        l10n.detailAvgHr,
                        textAlign: TextAlign.end,
                        style: head,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 64,
                      child: Text(
                        l10n.detailElevation,
                        textAlign: TextAlign.end,
                        style: head,
                      ),
                    ),
                  ],
                ),
              ),
              for (final split in splits)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 72,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              split.partial
                                  ? '${formatKilometers(split.distanceMeters, digits: 2)} km'
                                  : l10n.detailSplitLabel(split.index),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tones.textSecondary,
                              ),
                            ),
                            if (segments[split.index] case final segment?)
                              Text(
                                _segmentLabel(l10n, segment),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _segmentColor(context, segment),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${formatPace(split.paceSecPerKm)}/km',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color:
                                !split.partial && split.paceSecPerKm == fastest
                                ? tones.accentInk
                                : null,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          split.avgHr == null ? '--' : '${split.avgHr}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 64,
                        child: Text(
                          split.elevationGainM == null
                              ? '--'
                              : '+${split.elevationGainM!.round()} m',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 分段趋势：配速轴反向，越快越靠上；心率单独一张，避免双轴误读。
/// 有计划分段时，用点颜色区分热身、主课和放松，主线退为背景。
class _SplitCharts extends StatelessWidget {
  const _SplitCharts({required this.splits, this.segments = const {}});

  final List<rust.WorkoutSplitDto> splits;
  final Map<int, String> segments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final paceSplits = [
      for (final split in splits)
        if (split.paceSecPerKm != null) split,
    ];
    final hrSplits = [
      for (final split in splits)
        if (split.avgHr != null) split,
    ];
    final pacePoints = [
      for (final split in paceSplits)
        ChartPoint(
          date: DateTime.fromMillisecondsSinceEpoch(
            split.index * 1000,
            isUtc: true,
          ),
          value: split.paceSecPerKm!,
        ),
    ];
    final hrPoints = [
      for (final split in hrSplits)
        ChartPoint(
          date: DateTime.fromMillisecondsSinceEpoch(
            split.index * 1000,
            isUtc: true,
          ),
          value: split.avgHr!.toDouble(),
        ),
    ];
    if (pacePoints.length < 2 && hrPoints.length < 2) {
      return const SizedBox.shrink();
    }
    final hasSegments = segments.isNotEmpty;
    final hasMain = segments.containsValue('main');
    final paceColor = AppPalette.pace(context);
    final hrColor = AppPalette.heartRate(context);
    final paceColors = [
      for (final split in paceSplits)
        _chartSegmentColor(context, segments[split.index], paceColor),
    ];
    final hrColors = [
      for (final split in hrSplits)
        _chartSegmentColor(context, segments[split.index], hrColor),
    ];
    String splitLabel(DateTime date) =>
        l10n.detailSplitLabel(date.millisecondsSinceEpoch ~/ 1000);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasSegments) ...[
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (segments.containsValue('warmup'))
                  LegendDot(
                    color: AppPalette.recovery(context),
                    label: l10n.detailWarmup,
                  ),
                if (hasMain)
                  LegendDot(color: paceColor, label: l10n.detailMainSet),
                if (segments.containsValue('cooldown'))
                  LegendDot(
                    color: AppPalette.load(context),
                    label: l10n.detailCooldown,
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (pacePoints.length >= 2) ...[
            Text(
              hasMain ? l10n.detailMainSetPace : l10n.detailPace,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            TrendLineChart(
              points: pacePoints,
              pointColors: hasSegments ? paceColors : null,
              height: 132,
              invertY: true,
              color: hasSegments
                  ? tones.textSecondary.withValues(alpha: .35)
                  : paceColor,
              valueFormatter: formatPace,
              axisLabelFormatter: splitLabel,
            ),
            const SizedBox(height: 8),
          ],
          if (hrPoints.length >= 2) ...[
            Text(
              hasMain ? l10n.detailMainSetHr : l10n.detailAvgHr,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textMuted,
              ),
            ),
            TrendLineChart(
              points: hrPoints,
              pointColors: hasSegments ? hrColors : null,
              height: 112,
              color: hasSegments
                  ? tones.textSecondary.withValues(alpha: .35)
                  : hrColor,
              valueFormatter: (value) => '${value.round()} bpm',
              axisLabelFormatter: splitLabel,
            ),
          ],
        ],
      ),
    );
  }
}

Color _chartSegmentColor(
  BuildContext context,
  String? segment,
  Color fallback,
) {
  return switch (segment) {
    'warmup' => AppPalette.recovery(context),
    'main' => fallback,
    'cooldown' => AppPalette.load(context),
    _ => fallback.withValues(alpha: .6),
  };
}

/// 心率区间：一条按时间比例分段的横条，下面是每个区间的时长。
class _HeartRateZonesPanel extends StatelessWidget {
  const _HeartRateZonesPanel({required this.zones});

  final List<rust.HeartRateZoneDto> zones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    if (zones.isEmpty) {
      return Panel(
        header: PanelHeader(title: l10n.hrZones),
        child: Text(
          l10n.hrZonesEmpty,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tones.textSecondary,
          ),
        ),
      );
    }
    final total = zones.fold<int>(
      0,
      (current, zone) => zone.seconds > current ? zone.seconds : current,
    );
    final seconds = zones.fold<int>(
      0,
      (current, zone) => current + zone.seconds,
    );
    return Panel(
      padding: EdgeInsets.zero,
      header: PanelHeader(title: l10n.hrZones),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    for (final zone in zones)
                      if (zone.seconds > 0)
                        Expanded(
                          flex: (zone.seconds * 1000 ~/ total).clamp(1, 1000),
                          child: Container(
                            color: AppPalette.zone(context, zone.index),
                            margin: const EdgeInsets.only(right: 2),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          for (final zone in zones)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      'Z${zone.index + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                  ),
                  StatusDot(AppPalette.zone(context, zone.index), size: 8),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '≤ ${zone.upperBoundBpm} bpm',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    seconds <= 0
                        ? '--'
                        : '${(zone.seconds / seconds * 100).round()}%',
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    zone.seconds <= 0 ? '0:00' : formatDuration(zone.seconds),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
