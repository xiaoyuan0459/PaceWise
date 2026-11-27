import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';

/// 自然周 / 月 / 年 / 全部的运动统计。
///
/// 和「对比」页的滚动窗口不同：这里按日历切周期，周从周一开始，月是自然月，
/// 年从 1 月 1 日开始。图表可以切换距离和时长。
class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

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
    final scheme = theme.colorScheme;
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statisticsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'week', label: Text(l10n.statisticsWeek)),
                ButtonSegment(
                  value: 'month',
                  label: Text(l10n.statisticsMonth),
                ),
                ButtonSegment(value: 'year', label: Text(l10n.statisticsYear)),
                ButtonSegment(value: 'all', label: Text(l10n.statisticsAll)),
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
                onPressed: stats?.hasPrevious == true
                    ? () => setState(() => _offset -= 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _rangeLabel(context, stats),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                onPressed: stats?.hasNext == true
                    ? () => setState(() => _offset += 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _showDistance
                      ? l10n.statisticsDistanceChart
                      : l10n.statisticsDurationChart,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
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
            ],
          ),
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: !hasChartData
                  ? const ChartEmpty()
                  : TrendBarChart(
                      points: points,
                      height: 168,
                      color: _showDistance
                          ? AppPalette.distance(context)
                          : AppPalette.pace(context),
                      valueFormatter: _showDistance
                          ? (value) => '${formatDecimal(value)} km'
                          : (value) => '${formatDecimal(value, digits: 0)} min',
                      axisLabelFormatter: (date) =>
                          _bucketLabel(context, stats, date),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          _SummaryCard(stats: stats),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.statisticsLoadNote,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});

  final rust.PeriodStatsDto? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stats = this.stats;
    final onContainer = scheme.onPrimaryContainer;
    final tiles = <({String label, String value, Color color})>[
      (
        label: l10n.currentPower,
        value: formatDecimal(stats?.currentPower),
        color: AppPalette.power(context),
      ),
      (
        label: l10n.statisticsDistance,
        value: stats == null
            ? '--'
            : '${formatKilometers(stats.distanceMeters)} km',
        color: AppPalette.distance(context),
      ),
      (
        label: l10n.averagePace,
        value: stats == null
            ? '--'
            : '${formatPace(stats.avgPaceSecPerKm)} /km',
        color: AppPalette.pace(context),
      ),
      (
        label: l10n.detailTrainingLoad,
        value: formatDecimal(stats?.trainingLoad),
        color: AppPalette.load(context),
      ),
      (
        label: l10n.detailDuration,
        value: stats == null ? '--' : formatDuration(stats.movingSeconds),
        color: AppPalette.recovery(context),
      ),
      (
        label: l10n.detailAvgHr,
        value: stats?.avgHr == null ? '--' : '${stats!.avgHr!.round()} bpm',
        color: AppPalette.heartRate(context),
      ),
    ];
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.statisticsSummary,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: onContainer,
                    ),
                  ),
                ),
                Text(
                  l10n.statisticsCount(stats?.workouts ?? 0),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: onContainer.withValues(alpha: .8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 560 ? 6 : 3;
                final width =
                    (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 16,
                  children: [
                    for (final tile in tiles)
                      SizedBox(
                        width: width,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tile.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: onContainer.withValues(alpha: .75),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tile.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: tile.value == '--'
                                    ? onContainer.withValues(alpha: .7)
                                    : tile.color,
                                fontWeight: FontWeight.w700,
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
            if (stats != null && stats.workouts == 0) ...[
              const SizedBox(height: 12),
              Text(
                l10n.statisticsEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: onContainer.withValues(alpha: .8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
