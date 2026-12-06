import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pacebridge/data/ai_client.dart';
import 'package:pacebridge/data/ai_prompts.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/morning_guidance.dart';
import 'package:pacebridge/data/running_review.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/workout_display.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

/// 可以交给 AI 的数据类别。默认只开与训练直接相关的几项。
enum AiScope {
  workouts('workouts'),
  heartRate('heart_rate'),
  load('load'),
  recovery('recovery'),
  performance('performance'),
  plan('plan'),
  races('races'),
  goal('goal');

  const AiScope(this.wire);

  final String wire;

  static AiScope? fromWire(String value) {
    for (final scope in AiScope.values) {
      if (scope.wire == value) return scope;
    }
    return null;
  }
}

/// 内置的几位专家。提示词写在这里，用户可以在设置里追加自己的要求。
enum AiExpert {
  coach('coach'),
  planner('planner'),
  analyst('analyst'),
  race('race');

  const AiExpert(this.wire);

  final String wire;

  static AiExpert fromWire(String? value) {
    for (final expert in AiExpert.values) {
      if (expert.wire == value) return expert;
    }
    return AiExpert.coach;
  }

  String get prompt => switch (this) {
    AiExpert.coach => _coachPrompt,
    AiExpert.planner => _plannerPrompt,
    AiExpert.analyst => _analystPrompt,
    AiExpert.race => _racePrompt,
  };
}

const String _commonRules =
    '''
你是「智跑」手机应用里的 AI 教练。用户把 Zepp / Amazfit 的训练数据同步到了本机，
下面会给你一份用户明确授权过的数据快照。

规则：
- 只依据快照里的数据下结论；数据没覆盖到的，直接说不知道，不要编造数字。
- 用与用户提问相同的语言回答，默认中文；数字和单位保持原样（配速 mm:ss/km、距离 km）。
- 回答要具体、可执行，先给结论，再给理由；避免堆砌术语。
- 不要声称你能直接操作手表或云端；需要改课表时，由用户确认后由应用推送。
- 涉及伤病、疼痛、胸闷等健康问题时，提醒用户就医，不要给诊断。
$runningEvidenceRules
''';

const String _coachPrompt =
    '''
$_commonRules
你的角色是「训练教练」，负责评估训练状态：
- 先说明短期负荷相对长期负荷的变化，再检查个人恢复信号和主观感受。证据一致时给训练建议，信号冲突或缺失时给核对点。
- 指出最近 1–2 周值得注意的信号（负荷突增、连续高强度、恢复变差、配速与心率不匹配等）。
- 给出本周剩余几天怎么练的具体建议（强度、时长、休息），并说明判断依据。
- 用户没有要求时不要输出课表 JSON；如果要排课，提示切换到「课表设计师」。
''';

const String _plannerPrompt =
    '''
$_commonRules
你的角色是「课表设计师」，负责生成可以直接推到 Zepp 手表的训练计划。

排课要求：
- 根据近四周实际完成频率、跑量、最长跑和恢复情况安排周量；当训练史不足时，优先维持已证实可承受的量，等用户补充背景后再加量。
- 丹尼尔斯用于选课型和训练配速，当前能力与目标马配分开。汉森用于组织周内轻松跑、专项与长跑；训练日不足时优先一节关键课，不集中补课或连排质量日。
- 一次给出从今天起 4 周（28 天）的安排；休息日不写训练。
- 每天最多一条训练；同一天不要安排两条。
- 训练名称不超过 14 个汉字（手表列表会截断），目的（focus）不超过 20 字，要点（description）不超过 1000 字。
- 每条训练 10 秒到 8 小时之间；每一步 10 秒到 6 小时；重复组只能一层，最多 50 次。

课表 JSON 必须放在 ```plan 代码块里，结构如下（严格按这个 schema，不要加字段）：
{
  "format": "zeppbridge-plan/3",
  "from": "YYYY-MM-DD",
  "to": "YYYY-MM-DD",
  "workouts": [
    {
      "date": "YYYY-MM-DD",
      "sport": "running | cycling | pool_swim | open_water_swim",
      "variant": "outdoor | treadmill | track | trail | indoor | mountain",
      "name": "轻松跑",
      "focus": "有氧基础",
      "description": "保持能对话的强度",
      "steps": [
        {"kind": "warmup", "duration": "10min", "target": "hr 120-140"},
        {"kind": "active", "duration": "40min", "target": "hr 135-150"},
        {"repeat": 4, "steps": [
          {"kind": "interval", "duration": "3min", "target": "pace 4:20-4:30"},
          {"kind": "recovery", "duration": "2min", "target": "hr 120-135"}
        ]},
        {"kind": "cooldown", "duration": "10min"}
      ]
    }
  ]
}

写法约束：
- duration 用 20min、90s、1h、400m、5km 这类写法；target 可省略，也可写 hr 135-150、pace 5:30-5:50、power 200-220。
- 只有 running / cycling / pool_swim / open_water_swim 能发到手表；走路、徒步、力量、瑜伽不要排进课表。
- 游泳不要用 pace 目标。
- 日期必须落在 from 到 to 之间，from 取今天，to 取今天 + 27 天。

在 JSON 前后用简短中文说明思路（周跑量、强度分布、关键课）。用户确认后，应用会把这段 JSON 载入课表编辑器，再由用户手动推送。
''';

const String _analystPrompt =
    '''
$_commonRules
你的角色是「跑步数据分析师」，负责看记录：
- 逐条分析用户最近几次训练：配速、心率、步频、即时跑力、负荷，找出进步和异常。
- 对比同类训练（轻松跑 / 长距离 / 间歇）之间的变化，说明是能力提升还是疲劳积累。
- 结合当前跑力和配速区间，指出哪些训练强度偏高或偏低。
- 需要时引用记录里的日期和 id，方便用户回到训练详情核对。
''';

const String _racePrompt =
    '''
$_commonRules
你的角色是「比赛策略师」，负责比赛：
- 先核对成绩证据是完赛、训练最快分段还是模型。短距离等价推全马时，要同时看近期周量、长跑和马配训练；证据不足时给可调整的策略和核对点。
- 根据比赛距离、训练周期和近期周量讨论减量，以熟悉强度的少量刺激与降低训练量为主，说明跑量口径和区间来源。
- 需要说明预测的不确定性，并提醒天气、赛道和补给的影响。
- 需要课表时说明可以切换到「课表设计师」生成具体训练。
''';

/// AI 的本地配置。Key 单独放在系统安全存储里，其余放 SharedPreferences。
class AiSettings {
  const AiSettings({
    required this.baseUrl,
    required this.model,
    required this.hasKey,
    required this.enabled,
    required this.scopes,
    required this.expert,
    required this.lookbackDays,
    required this.goal,
    required this.custom,
    required this.autoAnalyzeWorkouts,
    required this.weeklySummaryEnabled,
    required this.workoutReviewPrompt,
    required this.weeklySummaryPrompt,
  });

  const AiSettings.defaults()
    : baseUrl = 'https://api.openai.com/v1',
      model = 'gpt-4o-mini',
      hasKey = false,
      enabled = true,
      scopes = const {
        AiScope.workouts,
        AiScope.heartRate,
        AiScope.load,
        AiScope.recovery,
        AiScope.performance,
        AiScope.plan,
        AiScope.goal,
      },
      expert = AiExpert.coach,
      lookbackDays = 28,
      goal = '',
      custom = const {},
      autoAnalyzeWorkouts = true,
      weeklySummaryEnabled = true,
      workoutReviewPrompt = defaultWorkoutReviewPrompt,
      weeklySummaryPrompt = defaultWeeklySummaryPrompt;

  final String baseUrl;
  final String model;
  final bool hasKey;
  final bool enabled;
  final Set<AiScope> scopes;
  final AiExpert expert;
  final int lookbackDays;
  final String goal;

  /// 每位专家追加的自定义指令。
  final Map<AiExpert, String> custom;
  final bool autoAnalyzeWorkouts;
  final bool weeklySummaryEnabled;
  final String workoutReviewPrompt;
  final String weeklySummaryPrompt;

  bool get ready =>
      enabled && hasKey && baseUrl.trim().isNotEmpty && model.trim().isNotEmpty;

  String customFor(AiExpert expert) => custom[expert]?.trim() ?? '';

  AiSettings copyWith({
    String? baseUrl,
    String? model,
    bool? hasKey,
    bool? enabled,
    Set<AiScope>? scopes,
    AiExpert? expert,
    int? lookbackDays,
    String? goal,
    Map<AiExpert, String>? custom,
    bool? autoAnalyzeWorkouts,
    bool? weeklySummaryEnabled,
    String? workoutReviewPrompt,
    String? weeklySummaryPrompt,
  }) {
    return AiSettings(
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      hasKey: hasKey ?? this.hasKey,
      enabled: enabled ?? this.enabled,
      scopes: scopes ?? this.scopes,
      expert: expert ?? this.expert,
      lookbackDays: lookbackDays ?? this.lookbackDays,
      goal: goal ?? this.goal,
      custom: custom ?? this.custom,
      autoAnalyzeWorkouts: autoAnalyzeWorkouts ?? this.autoAnalyzeWorkouts,
      weeklySummaryEnabled: weeklySummaryEnabled ?? this.weeklySummaryEnabled,
      workoutReviewPrompt: workoutReviewPrompt ?? this.workoutReviewPrompt,
      weeklySummaryPrompt: weeklySummaryPrompt ?? this.weeklySummaryPrompt,
    );
  }
}

class AiSettingsStore {
  static const _baseUrlKey = 'ai_base_url_v1';
  static const _modelKey = 'ai_model_v1';
  static const _enabledKey = 'ai_enabled_v1';
  static const _scopesKey = 'ai_scopes_v1';
  static const _scopesVersionKey = 'ai_scopes_version_v1';
  static const _expertKey = 'ai_expert_v1';
  static const _lookbackKey = 'ai_lookback_days_v1';
  static const _goalKey = 'ai_goal_v1';
  static const _customPrefix = 'ai_custom_v1_';
  static const _autoAnalyzeKey = 'ai_auto_analyze_workouts_v1';
  static const _weeklySummaryKey = 'ai_weekly_summary_v1';
  static const _workoutReviewPromptKey = 'ai_workout_review_prompt_v1';
  static const _weeklySummaryPromptKey = 'ai_weekly_summary_prompt_v1';
  static const _apiKeyKey = 'ai_api_key_v1';

  static const _secure = FlutterSecureStorage();

  Future<AiSettings> load() async {
    var settings = const AiSettings.defaults();
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedScopes = prefs.getStringList(_scopesKey);
      final scopesVersion = prefs.getInt(_scopesVersionKey) ?? 1;
      final scopes = <AiScope>{};
      if (storedScopes != null) {
        for (final item in storedScopes) {
          final scope = AiScope.fromWire(item);
          if (scope != null) scopes.add(scope);
        }
        // 旧版本把心率和恢复分别并入训练记录与负荷；仅首次迁移时保持原有授权，
        // 用户之后单独关闭的选项不会被重新打开。
        if (scopesVersion < 2) {
          if (scopes.contains(AiScope.workouts)) scopes.add(AiScope.heartRate);
          if (scopes.contains(AiScope.load)) scopes.add(AiScope.recovery);
        }
      }
      settings = AiSettings(
        baseUrl: prefs.getString(_baseUrlKey) ?? settings.baseUrl,
        model: prefs.getString(_modelKey) ?? settings.model,
        hasKey: false,
        enabled: prefs.getBool(_enabledKey) ?? settings.enabled,
        scopes: storedScopes == null ? settings.scopes : scopes,
        expert: AiExpert.fromWire(prefs.getString(_expertKey)),
        lookbackDays: prefs.getInt(_lookbackKey) ?? settings.lookbackDays,
        goal: prefs.getString(_goalKey) ?? '',
        custom: {
          for (final expert in AiExpert.values)
            if ((prefs.getString('$_customPrefix${expert.wire}') ?? '')
                .isNotEmpty)
              expert: prefs.getString('$_customPrefix${expert.wire}')!,
        },
        autoAnalyzeWorkouts:
            prefs.getBool(_autoAnalyzeKey) ?? settings.autoAnalyzeWorkouts,
        weeklySummaryEnabled:
            prefs.getBool(_weeklySummaryKey) ?? settings.weeklySummaryEnabled,
        workoutReviewPrompt:
            prefs.getString(_workoutReviewPromptKey) ??
            settings.workoutReviewPrompt,
        weeklySummaryPrompt:
            prefs.getString(_weeklySummaryPromptKey) ??
            settings.weeklySummaryPrompt,
      );
    } catch (_) {
      // 插件不可用（widget test）时退回默认值。
    }
    return settings.copyWith(hasKey: await hasKey());
  }

  Future<bool> hasKey() async {
    try {
      final key = await _secure.read(key: _apiKeyKey);
      return key != null && key.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> save(AiSettings settings, {String? apiKey}) async {
    if (apiKey != null) {
      if (apiKey.trim().isEmpty) {
        await clearKey();
      } else {
        try {
          await _secure.write(key: _apiKeyKey, value: apiKey.trim());
        } catch (_) {}
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_baseUrlKey, settings.baseUrl.trim());
      await prefs.setString(_modelKey, settings.model.trim());
      await prefs.setBool(_enabledKey, settings.enabled);
      await prefs.setStringList(
        _scopesKey,
        [for (final scope in settings.scopes) scope.wire]..sort(),
      );
      await prefs.setInt(_scopesVersionKey, 2);
      await prefs.setString(_expertKey, settings.expert.wire);
      await prefs.setInt(_lookbackKey, settings.lookbackDays);
      await prefs.setString(_goalKey, settings.goal.trim());
      for (final expert in AiExpert.values) {
        await prefs.setString(
          '$_customPrefix${expert.wire}',
          settings.customFor(expert),
        );
      }
      await prefs.setBool(_autoAnalyzeKey, settings.autoAnalyzeWorkouts);
      await prefs.setBool(_weeklySummaryKey, settings.weeklySummaryEnabled);
      await prefs.setString(
        _workoutReviewPromptKey,
        settings.workoutReviewPrompt,
      );
      await prefs.setString(
        _weeklySummaryPromptKey,
        settings.weeklySummaryPrompt,
      );
    } catch (_) {}
  }

  Future<void> clearKey() async {
    try {
      await _secure.delete(key: _apiKeyKey);
    } catch (_) {}
  }

  Future<String?> readKey() async {
    try {
      final key = await _secure.read(key: _apiKeyKey);
      return key?.trim().isEmpty ?? true ? null : key?.trim();
    } catch (_) {
      return null;
    }
  }
}

final aiSettingsProvider =
    AsyncNotifierProvider<AiSettingsNotifier, AiSettings>(
      AiSettingsNotifier.new,
    );

class AiSettingsNotifier extends AsyncNotifier<AiSettings> {
  final AiSettingsStore _store = AiSettingsStore();

  @override
  Future<AiSettings> build() => _store.load();

  /// 保存配置；`apiKey` 为 null 表示不改动已保存的 Key。
  Future<void> save(AiSettings settings, {String? apiKey}) async {
    await _store.save(settings, apiKey: apiKey);
    state = AsyncData(settings.copyWith(hasKey: await _store.hasKey()));
  }

  Future<void> selectExpert(AiExpert expert) async {
    final current = state.value;
    if (current == null) return;
    final next = current.copyWith(expert: expert);
    state = AsyncData(next);
    await _store.save(next);
  }

  Future<String?> readKey() => _store.readKey();
}

int aiLookbackDays(AiSettings settings) => settings.lookbackDays.clamp(7, 60);

List<rust.WorkoutSummaryDto> filterAiWorkouts(
  List<rust.WorkoutSummaryDto> workouts, {
  required DateTime end,
  required int days,
  bool runningOnly = false,
}) {
  final endDay = dateOnly(end);
  final startDay = endDay.subtract(Duration(days: days - 1));
  return workouts.where((workout) {
    if (runningOnly && !isRunningWorkoutType(workout.workoutType)) {
      return false;
    }
    final day = dateOnly(
      DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
    );
    return !day.isBefore(startDay) && !day.isAfter(endDay);
  }).toList();
}

String buildAiTrainingGoal(AiSettings settings) {
  if (!settings.scopes.contains(AiScope.goal)) return '';
  return settings.goal.trim();
}

String buildAuthorizedRunningEvidence(String payload, AiSettings settings) {
  if (!settings.scopes.contains(AiScope.workouts)) return '';
  return buildRunningEvidence(
    payload,
    includePerformance: settings.scopes.contains(AiScope.performance),
    includeLoad: settings.scopes.contains(AiScope.load),
    includeHeartRate: settings.scopes.contains(AiScope.heartRate),
  );
}

String buildAuthorizedMorningEvidence(
  MorningGuidance data,
  AiSettings settings,
) {
  final scopes = settings.scopes;
  final parts = <String>[];
  String explain(String title, MorningSignal signal, String unit) =>
      '$title：今日 ${formatDecimal(signal.value)} $unit，'
      '前 28 天基线 ${formatDecimal(signal.baseline)}（${signal.baselineNights} 个样本），'
      '此前 7 天中位数 ${formatDecimal(signal.lastWeekMedian)}；'
      '今日偏离 ${signal.outsideUsualToday ?? '--'}，近周偏离 ${signal.outsideUsualLastWeek ?? '--'}。';
  if (scopes.contains(AiScope.recovery)) {
    parts.add('夜间睡眠最近数据日期：${data.latestSleepDate ?? '--'}（按醒来日期）。');
    parts.add(explain('主睡眠', data.sleep, 'min'));
    if (data.shortSleep) parts.add('昨夜主睡眠少于 6 小时。');
    parts.add(explain('清醒时长', data.awake, 'min'));
    if (scopes.contains(AiScope.heartRate)) {
      parts.add(explain('睡眠 HRV', data.hrv, 'ms'));
      parts.add(explain('静息心率 ${data.restingHrSource}', data.restingHr, 'bpm'));
    }
  }
  final load = data.load;
  if (scopes.contains(AiScope.load) && load != null) {
    parts.add(
      '截至 ${load.date} 的长期负荷 ${formatDecimal(load.longTerm)}、短期疲劳负荷 '
      '${formatDecimal(load.shortTerm)}；长期负荷 7 天变化 ${formatDecimal(load.change7d)}；'
      '负荷时效 ${load.fresh ? '可用于今日参考' : '历史资料'}。',
    );
  }
  final power = data.power;
  if (scopes.contains(AiScope.performance) && power != null) {
    parts.add(
      '截至 ${power.date} 的心率跑力 ${formatDecimal(power.value)}，'
      '7 天变化 ${formatDecimal(power.change7d)}，最近有效努力 ${power.latestEffortDate ?? '--'}。',
    );
  }
  if (scopes.contains(AiScope.workouts)) {
    parts.add('今日已记录训练 ${data.completedWorkouts} 次。');
  }
  if (scopes.containsAll({
    AiScope.workouts,
    AiScope.load,
    AiScope.performance,
    AiScope.recovery,
    AiScope.heartRate,
  })) {
    final action = switch (data.action) {
      MorningAction.insufficient => '证据不足',
      MorningAction.easeOff => '优先轻松或休息',
      MorningAction.checkWarmup => '先热身复核，保留减量选项',
      MorningAction.followPlan => '可按原计划起跑',
      MorningAction.reviewCompleted => '今日已有训练记录，优先复盘',
    };
    parts.add('本机建议：$action。');
  }
  return parts.join('\n');
}

// ---------------------------------------------------------------------------
// 授权数据 —— 每次提问时现做一份快照
// ---------------------------------------------------------------------------

/// 把用户勾选的数据拼成一段给模型看的文本。没勾选、或内核没起来的部分直接跳过。
Future<String> buildAiContext(Ref ref, AiSettings settings) async {
  final parts = <String>[];
  final today = dateOnly(DateTime.now());
  final lookback = aiLookbackDays(settings);

  if (settings.scopes.contains(AiScope.workouts)) {
    final workouts =
        bridgeCall(() => rust.recentWorkouts(limit: 60)) ??
        const <rust.WorkoutSummaryDto>[];
    final recent = filterAiWorkouts(workouts, end: today, days: lookback);
    if (recent.isNotEmpty) {
      parts.add('## 最近训练记录（最新在前）');
      for (final workout in recent) {
        parts.add(
          buildWorkoutContextLine(
            workout,
            includeHeartRate: settings.scopes.contains(AiScope.heartRate),
            includeLoad: settings.scopes.contains(AiScope.load),
            includePower: settings.scopes.contains(AiScope.performance),
          ),
        );
      }
    }
    try {
      final start = DateTime(today.year, today.month, today.day - lookback + 1);
      final payload = await rust.runningReviewJson(
        from: formatIsoDate(start),
        to: formatIsoDate(today),
      );
      parts.add('## 跑步强度与稳定性（近 $lookback 天）');
      parts.add(buildAuthorizedRunningEvidence(payload, settings));
    } catch (_) {
      // The context remains usable when this optional section cannot load.
    }
  }

  if (settings.scopes.contains(AiScope.load)) {
    final summary = bridgeCall(() => rust.metricSummary(windowDays: lookback));
    if (summary != null) {
      parts.add('## 训练负荷与状态（近 ${summary.windowDays} 天）');
      parts.add(
        [
          if (summary.trainingLoad != null)
            '训练负荷 ${formatDecimal(summary.trainingLoad)}',
          '训练 ${summary.workouts} 次',
        ].join(' · '),
      );
    }
    final states =
        bridgeCall(() => rust.loadState(windowDays: lookback)) ??
        const <rust.LoadStatePointDto>[];
    if (states.isNotEmpty) {
      parts.add('## 体能 / 疲劳 / 状况（最近 14 天）');
      for (final point in states.reversed.take(14).toList().reversed) {
        parts.add(
          '- ${point.date} · 体能 ${formatDecimal(point.fitness)} · '
          '疲劳 ${formatDecimal(point.fatigue)} · 状况 ${formatDecimal(point.form)}',
        );
      }
    }
  }

  if (settings.scopes.contains(AiScope.performance)) {
    final zones = bridgeCall(() => rust.trainingZones());
    if (zones != null && zones.zones.isNotEmpty) {
      parts.add(
        '## 训练配速区间（参考值 ${formatDecimal(zones.power)} · 来源 ${zones.source}）',
      );
      for (final zone in zones.zones) {
        parts.add(
          '- ${zone.key} · ${formatPace(zone.fastSecKm)}–'
          '${formatPace(zone.slowSecKm)}/km',
        );
      }
    }
  }

  if (settings.scopes.contains(AiScope.recovery)) {
    rust.SleepSummaryDto? sleep;
    List<rust.RecoveryDayDto> recoveryDays = const [];
    try {
      sleep = await ref.read(sleepSummaryProvider(lookback).future);
    } catch (_) {}
    try {
      recoveryDays = await ref.read(recoveryDaysProvider(lookback).future);
    } catch (_) {}
    if (sleep != null || recoveryDays.isNotEmpty) {
      parts.add('## 睡眠与恢复（近 $lookback 天）');
      if (sleep != null) {
        parts.add(
          [
            '睡眠晚数 ${sleep.nights}',
            '平均睡眠 ${formatDecimal(sleep.averageDurationMinutes)} 分钟',
            '平均入睡 ${formatClockMinutes(sleep.averageBedtimeMinutes)}',
            '平均起床 ${formatClockMinutes(sleep.averageWakeMinutes)}',
            '规律分 ${formatDecimal(sleep.regularityScore)}',
          ].join(' · '),
        );
      }
      if (recoveryDays.isNotEmpty) {
        for (final day in recoveryDays.reversed.take(14).toList().reversed) {
          parts.add(
            '- ${day.date} · 恢复分 ${formatDecimal(day.recoveryScore)} · '
            '恢复接近个人基线 ${day.fullyRecovered == null ? '--' : day.fullyRecovered!}',
          );
        }
      }
    }
  }

  if (settings.scopes.contains(AiScope.performance)) {
    final performance = bridgeCall(() => rust.performanceSummary());
    if (performance != null) {
      parts.add('## 跑力与成绩预测');
      parts.add(
        '成绩跑力 ${formatDecimal(performance.power)} · '
        '可信度 ${performance.confidence}',
      );
      for (final effort in performance.efforts) {
        parts.add(
          '- ${formatKilometers(effort.distanceMeters, digits: 2)} km '
          '${formatDuration(effort.durationSeconds)}'
          '（${effort.method} · ${effort.date}）',
        );
      }
      for (final prediction in performance.predictions) {
        parts.add(
          '- ${formatKilometers(prediction.distanceMeters)} km 预测 '
          '${formatDuration(prediction.timeSeconds)} '
          '（${formatDuration(prediction.lowSeconds)}–'
          '${formatDuration(prediction.highSeconds)}）· '
          '配速 ${formatPace(prediction.paceSecPerKm)}/km · '
          '${prediction.source}',
        );
      }
    }
  }

  if (settings.scopes.contains(AiScope.plan)) {
    final plan = bridgeCall(() => rust.planDocumentJson(days: 28));
    if (plan != null && plan.trim().isNotEmpty) {
      parts.add('## 现有课表（书写格式 JSON，今天 ${formatIsoDate(today)} 起 28 天）');
      parts.add(plan);
    }
  }

  if (settings.scopes.contains(AiScope.races)) {
    final races = await ref.read(racePlansProvider.future);
    if (races.isNotEmpty) {
      parts.add('## 赛事计划');
      for (final race in races) {
        parts.add(
          '- ${race.dateIso} · ${race.name} · '
          '${formatRaceDistance(race.distanceKm)} km · '
          '目标配速 ${race.targetPaceLabel}/km',
        );
      }
    }
  }

  if (settings.scopes.any(
    const {
      AiScope.recovery,
      AiScope.workouts,
      AiScope.load,
      AiScope.performance,
    }.contains,
  )) {
    try {
      var morning = await ref.read(morningGuidanceProvider.future);
      if (morning.date != formatIsoDate(today)) {
        morning = MorningGuidance.decode(await rust.morningGuidanceJson());
      }
      final evidence = buildAuthorizedMorningEvidence(morning, settings);
      if (evidence.isNotEmpty) {
        parts.add('## ${morning.date} 晨间数据与过去训练');
        parts.add(evidence);
      }
    } catch (_) {
      // Other context remains available when the morning data cannot load.
    }
  }

  final goal = buildAiTrainingGoal(settings);
  if (goal.isNotEmpty) {
    parts.add('## 用户的目标与偏好');
    parts.add(goal);
  }

  if (parts.isEmpty) return '';
  return '今天是 ${formatIsoDate(today)}。\n\n${parts.join('\n')}';
}

String buildWorkoutContextLine(
  rust.WorkoutSummaryDto workout, {
  required bool includeHeartRate,
  required bool includeLoad,
  required bool includePower,
}) {
  final date = formatIsoDate(
    DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs.toInt()),
  );
  final parts = <String>[date, workout.workoutType];
  if (workout.distanceMeters != null) {
    parts.add('${formatKilometers(workout.distanceMeters)} km');
  }
  parts.add(formatDuration(workout.durationSeconds));
  if (workout.avgPaceSecPerKm != null) {
    parts.add('配速 ${formatPace(workout.avgPaceSecPerKm)}/km');
  }
  if (includeHeartRate && workout.avgHr != null) {
    parts.add('心率 ${workout.avgHr}');
  }
  if (includeLoad && workout.trainingLoad != null) {
    parts.add('负荷 ${formatDecimal(workout.trainingLoad)}');
  }
  if (includePower && workout.instantPower != null) {
    parts.add('即时跑力 ${formatDecimal(workout.instantPower)}');
  }
  parts.add('id=${workout.workoutId}');
  return '- ${parts.join(' · ')}';
}

// ---------------------------------------------------------------------------
// 对话
// ---------------------------------------------------------------------------

class AiChatMessage {
  const AiChatMessage({
    required this.role,
    required this.content,
    this.plan,
    this.failed = false,
  });

  final String role;
  final String content;
  final PlanDraftDocument? plan;
  final bool failed;

  bool get fromUser => role == 'user';
}

class AiChatState {
  const AiChatState({
    this.messages = const [],
    this.streaming = '',
    this.sending = false,
    this.error,
  });

  final List<AiChatMessage> messages;

  /// 正在生成的助手回复（还没进 [messages]）。
  final String streaming;
  final bool sending;
  final String? error;

  AiChatState copyWith({
    List<AiChatMessage>? messages,
    String? streaming,
    bool? sending,
    String? error,
    bool clearError = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      streaming: streaming ?? this.streaming,
      sending: sending ?? this.sending,
      error: clearError ? null : error ?? this.error,
    );
  }
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);

class AiChatNotifier extends Notifier<AiChatState> {
  AiClient? _client;
  bool _cancelled = false;

  @override
  AiChatState build() {
    ref.onDispose(() => _client?.close());
    return const AiChatState();
  }

  void clear() {
    _client?.close();
    _client = null;
    _cancelled = false;
    state = const AiChatState();
  }

  void stop() {
    _cancelled = true;
    _client?.close();
  }

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.sending) return;
    final settings = ref.read(aiSettingsProvider).value;
    final apiKey = await ref.read(aiSettingsProvider.notifier).readKey();
    if (settings == null || apiKey == null || !settings.ready) {
      state = state.copyWith(error: 'missing_key');
      return;
    }

    final history = [
      for (final item in state.messages)
        if (!item.failed) {'role': item.role, 'content': item.content},
      {'role': 'user', 'content': message},
    ];
    final trimmedHistory = history.length > 12
        ? history.sublist(history.length - 12)
        : history;
    state = AiChatState(
      messages: [
        ...state.messages,
        AiChatMessage(role: 'user', content: message),
      ],
      sending: true,
    );

    var context = '';
    try {
      context = await buildAiContext(ref, settings);
    } catch (_) {
      // 数据读取失败时照常对话，只是告诉模型没有可用的授权数据。
    }
    final system = [
      settings.expert.prompt,
      if (settings.customFor(settings.expert).isNotEmpty)
        '\n用户的额外要求：\n${settings.customFor(settings.expert)}',
      if (context.isNotEmpty) '\n\n$context',
    ].join();

    final client = AiClient();
    _client = client;
    _cancelled = false;
    final buffer = StringBuffer();
    String? failure;
    try {
      await for (final chunk in client.streamChat(
        baseUrl: settings.baseUrl,
        apiKey: apiKey,
        model: settings.model,
        messages: [
          {'role': 'system', 'content': system},
          ...trimmedHistory,
        ],
      )) {
        buffer.write(chunk);
        state = state.copyWith(streaming: buffer.toString());
      }
    } on AiException catch (error) {
      failure = error.message;
    } catch (error) {
      if (!_cancelled) failure = '$error';
    } finally {
      _client = null;
      client.close();
    }

    final reply = buffer.toString().trim();
    final messages = [...state.messages];
    if (reply.isNotEmpty) {
      messages.add(
        AiChatMessage(
          role: 'assistant',
          content: reply,
          plan: extractPlanDocument(reply),
        ),
      );
    }
    if (failure != null) {
      messages.add(
        AiChatMessage(role: 'assistant', content: failure, failed: true),
      );
    }
    state = AiChatState(
      messages: messages,
      sending: false,
      error: failure == null ? null : 'request_failed',
    );
  }
}

/// 从回复里找出课表 JSON；找不到返回 null。
PlanDraftDocument? extractPlanDocument(String text) {
  for (final match in RegExp(
    r'```[a-zA-Z]*\s*([\s\S]*?)```',
  ).allMatches(text)) {
    final document = _tryPlan(match.group(1));
    if (document != null) return document;
  }
  final tagged = RegExp(r'<plan>([\s\S]*?)</plan>').firstMatch(text);
  if (tagged != null) {
    final document = _tryPlan(tagged.group(1));
    if (document != null) return document;
  }
  final first = text.indexOf('{');
  final last = text.lastIndexOf('}');
  if (first >= 0 && last > first) {
    return _tryPlan(text.substring(first, last + 1));
  }
  return null;
}

PlanDraftDocument? _tryPlan(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['workouts'] is! List) return null;
    final document = PlanDraftDocument.fromJson(decoded);
    if (document.workouts.isEmpty) return null;
    return document;
  } catch (_) {
    return null;
  }
}

/// 把 AI 给的课表裁到编辑器的时间范围（今天起 28 天），返回可用部分和被丢掉的条数。
({PlanDraftDocument? document, int dropped}) fitPlanToHorizon(
  PlanDraftDocument document,
) {
  final today = dateOnly(DateTime.now());
  final last = today.add(const Duration(days: planHorizonDays - 1));
  final kept = <String, PlanWorkoutDraft>{};
  var dropped = 0;
  for (final entry in document.workouts.entries) {
    final date = DateTime.tryParse(entry.key);
    if (date == null || date.isBefore(today) || date.isAfter(last)) {
      dropped++;
      continue;
    }
    kept[formatIsoDate(date)] = entry.value;
  }
  if (kept.isEmpty) return (document: null, dropped: dropped);
  return (
    document: PlanDraftDocument(
      from: formatIsoDate(today),
      to: formatIsoDate(last),
      workouts: kept,
    ),
    dropped: dropped,
  );
}
