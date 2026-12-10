import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/features/workout/workout_list_views.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

typedef WorkoutPageLoader = List<rust.WorkoutSummaryDto>? Function(
  int limit,
  int offset,
);

/// 全部训练记录，分页加载，按月分组。
///
/// 宽屏是主从布局：左边 400 宽的列表，右边直接显示选中的那次训练。
class WorkoutsPage extends ConsumerStatefulWidget {
  const WorkoutsPage({
    this.embedded = false,
    this.pageLoader,
    this.syncRunner,
    super.key,
  });

  final bool embedded;
  final WorkoutPageLoader? pageLoader;
  final Future<SyncOutcome> Function()? syncRunner;

  @override
  ConsumerState<WorkoutsPage> createState() => _WorkoutsPageState();
}

class _WorkoutsPageState extends ConsumerState<WorkoutsPage> {
  static const _pageSize = 20;

  final List<rust.WorkoutSummaryDto> _items = [];
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _collapsedMonths = {};
  bool _loading = false;
  bool _done = false;
  bool _failed = false;
  bool _syncing = false;
  String? _selectedId;
  String _typeFilter = 'all';
  String _monthFilter = 'all';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load() {
    if (_loading || _done) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final loaded = widget.pageLoader == null
        ? _loadFromDatabase()
        : widget.pageLoader!(_pageSize, _items.length);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (loaded == null) {
        _failed = true;
        return;
      }
      _items.addAll(loaded);
      _done = loaded.length < _pageSize;
    });
  }

  Future<void> _refresh() async {
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (authorized || widget.syncRunner != null) {
      await _sync();
      return;
    }
    setState(() {
      _items.clear();
      _done = false;
      _failed = false;
    });
    _load();
    invalidateAnalytics(ref);
  }

  List<rust.WorkoutSummaryDto>? _loadFromDatabase() {
    final month = DateTime.tryParse('$_monthFilter-01');
    return bridgeCall(
      () => month == null
          ? rust.workoutsPage(limit: _pageSize, offset: _items.length)
          : rust.workoutsPageBetween(
              from: formatIsoDate(month),
              to: formatIsoDate(DateTime(month.year, month.month + 1, 0)),
              limit: _pageSize,
              offset: _items.length,
            ),
    );
  }

  void _changeMonth(String? value) {
    final month = value ?? 'all';
    if (_monthFilter == month) return;
    final databasePaging = widget.pageLoader == null;
    setState(() {
      _monthFilter = month;
      _collapsedMonths.remove(month);
      if (databasePaging) {
        _items.clear();
        _done = false;
      }
    });
    if (databasePaging) _load();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _typeFilter = 'all';
      _query = '';
    });
    _changeMonth('all');
  }

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      context.push('/settings');
      return;
    }
    setState(() => _syncing = true);
    try {
      final outcome = await (widget.syncRunner?.call() ?? performSync());
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      if (outcome.success) {
        setState(() {
          _items.clear();
          _done = false;
          _failed = false;
        });
        _load();
        unawaited(runAutomaticAiAnalyses(ref));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome.success
                ? '${l10n.syncDone} · ${outcome.records}'
                : '${l10n.syncFailed}: ${outcome.message ?? ''}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _open(rust.WorkoutSummaryDto workout, {required bool split}) {
    if (split) {
      setState(() => _selectedId = workout.workoutId);
    } else {
      context.push('/workouts/${workout.workoutId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncStateProvider, (previous, next) {
      final lastSync = next.asData?.value.lastSync;
      if (_syncing ||
          lastSync == null ||
          lastSync == previous?.value?.lastSync) {
        return;
      }
      _items.clear();
      _done = false;
      _load();
    });
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final authorized =
        ref.watch(authStatusProvider).asData?.value?.authorized ?? false;
    final months =
        ref.watch(workoutMonthsProvider).asData?.value ??
        const <rust.WorkoutMonthSummaryDto>[];
    final visible = _items.where(_matches).toList();
    final groups = _group({
      for (final month in months) month.month: month,
    }, visible);
    return PageScaffold(
      title: l10n.allWorkouts,
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: l10n.statisticsTitle,
          onPressed: () => context.push('/statistics'),
          icon: const Icon(LucideIcons.chartColumn),
        ),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final firstUse =
              !_failed &&
              _done &&
              _items.isEmpty &&
              _monthFilter == 'all' &&
              !months.any((month) => month.workouts.toInt() > 0);
          if (firstUse) {
            return PageBody(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: WorkoutStartCover(
                      authorized: authorized,
                      onStart: _syncing
                          ? null
                          : authorized
                          ? _sync
                          : () => context.push('/settings'),
                    ),
                  ),
                ),
              ],
            );
          }
          final split = constraints.maxWidth >= AppBreakpoints.workoutSplit;
          final selected = !split || visible.isEmpty
              ? null
              : visible.any((workout) => workout.workoutId == _selectedId)
              ? _selectedId
              : visible.first.workoutId;
          final Widget list = visible.isEmpty
              ? Center(
                  child: _loading
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.all(24),
                          child: _failed
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      l10n.loadFailed,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: tones.textSecondary,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: _load,
                                      icon: const Icon(Icons.refresh, size: 18),
                                      label: Text(l10n.retry),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _done
                                          ? l10n.workoutFilterEmpty
                                          : l10n.workoutFilterPageEmpty,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: tones.textSecondary,
                                          ),
                                    ),
                                    if (!_done) _footer(l10n),
                                  ],
                                ),
                        ),
                )
              : MonthList(
                  groups: groups,
                  selectedId: selected,
                  collapsedMonths: _collapsedMonths,
                  footer: _footer(l10n),
                  onOpen: (workout) => _open(workout, split: split),
                  onRefresh: widget.pageLoader == null ? _refresh : null,
                  onToggleMonth: (month) => setState(() {
                    if (!_collapsedMonths.remove(month)) {
                      _collapsedMonths.add(month);
                    }
                  }),
                );
          final content = Column(
            children: [
              WorkoutFilterBar(
                typeFilter: _typeFilter,
                monthFilter: _monthFilter,
                months: months,
                searchController: _searchController,
                onTypeChanged: (value) => setState(() => _typeFilter = value),
                onMonthChanged: _changeMonth,
                onSearchChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                onClear: _clearFilters,
              ),
              Expanded(child: list),
            ],
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: split
                    ? (constraints.maxWidth * .36).clamp(360, 440)
                    : constraints.maxWidth,
                child: content,
              ),
              if (split) ...[
                const VerticalDivider(width: 1),
                Expanded(
                  child: selected == null
                      ? Center(
                          child: Text(
                            l10n.selectWorkoutHint,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: tones.textMuted),
                          ),
                        )
                      : WorkoutDetailPane(workoutId: selected),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  bool _matches(rust.WorkoutSummaryDto workout) {
    if (_typeFilter != 'all' && workout.workoutType != _typeFilter) {
      return false;
    }
    if (_monthFilter != 'all' &&
        _monthKey(workout.startTimeMs) != _monthFilter) {
      return false;
    }
    if (_query.isEmpty) return true;
    final l10n = AppLocalizations.of(context);
    final date = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final haystack = [
      workoutTypeLabel(
        l10n,
        workout.workoutType,
        customLabel: workout.customLabel,
      ),
      workout.customLabel ?? '',
      formatShortDateTime(date),
      formatWorkoutDateTime(date),
      formatKilometers(workout.distanceMeters),
      formatPace(workout.avgPaceSecPerKm),
    ].join(' ').toLowerCase();
    return haystack.contains(_query);
  }

  /// 无内容筛选时用完整的月份汇总，避免分页时月跑量随加载跳变。
  List<MonthGroup> _group(
    Map<String, rust.WorkoutMonthSummaryDto> months,
    List<rust.WorkoutSummaryDto> source,
  ) {
    final groups = <MonthGroup>[];
    for (final workout in source) {
      final month = _monthKey(workout.startTimeMs);
      if (groups.isEmpty || groups.last.month != month) {
        groups.add(MonthGroup(month: month, workouts: []));
      }
      groups.last.workouts.add(workout);
    }
    for (final group in groups) {
      final monthTotal = _typeFilter == 'all' && _query.isEmpty
          ? months[group.month]
          : null;
      group.summary =
          monthTotal ??
          rust.WorkoutMonthSummaryDto(
            month: group.month,
            workouts: group.workouts.length,
            distanceMeters: group.workouts.fold<double>(
              0,
              (sum, workout) => sum + (workout.distanceMeters ?? 0),
            ),
          );
    }
    return groups;
  }

  String _monthKey(int startTimeMs) {
    final date = DateTime.fromMillisecondsSinceEpoch(startTimeMs);
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  Widget _footer(AppLocalizations l10n) {
    final tones = AppTones.of(context);
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: TextButton(onPressed: _load, child: Text(l10n.retry)),
        ),
      );
    }
    if (_done) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.noMoreWorkouts,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: tones.textMuted),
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
