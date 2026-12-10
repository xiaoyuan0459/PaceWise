import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/features/overview/workout_row.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

class WorkoutStartCover extends StatelessWidget {
  const WorkoutStartCover({
    required this.authorized,
    required this.onStart,
    super.key,
  });

  final bool authorized;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TrainingSurface(
      builder: (context) {
        final theme = Theme.of(context);
        final tones = AppTones.of(context);
        return SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.unit),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToneIconBadge(
                  icon: authorized ? LucideIcons.activity : LucideIcons.watch,
                  size: 44,
                  iconSize: 22,
                ),
                const SizedBox(height: AppSpace.section),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.workoutListEmpty,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpace.unit),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 352),
                  child: Text(
                    l10n.workoutListEmptyHint,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: tones.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.section),
                FilledButton.icon(
                  onPressed: onStart,
                  icon: Icon(
                    authorized ? LucideIcons.refreshCw : LucideIcons.link2,
                    size: 18,
                  ),
                  label: Text(authorized ? l10n.syncNow : l10n.connectZepp),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class WorkoutFilterBar extends StatefulWidget {
  const WorkoutFilterBar({
    required this.typeFilter,
    required this.monthFilter,
    required this.months,
    required this.searchController,
    required this.onTypeChanged,
    required this.onMonthChanged,
    required this.onSearchChanged,
    required this.onClear,
    super.key,
  });

  final String typeFilter;
  final String monthFilter;
  final List<rust.WorkoutMonthSummaryDto> months;
  final TextEditingController searchController;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onMonthChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;

  @override
  State<WorkoutFilterBar> createState() => _WorkoutFilterBarState();
}

class _WorkoutFilterBarState extends State<WorkoutFilterBar> {
  final _searchFocus = FocusNode();
  final _searchButtonFocus = FocusNode();
  bool _searchOpen = false;

  void _setSearchOpen(bool open) {
    setState(() => _searchOpen = open);
    if (!open) _searchFocus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _searchOpen != open) return;
      (open ? _searchFocus : _searchButtonFocus).requestFocus();
    });
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    _searchButtonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final tones = AppTones.of(context);
    final sportOptions = {
      'all': l10n.workoutFilterAllTypes,
      for (final sport in [
        'run',
        'trail_running',
        'treadmill',
        'walk',
        'ride',
        'swim',
        'strength',
        'hike',
      ])
        sport: workoutTypeLabel(l10n, sport),
    };
    final monthOptions = {
      'all': l10n.workoutFilterAllMonths,
      for (final month in widget.months)
        if (DateTime.tryParse('${month.month}-01') case final date?)
          month.month: material.formatMonthYear(date),
    };
    final gutter = AppSpace.pageOf(context);
    final direction = Directionality.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, AppSpace.unit, gutter, 4),
      child: ValueListenableBuilder(
        valueListenable: widget.searchController,
        builder: (context, value, _) {
          final hasQuery = value.text.trim().isNotEmpty;
          final hasFilters =
              widget.typeFilter != 'all' ||
              widget.monthFilter != 'all' ||
              hasQuery;
          final filters = Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: _WorkoutFilterMenu(
                        label: l10n.statisticsSport,
                        selection: widget.typeFilter,
                        options: sportOptions,
                        onSelected: widget.onTypeChanged,
                      ),
                    ),
                    const SizedBox(width: AppSpace.unit),
                    Flexible(
                      child: _WorkoutFilterMenu(
                        label: l10n.statisticsMonth,
                        selection: widget.monthFilter,
                        options: monthOptions,
                        onSelected: widget.onMonthChanged,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasFilters)
                IconButton(
                  tooltip: l10n.workoutClearFilters,
                  icon: const Icon(LucideIcons.rotateCcw, size: 18),
                  onPressed: widget.onClear,
                ),
              const SizedBox(width: AppSpace.unit),
              Semantics(
                selected: hasQuery,
                child: IconButton(
                  focusNode: _searchButtonFocus,
                  tooltip: l10n.workoutSearchHint,
                  style: hasQuery
                      ? IconButton.styleFrom(
                          backgroundColor: tones.accentSoft,
                          foregroundColor: tones.accentInk,
                        )
                      : null,
                  icon: const Icon(LucideIcons.search, size: 18),
                  onPressed: () => _setSearchOpen(true),
                ),
              ),
            ],
          );
          final search = CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  _setSearchOpen(false),
            },
            child: TextField(
              controller: widget.searchController,
              focusNode: _searchFocus,
              onChanged: widget.onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.workoutSearchHint,
                filled: true,
                fillColor: tones.card,
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.panelRadius,
                  borderSide: BorderSide(color: tones.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.panelRadius,
                  borderSide: BorderSide(color: tones.accentInk, width: 2),
                ),
                prefixIcon: IconButton(
                  tooltip: l10n.workoutCloseSearch,
                  icon: const Icon(LucideIcons.arrowLeftDir, size: 18),
                  onPressed: () => _setSearchOpen(false),
                ),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.workoutClearSearch,
                        icon: const Icon(LucideIcons.x, size: 16),
                        onPressed: () {
                          widget.searchController.clear();
                          widget.onSearchChanged('');
                        },
                      ),
              ),
            ),
          );
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: _searchOpen ? 1 : 0),
            duration: AppMotion.resolve(context, AppMotion.base),
            curve: AppMotion.curve,
            builder: (context, progress, _) => Stack(
              alignment: Alignment.center,
              children: [
                if (!_searchOpen || progress < 1)
                  _interactiveWhen(
                    !_searchOpen,
                    Opacity(opacity: 1 - progress, child: filters),
                  ),
                if (_searchOpen || progress > 0)
                  _interactiveWhen(
                    _searchOpen,
                    ClipRect(
                      clipper: _WorkoutSearchClipper(progress, direction),
                      child: Opacity(opacity: progress, child: search),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _interactiveWhen(bool active, Widget child) => ExcludeFocus(
    excluding: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: IgnorePointer(ignoring: !active, child: child),
    ),
  );
}

class _WorkoutSearchClipper extends CustomClipper<Rect> {
  const _WorkoutSearchClipper(this.progress, this.direction);

  final double progress;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    final iconWidth = size.width.clamp(0.0, AppSpace.touchTarget);
    final hidden = (size.width - iconWidth) * (1 - progress);
    return direction == TextDirection.ltr
        ? Rect.fromLTRB(hidden, 0, size.width, size.height)
        : Rect.fromLTRB(0, 0, size.width - hidden, size.height);
  }

  @override
  bool shouldReclip(_WorkoutSearchClipper oldClipper) =>
      progress != oldClipper.progress || direction != oldClipper.direction;
}

class _WorkoutFilterMenu extends StatelessWidget {
  const _WorkoutFilterMenu({
    required this.label,
    required this.selection,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final String selection;
  final Map<String, String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final active = selection != 'all';
    final current = options[selection] ?? options.values.first;
    return MenuAnchor(
      style: const MenuStyle(
        maximumSize: WidgetStatePropertyAll(Size(280, 344)),
      ),
      menuChildren: [
        for (final entry in options.entries)
          MenuItemButton(
            style: entry.key == selection
                ? ButtonStyle(
                    foregroundColor: WidgetStatePropertyAll(tones.accentInk),
                    backgroundColor: WidgetStatePropertyAll(tones.accentSoft),
                  )
                : null,
            leadingIcon: SizedBox(
              width: 18,
              child: entry.key == selection
                  ? Icon(LucideIcons.check, size: 16, color: tones.accentInk)
                  : null,
            ),
            onPressed: () => onSelected(entry.key),
            child: Text(entry.value),
          ),
      ],
      builder: (context, controller, _) => Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          label: label,
          selected: active,
          child: TextButton(
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(AppSpace.touchTarget, 36),
              foregroundColor: active ? tones.accentInk : tones.textSecondary,
              backgroundColor: active ? tones.accentSoft : Colors.transparent,
              side: BorderSide(
                color: active ? Colors.transparent : tones.hairline,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    current,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpace.unit),
                const Icon(LucideIcons.chevronDown, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MonthGroup {
  MonthGroup({required this.month, required this.workouts});

  final String month;
  rust.WorkoutMonthSummaryDto? summary;
  final List<rust.WorkoutSummaryDto> workouts;
}

/// 按月归档训练卡片，支持折叠与下拉刷新。
class MonthList extends StatelessWidget {
  const MonthList({
    required this.groups,
    required this.selectedId,
    required this.collapsedMonths,
    required this.footer,
    required this.onOpen,
    required this.onToggleMonth,
    this.onRefresh,
    super.key,
  });

  final List<MonthGroup> groups;
  final String? selectedId;
  final Set<String> collapsedMonths;
  final Widget footer;
  final ValueChanged<rust.WorkoutSummaryDto> onOpen;
  final ValueChanged<String> onToggleMonth;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final material = MaterialLocalizations.of(context);
    final l10n = AppLocalizations.of(context);
    final inset = AppSpace.pageOf(context);
    final list = ListView.builder(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(inset, AppSpace.unit, inset, 24),
      itemCount: groups.length + 1,
      itemBuilder: (context, index) {
        if (index == groups.length) return footer;
        final group = groups[index];
        final summary = group.summary;
        final label = material.formatMonthYear(
          DateTime.parse('${group.month}-01'),
        );
        final collapsed = collapsedMonths.contains(group.month);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.card),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  expanded: !collapsed,
                  child: InkWell(
                    onTap: () => onToggleMonth(group.month),
                    borderRadius: AppRadius.controlRadius,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpace.touchTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.card,
                          vertical: AppSpace.unit,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpace.unit,
                                runSpacing: 4,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      label,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  if (summary != null)
                                    Text(
                                      '${formatKilometers(summary.distanceMeters)} km · ${l10n.workoutsCount(summary.workouts.toInt())}',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpace.unit),
                            AnimatedRotation(
                              turns: collapsed ? 0 : .5,
                              duration: AppMotion.resolve(
                                context,
                                AppMotion.base,
                              ),
                              curve: AppMotion.curve,
                              child: Icon(
                                Icons.expand_more,
                                size: 18,
                                color: tones.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: AppMotion.resolve(context, AppMotion.base),
                  curve: AppMotion.curve,
                  alignment: Alignment.topCenter,
                  child: collapsed
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (
                              var row = 0;
                              row < group.workouts.length;
                              row++
                            ) ...[
                              if (row > 0)
                                const SizedBox(height: AppSpace.unit),
                              if (index == 0 && row < AppMotion.maxStaggered)
                                StaggerIn(index: row, child: _rowAt(group, row))
                              else
                                _rowAt(group, row),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(
      color: tones.accent,
      onRefresh: onRefresh!,
      child: list,
    );
  }

  Widget _rowAt(MonthGroup group, int row) {
    final workout = group.workouts[row];
    return Panel(
      padding: EdgeInsets.zero,
      onTap: () => onOpen(workout),
      child: WorkoutRow(
        workout: workout,
        selected: workout.workoutId == selectedId,
        dense: false,
      ),
    );
  }
}
