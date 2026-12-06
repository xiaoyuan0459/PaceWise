import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_client.dart';
import 'package:pacebridge/data/ai_prompts.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/training_quality.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

class WorkoutReview {
  const WorkoutReview({
    required this.summary,
    required this.evidence,
    required this.comparison,
    required this.assessment,
    required this.recommendations,
    required this.limitations,
  });

  final String summary;
  final List<String> evidence;
  final String comparison;
  final String assessment;
  final List<String> recommendations;
  final List<String> limitations;

  factory WorkoutReview.fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw const FormatException('Missing text field');
      }
      return value.trim();
    }

    List<String> list(String key) {
      final value = json[key];
      if (value is! List) return const [];
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return WorkoutReview(
      summary: text('summary'),
      evidence: list('evidence'),
      comparison: text('comparison'),
      assessment: text('assessment'),
      recommendations: list('recommendations'),
      limitations: list('limitations'),
    );
  }

  Map<String, dynamic> toJson() => {
    'summary': summary,
    'evidence': evidence,
    'comparison': comparison,
    'assessment': assessment,
    'recommendations': recommendations,
    'limitations': limitations,
  };
}

class WeeklySummary {
  const WeeklySummary({
    required this.overview,
    required this.keySessions,
    required this.recovery,
    required this.adherence,
    required this.progressRisks,
    required this.nextWeekFocus,
    required this.limitations,
  });

  final String overview;
  final List<String> keySessions;
  final String recovery;
  final String adherence;
  final List<String> progressRisks;
  final List<String> nextWeekFocus;
  final List<String> limitations;

  factory WeeklySummary.fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw const FormatException('Missing text field');
      }
      return value.trim();
    }

    List<String> list(String key) {
      final value = json[key];
      if (value is! List) return const [];
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return WeeklySummary(
      overview: text('overview'),
      keySessions: list('key_sessions'),
      recovery: text('recovery'),
      adherence: text('adherence'),
      progressRisks: list('progress_risks'),
      nextWeekFocus: list('next_week_focus'),
      limitations: list('limitations'),
    );
  }

  Map<String, dynamic> toJson() => {
    'overview': overview,
    'key_sessions': keySessions,
    'recovery': recovery,
    'adherence': adherence,
    'progress_risks': progressRisks,
    'next_week_focus': nextWeekFocus,
    'limitations': limitations,
  };
}

class WeeklyAnalysis {
  const WeeklyAnalysis({
    required this.overview,
    required this.volume,
    required this.load,
    required this.recovery,
    required this.progressRisks,
    required this.nextSteps,
    required this.limitations,
  });

  final String overview;
  final String volume;
  final String load;
  final String recovery;
  final List<String> progressRisks;
  final List<String> nextSteps;
  final List<String> limitations;

  factory WeeklyAnalysis.fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw const FormatException('Missing text field');
      }
      return value.trim();
    }

    List<String> list(String key) {
      final value = json[key];
      if (value is! List) return const [];
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return WeeklyAnalysis(
      overview: text('overview'),
      volume: text('volume'),
      load: text('load'),
      recovery: text('recovery'),
      progressRisks: list('progress_risks'),
      nextSteps: list('next_steps'),
      limitations: list('limitations'),
    );
  }

  Map<String, dynamic> toJson() => {
    'overview': overview,
    'volume': volume,
    'load': load,
    'recovery': recovery,
    'progress_risks': progressRisks,
    'next_steps': nextSteps,
    'limitations': limitations,
  };
}

class CachedWeeklyAnalysis {
  const CachedWeeklyAnalysis({
    required this.endDate,
    required this.generatedAt,
    required this.analysis,
    this.favorite = false,
  });

  final String endDate;
  final DateTime generatedAt;
  final WeeklyAnalysis analysis;
  final bool favorite;

  Map<String, dynamic> toJson() => {
    'endDate': endDate,
    'generatedAt': generatedAt.toIso8601String(),
    'analysis': analysis.toJson(),
    'favorite': favorite,
  };

  factory CachedWeeklyAnalysis.fromJson(Map<String, dynamic> json) {
    final endDate = json['endDate'];
    final generatedAt = DateTime.tryParse('${json['generatedAt']}');
    final analysis = json['analysis'];
    if (endDate is! String ||
        endDate.isEmpty ||
        generatedAt == null ||
        analysis is! Map<String, dynamic>) {
      throw const FormatException('Invalid cached weekly analysis');
    }
    return CachedWeeklyAnalysis(
      endDate: endDate,
      generatedAt: generatedAt,
      analysis: WeeklyAnalysis.fromJson(analysis),
      favorite: json['favorite'] == true,
    );
  }
}

class CachedWorkoutReview {
  const CachedWorkoutReview({
    required this.workoutId,
    required this.generatedAt,
    required this.review,
    this.favorite = false,
  });

  final String workoutId;
  final DateTime generatedAt;
  final WorkoutReview review;
  final bool favorite;

  Map<String, dynamic> toJson() => {
    'workoutId': workoutId,
    'generatedAt': generatedAt.toIso8601String(),
    'review': review.toJson(),
    'favorite': favorite,
  };

  factory CachedWorkoutReview.fromJson(Map<String, dynamic> json) {
    final id = json['workoutId'];
    final generatedAt = DateTime.tryParse('${json['generatedAt']}');
    final review = json['review'];
    if (id is! String ||
        id.isEmpty ||
        generatedAt == null ||
        review is! Map<String, dynamic>) {
      throw const FormatException('Invalid cached workout review');
    }
    return CachedWorkoutReview(
      workoutId: id,
      generatedAt: generatedAt,
      review: WorkoutReview.fromJson(review),
      favorite: json['favorite'] == true,
    );
  }
}

class CachedWeeklySummary {
  const CachedWeeklySummary({
    required this.weekStart,
    required this.generatedAt,
    required this.summary,
    this.favorite = false,
  });

  final String weekStart;
  final DateTime generatedAt;
  final WeeklySummary summary;
  final bool favorite;

  Map<String, dynamic> toJson() => {
    'weekStart': weekStart,
    'generatedAt': generatedAt.toIso8601String(),
    'summary': summary.toJson(),
    'favorite': favorite,
  };

  factory CachedWeeklySummary.fromJson(Map<String, dynamic> json) {
    final weekStart = json['weekStart'];
    final generatedAt = DateTime.tryParse('${json['generatedAt']}');
    final summary = json['summary'];
    if (weekStart is! String ||
        weekStart.isEmpty ||
        generatedAt == null ||
        summary is! Map<String, dynamic>) {
      throw const FormatException('Invalid cached weekly summary');
    }
    return CachedWeeklySummary(
      weekStart: weekStart,
      generatedAt: generatedAt,
      summary: WeeklySummary.fromJson(summary),
      favorite: json['favorite'] == true,
    );
  }
}

class AiAnalysisService {
  const AiAnalysisService();

  static const _fixedRules =
      '''
固定约束：只使用用户授权的数据；不要诊断疾病；不要编造缺失值；先结论、后证据、再建议；严格遵守要求的 JSON 结构。
$runningEvidenceRules
''';

  Future<WorkoutReview> generateWorkoutReview({
    required AiSettings settings,
    required String apiKey,
    required rust.WorkoutDetailDto detail,
    Map<String, String> variables = const {},
  }) async {
    if (!settings.scopes.contains(AiScope.workouts)) {
      throw StateError('Workout data is not authorized');
    }
    final prompt = settings.workoutReviewPrompt.trim().isEmpty
        ? defaultWorkoutReviewPrompt
        : settings.workoutReviewPrompt;
    Future<WorkoutReview> run(String template) async {
      final filled = _fill(template, {
        'workout_data': buildWorkoutData(detail, settings),
        ...variables,
        'training_goal': buildAiTrainingGoal(settings),
      });
      final raw = await _complete(
        settings: settings,
        apiKey: apiKey,
        prompt: '$filled\n$_fixedRules',
      );
      return WorkoutReview.fromJson(_decodeObject(raw));
    }

    try {
      return await run(prompt);
    } on FormatException {
      if (prompt == defaultWorkoutReviewPrompt) rethrow;
      return run(defaultWorkoutReviewPrompt);
    }
  }

  Future<WeeklySummary> generateWeeklySummary({
    required AiSettings settings,
    required String apiKey,
    required Map<String, String> variables,
  }) async {
    if (!settings.scopes.contains(AiScope.workouts)) {
      throw StateError('Workout data is not authorized');
    }
    final prompt = settings.weeklySummaryPrompt.trim().isEmpty
        ? defaultWeeklySummaryPrompt
        : settings.weeklySummaryPrompt;
    Future<WeeklySummary> run(String template) async {
      final filled = _fill(template, {
        ...variables,
        'training_goal': buildAiTrainingGoal(settings),
      });
      final raw = await _complete(
        settings: settings,
        apiKey: apiKey,
        prompt: '$filled\n$_fixedRules',
      );
      return WeeklySummary.fromJson(_decodeObject(raw));
    }

    try {
      return await run(prompt);
    } on FormatException {
      if (prompt == defaultWeeklySummaryPrompt) rethrow;
      return run(defaultWeeklySummaryPrompt);
    }
  }

  Future<WeeklyAnalysis> generateWeeklyAnalysis({
    required AiSettings settings,
    required String apiKey,
    required Map<String, String> variables,
  }) async {
    if (!settings.scopes.contains(AiScope.workouts)) {
      throw StateError('Workout data is not authorized');
    }
    final filled = _fill(defaultWeeklyAnalysisPrompt, {
      ...variables,
      'training_goal': buildAiTrainingGoal(settings),
    });
    final raw = await _complete(
      settings: settings,
      apiKey: apiKey,
      prompt: '$filled\n$_fixedRules',
    );
    return WeeklyAnalysis.fromJson(_decodeObject(raw));
  }

  Future<String> _complete({
    required AiSettings settings,
    required String apiKey,
    required String prompt,
  }) async {
    final client = AiClient();
    final buffer = StringBuffer();
    try {
      await for (final chunk in client.streamChat(
        baseUrl: settings.baseUrl,
        apiKey: apiKey,
        model: settings.model,
        messages: [
          {'role': 'system', 'content': prompt},
          {'role': 'user', 'content': '请按固定 JSON 结构输出。'},
        ],
      )) {
        buffer.write(chunk);
      }
      return buffer.toString().trim();
    } finally {
      client.close();
    }
  }

  String _fill(String template, Map<String, String> values) {
    var result = template;
    for (final entry in values.entries) {
      result = result.replaceAll(
        '{${entry.key}}',
        entry.value.trim().isEmpty ? '未授权或暂无数据' : entry.value,
      );
    }
    return result;
  }

  Map<String, dynamic> _decodeObject(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      text = text.replaceFirst(RegExp(r'\s*```$'), '');
    }
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const FormatException('AI response does not contain a JSON object');
    }
    final decoded = jsonDecode(text.substring(start, end + 1));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('AI response JSON is not an object');
    }
    return decoded;
  }
}

String buildWorkoutData(rust.WorkoutDetailDto detail, AiSettings settings) {
  final start = DateTime.fromMillisecondsSinceEpoch(detail.startTimeMs);
  return [
    '类型：${detail.workoutType}',
    '日期：${formatIsoDate(start)}',
    '距离：${formatKilometers(detail.distanceMeters)} km',
    '总时长：${formatDuration(detail.durationSeconds)}',
    '平均配速：${formatPace(detail.avgPaceSecPerKm)}/km',
    if (settings.scopes.contains(AiScope.heartRate))
      '平均心率：${detail.avgHr ?? '--'} bpm',
    if (settings.scopes.contains(AiScope.performance))
      '即时跑力：${formatDecimal(detail.instantPower)}',
    if (settings.scopes.contains(AiScope.load))
      '训练负荷：${formatDecimal(detail.trainingLoad)}',
    '步频：${formatDecimal(detail.avgCadenceSpm)} spm',
    '步幅：${formatDecimal(detail.avgStrideCm)} cm',
    '触地时间：${formatDecimal(detail.avgGroundContactMs)} ms',
    '垂直振幅：${formatDecimal(detail.avgVerticalOscillationMm)} mm',
    '垂直步幅比：${formatDecimal(detail.avgVerticalRatioPct)}%',
    if (detail.splits.isNotEmpty)
      '分段：${detail.splits.map((split) => ['第 ${split.index} 段 ${formatKilometers(split.distanceMeters, digits: 2)} km ${formatDuration(split.durationSeconds)}', if (split.partial) '末段或不完整', if (settings.scopes.contains(AiScope.heartRate) && split.avgHr != null) '平均心率 ${split.avgHr} bpm', if (split.elevationGainM != null && split.elevationLossM != null) '爬升 ${formatDecimal(split.elevationGainM)} m／下降 ${formatDecimal(split.elevationLossM)} m'].join(' · ')).join('；')}',
  ].join('\n');
}

String buildRecentRuns(
  List<rust.WorkoutSummaryDto> workouts, {
  required bool includeLoad,
}) {
  if (workouts.isEmpty) return '';
  return workouts
      .take(12)
      .map(
        (workout) =>
            '- ${formatIsoDate(DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs))} · '
            '${workout.workoutType} · ${formatKilometers(workout.distanceMeters)} km · '
            '${formatPace(workout.avgPaceSecPerKm)}/km'
            '${includeLoad ? ' · 负荷 ${formatDecimal(workout.trainingLoad)}' : ''}',
      )
      .join('\n');
}

String buildWeekData(
  List<rust.WorkoutSummaryDto> workouts,
  rust.MetricSummaryDto? summary,
  AiSettings settings,
) {
  final distance = workouts.fold<double>(
    0,
    (sum, workout) => sum + (workout.distanceMeters ?? 0),
  );
  final seconds = workouts.fold<int>(
    0,
    (sum, workout) => sum + workout.durationSeconds,
  );
  return [
    '训练次数：${workouts.length}',
    '总距离：${formatKilometers(distance)} km',
    '总时长：${formatDuration(seconds)}',
    if (settings.scopes.contains(AiScope.load))
      '总负荷（TRIMP）：${formatDecimal(summary?.trainingLoad)}',
    if (settings.scopes.contains(AiScope.performance))
      '当前跑力：${formatDecimal(summary?.currentPower)}',
    '平均配速：${formatPace(summary?.avgPaceSecPerKm)}/km',
    if (settings.scopes.contains(AiScope.recovery))
      '恢复比例：${formatDecimal(summary?.recoveryRatio)}%',
    '关键训练：${buildRecentRuns(workouts, includeLoad: settings.scopes.contains(AiScope.load))}',
  ].join('\n');
}

String buildBaselineData(rust.MetricSummaryDto? summary, AiSettings settings) {
  return [
    if (settings.scopes.contains(AiScope.performance))
      '当前跑力 ${formatDecimal(summary?.currentPower)}',
    if (settings.scopes.contains(AiScope.workouts)) ...[
      '距离 ${formatKilometers(summary?.distanceMeters)} km',
      '平均配速 ${formatPace(summary?.avgPaceSecPerKm)}/km',
    ],
    if (settings.scopes.contains(AiScope.load))
      '训练负荷 ${formatDecimal(summary?.trainingLoad)}',
  ].join(' · ');
}

String buildPlanAdherence(PlanReviewDraft? plan) {
  if (plan == null) return '';
  final evaluated = plan.plannedDays - plan.unverifiedDays;
  return '完成率 ${formatDecimal(plan.completionRate)}% · '
      '完成 ${plan.completedDays}/$evaluated（有结论的课表） · '
      '部分完成 ${plan.partialDays} · 数据不足 ${plan.unverifiedDays} · '
      '漏练 ${plan.missedDays} · 计划外 ${plan.extraDays} · '
      '平均质量 ${formatDecimal(plan.averageQuality)}';
}

DateTime previousCompletedWeekStart(DateTime today) =>
    DateTime(today.year, today.month, today.day - today.weekday - 6);

Future<rust.WeeklyTrainingDataDto> loadWeeklyTrainingData(
  AiSettings settings,
  DateTime from,
) => rust.weeklyTrainingData(
  from: formatIsoDate(from),
  baselineDays: aiLookbackDays(settings),
  includeRecovery: settings.scopes.contains(AiScope.recovery),
  includePlan: settings.scopes.contains(AiScope.plan),
);

Map<String, String> buildWeeklySummaryVariables(
  rust.WeeklyTrainingDataDto data,
  AiSettings settings,
) => {
  'week_data': buildWeekData(data.workouts, data.summary, settings),
  'key_sessions': buildRecentRuns(
    data.workouts,
    includeLoad: settings.scopes.contains(AiScope.load),
  ),
  'recovery_data': settings.scopes.contains(AiScope.recovery)
      ? buildRecoveryData(data.sleep, data.recovery)
      : '',
  'plan_adherence': weeklyPlanAdherence(data.planReviewJson, settings),
  'baseline_data': buildBaselineData(data.baseline, settings),
  'running_evidence': buildAuthorizedRunningEvidence(
    data.runningReviewJson,
    settings,
  ),
};

String weeklyPlanAdherence(String? json, AiSettings settings) =>
    json == null || !settings.scopes.contains(AiScope.plan)
    ? ''
    : buildPlanAdherence(
        PlanReviewDraft.fromJson(jsonDecode(json) as Map<String, dynamic>),
      );

String buildRecoveryData(
  rust.SleepSummaryDto? sleep,
  List<rust.RecoveryDayDto> recoveryDays,
) {
  final measured = recoveryDays
      .where((day) => day.fullyRecovered != null)
      .length;
  final recovered = recoveryDays
      .where((day) => day.fullyRecovered == true)
      .length;
  return [
    '睡眠晚数：${sleep?.nights ?? '--'}',
    '平均睡眠：${sleep?.averageDurationMinutes ?? '--'} 分钟',
    '平均入睡：${formatClockMinutes(sleep?.averageBedtimeMinutes)}',
    '平均起床：${formatClockMinutes(sleep?.averageWakeMinutes)}',
    '规律分：${formatDecimal(sleep?.regularityScore)}',
    '恢复信号接近个人基线：${measured == 0 ? '--' : '$recovered/$measured'}',
  ].join('\n');
}

String buildPersonalRecords(rust.PersonalRecordsDto? records) {
  if (records == null) return '';
  return records.records
      .where((record) => record.best != null)
      .map(
        (record) => '- ${record.key}: ${formatDuration(record.best!.seconds)}',
      )
      .join('\n');
}

Future<T> _readOr<T>(Future<T> future, T fallback) async {
  try {
    return await future;
  } catch (_) {
    return fallback;
  }
}

/// 启动或同步完成后在后台补缺失的分析。失败不影响页面，缓存负责去重。
Future<void> runAutomaticAiAnalyses(WidgetRef ref) async {
  final settings = ref.read(aiSettingsProvider).asData?.value;
  if (settings == null || !settings.ready) return;
  final apiKey = await ref.read(aiSettingsProvider.notifier).readKey();
  if (apiKey == null || apiKey.isEmpty) return;
  if (settings.autoAnalyzeWorkouts &&
      settings.scopes.contains(AiScope.workouts)) {
    await _automaticWorkoutReviews(ref, settings, apiKey);
  }
  if (settings.weeklySummaryEnabled &&
      settings.scopes.contains(AiScope.workouts)) {
    await _automaticWeeklySummary(ref, settings, apiKey);
  }
}

Future<void> _automaticWorkoutReviews(
  WidgetRef ref,
  AiSettings settings,
  String apiKey,
) async {
  final lookback = aiLookbackDays(settings);
  final today = dateOnly(DateTime.now());
  final workouts = await _readOr(
    ref.read(recentWorkoutsProvider(60).future),
    const <rust.WorkoutSummaryDto>[],
  );
  final running = filterAiWorkouts(
    workouts,
    end: today,
    days: lookback,
    runningOnly: true,
  );
  for (final workout in running.take(3)) {
    if (await AiAnalysisStore.loadWorkoutReview(workout.workoutId) != null) {
      continue;
    }
    final detail = await _readOr(
      ref.read(workoutDetailProvider(workout.workoutId).future),
      null,
    );
    if (detail == null) continue;
    try {
      final recent = filterAiWorkouts(
        await _readOr(
          ref.read(recentWorkoutsProvider(60).future),
          const <rust.WorkoutSummaryDto>[],
        ),
        end: today,
        days: lookback,
        runningOnly: true,
      );
      final records = settings.scopes.contains(AiScope.performance)
          ? await _readOr(ref.read(personalRecordsProvider.future), null)
          : null;
      final recovery = settings.scopes.contains(AiScope.recovery)
          ? await _readOr(
              ref.read(recoveryDaysProvider(lookback).future),
              const <rust.RecoveryDayDto>[],
            )
          : const <rust.RecoveryDayDto>[];
      final sleep = settings.scopes.contains(AiScope.recovery)
          ? await _readOr(ref.read(sleepSummaryProvider(lookback).future), null)
          : null;
      final plan = settings.scopes.contains(AiScope.plan)
          ? await _readOr(ref.read(planEditorProvider.future), null)
          : null;
      final date = formatIsoDate(
        DateTime.fromMillisecondsSinceEpoch(detail.startTimeMs),
      );
      final planned = plan?.document.workoutOn(date);
      final review = await const AiAnalysisService().generateWorkoutReview(
        settings: settings,
        apiKey: apiKey,
        detail: detail,
        variables: {
          'recent_runs': buildRecentRuns(
            recent,
            includeLoad: settings.scopes.contains(AiScope.load),
          ),
          'plan_target': planned == null
              ? ''
              : '${planned.name} · ${planned.focus} · ${planned.description}',
          'recovery_data': settings.scopes.contains(AiScope.recovery)
              ? buildRecoveryData(sleep, recovery)
              : '',
          'personal_records': settings.scopes.contains(AiScope.performance)
              ? buildPersonalRecords(records)
              : '',
        },
      );
      await AiAnalysisStore.saveWorkoutReview(
        CachedWorkoutReview(
          workoutId: detail.workoutId,
          generatedAt: DateTime.now(),
          review: review,
        ),
      );
      ref.invalidate(workoutReviewProvider(detail.workoutId));
      ref.invalidate(recentWorkoutReviewsProvider);
    } catch (_) {
      // 后台分析失败不打断启动或同步，下次启动再试。
    }
  }
}

Future<void> _automaticWeeklySummary(
  WidgetRef ref,
  AiSettings settings,
  String apiKey,
) async {
  final weekStart = previousCompletedWeekStart(DateTime.now());
  final weekKey = formatIsoDate(weekStart);
  if (await AiAnalysisStore.loadWeeklySummary(weekKey) != null) return;
  try {
    final data = await loadWeeklyTrainingData(settings, weekStart);
    if (data.workouts.isEmpty) return;
    final result = await const AiAnalysisService().generateWeeklySummary(
      settings: settings,
      apiKey: apiKey,
      variables: buildWeeklySummaryVariables(data, settings),
    );
    await AiAnalysisStore.saveWeeklySummary(
      CachedWeeklySummary(
        weekStart: weekKey,
        generatedAt: DateTime.now(),
        summary: result,
      ),
    );
    ref.invalidate(latestWeeklySummaryProvider);
  } catch (_) {
    // 周总结失败不影响历史总结或训练数据。
  }
}

final workoutReviewProvider =
    FutureProvider.family<CachedWorkoutReview?, String>((ref, workoutId) {
      return AiAnalysisStore.loadWorkoutReview(workoutId);
    });

final recentWorkoutReviewsProvider = FutureProvider<List<CachedWorkoutReview>>((
  ref,
) {
  return AiAnalysisStore.recentWorkoutReviews();
});

final latestWeeklySummaryProvider = FutureProvider<CachedWeeklySummary?>((ref) {
  return AiAnalysisStore.loadLatestWeeklySummary();
});

final weeklyAnalysisProvider =
    FutureProvider.family<CachedWeeklyAnalysis?, String>((ref, endDate) {
      return AiAnalysisStore.loadWeeklyAnalysis(endDate);
    });

final latestWeeklyAnalysisProvider = FutureProvider<CachedWeeklyAnalysis?>((
  ref,
) {
  return AiAnalysisStore.loadLatestWeeklyAnalysis();
});

class AiAnalysisStore {
  static const _workoutPrefix = 'ai_workout_review_v2_';
  static const _weeklyPrefix = 'ai_weekly_summary_v2_';
  static const _weeklyAnalysisPrefix = 'ai_weekly_analysis_v1_';
  static const _recentKey = 'ai_recent_workout_reviews_v2';

  static Future<CachedWorkoutReview?> loadWorkoutReview(
    String workoutId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_workoutPrefix$workoutId');
    if (raw == null) return null;
    try {
      return CachedWorkoutReview.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveWorkoutReview(CachedWorkoutReview cached) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_workoutPrefix${cached.workoutId}',
      jsonEncode(cached.toJson()),
    );
    final recent = prefs.getStringList(_recentKey) ?? const [];
    final next = [
      cached.workoutId,
      ...recent.where((id) => id != cached.workoutId),
    ].take(20).toList();
    await prefs.setStringList(_recentKey, next);
  }

  static Future<void> setWorkoutReviewFavorite(
    String workoutId,
    bool favorite,
  ) async {
    final cached = await loadWorkoutReview(workoutId);
    if (cached == null) return;
    await saveWorkoutReview(
      CachedWorkoutReview(
        workoutId: cached.workoutId,
        generatedAt: cached.generatedAt,
        review: cached.review,
        favorite: favorite,
      ),
    );
  }

  static Future<List<CachedWorkoutReview>> recentWorkoutReviews({
    int limit = 10,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_recentKey) ?? const [];
    final result = <CachedWorkoutReview>[];
    for (final id in ids) {
      final cached = await loadWorkoutReview(id);
      if (cached != null) result.add(cached);
      if (result.length >= limit) break;
    }
    return result;
  }

  static Future<CachedWeeklySummary?> loadWeeklySummary(
    String weekStart,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_weeklyPrefix$weekStart');
    if (raw == null) return null;
    try {
      return CachedWeeklySummary.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<CachedWeeklySummary?> loadLatestWeeklySummary() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs.getKeys().where((key) => key.startsWith(_weeklyPrefix)).toList()
          ..sort();
    if (keys.isEmpty) return null;
    return loadWeeklySummary(keys.last.substring(_weeklyPrefix.length));
  }

  static Future<void> saveWeeklySummary(CachedWeeklySummary cached) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_weeklyPrefix${cached.weekStart}',
      jsonEncode(cached.toJson()),
    );
  }

  static Future<CachedWeeklyAnalysis?> loadWeeklyAnalysis(
    String endDate,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_weeklyAnalysisPrefix$endDate');
    if (raw == null) return null;
    try {
      return CachedWeeklyAnalysis.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<CachedWeeklyAnalysis?> loadLatestWeeklyAnalysis() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs
            .getKeys()
            .where((key) => key.startsWith(_weeklyAnalysisPrefix))
            .toList()
          ..sort();
    if (keys.isEmpty) return null;
    return loadWeeklyAnalysis(
      keys.last.substring(_weeklyAnalysisPrefix.length),
    );
  }

  static Future<void> saveWeeklyAnalysis(CachedWeeklyAnalysis cached) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_weeklyAnalysisPrefix${cached.endDate}',
      jsonEncode(cached.toJson()),
    );
  }

  static Future<void> setWeeklyAnalysisFavorite(
    String endDate,
    bool favorite,
  ) async {
    final cached = await loadWeeklyAnalysis(endDate);
    if (cached == null) return;
    await saveWeeklyAnalysis(
      CachedWeeklyAnalysis(
        endDate: cached.endDate,
        generatedAt: cached.generatedAt,
        analysis: cached.analysis,
        favorite: favorite,
      ),
    );
  }

  static Future<void> setWeeklySummaryFavorite(
    String weekStart,
    bool favorite,
  ) async {
    final cached = await loadWeeklySummary(weekStart);
    if (cached == null) return;
    await saveWeeklySummary(
      CachedWeeklySummary(
        weekStart: cached.weekStart,
        generatedAt: cached.generatedAt,
        summary: cached.summary,
        favorite: favorite,
      ),
    );
  }
}
