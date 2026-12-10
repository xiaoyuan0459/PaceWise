import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/morning_guidance.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/data/training_quality.dart';

/// 当前窗口的五个核心指标 + 上一周期对照。
final metricSummaryProvider =
    FutureProvider.family<rust.MetricSummaryDto?, int>((ref, days) async {
      return bridgeCall(() => rust.metricSummary(windowDays: days));
    });

typedef TrendQuery = ({String metric, int days});

/// 单指标逐日趋势：`power` / `distance` / `pace` / `load` / `recovery`。
final metricTrendProvider =
    FutureProvider.family<List<rust.TrendPointDto>, TrendQuery>((
      ref,
      query,
    ) async {
      return bridgeCall(
            () =>
                rust.metricTrend(metric: query.metric, windowDays: query.days),
          ) ??
          const [];
    });

/// 每日训练负荷，做堆叠柱状图用。
final loadDistributionProvider =
    FutureProvider.family<List<rust.LoadDayDto>, int>((ref, days) async {
      return bridgeCall(() => rust.loadDistribution(windowDays: days)) ??
          const [];
    });

/// 每日恢复分。
final recoveryDaysProvider =
    FutureProvider.family<List<rust.RecoveryDayDto>, int>((ref, days) async {
      return bridgeCall(() => rust.recoveryDays(windowDays: days)) ?? const [];
    });

/// 最近训练明细，开始时间倒序。
final recentWorkoutsProvider =
    FutureProvider.family<List<rust.WorkoutSummaryDto>, int>((
      ref,
      limit,
    ) async {
      return bridgeCall(() => rust.recentWorkouts(limit: limit)) ?? const [];
    });

/// 日期窗口内的可见训练，用于日志与逐日分析。
final workoutsInRangeProvider = FutureProvider.autoDispose
    .family<List<rust.WorkoutSummaryDto>?, ({String from, String to})>((
      ref,
      range,
    ) async {
      const pageSize = 100;
      final workouts = <rust.WorkoutSummaryDto>[];
      while (true) {
        final page = bridgeCall(
          () => rust.workoutsPageBetween(
            from: range.from,
            to: range.to,
            limit: pageSize,
            offset: workouts.length,
          ),
        );
        if (page == null) return null;
        workouts.addAll(page);
        if (page.length < pageSize) return workouts;
      }
    });

/// 成绩预测与竞赛跑力（Daniels VDOT）。
final performanceSummaryProvider = FutureProvider<rust.PerformanceSummaryDto?>((
  ref,
) async {
  return bridgeCall(() => rust.performanceSummary());
});

/// 逐日成绩跑力趋势。
final performancePowerTrendProvider =
    FutureProvider.family<List<rust.TrendPointDto>, int>((ref, days) async {
      return bridgeCall(() => rust.performancePowerTrend(windowDays: days)) ??
          const [];
    });

/// 对外统一展示的「当前跑力」和一个变化值。
///
/// [fromResults] 为真表示来自成绩（最近 180 天各距离最好成绩综合出的 VDOT），
/// 为假表示还没有有效成绩、退回了心率当前跑力。
typedef HeadlinePower = ({double? value, double? previous, bool fromResults});

/// 页面上只出现一个「当前跑力」。
///
/// 优先用成绩跑力，没有有效成绩时退回 30 天的心率当前跑力；和内核取训练
/// 配速区间的顺序一致，所以配速区间、成绩预测和顶栏的数字对得上。
/// [HeadlinePower.previous] 是上一个同长度周期的值。
final headlinePowerProvider = FutureProvider<HeadlinePower>((ref) async {
  final performance = await ref.watch(performanceSummaryProvider.future);
  final result = performance?.power;
  if (result != null) {
    return (
      value: result,
      previous: performance?.previousPower,
      fromResults: true,
    );
  }
  final summary = await ref.watch(metricSummaryProvider(30).future);
  return (
    value: summary?.currentPower,
    previous: summary?.previousPower,
    fromResults: false,
  );
});

/// 各距离的历史最佳与次佳成绩。
final personalRecordsProvider = FutureProvider<rust.PersonalRecordsDto?>((
  ref,
) async {
  return bridgeCall(() => rust.personalRecords());
});

/// 当前跑力对应的训练配速区间。
final trainingZonesProvider = FutureProvider<rust.TrainingZonesDto?>((
  ref,
) async {
  return bridgeCall(() => rust.trainingZones());
});

/// 跑步五维能力画像（耐力、速度、阈值、稳态、经济性）。
final abilityProfileProvider =
    FutureProvider.family<rust.RunningAbilityProfileDto?, int>((
      ref,
      days,
    ) async {
      return bridgeCall(() => rust.abilityProfile(windowDays: days));
    });

/// 逐日体能 / 疲劳 / 状况。
final loadStateProvider =
    FutureProvider.family<List<rust.LoadStatePointDto>, int>((ref, days) async {
      return bridgeCall(() => rust.loadState(windowDays: days)) ?? const [];
    });

enum LoadBalance { belowTypical, balanced, aboveTypical }

rust.LoadStatePointDto? loadStateForDisplay(
  List<rust.LoadStatePointDto> points,
) {
  if (points.isEmpty) return null;
  for (var i = points.length - 1; i >= 0; i--) {
    if (points[i].form != null) return points[i];
  }
  return points.last;
}

LoadBalance? loadBalance(rust.LoadStatePointDto? point) {
  final fitness = point?.fitness;
  final fatigue = point?.fatigue;
  if (fitness == null || fatigue == null || fitness + fatigue < 1) return null;
  // Compare the two normalized load windows on the same scale.
  final ratio = (fatigue - fitness) / ((fatigue + fitness) / 2);
  return switch (ratio) {
    > 0.15 => LoadBalance.aboveTypical,
    < -0.15 => LoadBalance.belowTypical,
    _ => LoadBalance.balanced,
  };
}

typedef PeriodStatsQuery = ({String period, int offset});

/// 自然周 / 月 / 年 / 全部的跑步汇总。
final periodStatsProvider =
    FutureProvider.family<rust.PeriodStatsDto?, PeriodStatsQuery>((
      ref,
      query,
    ) async {
      return bridgeCall(
        () => rust.periodStats(period: query.period, offset: query.offset),
      );
    });

final sportPeriodStatsProvider = FutureProvider.autoDispose
    .family<rust.PeriodStatsDto?, ({String period, int offset, String sport})>((
      ref,
      query,
    ) async {
      return rust.sportPeriodStats(
        period: query.period,
        offset: query.offset,
        sport: query.sport,
      );
    });

/// 按配速区间汇总的跑步技术指标。
final technicalStatsProvider =
    FutureProvider.family<rust.TechnicalStatsDto?, int>((ref, days) async {
      return bridgeCall(() => rust.technicalStats(windowDays: days));
    });

/// 最近若干天的夜间睡眠摘要。
final sleepSummaryProvider = FutureProvider.family<rust.SleepSummaryDto?, int>((
  ref,
  days,
) async {
  return bridgeCall(() => rust.sleepSummary(windowDays: days));
});

/// 当前乳酸阈值心率与配速。
final lactateThresholdProvider = FutureProvider<rust.LactateThresholdDto?>((
  ref,
) async {
  return bridgeCall(() => rust.lactateThreshold());
});

/// 训练记录按月汇总，列表页的月份标题用。
final workoutMonthsProvider = FutureProvider<List<rust.WorkoutMonthSummaryDto>>(
  (ref) async {
    return bridgeCall(() => rust.workoutMonths()) ?? const [];
  },
);

/// 单条训练详情：汇总、每公里分段和降采样轨迹。
final workoutDetailProvider =
    FutureProvider.family<rust.WorkoutDetailDto?, String>((ref, id) async {
      return bridgeCall<rust.WorkoutDetailDto?>(
        () => rust.workoutDetail(workoutId: id),
      );
    });

/// 同步完成或重新授权后让所有分析查询重新取数。
void invalidateAnalytics(WidgetRef ref) {
  ref.invalidate(metricSummaryProvider);
  ref.invalidate(metricTrendProvider);
  ref.invalidate(loadDistributionProvider);
  ref.invalidate(recoveryDaysProvider);
  ref.invalidate(recentWorkoutsProvider);
  ref.invalidate(workoutsInRangeProvider);
  ref.invalidate(performanceSummaryProvider);
  ref.invalidate(performancePowerTrendProvider);
  ref.invalidate(personalRecordsProvider);
  ref.invalidate(trainingZonesProvider);
  ref.invalidate(abilityProfileProvider);
  ref.invalidate(loadStateProvider);
  ref.invalidate(periodStatsProvider);
  ref.invalidate(sportPeriodStatsProvider);
  ref.invalidate(technicalStatsProvider);
  ref.invalidate(sleepSummaryProvider);
  ref.invalidate(lactateThresholdProvider);
  ref.invalidate(workoutMonthsProvider);
  ref.invalidate(workoutDetailProvider);
  ref.invalidate(workoutQualityProvider);
  ref.invalidate(planReviewProvider);
  ref.invalidate(runningReviewProvider);
  ref.invalidate(taperReferenceProvider);
  ref.invalidate(morningGuidanceProvider);
}
