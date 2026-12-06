import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

typedef RunningReviewRange = ({String from, String to});
typedef PaceExposure = ({
  String key,
  int seconds,
  double? measuredTrimp,
  int heartRateSeconds,
});
typedef StabilityWeek = ({DateTime week, int workouts, double cvPct});
typedef TaperReference = ({double? baselineMeters, double recentMeters});

class RunningReview {
  const RunningReview({
    required this.roadRuns,
    required this.treadmillRuns,
    required this.roadMovingSeconds,
    required this.paceReference,
    required this.paceZones,
    required this.thresholdHrDate,
    required this.thresholdHr,
    required this.heartRateSeconds,
    required this.roadStability,
    required this.treadmillStability,
    required this.durabilitySamples,
    required this.medianDecouplingPct,
  });

  final int roadRuns;
  final int treadmillRuns;
  final int roadMovingSeconds;
  final String? paceReference;
  final List<PaceExposure> paceZones;
  final String? thresholdHrDate;
  final double? thresholdHr;
  final List<int>? heartRateSeconds;
  final List<StabilityWeek> roadStability;
  final List<StabilityWeek> treadmillStability;
  final int durabilitySamples;
  final double? medianDecouplingPct;

  int get paceSeconds =>
      paceZones.fold(0, (seconds, zone) => seconds + zone.seconds);

  factory RunningReview.decode(String payload) {
    final json = jsonDecode(payload) as Map<String, dynamic>;
    List<StabilityWeek> weeks(String name) => [
      for (final row in (json[name] as List).cast<Map<String, dynamic>>())
        (
          week: DateTime.parse(row['weekStart'] as String),
          workouts: row['workouts'] as int,
          cvPct: (row['medianCvPct'] as num).toDouble(),
        ),
    ];
    return RunningReview(
      roadRuns: json['roadRuns'] as int,
      treadmillRuns: json['treadmillRuns'] as int,
      roadMovingSeconds: json['roadMovingSeconds'] as int,
      paceReference: json['paceReference'] as String?,
      paceZones: [
        for (final row
            in (json['paceZones'] as List).cast<Map<String, dynamic>>())
          (
            key: row['key'] as String,
            seconds: row['seconds'] as int,
            measuredTrimp: (row['measuredTrimp'] as num?)?.toDouble(),
            heartRateSeconds: row['heartRateSeconds'] as int,
          ),
      ],
      thresholdHrDate: json['thresholdHrDate'] as String?,
      thresholdHr: (json['thresholdHr'] as num?)?.toDouble(),
      heartRateSeconds: (json['heartRateSeconds'] as List?)?.cast<int>(),
      roadStability: weeks('roadStability'),
      treadmillStability: weeks('treadmillStability'),
      durabilitySamples: json['durabilitySamples'] as int,
      medianDecouplingPct: (json['medianDecouplingPct'] as num?)?.toDouble(),
    );
  }
}

final runningReviewProvider = FutureProvider.autoDispose
    .family<RunningReview, RunningReviewRange>((ref, range) async {
      final payload = await rust.runningReviewJson(
        from: range.from,
        to: range.to,
      );
      return RunningReview.decode(payload);
    });

final taperReferenceProvider = FutureProvider.autoDispose<TaperReference>((
  ref,
) async {
  final json =
      jsonDecode(await rust.taperReferenceJson()) as Map<String, dynamic>;
  return (
    baselineMeters: (json['baselineWeeklyMeters'] as num?)?.toDouble(),
    recentMeters: (json['recentSevenDayMeters'] as num).toDouble(),
  );
});

String buildRunningEvidence(
  String payload, {
  required bool includePerformance,
  required bool includeLoad,
  required bool includeHeartRate,
}) {
  final review = RunningReview.decode(payload);
  final hr = review.heartRateSeconds;
  return [
    '户外跑 ${review.roadRuns} 次，跑台 ${review.treadmillRuns} 次。以下是整公里分段统计，短间歇可能被平滑。',
    for (final (label, weeks) in [
      ('户外', review.roadStability),
      ('跑台', review.treadmillStability),
    ])
      for (final week in weeks)
        '$label ${formatIsoDate(week.week)} 当周范围内，配速 CV 中位数 ${week.cvPct}%，样本 ${week.workouts} 次',
    if (includePerformance && review.paceSeconds > 0) ...[
      '户外配速区间来源：${review.paceReference}；分段覆盖 ${review.paceSeconds}/${review.roadMovingSeconds} 秒。',
      for (final zone in review.paceZones.where((zone) => zone.seconds > 0))
        '${zone.key} ${zone.seconds} 秒'
            '${includeLoad && zone.measuredTrimp != null ? '，分段估算 TRIMP ${zone.measuredTrimp}（心率覆盖 ${zone.heartRateSeconds} 秒）' : ''}',
    ],
    if (includeHeartRate && hr != null)
      '户外设备阈值心率 ${review.thresholdHr} bpm（${review.thresholdHrDate}）；'
          '<90%、90–100%、≥100% 阈值心率的分段秒数分别为 ${hr.join('、')}。',
    if (includeHeartRate && review.medianDecouplingPct != null)
      '可比平路长跑心率／速度解耦中位数 ${review.medianDecouplingPct}%，样本 ${review.durabilitySamples} 次。',
  ].join('\n');
}
