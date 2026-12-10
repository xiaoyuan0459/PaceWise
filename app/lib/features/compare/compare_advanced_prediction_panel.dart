import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/features/compare/compare_helpers.dart';
import 'package:pacebridge/features/compare/compare_predictions_panels.dart';
import 'package:pacebridge/features/compare/compare_summary_panels.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

class ComparePowerHistoryPanel extends StatelessWidget {
  const ComparePowerHistoryPanel({
    required this.points,
    required this.showChart,
    required this.onChanged,
    super.key,
  });

  final List<rust.TrendPointDto> points;
  final bool showChart;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final material = MaterialLocalizations.of(context);
    final monthly = _monthlyAverages(points);
    return Panel(
      header: PanelHeader(
        title: l10n.powerHistoryTitle,
        subtitle: l10n.powerHistoryNote,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: true, label: Text(l10n.powerHistoryChart)),
                ButtonSegment(value: false, label: Text(l10n.powerHistoryList)),
              ],
              selected: {showChart},
              onSelectionChanged: (value) => onChanged(value.first),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedContentSwap(
            child: points.length < 2
                ? Text(
                    l10n.powerHistoryEmpty,
                    key: const ValueKey('history-empty'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tones.textSecondary,
                    ),
                  )
                : showChart
                ? TrendLineChart(
                    key: const ValueKey('history-chart'),
                    points: [
                      for (final point in points)
                        ChartPoint(
                          date: DateTime.parse(point.date),
                          value: point.value,
                        ),
                    ],
                    smooth: true,
                    height: chartHeight(context, compact: 180, wide: 220),
                    color: AppPalette.power(context),
                    valueFormatter: formatDecimal,
                  )
                : Column(
                    key: const ValueKey('history-list'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.powerHistoryMonthlyAverage,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: tones.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RowList(
                        children: [
                          for (final item in monthly)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                material.formatMonthYear(
                                  DateTime(item.month.year, item.month.month),
                                ),
                              ),
                              trailing: Text(
                                formatDecimal(item.value),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<({DateTime month, double value})> _monthlyAverages(
    List<rust.TrendPointDto> source,
  ) {
    final grouped = <String, List<double>>{};
    for (final point in source) {
      final date = DateTime.parse(point.date);
      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []).add(point.value);
    }
    final keys = grouped.keys.toList()..sort();
    return [
      for (final key in keys)
        (
          month: DateTime.parse('$key-01'),
          value:
              grouped[key]!.fold<double>(0, (sum, value) => sum + value) /
              grouped[key]!.length,
        ),
    ];
  }
}

class CompareAdvancedPredictionPanel extends StatelessWidget {
  const CompareAdvancedPredictionPanel({required this.predictions, super.key});

  final List<rust.RacePredictionDto> predictions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      header: PanelHeader(title: l10n.advancedPredictionTitle),
      child: predictions.isEmpty
          ? Text(l10n.racePredictionEmpty)
          : Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.timeline, size: 18),
                label: Text(l10n.advancedPredictionOpen),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  useSafeArea: true,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (context) => Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: FractionallySizedBox(
                      heightFactor: .9,
                      child: PageBody(
                        children: [
                          _AdvancedPredictionBody(predictions: predictions),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _AdvancedPredictionBody extends ConsumerStatefulWidget {
  const _AdvancedPredictionBody({required this.predictions});

  final List<rust.RacePredictionDto> predictions;

  @override
  ConsumerState<_AdvancedPredictionBody> createState() =>
      _AdvancedPredictionBodyState();
}

class _AdvancedPredictionBodyState
    extends ConsumerState<_AdvancedPredictionBody> {
  double? _distance;
  String _target = '';
  int _historyDays = 90;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final predictions = widget.predictions;
    final prediction = predictions.firstWhere(
      (value) => value.distanceMeters == _distance,
      orElse: () => predictions.first,
    );
    final target = parseDuration(_target.trim());
    final goal = target ?? prediction.timeSeconds;
    final today = DateTime.now();
    final from = DateTime(
      today.year,
      today.month,
      today.day - _historyDays + 1,
    );
    final races =
        ref.watch(racePlansProvider).asData?.value ?? const <RacePlan>[];
    final results =
        races
            .where(
              (race) =>
                  race.resultSeconds != null &&
                  !race.date.isAfter(today) &&
                  !race.date.isBefore(from) &&
                  (race.distanceKm * 1000 / prediction.distanceMeters - 1)
                          .abs() <=
                      .01,
            )
            .toList()
          ..sort((left, right) => left.date.compareTo(right.date));
    final reached = results.where((race) => race.resultSeconds! <= goal).length;
    final assessment = target == null
        ? null
        : target < prediction.lowSeconds
        ? l10n.advancedPredictionFaster
        : target > prediction.highSeconds
        ? l10n.advancedPredictionSlower
        : l10n.advancedPredictionWithin;
    return Panel(
      header: PanelHeader(
        title: l10n.advancedPredictionTitle,
        info: (
          title: l10n.advancedPredictionTitle,
          body: l10n.racePredictionModelInfo,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TwoColumn(
            left: InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.predictionDistanceColumn,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<double>(
                  value: prediction.distanceMeters,
                  isDense: true,
                  isExpanded: true,
                  items: [
                    for (final item in predictions)
                      DropdownMenuItem(
                        value: item.distanceMeters,
                        child: Text(
                          predictionDistanceLabel(l10n, item.distanceMeters),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _distance = value),
                ),
              ),
            ),
            right: TextField(
              decoration: InputDecoration(
                labelText: l10n.advancedPredictionTarget,
                hintText: l10n.raceResultHint,
                errorText: _target.trim().isNotEmpty && target == null
                    ? l10n.raceResultInvalid
                    : null,
              ),
              onChanged: (value) => setState(() => _target = value),
            ),
          ),
          const SizedBox(height: 12),
          ComparePredictionRow(prediction: prediction),
          if (target != null) ...[
            const Divider(height: 16),
            Text(
              '${l10n.raceTargetPace} · ${formatPace(target * 1000 / prediction.distanceMeters)}/km',
            ),
            const SizedBox(height: 4),
            Text(assessment!),
          ],
          const Divider(height: 24),
          Text(
            l10n.advancedPredictionHistory,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          CompareWindowPicker(
            selected: _historyDays,
            incomplete: false,
            onChanged: (days) => setState(() => _historyDays = days),
          ),
          const SizedBox(height: 12),
          if (results.isEmpty)
            Text(l10n.advancedPredictionNoHistory)
          else ...[
            Text(
              '${l10n.advancedPredictionHistoryGoal} · $reached/${results.length} · ${formatDuration(goal)}',
            ),
            const SizedBox(height: 8),
            if (results.length == 1)
              Text(
                '${formatShortDate(results.single.date)} · ${results.single.resultLabel}',
              )
            else
              TrendLineChart(
                points: [
                  for (final race in results)
                    ChartPoint(
                      date: race.date,
                      value: race.resultSeconds!.toDouble(),
                    ),
                ],
                invertY: true,
                height: 184,
                valueFormatter: formatDuration,
              ),
          ],
        ],
      ),
    );
  }
}
