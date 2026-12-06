import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final gap = AppSpace.sectionOf(context);
    final stats = ref
        .watch(periodStatsProvider((period: _period, offset: _offset)))
        .asData
        ?.value;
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
    final headStyle = theme.textTheme.labelMedium?.copyWith(
      color: tones.textMuted,
    );

    return PageScaffold(
      title: l10n.statisticsTitle,
      embedded: widget.embedded,
      body: PageBody(
        children: [
          StaggerIn(
            index: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<String>(
                        expandedInsets: EdgeInsets.zero,
                        showSelectedIcon: false,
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
                    const SizedBox(width: 12),
                    IconButton(
                      tooltip: l10n.previousPeriod,
                      onPressed: stats?.hasPrevious == true
                          ? () => setState(() => _offset -= 1)
                          : null,
                      icon: const Icon(Icons.chevron_left, size: 20),
                    ),
                    IconButton(
                      onPressed: stats?.hasNext == true
                          ? () => setState(() => _offset += 1)
                          : null,
                      icon: const Icon(Icons.chevron_right, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _rangeLabel(context, stats),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 距离 / 时长切换：窄屏上给固定宽度并均分，不和左边的日期抢空间。
                    SizedBox(
                      width: 148,
                      child: SegmentedButton<bool>(
                        expandedInsets: EdgeInsets.zero,
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity(horizontal: -2),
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
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: gap),
          StaggerIn(
            index: 1,
            child: Panel(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(chartTitle, style: headStyle),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: !hasChartData
                        ? const ChartEmpty(height: 220)
                        : TrendBarChart(
                            points: points,
                            height: chartHeight(
                              context,
                              compact: 220,
                              wide: 320,
                            ),
                            color: color.withValues(alpha: .75),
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
          StaggerIn(index: 2, child: _SummaryPanel(stats: stats)),
          if (stats != null) ...[
            SizedBox(height: gap),
            RunningReviewPanel(
              range: _runningReviewRange(stats),
              showIntensity: false,
            ),
          ],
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

/// 本期统计：六个数字，都是文字色。
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.stats});

  final rust.PeriodStatsDto? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = stats;
    return Panel(
      header: PanelHeader(
        title: l10n.statisticsSummary,
        trailing: Text(
          l10n.statisticsCount(data?.workouts ?? 0),
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatGrid(
            items: [
              (l10n.currentPower, formatDecimal(data?.currentPower)),
              (
                l10n.statisticsDistance,
                data == null
                    ? '--'
                    : '${formatKilometers(data.distanceMeters)} km',
              ),
              (
                l10n.averagePace,
                data == null ? '--' : '${formatPace(data.avgPaceSecPerKm)}/km',
              ),
              (
                l10n.detailTrainingLoad,
                formatDecimal(data?.trainingLoad, digits: 0),
              ),
              (
                l10n.detailDuration,
                data == null ? '--' : formatDuration(data.movingSeconds),
              ),
              (
                l10n.detailAvgHr,
                data?.avgHr == null ? '--' : '${data!.avgHr!.round()} bpm',
              ),
            ],
          ),
          if (data != null && data.workouts == 0) ...[
            const SizedBox(height: 12),
            Text(
              l10n.statisticsEmpty,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppTones.of(context).textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
