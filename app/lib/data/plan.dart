import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 课表编辑器一次管多少天。发布时按 7 天一个窗口滚动提交。
const int planHorizonDays = 28;

/// 手指在界面上改完的课表，存成内核认识的书写格式（`PlanDocument`）。
class PlanDraftDocument {
  PlanDraftDocument({
    required this.from,
    required this.to,
    required this.workouts,
  });

  final String from;
  final String to;
  final Map<String, PlanWorkoutDraft> workouts;

  factory PlanDraftDocument.fromJson(Map<String, dynamic> json) {
    final workouts = <String, PlanWorkoutDraft>{};
    for (final item in _asList(json['workouts'])) {
      final workout = PlanWorkoutDraft.fromJson(_asMap(item));
      workouts[workout.date] = workout;
    }
    final today = DateTime.now();
    return PlanDraftDocument(
      from: _asString(json['from']) ?? formatIsoDate(today),
      to:
          _asString(json['to']) ??
          formatIsoDate(today.add(const Duration(days: planHorizonDays - 1))),
      workouts: workouts,
    );
  }

  PlanWorkoutDraft? workoutOn(String date) => workouts[date];

  PlanDraftDocument withWorkout(PlanWorkoutDraft workout) {
    return PlanDraftDocument(
      from: from,
      to: to,
      workouts: {...workouts, workout.date: workout},
    );
  }

  PlanDraftDocument withoutWorkout(String date) {
    final next = {...workouts}..remove(date);
    return PlanDraftDocument(from: from, to: to, workouts: next);
  }

  int get workoutCount => workouts.length;

  int get totalSeconds =>
      workouts.values.fold(0, (total, workout) => total + workout.totalSeconds);

  Map<String, dynamic> toJson() {
    final dates = workouts.keys.toList()..sort();
    return {
      'format': 'zeppbridge-plan/3',
      'from': from,
      'to': to,
      'workouts': [for (final date in dates) workouts[date]!.toJson()],
    };
  }

  String toJsonString() => jsonEncode(toJson());
}

class PlanWorkoutDraft {
  PlanWorkoutDraft({
    required this.date,
    required this.sport,
    this.variant,
    required this.name,
    required this.focus,
    required this.description,
    required this.steps,
  });

  final String date;
  PlanSport sport;
  PlanVariant? variant;
  String name;
  String focus;
  String description;
  List<PlanStepNodeDraft> steps;

  factory PlanWorkoutDraft.fromJson(Map<String, dynamic> json) {
    final sport =
        PlanSport.fromWire(_asString(json['sport']) ?? '') ?? PlanSport.running;
    return PlanWorkoutDraft(
      date: _asString(json['date']) ?? '',
      sport: sport,
      variant: PlanVariant.fromWire(_asString(json['variant']) ?? ''),
      name: _asString(json['name']) ?? '',
      focus: _asString(json['focus']) ?? '',
      description: _asString(json['description']) ?? '',
      steps: [
        for (final step in _asList(json['steps']))
          PlanStepNodeDraft.fromJson(_asMap(step)),
      ],
    );
  }

  factory PlanWorkoutDraft.empty(String date) {
    return PlanWorkoutDraft(
      date: date,
      sport: PlanSport.running,
      variant: PlanVariant.outdoor,
      name: '',
      focus: '',
      description: '',
      steps: [
        PlanStepDraft(
          intensity: PlanIntensity.warmup,
          unit: PlanLengthUnit.minutes,
          amount: 10,
        ),
        PlanStepDraft(
          intensity: PlanIntensity.active,
          unit: PlanLengthUnit.minutes,
          amount: 30,
        ),
      ],
    );
  }

  int get totalSeconds {
    var total = 0;
    for (final step in steps) {
      total += step.seconds;
    }
    return total;
  }

  bool get timedOnly => steps.every((step) => step.distanceMeters == 0);

  PlanWorkoutDraft copy() {
    return PlanWorkoutDraft(
      date: date,
      sport: sport,
      variant: variant,
      name: name,
      focus: focus,
      description: description,
      steps: [for (final step in steps) step.copy()],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'sport': sport.wire,
      if (variant != null) 'variant': variant!.wire,
      'name': name,
      'focus': focus,
      'description': description,
      'steps': [for (final step in steps) step.toJson()],
    };
  }
}

sealed class PlanStepNodeDraft {
  int get seconds;
  int get distanceMeters;
  PlanStepNodeDraft copy();
  Map<String, dynamic> toJson();

  static PlanStepNodeDraft fromJson(Map<String, dynamic> json) {
    if (json['repeat'] is num) {
      return PlanRepeatDraft(
        times: _asInt(json['repeat'], 1),
        steps: [
          for (final step in _asList(json['steps']))
            PlanStepDraft.fromJson(_asMap(step)),
        ],
      );
    }
    return PlanStepDraft.fromJson(json);
  }
}

class PlanStepDraft extends PlanStepNodeDraft {
  PlanStepDraft({
    required this.intensity,
    required this.unit,
    required this.amount,
    this.target = PlanTargetKind.open,
    this.targetLow = 0,
    this.targetHigh = 0,
    this.note,
  });

  PlanIntensity intensity;
  PlanLengthUnit unit;
  int amount;
  PlanTargetKind target;
  int targetLow;
  int targetHigh;
  String? note;

  factory PlanStepDraft.fromJson(Map<String, dynamic> json) {
    final (unit, amount) = parsePlanLength(
      _asString(json['duration']) ?? '10min',
    );
    final target = parsePlanTarget(_asString(json['target']));
    return PlanStepDraft(
      intensity:
          PlanIntensity.fromWire(_asString(json['kind']) ?? '') ??
          PlanIntensity.active,
      unit: unit,
      amount: amount,
      target: target.kind,
      targetLow: target.low,
      targetHigh: target.high,
      note: _asString(json['note']),
    );
  }

  @override
  int get seconds => switch (unit) {
    PlanLengthUnit.seconds => amount,
    PlanLengthUnit.minutes => amount * 60,
    PlanLengthUnit.hours => amount * 3600,
    _ => 0,
  };

  @override
  int get distanceMeters => switch (unit) {
    PlanLengthUnit.meters => amount,
    PlanLengthUnit.kilometers => amount * 1000,
    _ => 0,
  };

  @override
  PlanStepDraft copy() => PlanStepDraft(
    intensity: intensity,
    unit: unit,
    amount: amount,
    target: target,
    targetLow: targetLow,
    targetHigh: targetHigh,
    note: note,
  );

  @override
  Map<String, dynamic> toJson() {
    return {
      'kind': intensity.wire,
      'duration': planLengthText(unit, amount),
      if (target != PlanTargetKind.open)
        'target': planTargetText(target, targetLow, targetHigh),
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }
}

class PlanRepeatDraft extends PlanStepNodeDraft {
  PlanRepeatDraft({required this.times, required this.steps});

  int times;
  List<PlanStepDraft> steps;

  @override
  int get seconds =>
      steps.fold(0, (total, step) => total + step.seconds) * times;

  @override
  int get distanceMeters =>
      steps.fold(0, (total, step) => total + step.distanceMeters) * times;

  @override
  PlanRepeatDraft copy() => PlanRepeatDraft(
    times: times,
    steps: [for (final step in steps) step.copy()],
  );

  @override
  Map<String, dynamic> toJson() => {
    'repeat': times,
    'steps': [for (final step in steps) step.toJson()],
  };
}

// ---------------------------------------------------------------------------
// 枚举：和内核里的写法一一对应
// ---------------------------------------------------------------------------

enum PlanSport {
  running('running'),
  cycling('cycling'),
  poolSwim('pool_swim'),
  openWaterSwim('open_water_swim');

  const PlanSport(this.wire);
  final String wire;

  static PlanSport? fromWire(String value) => switch (value) {
    'running' => PlanSport.running,
    'cycling' => PlanSport.cycling,
    'pool_swim' => PlanSport.poolSwim,
    'open_water_swim' => PlanSport.openWaterSwim,
    _ => null,
  };

  bool get isSwim => this == poolSwim || this == openWaterSwim;
}

enum PlanVariant {
  outdoor('outdoor'),
  indoor('indoor'),
  treadmill('treadmill'),
  track('track'),
  trail('trail'),
  mountain('mountain');

  const PlanVariant(this.wire);
  final String wire;

  static PlanVariant? fromWire(String value) => switch (value) {
    'outdoor' => PlanVariant.outdoor,
    'indoor' => PlanVariant.indoor,
    'treadmill' => PlanVariant.treadmill,
    'track' => PlanVariant.track,
    'trail' => PlanVariant.trail,
    'mountain' => PlanVariant.mountain,
    _ => null,
  };
}

List<PlanVariant> planVariantsFor(PlanSport sport) => switch (sport) {
  PlanSport.running => const [
    PlanVariant.outdoor,
    PlanVariant.treadmill,
    PlanVariant.track,
    PlanVariant.trail,
  ],
  PlanSport.cycling => const [
    PlanVariant.outdoor,
    PlanVariant.indoor,
    PlanVariant.mountain,
  ],
  PlanSport.poolSwim || PlanSport.openWaterSwim => const [],
};

enum PlanIntensity {
  warmup('warmup'),
  active('active'),
  interval('interval'),
  recovery('recovery'),
  rest('rest'),
  cooldown('cooldown');

  const PlanIntensity(this.wire);
  final String wire;

  static PlanIntensity? fromWire(String value) => switch (value) {
    'warmup' => PlanIntensity.warmup,
    'active' => PlanIntensity.active,
    'interval' => PlanIntensity.interval,
    'recovery' => PlanIntensity.recovery,
    'rest' => PlanIntensity.rest,
    'cooldown' => PlanIntensity.cooldown,
    _ => null,
  };
}

enum PlanLengthUnit { seconds, minutes, hours, meters, kilometers }

enum PlanTargetKind { open, heartRate, pace, power }

// ---------------------------------------------------------------------------
// 书写格式的短文本
// ---------------------------------------------------------------------------

String planLengthText(PlanLengthUnit unit, int amount) => switch (unit) {
  PlanLengthUnit.seconds => '${amount}s',
  PlanLengthUnit.minutes => '${amount}min',
  PlanLengthUnit.hours => '${amount}h',
  PlanLengthUnit.meters => '${amount}m',
  PlanLengthUnit.kilometers => '${amount}km',
};

String planTargetText(PlanTargetKind kind, int low, int high) {
  if (kind == PlanTargetKind.open) return '';
  if (kind == PlanTargetKind.pace) {
    return 'pace ${formatPace(low)}-${formatPace(high)}';
  }
  final name = kind == PlanTargetKind.heartRate ? 'hr' : 'power';
  return '$name $low-$high';
}

(PlanLengthUnit, int) parsePlanLength(String text) {
  final match = RegExp(
    r'^(\d+(?:\.\d+)?)\s*(min|km|hr|h|sec|s|m|分钟|分|小时|秒|米|公里)$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (match == null) return (PlanLengthUnit.minutes, 10);
  final value = double.tryParse(match.group(1)!) ?? 10;
  final unit = match.group(2)!.toLowerCase();
  final totalSeconds = switch (unit) {
    'h' || 'hr' || '小时' => (value * 3600).round(),
    'min' || '分钟' || '分' => (value * 60).round(),
    's' || 'sec' || '秒' => value.round(),
    _ => 0,
  };
  if (totalSeconds > 0) {
    return _timeUnit(totalSeconds);
  }
  final totalMeters = switch (unit) {
    'km' || '公里' => (value * 1000).round(),
    _ => value.round(),
  };
  return (
    totalMeters % 1000 == 0 ? PlanLengthUnit.kilometers : PlanLengthUnit.meters,
    totalMeters % 1000 == 0 ? totalMeters ~/ 1000 : totalMeters,
  );
}

(PlanLengthUnit, int) _timeUnit(int seconds) {
  if (seconds % 3600 == 0) {
    return (PlanLengthUnit.hours, seconds ~/ 3600);
  }
  if (seconds % 60 == 0) {
    return (PlanLengthUnit.minutes, seconds ~/ 60);
  }
  return (PlanLengthUnit.seconds, seconds);
}

({PlanTargetKind kind, int low, int high}) parsePlanTarget(String? text) {
  final value = text?.trim().toLowerCase() ?? '';
  if (value.isEmpty || value == 'open') {
    return (kind: PlanTargetKind.open, low: 0, high: 0);
  }
  final hr = RegExp(r'^(?:hr|heart_rate)\s+(\d+)\s*-\s*(\d+)$')
      .firstMatch(value);
  if (hr != null) {
    final low = int.tryParse(hr.group(1)!) ?? 0;
    final high = int.tryParse(hr.group(2)!) ?? 0;
    return (
      kind: PlanTargetKind.heartRate,
      low: low < high ? low : high,
      high: low < high ? high : low,
    );
  }
  final power = RegExp(r'^power\s+(\d+)\s*-\s*(\d+)$').firstMatch(value);
  if (power != null) {
    final low = int.tryParse(power.group(1)!) ?? 0;
    final high = int.tryParse(power.group(2)!) ?? 0;
    return (
      kind: PlanTargetKind.power,
      low: low < high ? low : high,
      high: low < high ? high : low,
    );
  }
  final pace = RegExp(r'^pace\s+(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})$')
      .firstMatch(value);
  if (pace != null) {
    final fast =
        int.tryParse(pace.group(1)!)! * 60 + int.tryParse(pace.group(2)!)!;
    final slow =
        int.tryParse(pace.group(3)!)! * 60 + int.tryParse(pace.group(4)!)!;
    return (
      kind: PlanTargetKind.pace,
      low: fast < slow ? fast : slow,
      high: fast < slow ? slow : fast,
    );
  }
  return (kind: PlanTargetKind.open, low: 0, high: 0);
}

// ---------------------------------------------------------------------------
// 校验、预览、账本
// ---------------------------------------------------------------------------

class PlanIssueDraft {
  const PlanIssueDraft({
    required this.severity,
    required this.message,
    required this.messageCode,
    this.workout,
    this.step,
  });

  /// `error` / `unverified` / `warning`。
  final String severity;
  final String message;
  final String messageCode;
  final int? workout;
  final String? step;

  bool get blocks => severity != 'warning';
}

class PlanCheckDraft {
  const PlanCheckDraft({
    required this.issues,
    required this.from,
    required this.to,
  });

  final List<PlanIssueDraft> issues;
  final String? from;
  final String? to;

  factory PlanCheckDraft.fromJson(Map<String, dynamic> json) {
    return PlanCheckDraft(
      issues: [
        for (final item in _asList(json['issues']))
          PlanIssueDraft(
            severity: _asString(_asMap(item)['severity']) ?? 'error',
            message: _asString(_asMap(item)['message']) ?? '',
            messageCode: _asString(_asMap(item)['message_code']) ?? '',
            workout: (_asMap(item)['workout'] as num?)?.toInt(),
            step: _asString(_asMap(item)['step']),
          ),
      ],
      from: _asString(json['from']),
      to: _asString(json['to']),
    );
  }

  bool get publishable =>
      from != null && to != null && !issues.any((issue) => issue.blocks);

  Iterable<PlanIssueDraft> get blocking =>
      issues.where((issue) => issue.blocks);

  Iterable<PlanIssueDraft> get warnings =>
      issues.where((issue) => !issue.blocks);
}

class PlanPreviewDraft {
  const PlanPreviewDraft({
    required this.check,
    required this.windowStart,
    required this.days,
  });

  final PlanCheckDraft check;
  final String windowStart;
  final List<PlanDayPreviewDraft> days;

  factory PlanPreviewDraft.fromJson(Map<String, dynamic> json) {
    return PlanPreviewDraft(
      check: PlanCheckDraft.fromJson(_asMap(json['check'])),
      windowStart: _asString(_asMap(json['window'])['start']) ?? '',
      days: [
        for (final item in _asList(json['days']))
          PlanDayPreviewDraft.fromJson(_asMap(item)),
      ],
    );
  }

  Iterable<PlanDayPreviewDraft> get changed =>
      days.where((day) => day.change != 'rest' && day.change != 'unchanged');
}

class PlanDayPreviewDraft {
  const PlanDayPreviewDraft({
    required this.date,
    required this.change,
    required this.before,
    required this.after,
  });

  final String date;
  final String change;
  final List<String> before;
  final List<String> after;

  factory PlanDayPreviewDraft.fromJson(Map<String, dynamic> json) {
    return PlanDayPreviewDraft(
      date: _asString(json['date']) ?? '',
      change: _asString(json['change']) ?? 'unchanged',
      before: [
        for (final item in _asList(json['before']))
          _asString(_asMap(item)['name']) ?? '',
      ],
      after: [
        for (final item in _asList(json['after']))
          _asString(_asMap(item)['name']) ?? '',
      ],
    );
  }
}

class PlanDraftResultDraft {
  const PlanDraftResultDraft({
    required this.draftId,
    required this.check,
    required this.preview,
  });

  final String? draftId;
  final PlanCheckDraft check;
  final PlanPreviewDraft? preview;

  factory PlanDraftResultDraft.fromJson(Map<String, dynamic> json) {
    return PlanDraftResultDraft(
      draftId: _asString(json['draftId']),
      check: PlanCheckDraft.fromJson(_asMap(json['check'])),
      preview: json['preview'] == null
          ? null
          : PlanPreviewDraft.fromJson(_asMap(json['preview'])),
    );
  }
}

class PlanPublishRecordDraft {
  const PlanPublishRecordDraft({
    required this.windowStart,
    required this.state,
    required this.workoutCount,
  });

  final String windowStart;
  final String state;
  final int workoutCount;

  factory PlanPublishRecordDraft.fromJson(Map<String, dynamic> json) {
    return PlanPublishRecordDraft(
      windowStart: _asString(json['window_start']) ?? '',
      state: _asString(json['state']) ?? '',
      workoutCount: _asInt(json['workout_count']),
    );
  }

  bool get delivered => state == 'sent';
}

class PlanPublishResultDraft {
  const PlanPublishResultDraft({
    required this.outcome,
    required this.check,
    required this.records,
  });

  /// `send` / `not_needed` / `needs_clear_confirmation` / `invalid` /
  /// `nothing_to_undo`。
  final String outcome;
  final PlanCheckDraft? check;
  final List<PlanPublishRecordDraft> records;

  factory PlanPublishResultDraft.fromJson(Map<String, dynamic> json) {
    final outcome = _asMap(json['outcome']);
    return PlanPublishResultDraft(
      outcome: _asString(outcome['outcome']) ?? 'unknown',
      check: outcome['check'] == null
          ? null
          : PlanCheckDraft.fromJson(_asMap(outcome['check'])),
      records: [
        for (final item in _asList(json['records']))
          PlanPublishRecordDraft.fromJson(_asMap(item)),
      ],
    );
  }

  bool get needsClearConfirmation => outcome == 'needs_clear_confirmation';

  bool get allDelivered =>
      records.isNotEmpty && records.every((record) => record.delivered);
}

class PlanWeekStatusDraft {
  const PlanWeekStatusDraft({
    required this.start,
    required this.planned,
    required this.sent,
    required this.state,
  });

  final String start;
  final int planned;
  final int sent;
  final String state;
}

class PlanOverviewDraft {
  const PlanOverviewDraft({
    required this.uncertain,
    required this.weeks,
    required this.plannedDates,
  });

  final bool uncertain;
  final List<PlanWeekStatusDraft> weeks;
  final Set<String> plannedDates;

  factory PlanOverviewDraft.fromJson(Map<String, dynamic> json) {
    return PlanOverviewDraft(
      uncertain: json['uncertain'] == true,
      weeks: [
        for (final item in _asList(json['weeks']))
          PlanWeekStatusDraft(
            start: _asString(_asMap(item)['start']) ?? '',
            planned: _asInt(_asMap(item)['planned']),
            sent: _asInt(_asMap(item)['sent']),
            state: _asString(_asMap(item)['state']) ?? '',
          ),
      ],
      plannedDates: {
        for (final item in _asList(json['planned']))
          _asString(_asMap(item)['date']) ?? '',
      }..remove(''),
    );
  }

  PlanWeekStatusDraft? weekStarting(String start) {
    for (final week in weeks) {
      if (week.start == start) return week;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// 编辑器状态
// ---------------------------------------------------------------------------

class PlanEditorState {
  const PlanEditorState({
    required this.document,
    required this.overview,
    required this.check,
  });

  final PlanDraftDocument document;
  final PlanOverviewDraft? overview;
  final PlanCheckDraft? check;

  PlanEditorState copyWith({
    PlanDraftDocument? document,
    PlanOverviewDraft? overview,
    PlanCheckDraft? check,
  }) {
    return PlanEditorState(
      document: document ?? this.document,
      overview: overview ?? this.overview,
      check: check ?? this.check,
    );
  }
}

final planEditorProvider =
    AsyncNotifierProvider<PlanEditorNotifier, PlanEditorState>(
      PlanEditorNotifier.new,
    );

class PlanEditorNotifier extends AsyncNotifier<PlanEditorState> {
  Timer? _timer;

  @override
  Future<PlanEditorState> build() async {
    ref.onDispose(() => _timer?.cancel());
    return _load();
  }

  Future<PlanEditorState> _load() async {
    final documentJson = rust.planDocumentJson(days: planHorizonDays);
    final document = PlanDraftDocument.fromJson(
      jsonDecode(documentJson) as Map<String, dynamic>,
    );
    PlanOverviewDraft? overview;
    try {
      overview = PlanOverviewDraft.fromJson(
        jsonDecode(rust.planOverviewJson()) as Map<String, dynamic>,
      );
    } catch (_) {
      overview = null;
    }
    return PlanEditorState(
      document: document,
      overview: overview,
      check: _check(document),
    );
  }

  PlanCheckDraft? _check(PlanDraftDocument document) {
    try {
      return PlanCheckDraft.fromJson(
        jsonDecode(rust.planCheckJson(document: document.toJsonString()))
            as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// 重新从内核读现有课表。
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// 用一份外部生成的课表替换编辑器里的内容（例如 AI 排的）。还没推送，用户仍可逐天修改。
  Future<void> importDocument(PlanDraftDocument document) async {
    final current = await future;
    state = AsyncData(
      current.copyWith(document: document, check: _check(document)),
    );
  }

  void setWorkout(PlanWorkoutDraft workout) {
    final current = state.value;
    if (current == null) return;
    final document = current.document.withWorkout(workout);
    state = AsyncData(current.copyWith(document: document));
    _scheduleCheck(document);
  }

  void removeWorkout(String date) {
    final current = state.value;
    if (current == null) return;
    final document = current.document.withoutWorkout(date);
    state = AsyncData(current.copyWith(document: document));
    _scheduleCheck(document);
  }

  /// 编辑停顿一下再校验，避免每敲一个字都过一遍内核。
  void _scheduleCheck(PlanDraftDocument document) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 350), () {
      final check = _check(document);
      final current = state.value;
      if (check != null && current != null) {
        state = AsyncData(current.copyWith(check: check));
      }
    });
  }

  Future<PlanPreviewDraft> preview() async {
    final document = state.value!.document;
    return PlanPreviewDraft.fromJson(
      jsonDecode(rust.planPreviewJson(document: document.toJsonString()))
          as Map<String, dynamic>,
    );
  }

  Future<PlanDraftResultDraft> saveDraft() async {
    final document = state.value!.document;
    final result = PlanDraftResultDraft.fromJson(
      jsonDecode(
        await rust.planSaveDraftJson(document: document.toJsonString()),
      ) as Map<String, dynamic>,
    );
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(check: result.check));
    }
    return result;
  }

  Future<PlanPublishResultDraft> publish(
    String draftId, {
    required bool confirmClear,
  }) async {
    return PlanPublishResultDraft.fromJson(
      jsonDecode(
        await rust.planPublishJson(
          draftId: draftId,
          confirmClear: confirmClear,
        ),
      ) as Map<String, dynamic>,
    );
  }

  /// 清空今天起推送到云端的全部课表。
  Future<PlanPublishResultDraft> clearCloud({required bool confirm}) async {
    return PlanPublishResultDraft.fromJson(
      jsonDecode(await rust.planClearJson(confirmClear: confirm))
          as Map<String, dynamic>,
    );
  }
}

// ---------------------------------------------------------------------------
// 问题文案：内核只给码和参数，界面按当前语言说人话
// ---------------------------------------------------------------------------

String planWeekdayShort(AppLocalizations l10n, DateTime date) =>
    switch (date.weekday) {
      DateTime.monday => l10n.weekdayMon,
      DateTime.tuesday => l10n.weekdayTue,
      DateTime.wednesday => l10n.weekdayWed,
      DateTime.thursday => l10n.weekdayThu,
      DateTime.friday => l10n.weekdayFri,
      DateTime.saturday => l10n.weekdaySat,
      _ => l10n.weekdaySun,
    };

String planIssueText(AppLocalizations l10n, PlanIssueDraft issue) {
  final code = issue.messageCode.replaceFirst('ui.training_plan.issue.', '');
  return switch (code) {
    'bad_date' => l10n.planIssueBadDate,
    'range_reversed' ||
    'outside_range' ||
    'rest_outside_range' => l10n.planIssueRange,
    'empty' || 'no_steps' => l10n.planIssueEmpty,
    'past_date' => l10n.planIssuePastDate,
    'too_far' => l10n.planIssueTooFar,
    'same_day_unverified' => l10n.planIssueSameDay,
    'sport_not_deliverable' || 'unknown_sport' => l10n.planIssueSport,
    'bad_variant' => l10n.planIssueVariant,
    'bad_name' => l10n.planIssueName,
    'name_truncated' => l10n.planIssueNameTruncated,
    'missing_focus' => l10n.planIssueFocus,
    'focus_too_long' => l10n.planIssueFocusLong,
    'missing_description' => l10n.planIssueDescription,
    'description_too_long' => l10n.planIssueDescriptionLong,
    'too_many_steps' => l10n.planIssueTooManySteps,
    'workout_too_long' => l10n.planIssueWorkoutTooLong,
    'bad_repeat' => l10n.planIssueRepeat,
    'nested_repeat' => l10n.planIssueNestedRepeat,
    'unknown_kind' => l10n.planIssueStepKind,
    'bad_duration' || 'duration_out_of_range' => l10n.planIssueDuration,
    'pool_distance_out_of_range' ||
    'distance_out_of_range' ||
    'distance_unverified' => l10n.planIssueDistance,
    'bad_target' => l10n.planIssueTarget,
    'hr_out_of_range' => l10n.planIssueHeartRate,
    'pace_out_of_range' || 'pace_unverified' => l10n.planIssuePace,
    'power_out_of_range' => l10n.planIssuePower,
    'swim_pace_unsupported' => l10n.planIssueSwimPace,
    'note_too_long' => l10n.planIssueNoteLong,
    'rest_unparsable' => l10n.planIssueRest,
    'open_target_unverified' => l10n.planIssueTarget,
    _ => l10n.planIssueGeneric,
  };
}

// ---------------------------------------------------------------------------
// JSON 小工具
// ---------------------------------------------------------------------------

Map<String, dynamic> _asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

List<dynamic> _asList(Object? value) => value is List ? value : const [];

String? _asString(Object? value) => value is String ? value : null;

int _asInt(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;
