import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

bool isRunningWorkoutType(String type) =>
    type == 'run' ||
    type == 'running' ||
    type == 'trail_running' ||
    type == 'trail_run' ||
    type == 'treadmill';

String paceZoneLabel(AppLocalizations l10n, String key) => switch (key) {
  'easy' => l10n.paceZoneEasy,
  'marathon' => l10n.paceZoneMarathon,
  'threshold' => l10n.paceZoneThreshold,
  'anaerobic' => l10n.paceZoneAnaerobic,
  'interval' => l10n.paceZoneInterval,
  'repetition' => l10n.paceZoneRepetition,
  _ => key,
};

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

/// 运动类型在图表、列表里的固定颜色。
Color workoutTypeColor(BuildContext context, String type) => switch (type) {
  'trail_running' ||
  'trail_run' ||
  'hike' ||
  'hiking' => AppPalette.recovery(context),
  'walk' || 'walking' => AppPalette.load(context),
  'ride' || 'cycling' || 'bike' => AppPalette.distance(context),
  'swim' || 'swimming' => AppPalette.pace(context),
  'strength' || 'strength_training' => AppPalette.cadence(context),
  _ => AppPalette.power(context),
};

String weekdayShortLabel(AppLocalizations l10n, int weekday) =>
    switch (weekday) {
      DateTime.monday => l10n.weekdayMon,
      DateTime.tuesday => l10n.weekdayTue,
      DateTime.wednesday => l10n.weekdayWed,
      DateTime.thursday => l10n.weekdayThu,
      DateTime.friday => l10n.weekdayFri,
      DateTime.saturday => l10n.weekdaySat,
      _ => l10n.weekdaySun,
    };
