import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 全出血轨迹主图：默认本机离线点阵底图，标出起点、终点和整公里桩；
/// 只有用户点击「显示地图」后才加载 OpenStreetMap 在线底图。
class WorkoutRouteHero extends StatefulWidget {
  const WorkoutRouteHero({
    required this.route,
    this.topInset = 0,
    this.compactHeight = 300,
    this.rounded = false,
    super.key,
  });

  final List<rust.RoutePointDto> route;
  final double topInset;
  final double compactHeight;
  final bool rounded;

  @override
  State<WorkoutRouteHero> createState() => _WorkoutRouteHeroState();
}

class _WorkoutRouteHeroState extends State<WorkoutRouteHero> {
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final targetHeight = _showMap
        ? math.max(widget.compactHeight, 350.0)
        : widget.compactHeight;

    final mapBody = AnimatedContainer(
      duration: AppMotion.resolve(context, AppMotion.base),
      curve: AppMotion.curve,
      height: targetHeight,
      color: tones.raised,
      child: Stack(
        children: [
          if (!_showMap)
            Positioned.fill(
              child: CustomPaint(
                painter: _CartographicGridPainter(
                  dotColor: tones.textMuted.withValues(alpha: .16),
                  lineColor: tones.hairline,
                ),
              ),
            ),
          Positioned.fill(
            child: RepaintBoundary(
              child: _RouteMap(
                route: widget.route,
                showTiles: _showMap,
                topPadding: widget.topInset + 28,
                bottomPadding: _showMap ? 32 : 52,
              ),
            ),
          ),
          Positioned(
            top: widget.topInset + 10,
            right: 12,
            child: ClipRRect(
              borderRadius: AppRadius.controlRadius,
              child: BackdropFilter(
                enabled: !_showMap,
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: Material(
                  color: tones.card.withValues(alpha: tones.isDark ? .84 : .88),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.controlRadius,
                    side: BorderSide(color: tones.hairlineStrong),
                  ),
                  child: InkWell(
                    borderRadius: AppRadius.controlRadius,
                    onTap: () => setState(() => _showMap = !_showMap),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpace.touchTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showMap ? LucideIcons.route : LucideIcons.map,
                              size: 16,
                              color: tones.textPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _showMap
                                  ? l10n.detailOfflineRoute
                                  : l10n.detailShowMap,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: tones.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!_showMap)
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tones.card.withValues(alpha: .90),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tones.hairline),
                  ),
                  child: Text(
                    l10n.detailMapPrivacy,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tones.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            )
          else
            Positioned(
              right: 10,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tones.card.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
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

    if (!widget.rounded) return mapBody;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.panel),
      ),
      child: mapBody,
    );
  }
}

/// 轨迹卡：保留紧凑卡片形态供独立复用。
class WorkoutRouteCard extends StatefulWidget {
  const WorkoutRouteCard({required this.route, super.key});

  final List<rust.RoutePointDto> route;

  @override
  State<WorkoutRouteCard> createState() => _WorkoutRouteCardState();
}

class _WorkoutRouteCardState extends State<WorkoutRouteCard> {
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
        icon: Icons.route_rounded,
        iconColor: AppPalette.distance(context),
        trailing: TextButton.icon(
          onPressed: () => setState(() => _showMap = !_showMap),
          icon: Icon(
            _showMap ? Icons.polyline_outlined : Icons.map_outlined,
            size: 16,
          ),
          label: Text(_showMap ? l10n.detailOfflineRoute : l10n.detailShowMap),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedCrossFade(
            duration: AppMotion.resolve(context, AppMotion.base),
            sizeCurve: AppMotion.curve,
            crossFadeState: _showMap
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                l10n.detailMapPrivacy,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
          AnimatedContainer(
            duration: AppMotion.resolve(context, AppMotion.base),
            curve: AppMotion.curve,
            height: _showMap ? 280 : 164,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(15),
              ),
              child: RepaintBoundary(
                child: _RouteMap(
                  route: widget.route,
                  showTiles: _showMap,
                  topPadding: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({
    required this.route,
    required this.showTiles,
    required this.topPadding,
    this.bottomPadding = 32,
  });

  final List<rust.RoutePointDto> route;
  final bool showTiles;
  final double topPadding;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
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
    final kmMarkers = _computeKmMarkers(segments);
    final bounds = points.length > 1 ? LatLngBounds.fromPoints(points) : null;
    // GPS 卡在一个点时包围盒是零面积，直接 fit 会算出无效的缩放级别。
    final hasSpread =
        bounds != null &&
        ((bounds.north - bounds.south).abs() > 1e-7 ||
            (bounds.east - bounds.west).abs() > 1e-7);
    final options = MapOptions(
      initialCenter: points.first,
      initialZoom: 15,
      initialCameraFit: hasSpread
          ? CameraFit.bounds(
              bounds: bounds,
              padding: EdgeInsets.fromLTRB(32, topPadding, 32, bottomPadding),
            )
          : null,
      backgroundColor: showTiles ? tones.raised : Colors.transparent,
      interactionOptions: InteractionOptions(
        flags: showTiles
            ? InteractiveFlag.all & ~InteractiveFlag.rotate
            : InteractiveFlag.none,
      ),
    );
    final casingColor = (showTiles ? Colors.white : tones.card).withValues(
      alpha: .82,
    );
    return FlutterMap(
      key: ValueKey(showTiles),
      options: options,
      children: [
        if (showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.zeppbridge.pacebridge',
          ),
        PolylineLayer(
          polylines: [
            for (final segment in segments)
              if (segment.length > 1)
                Polyline(points: segment, strokeWidth: 7, color: casingColor),
            for (final segment in segments)
              if (segment.length > 1)
                Polyline(points: segment, strokeWidth: 4, color: tones.accent),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final km in kmMarkers)
              Marker(
                point: km.point,
                width: 26,
                height: 20,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2937),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF34D399),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '${km.km}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
            Marker(
              point: points.first,
              width: 24,
              height: 24,
              child: Container(
                decoration: BoxDecoration(
                  color: tones.positive,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
            if (points.length > 1)
              Marker(
                point: points.last,
                width: 24,
                height: 24,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  List<({int km, LatLng point})> _computeKmMarkers(
    List<List<LatLng>> segments,
  ) {
    const distance = Distance();
    final markers = <({int km, LatLng point})>[];
    var cumulativeM = 0.0;
    var nextKm = 1;
    for (final segment in segments) {
      for (var i = 1; i < segment.length; i++) {
        final prev = segment[i - 1];
        final curr = segment[i];
        final stepM = distance.as(LengthUnit.Meter, prev, curr);
        if (stepM <= 0) continue;
        final prevM = cumulativeM;
        cumulativeM += stepM;
        while (cumulativeM >= nextKm * 1000.0) {
          final ratio = ((nextKm * 1000.0) - prevM) / stepM;
          final lat = prev.latitude + (curr.latitude - prev.latitude) * ratio;
          final lon =
              prev.longitude + (curr.longitude - prev.longitude) * ratio;
          markers.add((km: nextKm, point: LatLng(lat, lon)));
          nextKm++;
        }
      }
    }
    final totalKm = (cumulativeM / 1000.0).floor();
    final step = totalKm <= 12
        ? 1
        : totalKm <= 26
        ? 2
        : 5;
    if (step == 1) return markers;
    return [
      for (final marker in markers)
        if (marker.km % step == 0) marker,
    ];
  }
}

class _CartographicGridPainter extends CustomPainter {
  const _CartographicGridPainter({
    required this.dotColor,
    required this.lineColor,
  });

  final Color dotColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const step = 28.0;
    final linePaint = Paint()
      ..color = lineColor.withValues(alpha: .45)
      ..strokeWidth = 0.8;
    for (var x = step; x < size.width; x += step * 2) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (var y = step; y < size.height; y += step * 2) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final dotPaint = Paint()..color = dotColor;
    for (var x = step; x < size.width; x += step) {
      for (var y = step; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CartographicGridPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor || oldDelegate.lineColor != lineColor;
}
