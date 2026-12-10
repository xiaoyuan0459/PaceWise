import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show PersonalRecordsPanel;
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/running_review.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 自然周 / 月 / 年 / 全部的运动统计。
///
/// 和「对比」页的滚动窗口不同：这里按日历切周期，周从周一开始，月是自然月，
/// 年从 1 月 1 日开始。图表可以切换距离和时长。
class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  String _period = 'week';
  int _offset = 0;
  bool _showDistance = true;
  String _sport = 'running';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final gap = AppSpace.sectionOf(context);
    final running = _sport == 'running';
    final query = (period: _period, offset: _offset);
    final data = running
        ? ref.watch(periodStatsProvider(query))
        : ref.watch(
            sportPeriodStatsProvider((
              period: _period,
              offset: _offset,
              sport: _sport,
            )),
          );
    final stats = data.asData?.value;
    final records = running
        ? ref.watch(personalRecordsProvider).asData?.value
        : null;
    final buckets = stats?.buckets ?? const <rust.PeriodBucketDto>[];
    final points = [
      for (final bucket in buckets)
        ChartPoint(
          date: DateTime.parse(bucket.start),
          value: _showDistance
              ? bucket.distanceMeters / 1000
              : bucket.movingSeconds / 60,
        ),
    ];
    final hasChartData = points.any((point) => point.value > 0);
    final color = _showDistance
        ? AppPalette.distance(context)
        : AppPalette.pace(context);
    final chartTitle = _showDistance
        ? l10n.statisticsDistanceChart
        : l10n.statisticsDurationChart;

    return PageScaffold(
      title: l10n.statisticsTitle,
      embedded: widget.embedded,
      body: PageBody(
        onRefresh: () async {
          invalidateAnalytics(ref);
        },
        children: [
          StaggerIn(
            index: 0,
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      expandedInsets: EdgeInsets.zero,
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity(vertical: -2),
                      ),
                      segments: [
                        ButtonSegment(
                          value: 'week',
                          label: Text(l10n.statisticsWeek),
                        ),
                        ButtonSegment(
                          value: 'month',
                          label: Text(l10n.statisticsMonth),
                        ),
                        ButtonSegment(
                          value: 'year',
                          label: Text(l10n.statisticsYear),
                        ),
                        ButtonSegment(
                          value: 'all',
                          label: Text(l10n.statisticsAll),
                        ),
                      ],
                      selected: {_period},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _period = selection.first;
                          _offset = 0;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      IconButton(
                        tooltip: l10n.previousPeriod,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: stats?.hasPrevious == true
                            ? () => setState(() => _offset -= 1)
                            : null,
                        icon: const Icon(Icons.chevron_left, size: 20),
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _rangeLabel(context, stats),
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .nextPageTooltip,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: stats?.hasNext == true
                            ? () => setState(() => _offset += 1)
                            : null,
                        icon: const Icon(Icons.chevron_right, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final sportPicker = InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.statisticsSport,
                          fillColor: tones.raised,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sport,
                            isDense: true,
                            isExpanded: true,
                            items: [
                              DropdownMenuItem(
                                value: 'running',
                                child: Text(l10n.workoutTypeRun),
                              ),
                              DropdownMenuItem(
                                value: 'all',
                                child: Text(l10n.workoutFilterAllTypes),
                              ),
                              for (final sport in [
                                'ride',
                                'swim',
                                'walk',
                                'strength',
                                'hike',
                              ])
                                DropdownMenuItem(
                                  value: sport,
                                  child: Text(workoutTypeLabel(l10n, sport)),
                                ),
                            ],
                            onChanged: (sport) {
                              if (sport == null) return;
                              setState(() {
                                _sport = sport;
                                _offset = 0;
                              });
                            },
                          ),
                        ),
                      );
                      final measurePicker = SegmentedButton<bool>(
                        expandedInsets: EdgeInsets.zero,
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity(
                            horizontal: -2,
                            vertical: -2,
                          ),
                        ),
                        segments: [
                          ButtonSegment(
                            value: true,
                            label: Text(l10n.statisticsDistance),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text(l10n.statisticsDuration),
                          ),
                        ],
                        selected: {_showDistance},
                        onSelectionChanged: (selection) {
                          setState(() => _showDistance = selection.first);
                        },
                      );
                      if (constraints.maxWidth < 288 ||
                          MediaQuery.textScalerOf(context).scale(14) > 18) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            sportPicker,
                            const SizedBox(height: 8),
                            measurePicker,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: sportPicker),
                          const SizedBox(width: 8),
                          SizedBox(width: 144, child: measurePicker),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          StaggerIn(
            index: 1,
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ToneIconBadge(
                        icon: _showDistance
                            ? Icons.bar_chart_rounded
                            : Icons.timer_outlined,
                        color: color,
                        size: 28,
                        iconSize: 16,
                        radius: 8,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          chartTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AnimatedContentSwap(
                    child: !hasChartData
                        ? ChartEmpty(
                            key: ValueKey(
                              'empty-$_period-$_offset-$_sport-$_showDistance',
                            ),
                            height: 120,
                          )
                        : TrendBarChart(
                            key: ValueKey(
                              'bar-$_period-$_offset-$_sport-$_showDistance',
                            ),
                            points: points,
                            height: chartHeight(
                              context,
                              compact: 184,
                              wide: 300,
                            ),
                            color: color,
                            valueFormatter: _showDistance
                                ? (value) => '${formatDecimal(value)} km'
                                : (value) =>
                                      '${formatDecimal(value, digits: 0)} min',
                            axisLabelFormatter: (date) =>
                                _bucketLabel(context, stats, date),
                          ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: gap),
          StaggerIn(
            index: 2,
            child: AnimatedSwitcher(
              duration: AppMotion.resolve(context, AppMotion.switchContent),
              child: _SummaryPanel(
                key: ValueKey('$_period:$_offset:$_sport'),
                stats: stats,
                running: running,
              ),
            ),
          ),
          if (records != null && records.records.isNotEmpty) ...[
            SizedBox(height: gap),
            PersonalRecordsPanel(records: records.records),
          ],
          if (running && stats != null) ...[
            SizedBox(height: gap),
            RunningReviewPanel(range: _runningReviewRange(stats)),
          ],
          if (running) ...[
            const SizedBox(height: AppSpace.item),
            Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: tones.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.statisticsLoadNote,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  ({String from, String to}) _runningReviewRange(rust.PeriodStatsDto stats) {
    final end = DateTime.parse(stats.end);
    final earliest = DateTime(end.year, end.month, end.day - 365);
    final from = DateTime.parse(stats.start);
    return (
      from: from.isBefore(earliest) ? formatIsoDate(earliest) : stats.start,
      to: stats.end,
    );
  }

  String _rangeLabel(BuildContext context, rust.PeriodStatsDto? stats) {
    final l10n = AppLocalizations.of(context);
    if (_period == 'all') return l10n.statisticsAllTime;
    if (stats == null) return '--';
    final start = DateTime.parse(stats.start);
    final end = DateTime.parse(stats.end);
    if (_period == 'month') return _monthLabel(context, start);
    if (_period == 'year') return '${start.year}';
    if (Localizations.localeOf(context).languageCode == 'zh') {
      final endMonth = end.month == start.month ? '' : '${end.month}月';
      return '${start.year}年${start.month}月${start.day}日 - $endMonth${end.day}日';
    }
    return '${_monthShort[start.month - 1]} ${start.day} - '
        '${_monthShort[end.month - 1]} ${end.day}, ${start.year}';
  }

  String _bucketLabel(
    BuildContext context,
    rust.PeriodStatsDto? stats,
    DateTime date,
  ) {
    final language = Localizations.localeOf(context).languageCode;
    return switch (stats?.granularity) {
      'month' =>
        language == 'zh' ? '${date.month}月' : _monthShort[date.month - 1],
      'year' => '${date.year}',
      _ => formatShortDate(date),
    };
  }

  String _monthLabel(BuildContext context, DateTime date) {
    final language = Localizations.localeOf(context).languageCode;
    return language == 'zh'
        ? '${date.year}年${date.month}月'
        : '${_monthShort[date.month - 1]} ${date.year}';
  }
}

const _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.stats, required this.running, super.key});

  final rust.PeriodStatsDto? stats;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final data = stats;
    final items = <({String label, String value, String? unit, bool accent})>[
      if (running)
        (
          label: l10n.currentPower,
          value: formatDecimal(data?.currentPower),
          unit: null,
          accent: true,
        ),
      (
        label: l10n.statisticsDistance,
        value: data == null ? '--' : formatKilometers(data.distanceMeters),
        unit: data == null ? null : 'km',
        accent: false,
      ),
      if (running || data?.avgPaceSecPerKm != null)
        (
          label: l10n.averagePace,
          value: data == null ? '--' : formatPace(data.avgPaceSecPerKm),
          unit: data == null ? null : '/km',
          accent: false,
        ),
      if (running)
        (
          label: l10n.detailTrainingLoad,
          value: formatDecimal(data?.trainingLoad, digits: 0),
          unit: null,
          accent: false,
        ),
      (
        label: l10n.detailDuration,
        value: data == null ? '--' : formatDuration(data.movingSeconds),
        unit: null,
        accent: false,
      ),
      (
        label: l10n.detailAvgHr,
        value: data?.avgHr == null ? '--' : '${data!.avgHr!.round()}',
        unit: data?.avgHr == null ? null : 'bpm',
        accent: false,
      ),
    ];

    return Panel(
      header: PanelHeader(
        title: l10n.statisticsSummary,
        icon: Icons.insights_rounded,
        iconColor: tones.accentInk,
        trailing: TonePill(
          label: running
              ? l10n.statisticsCount(data?.workouts ?? 0)
              : l10n.workoutsCount(data?.workouts ?? 0),
          color: tones.accentInk,
          compact: true,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns =
                  (constraints.maxWidth >= 280 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18)
                  ? 3
                  : 2;
              final rows =
                  <
                    List<
                      ({String label, String value, String? unit, bool accent})
                    >
                  >[];
              for (var i = 0; i < items.length; i += columns) {
                rows.add(
                  items.sublist(
                    i,
                    i + columns > items.length ? items.length : i + columns,
                  ),
                );
              }
              return Column(
                children: [
                  for (var r = 0; r < rows.length; r++) ...[
                    if (r > 0) const Divider(height: 20),
                    Row(
                      children: [
                        for (var c = 0; c < columns; c++)
                          Expanded(
                            child: c < rows[r].length
                                ? _SummaryCell(
                                    label: rows[r][c].label,
                                    value: rows[r][c].value,
                                    unit: rows[r][c].unit,
                                    accent: rows[r][c].accent,
                                  )
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          if (data != null && data.workouts == 0) ...[
            const SizedBox(height: 12),
            Text(
              running ? l10n.statisticsEmpty : l10n.statisticsSportEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tones.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.value,
    this.unit,
    this.accent = false,
  });

  final String label;
  final String value;
  final String? unit;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final muted = value == '--';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: muted
                          ? tones.textMuted
                          : accent
                          ? tones.accentInk
                          : tones.textPrimary,
                    ),
                  ),
                ),
              ),
              if (unit != null && !muted) ...[
                SizedBox(width: unit!.startsWith('/') ? 1 : 3),
                Text(
                  unit!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(color: tones.textMuted),
          ),
        ],
      ),
    );
  }
}
