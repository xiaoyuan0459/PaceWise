import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 全部运动记录，分页加载，按月插入汇总标题。
class WorkoutsPage extends ConsumerStatefulWidget {
  const WorkoutsPage({super.key});

  @override
  ConsumerState<WorkoutsPage> createState() => _WorkoutsPageState();
}

class _WorkoutsPageState extends ConsumerState<WorkoutsPage> {
  static const _pageSize = 20;

  final List<rust.WorkoutSummaryDto> _items = [];
  bool _loading = false;
  bool _done = false;
  bool _failed = false;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (_loading || _done) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final page = bridgeCall(
      () => rust.workoutsPage(limit: _pageSize, offset: _items.length),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (page == null) {
        _failed = true;
        return;
      }
      _items.addAll(page);
      _done = page.length < _pageSize;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final months =
        ref.watch(workoutMonthsProvider).asData?.value ??
        const <rust.WorkoutMonthSummaryDto>[];
    final monthMap = {for (final month in months) month.month: month};
    final entries = _entries(monthMap);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final list = _items.isEmpty
        ? Center(
            child: _loading
                ? const CircularProgressIndicator()
                : Text(
                    _failed ? l10n.loadFailed : l10n.workoutListEmpty,
                    style: theme.textTheme.bodyMedium,
                  ),
          )
        : ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            itemCount: entries.length + 1,
            itemBuilder: (context, index) {
              if (index == entries.length) {
                return _footer(l10n, theme);
              }
              final entry = entries[index];
              if (entry is _MonthHeader) {
                return _monthHeader(context, theme, entry);
              }
              return _workoutCard(
                context,
                theme,
                entry as rust.WorkoutSummaryDto,
              );
            },
          );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.allWorkouts),
        actions: [
          IconButton(
            tooltip: l10n.statisticsTitle,
            onPressed: () => context.push('/statistics'),
            icon: const Icon(Icons.bar_chart),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: wide
          ? Row(
              children: [
                Expanded(flex: 2, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  flex: 3,
                  child: _selectedId == null
                      ? Center(
                          child: Text(
                            l10n.selectWorkoutHint,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : WorkoutDetailPane(workoutId: _selectedId!),
                ),
              ],
            )
          : list,
    );
  }

  List<Object> _entries(Map<String, rust.WorkoutMonthSummaryDto> months) {
    final entries = <Object>[];
    String? currentMonth;
    for (final workout in _items) {
      final month = _monthKey(workout.startTimeMs);
      if (month != currentMonth) {
        entries.add(_MonthHeader(month: month, summary: months[month]));
        currentMonth = month;
      }
      entries.add(workout);
    }
    return entries;
  }

  String _monthKey(int startTimeMs) {
    final date = DateTime.fromMillisecondsSinceEpoch(startTimeMs);
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  Widget _monthHeader(
    BuildContext context,
    ThemeData theme,
    _MonthHeader header,
  ) {
    final l10n = AppLocalizations.of(context);
    final summary = header.summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _monthLabel(context, header.month),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (summary != null) ...[
            _MonthPill(
              label:
                  '${formatKilometers(summary.distanceMeters, digits: 2)} km',
              color: AppPalette.distance(context),
            ),
            const SizedBox(width: 6),
            _MonthPill(
              label: l10n.workoutsCount(summary.workouts),
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );
  }

  String _monthLabel(BuildContext context, String month) {
    final parts = month.split('-');
    if (parts.length != 2) return month;
    if (Localizations.localeOf(context).languageCode == 'zh') {
      final parsed = int.tryParse(parts[1]);
      return parsed == null ? month : '${parts[0]}年$parsed月';
    }
    return month;
  }

  Widget _workoutCard(
    BuildContext context,
    ThemeData theme,
    rust.WorkoutSummaryDto workout,
  ) {
    final l10n = AppLocalizations.of(context);
    final scheme = theme.colorScheme;
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final distance = workout.distanceMeters;
    final pace = workout.avgPaceSecPerKm;
    final hasDistance = distance != null && distance > 0;
    final accent = workoutTypeColor(context, workout.workoutType);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (MediaQuery.sizeOf(context).width >= 1000) {
            setState(() => _selectedId = workout.workoutId);
          } else {
            context.push('/workouts/${workout.workoutId}');
          }
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: accent, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    workoutTypeIcon(workout.workoutType),
                    size: 18,
                    color: accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      workoutTypeLabel(
                        l10n,
                        workout.workoutType,
                        customLabel: workout.customLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatShortDateTime(start),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hasDistance
                        ? formatKilometers(distance)
                        : formatDuration(workout.durationSeconds),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasDistance) ...[
                    const SizedBox(width: 2),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        'km',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _cardStat(
                    theme,
                    l10n.detailTrainingLoad,
                    formatDecimal(workout.trainingLoad),
                    AppPalette.load(context),
                  ),
                  const SizedBox(width: 20),
                  _cardStat(
                    theme,
                    l10n.instantPower,
                    formatDecimal(workout.instantPower),
                    AppPalette.power(context),
                  ),
                ],
              ),
              if (hasDistance) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    _InlineStat(
                      label: l10n.detailDuration,
                      value: formatDuration(workout.durationSeconds),
                      color: scheme.onSurface,
                    ),
                    const SizedBox(width: 16),
                    _InlineStat(
                      label: l10n.detailPace,
                      value: '${formatPace(pace)} /km',
                      color: AppPalette.pace(context),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardStat(ThemeData theme, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            color: value == '--' ? theme.colorScheme.onSurfaceVariant : color,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _footer(AppLocalizations l10n, ThemeData theme) {
    if (_done) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.noMoreWorkouts,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Center(
        child: _loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(onPressed: _load, child: Text(l10n.loadMore)),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _MonthPill extends StatelessWidget {
  const _MonthPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _MonthHeader {
  const _MonthHeader({required this.month, required this.summary});

  final String month;
  final rust.WorkoutMonthSummaryDto? summary;
}
