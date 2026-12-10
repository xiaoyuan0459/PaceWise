import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 深色运动摘要面板：紧贴地图下方，3×3 核心指标网格，支持展开更多技术指标与直达 AI 复盘。
class WorkoutHeroMetricsSheet extends StatefulWidget {
  const WorkoutHeroMetricsSheet({
    required this.detail,
    required this.isRun,
    this.topPadding = 0,
    this.roundedBottom = false,
    this.onJumpToAnalysis,
    super.key,
  });

  final rust.WorkoutDetailDto detail;
  final bool isRun;
  final double topPadding;
  final bool roundedBottom;
  final VoidCallback? onJumpToAnalysis;

  @override
  State<WorkoutHeroMetricsSheet> createState() =>
      _WorkoutHeroMetricsSheetState();
}

class _WorkoutHeroMetricsSheetState extends State<WorkoutHeroMetricsSheet> {
  bool _expanded = false;

  void _showPowerInfo(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.instantPower),
        content: Text(l10n.instantPowerInfo),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final detail = widget.detail;
    final start = DateTime.fromMillisecondsSinceEpoch(detail.startTimeMs);
    final distance = detail.distanceMeters;
    final hasDistance = distance != null && distance > 0;
    final pace = detail.avgPaceSecPerKm;
    final duration = formatDuration(
      detail.movingSeconds ?? detail.durationSeconds,
    );
    final power = detail.instantPower;
    final confidence = switch (detail.powerConfidence) {
      'high' => l10n.confidenceHigh,
      'medium' => l10n.confidenceMedium,
      _ => l10n.confidenceLow,
    };

    final trackTones = AppTones.dark();
    final surface = tones.isDark ? tones.sidebar : trackTones.card;
    final fgPrimary = trackTones.textPrimary;
    final fgMuted = trackTones.textSecondary;
    final emerald = trackTones.accentInk;
    final hairline = trackTones.hairline;

    final extraMetrics = <({String label, String value})>[
      (
        label: l10n.detailMaxHr,
        value: detail.maxHr == null ? '--' : '${detail.maxHr} bpm',
      ),
      (
        label: l10n.detailMovingTime,
        value: formatDuration(detail.movingSeconds),
      ),
      (
        label: l10n.detailCalories,
        value: detail.calories == null ? '--' : '${detail.calories} kcal',
      ),
      if (detail.gapPaceSecPerKm != null)
        (label: 'GAP', value: '${formatPace(detail.gapPaceSecPerKm)}/km'),
      if (detail.powerStableSeconds > 0)
        (
          label: l10n.detailStableSegment,
          value: formatDuration(detail.powerStableSeconds),
        ),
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
      if (detail.elevationLossM != null)
        (
          label: l10n.detailElevationLoss,
          value: '${detail.elevationLossM!.round()} m',
        ),
      if (detail.aerobicEfficiency != null)
        (
          label: l10n.detailAerobicEfficiency,
          value: formatDecimal(detail.aerobicEfficiency, digits: 2),
        ),
    ];

    Widget cell(
      String label,
      String value, {
      Color? valueColor,
      bool hero = false,
      VoidCallback? onInfo,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style:
                      (hero
                              ? theme.textTheme.headlineMedium
                              : theme.textTheme.titleLarge)
                          ?.copyWith(
                            fontSize: hero ? 32 : 21,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: value == '--'
                                ? fgMuted
                                : valueColor ?? fgPrimary,
                          ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fgMuted,
                      ),
                    ),
                  ),
                  if (onInfo != null) ...[
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: onInfo,
                      borderRadius: BorderRadius.circular(10),
                      child: Icon(Icons.help_outline, size: 13, color: fgMuted),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    }

    final extraRows = <List<({String label, String value})>>[];
    for (var i = 0; i < extraMetrics.length; i += 3) {
      extraRows.add(
        extraMetrics.sublist(
          i,
          i + 3 > extraMetrics.length ? extraMetrics.length : i + 3,
        ),
      );
    }

    final sheet = Material(
      color: surface,
      child: Padding(
        padding: EdgeInsets.only(top: widget.topPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: emerald.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      workoutTypeIcon(detail.workoutType),
                      size: 17,
                      color: emerald,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      workoutTypeLabel(
                        l10n,
                        detail.workoutType,
                        customLabel: detail.customLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: fgPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      formatWorkoutDateTime(
                        start,
                        weekday: weekdayShortLabel(l10n, start.weekday),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fgMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      cell(
                        l10n.instantPower,
                        formatDecimal(power),
                        onInfo: () => _showPowerInfo(context, l10n),
                      ),
                      cell(
                        hasDistance
                            ? '${l10n.statisticsDistance} (km)'
                            : l10n.detailDuration,
                        hasDistance ? formatKilometers(distance) : duration,
                        valueColor: emerald,
                        hero: true,
                      ),
                      cell('${l10n.detailPace} (/km)', formatPace(pace)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      cell(
                        l10n.detailTrainingLoad,
                        formatDecimal(detail.trainingLoad, digits: 0),
                      ),
                      cell(l10n.detailDuration, duration),
                      cell(
                        '${l10n.detailAvgHr} (bpm)',
                        detail.avgHr == null ? '--' : '${detail.avgHr}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      cell(
                        l10n.detailElevation,
                        detail.elevationGainM == null
                            ? '--'
                            : '${detail.elevationGainM!.round()} m',
                      ),
                      cell(
                        l10n.detailStride,
                        detail.avgStrideCm == null
                            ? '--'
                            : '${detail.avgStrideCm!.round()} cm',
                      ),
                      cell(
                        l10n.detailCadence,
                        detail.avgCadenceSpm == null
                            ? '--'
                            : '${detail.avgCadenceSpm!.round()} spm',
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: AppMotion.resolve(context, AppMotion.base),
                    curve: AppMotion.curve,
                    alignment: Alignment.topCenter,
                    child: !_expanded
                        ? const SizedBox.shrink()
                        : Column(
                            children: [
                              for (final row in extraRows) ...[
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    for (var c = 0; c < 3; c++)
                                      c < row.length
                                          ? cell(row[c].label, row[c].value)
                                          : const Expanded(
                                              child: SizedBox.shrink(),
                                            ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    power == null
                        ? l10n.instantPowerEmpty
                        : '${l10n.instantPowerConfidence(confidence)} · ${l10n.instantPowerInfo}',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: fgMuted,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _expanded
                                ? Icons.keyboard_double_arrow_up_rounded
                                : Icons.keyboard_double_arrow_down_rounded,
                            size: 16,
                            color: fgMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _expanded
                                ? l10n.detailHideMoreMetrics
                                : l10n.detailShowMoreMetrics,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: fgMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.isRun && widget.onJumpToAnalysis != null) ...[
              Container(height: 1, color: emerald.withValues(alpha: .45)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onJumpToAnalysis,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_outlined,
                          size: 16,
                          color: emerald,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.detailViewAiAndQuality,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: fgPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 18, color: fgMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (!widget.roundedBottom) return sheet;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.panel),
      ),
      child: sheet,
    );
  }
}

/// 配速标尺卡：显示当前训练平均配速落在训练配速区间的对应位置。
class WorkoutPaceRulerCard extends StatelessWidget {
  const WorkoutPaceRulerCard({
    required this.zones,
    required this.avgPaceSecPerKm,
    super.key,
  });

  final List<rust.TrainingPaceZoneDto> zones;
  final double? avgPaceSecPerKm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(
        title: l10n.paceZones,
        icon: Icons.speed_rounded,
        iconColor: AppPalette.pace(context),
      ),
      child: PaceRuler(zones: paceZoneMarks(zones), markerSec: avgPaceSecPerKm),
    );
  }
}

class PerformanceToggleCard extends ConsumerStatefulWidget {
  const PerformanceToggleCard({
    required this.workoutId,
    required this.included,
    super.key,
  });

  final String workoutId;
  final bool included;

  @override
  ConsumerState<PerformanceToggleCard> createState() =>
      _PerformanceToggleCardState();
}

class _PerformanceToggleCardState extends ConsumerState<PerformanceToggleCard> {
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
