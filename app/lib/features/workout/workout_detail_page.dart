import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 单条训练详情：摘要、每公里分段和轨迹地图。
///
/// 地图瓦片来自 OpenStreetMap，只有在用户点击「显示地图」后才开始加载，
/// 避免打开页面就向第三方暴露查看区域。
class WorkoutDetailPage extends ConsumerWidget {
  const WorkoutDetailPage({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.workoutDetailTitle)),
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
    return async.isLoading && !async.hasValue
        ? const Center(child: CircularProgressIndicator())
        : detail == null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.detailNotFound, textAlign: TextAlign.center),
            ),
          )
        : WorkoutDetailView(detail: detail);
  }
}

class WorkoutDetailView extends StatelessWidget {
  const WorkoutDetailView({super.key, required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _HeaderCard(detail: detail),
        const SizedBox(height: 12),
        _InstantPowerCard(detail: detail),
        const SizedBox(height: 12),
        _StatsCard(detail: detail),
        if (_isRunning(detail.workoutType)) ...[
          const SizedBox(height: 12),
          _PerformanceToggleCard(
            workoutId: detail.workoutId,
            included: detail.performanceIncluded,
          ),
        ],
        const SizedBox(height: 12),
        _RouteCard(route: detail.route),
        const SizedBox(height: 12),
        _SplitsCard(splits: detail.splits),
        const SizedBox(height: 12),
        _HeartRateZonesCard(zones: detail.hrZones),
      ],
    );
  }
}

class _HeartRateZonesCard extends StatelessWidget {
  const _HeartRateZonesCard({required this.zones});

  final List<rust.HeartRateZoneDto> zones;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxSeconds = zones.fold<int>(
      0,
      (current, zone) => zone.seconds > current ? zone.seconds : current,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite_border, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(l10n.hrZones, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            if (zones.isEmpty)
              Text(
                l10n.hrZonesEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              for (final zone in zones)
                _HrZoneRow(zone: zone, maxSeconds: maxSeconds),
          ],
        ),
      ),
    );
  }
}

class _HrZoneRow extends StatelessWidget {
  const _HrZoneRow({required this.zone, required this.maxSeconds});

  final rust.HeartRateZoneDto zone;
  final int maxSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = AppPalette.zone(context, zone.index);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              'Z${zone.index + 1}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '≤ ${zone.upperBoundBpm} bpm',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      zone.seconds <= 0 ? '0:00' : formatDuration(zone.seconds),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: maxSeconds <= 0 ? 0 : zone.seconds / maxSeconds,
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerHighest,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final start = DateTime.fromMillisecondsSinceEpoch(detail.startTimeMs);
    final distance = detail.distanceMeters;
    final hasDistance = distance != null && distance > 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  workoutTypeIcon(detail.workoutType),
                  size: 22,
                  color: workoutTypeColor(context, detail.workoutType),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    workoutTypeLabel(
                      l10n,
                      detail.workoutType,
                      customLabel: detail.customLabel,
                    ),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  formatShortDateTime(start),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  hasDistance ? formatKilometers(distance) : '--',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (hasDistance) ...[
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'km',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatDuration(
                        detail.movingSeconds ?? detail.durationSeconds,
                      ),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (hasDistance)
                      Text(
                        '${formatPace(detail.avgPaceSecPerKm)} /km',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InstantPowerCard extends StatelessWidget {
  const _InstantPowerCard({required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final power = detail.instantPower;
    final parts = <String>[
      if (detail.powerStableSeconds > 0)
        l10n.instantPowerStable(formatDuration(detail.powerStableSeconds)),
      if (detail.gapPaceSecPerKm != null)
        'GAP ${formatPace(detail.gapPaceSecPerKm)} /km',
      l10n.instantPowerConfidence(
        _confidenceLabel(l10n, detail.powerConfidence),
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bolt, size: 20, color: AppPalette.power(context)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.instantPower,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (power != null)
                  Text(
                    formatDecimal(power),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppPalette.power(context),
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (power == null)
              Text(
                l10n.instantPowerEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Text(
                parts.join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.instantPowerInfo,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _confidenceLabel(AppLocalizations l10n, String confidence) {
    return switch (confidence) {
      'high' => l10n.confidenceHigh,
      'medium' => l10n.confidenceMedium,
      _ => l10n.confidenceLow,
    };
  }
}

bool _isRunning(String type) =>
    type == 'run' || type == 'running' || type == 'treadmill';

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.detail});

  final rust.WorkoutDetailDto detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stats = <({String label, String value, Color color})>[
      (
        label: l10n.detailMovingTime,
        value: formatDuration(detail.movingSeconds),
        color: AppPalette.pace(context),
      ),
      (
        label: l10n.detailAvgHr,
        value: detail.avgHr == null ? '--' : '${detail.avgHr} bpm',
        color: AppPalette.heartRate(context),
      ),
      (
        label: l10n.detailMaxHr,
        value: detail.maxHr == null ? '--' : '${detail.maxHr} bpm',
        color: AppPalette.heartRate(context),
      ),
      (
        label: l10n.detailCadence,
        value: detail.avgCadenceSpm == null
            ? '--'
            : '${detail.avgCadenceSpm!.round()} spm',
        color: AppPalette.cadence(context),
      ),
      if (detail.avgStrideCm != null)
        (
          label: l10n.detailStride,
          value: '${detail.avgStrideCm!.round()} cm',
          color: AppPalette.cadence(context),
        ),
      if (detail.avgGroundContactMs != null)
        (
          label: l10n.detailGroundContact,
          value: '${detail.avgGroundContactMs!.round()} ms',
          color: AppPalette.cadence(context),
        ),
      if (detail.avgVerticalOscillationMm != null)
        (
          label: l10n.detailVerticalOscillation,
          value: '${detail.avgVerticalOscillationMm!.round()} mm',
          color: AppPalette.cadence(context),
        ),
      if (detail.avgVerticalRatioPct != null)
        (
          label: l10n.detailVerticalRatio,
          value: '${detail.avgVerticalRatioPct!.toStringAsFixed(1)}%',
          color: AppPalette.cadence(context),
        ),
      (
        label: l10n.detailElevation,
        value: detail.elevationGainM == null
            ? '--'
            : '${detail.elevationGainM!.round()} m',
        color: AppPalette.recovery(context),
      ),
      (
        label: l10n.detailCalories,
        value: detail.calories == null ? '--' : '${detail.calories} kcal',
        color: AppPalette.load(context),
      ),
      (
        label: l10n.detailTrainingLoad,
        value: formatDecimal(detail.trainingLoad),
        color: AppPalette.load(context),
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.detailSummary, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 520 ? 4 : 2;
                final width =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 14,
                  children: [
                    for (final stat in stats)
                      SizedBox(
                        width: width,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stat.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              stat.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: stat.color,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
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
    invalidateAnalytics(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: SwitchListTile(
        secondary: Icon(
          Icons.insights_outlined,
          color: AppPalette.power(context),
        ),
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(Icons.map_outlined, color: theme.colorScheme.primary),
            title: Text(l10n.detailRoute),
            trailing: widget.route.isEmpty || _showMap
                ? null
                : FilledButton.tonal(
                    onPressed: () => setState(() => _showMap = true),
                    child: Text(l10n.detailShowMap),
                  ),
          ),
          if (widget.route.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.detailNoRoute,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else if (!_showMap)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.detailMapPrivacy,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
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
    return Stack(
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
                      color: theme.colorScheme.primary,
                    ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 6,
          bottom: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: .8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                '© OpenStreetMap contributors',
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SplitsCard extends StatelessWidget {
  const _SplitsCard({required this.splits});

  final List<rust.WorkoutSplitDto> splits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.detailSplits, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (splits.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  l10n.detailNoSplits,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const SizedBox(width: 76),
                    Expanded(
                      child: Text(
                        l10n.detailPace,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 62,
                      child: Text(
                        l10n.detailAvgHr,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(
                        l10n.detailElevation,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final split in splits)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 76,
                        child: Text(
                          split.partial
                              ? '${formatKilometers(split.distanceMeters, digits: 2)} km'
                              : l10n.detailSplitLabel(split.index),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${formatPace(split.paceSecPerKm)} /km',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppPalette.pace(context),
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 62,
                        child: Text(
                          split.avgHr == null ? '--' : '${split.avgHr}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalette.heartRate(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 68,
                        child: Text(
                          split.elevationGainM == null
                              ? '--'
                              : '+${split.elevationGainM!.round()} m',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalette.recovery(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
