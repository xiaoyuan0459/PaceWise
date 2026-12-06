import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show WorkoutRow;
import 'package:pacebridge/features/workout/workout_detail_page.dart';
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

  bool get _wide => MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar;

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
      if (databasePaging) {
        _items.clear();
        _done = false;
      }
    });
    if (databasePaging) _load();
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

  void _open(rust.WorkoutSummaryDto workout) {
    if (_wide) {
      setState(() => _selectedId = workout.workoutId);
    } else {
      context.push('/workouts/${workout.workoutId}');
    }
  }

  @override
  Widget build(BuildContext context) {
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
    if (_selectedId != null &&
        !visible.any((workout) => workout.workoutId == _selectedId)) {
      _selectedId = visible.isEmpty ? null : visible.first.workoutId;
    }
    if (_selectedId == null && _wide && visible.isNotEmpty) {
      _selectedId = visible.first.workoutId;
    }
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
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: tones.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh, size: 18),
                                label: Text(l10n.retry),
                              ),
                            ],
                          )
                        : _items.isEmpty && _monthFilter == 'all'
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.workoutListEmpty,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l10n.workoutListEmptyHint,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: tones.textSecondary),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _syncing
                                    ? null
                                    : authorized
                                    ? _sync
                                    : () => context.push('/settings'),
                                icon: Icon(
                                  authorized ? Icons.sync : Icons.link_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  authorized ? l10n.syncNow : l10n.connectZepp,
                                ),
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
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: tones.textSecondary),
                              ),
                              if (!_done) _footer(l10n),
                            ],
                          ),
                  ),
          )
        : _MonthList(
            groups: groups,
            selectedId: _selectedId,
            collapsedMonths: _collapsedMonths,
            footer: _footer(l10n),
            onOpen: _open,
            onToggleMonth: (month) => setState(() {
              if (!_collapsedMonths.remove(month)) {
                _collapsedMonths.add(month);
              }
            }),
          );
    final content = Column(
      children: [
        _WorkoutFilterBar(
          typeFilter: _typeFilter,
          monthFilter: _monthFilter,
          months: months,
          searchController: _searchController,
          onTypeChanged: (value) =>
              setState(() => _typeFilter = value ?? 'all'),
          onMonthChanged: _changeMonth,
          onSearchChanged: (value) =>
              setState(() => _query = value.trim().toLowerCase()),
        ),
        Expanded(child: list),
      ],
    );
    return PageScaffold(
      title: l10n.allWorkouts,
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: l10n.statisticsTitle,
          onPressed: () => context.push('/statistics'),
          icon: const Icon(Icons.bar_chart, size: 20),
        ),
        const SizedBox(width: 4),
      ],
      body: _wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 400, child: content),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _selectedId == null
                      ? Center(
                          child: Text(
                            l10n.selectWorkoutHint,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: tones.textMuted),
                          ),
                        )
                      : WorkoutDetailPane(workoutId: _selectedId!),
                ),
              ],
            )
          : content,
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
      formatKilometers(workout.distanceMeters),
      formatPace(workout.avgPaceSecPerKm),
    ].join(' ').toLowerCase();
    return haystack.contains(_query);
  }

  /// 按月把当前筛选后的记录切开，摘要也用筛选后的真实记录计算。
  List<_MonthGroup> _group(
    Map<String, rust.WorkoutMonthSummaryDto> months,
    List<rust.WorkoutSummaryDto> source,
  ) {
    final groups = <_MonthGroup>[];
    for (final workout in source) {
      final month = _monthKey(workout.startTimeMs);
      if (groups.isEmpty || groups.last.month != month) {
        groups.add(_MonthGroup(month: month, workouts: []));
      }
      groups.last.workouts.add(workout);
    }
    for (final group in groups) {
      group.summary = rust.WorkoutMonthSummaryDto(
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

class _WorkoutFilterBar extends StatelessWidget {
  const _WorkoutFilterBar({
    required this.typeFilter,
    required this.monthFilter,
    required this.months,
    required this.searchController,
    required this.onTypeChanged,
    required this.onMonthChanged,
    required this.onSearchChanged,
  });

  final String typeFilter;
  final String monthFilter;
  final List<rust.WorkoutMonthSummaryDto> months;
  final TextEditingController searchController;
  final ValueChanged<String?> onTypeChanged;
  final ValueChanged<String?> onMonthChanged;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    const types = [
      'all',
      'run',
      'trail_running',
      'treadmill',
      'walk',
      'ride',
      'swim',
      'strength',
      'hike',
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.pageOf(context),
        12,
        AppSpace.pageOf(context),
        4,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final filterWidth = constraints.maxWidth < 420
              ? (constraints.maxWidth - 8) / 2
              : 160.0;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SizedBox(
                width: filterWidth,
                child: DropdownButtonFormField<String>(
                  initialValue: typeFilter,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.workoutFilterAllTypes,
                    isDense: true,
                  ),
                  items: [
                    for (final type in types)
                      DropdownMenuItem(
                        value: type,
                        child: Text(
                          type == 'all'
                              ? l10n.workoutFilterAllTypes
                              : workoutTypeLabel(l10n, type),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: onTypeChanged,
                ),
              ),
              SizedBox(
                width: filterWidth,
                child: DropdownButtonFormField<String>(
                  initialValue: monthFilter,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.workoutFilterAllMonths,
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text(l10n.workoutFilterAllMonths),
                    ),
                    for (final month in months)
                      DropdownMenuItem(
                        value: month.month,
                        child: Text(
                          material.formatMonthYear(
                            DateTime.parse('${month.month}-01'),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: onMonthChanged,
                ),
              ),
              SizedBox(
                width: constraints.maxWidth,
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    hintText: l10n.workoutSearchHint,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MonthGroup {
  _MonthGroup({required this.month, required this.workouts});

  final String month;
  rust.WorkoutMonthSummaryDto? summary;
  final List<rust.WorkoutSummaryDto> workouts;
}

/// 一个月一个标题加一块列表。
class _MonthList extends StatelessWidget {
  const _MonthList({
    required this.groups,
    required this.selectedId,
    required this.collapsedMonths,
    required this.footer,
    required this.onOpen,
    required this.onToggleMonth,
  });

  final List<_MonthGroup> groups;
  final String? selectedId;
  final Set<String> collapsedMonths;
  final Widget footer;
  final ValueChanged<rust.WorkoutSummaryDto> onOpen;
  final ValueChanged<String> onToggleMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final l10n = AppLocalizations.of(context);
    final inset = AppSpace.pageOf(context);
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        inset,
        AppSpace.sectionOf(context),
        inset,
        24,
      ),
      itemCount: groups.length + 1,
      itemBuilder: (context, index) {
        if (index == groups.length) return footer;
        final group = groups[index];
        final summary = group.summary;
        final label = material.formatMonthYear(
          DateTime.parse('${group.month}-01'),
        );
        final collapsed = collapsedMonths.contains(group.month);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 8, bottom: 8),
              child: Pressable(
                onTap: () => onToggleMonth(group.month),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        collapsed ? Icons.expand_more : Icons.expand_less,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(label, style: theme.textTheme.titleSmall),
                      ),
                      if (summary != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${formatKilometers(summary.distanceMeters)} km · '
                            '${l10n.workoutsCount(summary.workouts)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.labelMedium,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (!collapsed)
              Panel(
                padding: EdgeInsets.zero,
                child: RowList(
                  children: [
                    for (var row = 0; row < group.workouts.length; row++)
                      // 只有第一个月的前几行做入场；往下滚出来的行直接出现。
                      if (index == 0 && row < AppMotion.maxStaggered)
                        StaggerIn(index: row, child: _rowAt(group, row))
                      else
                        _rowAt(group, row),
                  ],
                ),
              ),
            SizedBox(height: AppSpace.sectionOf(context)),
          ],
        );
      },
    );
  }

  Widget _rowAt(_MonthGroup group, int row) {
    final workout = group.workouts[row];
    return WorkoutRow(
      workout: workout,
      selected: workout.workoutId == selectedId,
      onTap: () => onOpen(workout),
    );
  }
}
