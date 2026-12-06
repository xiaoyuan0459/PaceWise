import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

enum MorningAction {
  insufficient,
  easeOff,
  checkWarmup,
  followPlan,
  reviewCompleted,
}

typedef MorningSignal = ({
  double? value,
  double? baseline,
  int baselineNights,
  double? lastWeekMedian,
  bool? outsideUsualToday,
  bool? outsideUsualLastWeek,
});
typedef MorningLoad = ({
  String date,
  double longTerm,
  double shortTerm,
  double? change7d,
  bool aboveUsual,
  bool fresh,
});
typedef MorningPower = ({
  String date,
  double value,
  double? change7d,
  String? latestEffortDate,
  bool trendSoftens,
});

class MorningGuidance {
  const MorningGuidance({
    required this.date,
    required this.latestSleepDate,
    required this.sleep,
    required this.awake,
    required this.shortSleep,
    required this.hrv,
    required this.restingHr,
    required this.restingHrSource,
    required this.load,
    required this.power,
    required this.completedWorkouts,
    required this.action,
  });

  final String date;
  final String? latestSleepDate;
  final MorningSignal sleep;
  final MorningSignal awake;
  final bool shortSleep;
  final MorningSignal hrv;
  final MorningSignal restingHr;
  final String restingHrSource;
  final MorningLoad? load;
  final MorningPower? power;
  final int completedWorkouts;
  final MorningAction action;

  factory MorningGuidance.decode(String payload) {
    final json = jsonDecode(payload) as Map<String, dynamic>;
    MorningSignal readSignal(String name) {
      final item = json[name] as Map<String, dynamic>;
      return (
        value: (item['value'] as num?)?.toDouble(),
        baseline: (item['baseline'] as num?)?.toDouble(),
        baselineNights: item['baselineNights'] as int,
        lastWeekMedian: (item['lastWeekMedian'] as num?)?.toDouble(),
        outsideUsualToday: item['outsideUsualToday'] as bool?,
        outsideUsualLastWeek: item['outsideUsualLastWeek'] as bool?,
      );
    }

    final load = json['load'] as Map<String, dynamic>?;
    final power = json['runningPower'] as Map<String, dynamic>?;
    return MorningGuidance(
      date: json['date'] as String,
      latestSleepDate: json['latestSleepDate'] as String?,
      sleep: readSignal('sleepMinutes'),
      awake: readSignal('awakeMinutes'),
      shortSleep: json['shortSleep'] as bool? ?? false,
      hrv: readSignal('hrvMs'),
      restingHr: readSignal('restingHr'),
      restingHrSource: json['restingHrSource'] as String,
      load: load == null
          ? null
          : (
              date: load['date'] as String,
              longTerm: (load['longTerm'] as num).toDouble(),
              shortTerm: (load['shortTerm'] as num).toDouble(),
              change7d: (load['longTermChange7d'] as num?)?.toDouble(),
              aboveUsual: load['aboveUsual'] as bool,
              fresh: load['fresh'] as bool,
            ),
      power: power == null
          ? null
          : (
              date: power['date'] as String,
              value: (power['value'] as num).toDouble(),
              change7d: (power['change7d'] as num?)?.toDouble(),
              latestEffortDate: power['latestEffortDate'] as String?,
              trendSoftens: power['trendSoftens'] as bool,
            ),
      completedWorkouts: json['completedWorkouts'] as int,
      action: switch (json['action']) {
        'ease_off' => MorningAction.easeOff,
        'check_warmup' => MorningAction.checkWarmup,
        'follow_plan' => MorningAction.followPlan,
        'review_completed' => MorningAction.reviewCompleted,
        _ => MorningAction.insufficient,
      },
    );
  }
}

final morningGuidanceProvider = FutureProvider.autoDispose<MorningGuidance>(
  (ref) async => MorningGuidance.decode(await rust.morningGuidanceJson()),
);
