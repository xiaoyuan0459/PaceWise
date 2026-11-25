import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

/// 运动类型在界面上的名字。用户给未知编号起的名字优先。
String workoutTypeLabel(
  AppLocalizations l10n,
  String type, {
  String? customLabel,
}) {
  final custom = customLabel?.trim();
  if (custom != null && custom.isNotEmpty) return custom;
  return switch (type) {
    'run' || 'running' => l10n.workoutTypeRun,
    'trail_running' || 'trail_run' => l10n.workoutTypeTrailRun,
    'treadmill' => l10n.workoutTypeTreadmill,
    'walk' || 'walking' => l10n.workoutTypeWalk,
    'ride' || 'cycling' || 'bike' => l10n.workoutTypeRide,
    'swim' || 'swimming' => l10n.workoutTypeSwim,
    'strength' || 'strength_training' => l10n.workoutTypeStrength,
    'hike' || 'hiking' => l10n.workoutTypeHike,
    _ => type,
  };
}

IconData workoutTypeIcon(String type) => switch (type) {
  'trail_running' || 'trail_run' || 'hike' || 'hiking' => Icons.terrain,
  'walk' || 'walking' => Icons.directions_walk,
  'ride' || 'cycling' || 'bike' => Icons.directions_bike,
  'swim' || 'swimming' => Icons.pool,
  'strength' || 'strength_training' => Icons.fitness_center,
  _ => Icons.directions_run,
};
