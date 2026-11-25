import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 全部训练记录，分页加载。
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.allWorkouts)),
      body: _items.isEmpty
          ? Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : Text(
                      _failed ? l10n.loadFailed : l10n.workoutListEmpty,
                      style: theme.textTheme.bodyMedium,
                    ),
            )
          : ListView.separated(
              itemCount: _items.length + 1,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                if (index == _items.length) return _footer(l10n, theme);
                return _tile(context, theme, _items[index]);
              },
            ),
    );
  }

  Widget _tile(
    BuildContext context,
    ThemeData theme,
    rust.WorkoutSummaryDto workout,
  ) {
    final l10n = AppLocalizations.of(context);
    final start = DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs);
    final distance = workout.distanceMeters;
    final pace = workout.avgPaceSecPerKm;
    final hasDistance = distance != null && distance > 0;
    final details = <String>[formatShortDateTime(start)];
    if (hasDistance) {
      details.add('${formatKilometers(distance)} km');
      if (pace != null) details.add('${formatPace(pace)} /km');
    } else {
      details.add(formatDuration(workout.durationSeconds));
    }
    return ListTile(
      leading: Icon(workoutTypeIcon(workout.workoutType), size: 22),
      title: Text(
        workoutTypeLabel(
          l10n,
          workout.workoutType,
          customLabel: workout.customLabel,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(details.join(' · ')),
      trailing: workout.instantPower == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt, size: 15, color: theme.colorScheme.primary),
                const SizedBox(width: 2),
                Text(
                  formatDecimal(workout.instantPower),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
      onTap: () => context.push('/workouts/${workout.workoutId}'),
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
            : TextButton(
                onPressed: _load,
                child: Text(l10n.loadMore),
              ),
      ),
    );
  }
}
