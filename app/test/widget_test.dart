import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/features/ai/ai_page.dart';
import 'package:pacebridge/features/compare/compare_page.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/plan/plan_day_page.dart';
import 'package:pacebridge/features/plan/plan_page.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/features/settings/settings_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

/// [theme] 不传就是 Material 默认主题，字号和间距比应用主题更宽松，
/// 适合抓「刚好放得下」的布局；布局矩阵会传入应用的真实主题。
Widget _app(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return MaterialApp(
    theme: theme,
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Widget wrap(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return ProviderScope(
    child: _app(child, locale: locale, theme: theme),
  );
}

Widget wrapPlan(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
    child: _app(child, locale: locale, theme: theme),
  );
}

Widget wrapAi(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [aiSettingsProvider.overrideWith(FakeAiSettingsNotifier.new)],
    child: _app(child, locale: locale, theme: theme),
  );
}

class FakeAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async => const AiSettings.defaults();
}

class FakeEmptyPlanNotifier extends PlanEditorNotifier {
  @override
  Future<PlanEditorState> build() async {
    final document = fakePlanDocument();
    return PlanEditorState(
      document: PlanDraftDocument(
        from: document.from,
        to: document.to,
        workouts: const {},
      ),
      overview: null,
      check: null,
    );
  }

  @override
  Future<void> refresh() async {}
}

class FakePlanNotifier extends PlanEditorNotifier {
  @override
  Future<PlanEditorState> build() async {
    final document = fakePlanDocument();
    return PlanEditorState(
      document: document,
      overview: PlanOverviewDraft(
        uncertain: false,
        plannedDates: document.workouts.keys.toSet(),
        weeks: [
          PlanWeekStatusDraft(
            start: document.from,
            planned: 1,
            sent: 1,
            state: 'in_sync',
          ),
        ],
      ),
      check: PlanCheckDraft(
        issues: const [],
        from: document.from,
        to: document.to,
      ),
    );
  }

  @override
  Future<void> refresh() async {}
}

PlanDraftDocument fakePlanDocument() {
  final today = dateOnly(DateTime.now());
  final iso = formatIsoDate(today);
  return PlanDraftDocument(
    from: iso,
    to: formatIsoDate(today.add(const Duration(days: 27))),
    workouts: {
      iso: PlanWorkoutDraft(
        date: iso,
        sport: PlanSport.running,
        variant: PlanVariant.outdoor,
        name: 'Easy run',
        focus: 'Aerobic base',
        description: 'Keep it relaxed.',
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
      ),
    },
  );
}

Widget wrapAnalytics(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
  List<rust.WorkoutSummaryDto>? workouts,
  List<rust.TrendPointDto>? performancePowerTrend,
}) {
  return ProviderScope(
    overrides: [
      metricSummaryProvider.overrideWith((ref, days) async => fakeSummary()),
      metricTrendProvider.overrideWith((ref, query) async {
        return switch (query.metric) {
          'power' => fakeTrend(48, .2),
          'distance' => fakeTrend(3000, 100),
          'pace' => fakeTrend(320, -.3),
          _ => const <rust.TrendPointDto>[],
        };
      }),
      performanceSummaryProvider.overrideWith((ref) async => fakePerformance()),
      abilityProfileProvider.overrideWith(
        (ref, days) async => fakeAbilityProfile(),
      ),
      performancePowerTrendProvider.overrideWith(
        (ref, days) async =>
            performancePowerTrend ??
            [
              for (var index = 0; index < 20; index++)
                rust.TrendPointDto(
                  date: fakeDay(19 - index),
                  value: 48 + index * 0.2,
                ),
            ],
      ),
      personalRecordsProvider.overrideWith((ref) async => fakeRecords()),
      trainingZonesProvider.overrideWith((ref) async => fakeZones()),
      loadStateProvider.overrideWith((ref, days) async => fakeLoadState()),
      technicalStatsProvider.overrideWith(
        (ref, days) async => fakeTechnicalStats(),
      ),
      sleepSummaryProvider.overrideWith(
        (ref, days) async => fakeSleepSummary(),
      ),
      lactateThresholdProvider.overrideWith(
        (ref) async => fakeLactateThreshold(),
      ),
      periodStatsProvider.overrideWith(
        (ref, query) async => fakePeriodStats(query.period),
      ),
      workoutMonthsProvider.overrideWith(
        (ref) async => [
          rust.WorkoutMonthSummaryDto(
            month: fakeDay(1).substring(0, 7),
            workouts: 2,
            distanceMeters: 12400,
          ),
        ],
      ),
      loadDistributionProvider.overrideWith(
        (ref, days) async => [
          for (var index = 0; index < 30; index++)
            rust.LoadDayDto(
              date: fakeDay(29 - index),
              trimp: 30 + index.toDouble(),
              displayLoad: 120 + index * 10,
            ),
        ],
      ),
      recoveryDaysProvider.overrideWith(
        (ref, days) async => [
          for (var index = 0; index < 30; index++)
            rust.RecoveryDayDto(
              date: fakeDay(29 - index),
              recoveryScore: 60,
              fullyRecovered: index % 3 == 0,
            ),
        ],
      ),
      recentWorkoutsProvider.overrideWith(
        (ref, limit) async => workouts ?? fakeWorkouts(),
      ),
      workoutDetailProvider.overrideWith((ref, id) async => fakeDetail()),
    ],
    child: _app(child, locale: locale, theme: theme),
  );
}

List<rust.WorkoutSummaryDto> fakeWorkouts() {
  final now = DateTime.now();
  return [
    rust.WorkoutSummaryDto(
      workoutId: 'w1',
      workoutType: 'run',
      startTimeMs: now
          .subtract(const Duration(days: 1, hours: 2))
          .millisecondsSinceEpoch,
      durationSeconds: 2700,
      distanceMeters: 8400,
      avgPaceSecPerKm: 321,
      avgHr: 148,
      trainingLoad: 62,
    ),
    rust.WorkoutSummaryDto(
      workoutId: 'w2',
      workoutType: 'strength',
      startTimeMs: now
          .subtract(const Duration(days: 2, hours: 1))
          .millisecondsSinceEpoch,
      durationSeconds: 1800,
      trainingLoad: 24,
    ),
  ];
}

rust.MetricSummaryDto fakeSummary() {
  return const rust.MetricSummaryDto(
    windowDays: 90,
    currentPower: 48.0,
    previousPower: 46.2,
    distanceMeters: 128400,
    previousDistanceMeters: 110200,
    avgPaceSecPerKm: 312,
    previousAvgPaceSecPerKm: 318,
    trainingLoad: 420,
    previousTrainingLoad: 390,
    trainingLoadScore: 640,
    previousTrainingLoadScore: 600,
    recoveryRatio: 72,
    previousRecoveryRatio: 66,
    workouts: 18,
    previousWorkouts: 15,
  );
}

rust.PerformanceSummaryDto fakePerformance() {
  final fiveK = rust.PerformanceEffortDto(
    distanceMeters: 5000,
    durationSeconds: 1290,
    workoutId: 'w1',
    date: fakeDay(3),
    power: 52.3,
    method: 'splits',
  );
  final tenK = rust.PerformanceEffortDto(
    distanceMeters: 10000,
    durationSeconds: 2680,
    workoutId: 'w1',
    date: fakeDay(3),
    power: 52.0,
    method: 'splits',
  );
  return rust.PerformanceSummaryDto(
    windowDays: 180,
    power: 52.3,
    predictionPower: 52.3,
    previousPower: 50.1,
    best5K: fiveK,
    best10K: tenK,
    efforts: [fiveK, tenK],
    confidence: 'high',
    riegelExponent: 1.055,
    predictions: const [
      rust.RacePredictionDto(
        distanceMeters: 5000,
        timeSeconds: 1290,
        paceSecPerKm: 258,
        lowSeconds: 1271,
        highSeconds: 1309,
        source: 'power',
        confidence: 'high',
      ),
      rust.RacePredictionDto(
        distanceMeters: 10000,
        timeSeconds: 2680,
        paceSecPerKm: 268,
        lowSeconds: 2640,
        highSeconds: 2720,
        source: 'power',
        confidence: 'high',
      ),
      rust.RacePredictionDto(
        distanceMeters: 21097.5,
        timeSeconds: 6000,
        paceSecPerKm: 284.4,
        lowSeconds: 5910,
        highSeconds: 6090,
        source: 'model',
        confidence: 'medium',
      ),
      rust.RacePredictionDto(
        distanceMeters: 42195,
        timeSeconds: 12600,
        paceSecPerKm: 298.6,
        lowSeconds: 12411,
        highSeconds: 12789,
        source: 'model',
        confidence: 'low',
      ),
    ],
  );
}

rust.RunningAbilityProfileDto fakeAbilityProfile() {
  return const rust.RunningAbilityProfileDto(
    baselinePower: 52.3,
    dimensions: [
      rust.AbilityDimensionDto(
        key: 'endurance',
        score: 76,
        balanceDelta: 3.9,
        normalized: 0.76,
      ),
      rust.AbilityDimensionDto(
        key: 'speed',
        score: 79,
        balanceDelta: 6.9,
        normalized: 0.79,
      ),
      rust.AbilityDimensionDto(
        key: 'threshold',
        score: 73,
        balanceDelta: 0.9,
        normalized: 0.73,
      ),
      rust.AbilityDimensionDto(
        key: 'stability',
        score: 82,
        balanceDelta: 9.9,
        normalized: 0.82,
      ),
      rust.AbilityDimensionDto(
        key: 'economy',
        score: 69,
        balanceDelta: -3.1,
        normalized: 0.69,
      ),
    ],
    profileType: 'speed',
    strongestDimension: 'stability',
    limitingDimension: 'economy',
    coveredDimensions: 5,
  );
}

rust.PersonalRecordsDto fakeRecords() {
  return rust.PersonalRecordsDto(
    runsScanned: 42,
    records: [
      rust.PersonalRecordDto(
        key: '1.6k',
        distanceMeters: 1600,
        best: rust.RecordEffortDto(
          seconds: 400,
          method: 'race',
          workoutId: 'w1',
          date: fakeDay(3),
        ),
        runnersUp: const [],
      ),
      rust.PersonalRecordDto(
        key: '3k',
        distanceMeters: 3000,
        best: rust.RecordEffortDto(
          seconds: 900,
          method: 'splits',
          workoutId: 'w1',
          date: fakeDay(3),
        ),
        runnersUp: const [],
      ),
      rust.PersonalRecordDto(
        key: '5k',
        distanceMeters: 5000,
        best: rust.RecordEffortDto(
          seconds: 1290,
          method: 'samples',
          workoutId: 'w1',
          date: fakeDay(3),
        ),
        runnersUp: [
          rust.RecordEffortDto(
            seconds: 1320,
            method: 'samples',
            workoutId: 'w2',
            date: fakeDay(20),
          ),
        ],
      ),
      rust.PersonalRecordDto(
        key: '10k',
        distanceMeters: 10000,
        best: rust.RecordEffortDto(
          seconds: 2680,
          method: 'samples',
          workoutId: 'w1',
          date: fakeDay(3),
        ),
        runnersUp: const [],
      ),
      rust.PersonalRecordDto(
        key: 'half',
        distanceMeters: 21097.5,
        runnersUp: const [],
      ),
      rust.PersonalRecordDto(
        key: 'marathon',
        distanceMeters: 42195,
        runnersUp: const [],
      ),
    ],
  );
}

rust.TrainingZonesDto fakeZones() {
  return const rust.TrainingZonesDto(
    power: 52.3,
    source: 'current',
    zones: [
      rust.TrainingPaceZoneDto(key: 'easy', fastSecKm: 309, slowSecKm: 343),
      rust.TrainingPaceZoneDto(key: 'marathon', fastSecKm: 278, slowSecKm: 299),
      rust.TrainingPaceZoneDto(
        key: 'threshold',
        fastSecKm: 255,
        slowSecKm: 265,
      ),
      rust.TrainingPaceZoneDto(
        key: 'anaerobic',
        fastSecKm: 246,
        slowSecKm: 255,
      ),
      rust.TrainingPaceZoneDto(key: 'interval', fastSecKm: 233, slowSecKm: 242),
      rust.TrainingPaceZoneDto(
        key: 'repetition',
        fastSecKm: 219,
        slowSecKm: 228,
      ),
    ],
  );
}

List<rust.LoadStatePointDto> fakeLoadState() {
  return [
    for (var index = 0; index < 30; index++)
      rust.LoadStatePointDto(
        date: fakeDay(29 - index),
        fitness: 40 + index * 0.2,
        fatigue: 35 + index * 0.1,
        form: 5 + index * 0.1,
      ),
  ];
}

rust.PeriodStatsDto fakePeriodStats(String period) {
  final today = dateOnly(DateTime.now());
  final buckets = [
    for (var index = 6; index >= 0; index--)
      rust.PeriodBucketDto(
        start: formatIsoDate(today.subtract(Duration(days: index))),
        end: formatIsoDate(today.subtract(Duration(days: index))),
        distanceMeters: (7 - index) * 1200,
        movingSeconds: (7 - index) * 360,
      ),
  ];
  return rust.PeriodStatsDto(
    period: period,
    start: buckets.first.start,
    end: buckets.last.end,
    granularity: 'day',
    hasPrevious: true,
    hasNext: false,
    workouts: 3,
    distanceMeters: 25200,
    movingSeconds: 7560,
    avgPaceSecPerKm: 300,
    trainingLoad: 138,
    avgHr: 149,
    currentPower: 48,
    buckets: buckets,
  );
}

rust.TechnicalStatsDto fakeTechnicalStats() {
  return const rust.TechnicalStatsDto(
    windowDays: 90,
    power: 52.3,
    source: 'current',
    zones: [
      rust.TechnicalZoneStatsDto(
        key: 'easy',
        workouts: 6,
        cadenceSpm: 176.4,
        strideCm: 108.2,
        groundContactMs: 245,
        verticalOscillationMm: 82,
        verticalRatioPct: 7.6,
      ),
      rust.TechnicalZoneStatsDto(
        key: 'marathon',
        workouts: 3,
        cadenceSpm: 181.2,
        strideCm: 115.6,
        groundContactBalanceLeftPct: 49,
        groundContactBalanceRightPct: 51,
      ),
      rust.TechnicalZoneStatsDto(key: 'threshold', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'anaerobic', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'interval', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'repetition', workouts: 0),
    ],
  );
}

List<rust.WorkoutSummaryDto> fakeComparisonWorkouts() {
  final first = fakeWorkouts().first;
  return [
    first,
    rust.WorkoutSummaryDto(
      workoutId: 'w3',
      workoutType: 'run',
      startTimeMs: DateTime.now()
          .subtract(const Duration(days: 3, hours: 1))
          .millisecondsSinceEpoch,
      durationSeconds: 3000,
      distanceMeters: 10000,
      avgPaceSecPerKm: 300,
      avgHr: 145,
      trainingLoad: 80,
    ),
  ];
}

rust.SleepSummaryDto fakeSleepSummary() {
  return rust.SleepSummaryDto(
    windowDays: 90,
    nights: 3,
    averageDurationMinutes: 420,
    averageBedtimeMinutes: 1435,
    averageWakeMinutes: 435,
    regularityScore: 92,
    days: [
      for (var index = 2; index >= 0; index--)
        rust.SleepSummaryDayDto(
          date: fakeDay(index),
          durationMinutes: 420,
          bedtimeMinutes: 1435,
          wakeMinutes: 435,
        ),
    ],
  );
}

rust.LactateThresholdDto fakeLactateThreshold() {
  return rust.LactateThresholdDto(
    hr: rust.ThresholdReadingDto(date: fakeDay(1), value: 171),
    pace: rust.ThresholdReadingDto(date: fakeDay(1), value: 295),
  );
}

rust.WorkoutDetailDto fakeDetail() {
  final start = DateTime.now().subtract(const Duration(days: 1, hours: 2));
  return rust.WorkoutDetailDto(
    workoutId: 'w1',
    workoutType: 'run',
    startTimeMs: start.millisecondsSinceEpoch,
    durationSeconds: 2700,
    movingSeconds: 2640,
    distanceMeters: 8400,
    avgPaceSecPerKm: 314,
    avgHr: 148,
    maxHr: 172,
    calories: 520,
    trainingLoad: 62,
    elevationGainM: 45,
    avgCadenceSpm: 176,
    avgStrideCm: 112,
    avgGroundContactMs: 245,
    avgVerticalOscillationMm: 8.2,
    avgVerticalRatioPct: 7.3,
    instantPower: 51.2,
    gapPaceSecPerKm: 310,
    aerobicEfficiency: 3.45,
    powerStableSeconds: 480,
    powerConfidence: 'high',
    hrZones: const [
      rust.HeartRateZoneDto(index: 0, upperBoundBpm: 120, seconds: 300),
      rust.HeartRateZoneDto(index: 1, upperBoundBpm: 140, seconds: 900),
      rust.HeartRateZoneDto(index: 2, upperBoundBpm: 160, seconds: 1200),
    ],
    splits: const [
      rust.WorkoutSplitDto(
        index: 1,
        distanceMeters: 1000,
        durationSeconds: 314,
        paceSecPerKm: 314,
        avgHr: 145,
        maxHr: 152,
        elevationGainM: 5,
        partial: false,
      ),
      rust.WorkoutSplitDto(
        index: 2,
        distanceMeters: 1000,
        durationSeconds: 308,
        paceSecPerKm: 308,
        avgHr: 150,
        maxHr: 158,
        elevationGainM: 12,
        partial: false,
      ),
    ],
    route: const [
      rust.RoutePointDto(
        latitude: 31.2304,
        longitude: 121.4737,
        altitudeM: 10,
        segmentStart: true,
      ),
      rust.RoutePointDto(
        latitude: 31.2314,
        longitude: 121.4747,
        altitudeM: 12,
        segmentStart: false,
      ),
    ],
    performanceIncluded: true,
  );
}

String fakeDay(int daysAgo) {
  return formatIsoDate(
    dateOnly(DateTime.now()).subtract(Duration(days: daysAgo)),
  );
}

List<rust.TrendPointDto> fakeTrend(double base, double step) {
  return [
    for (var index = 0; index < 30; index++)
      rust.TrendPointDto(date: fakeDay(29 - index), value: base + step * index),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  testWidgets('overview shows metrics and the empty state', (tester) async {
    await tester.pumpWidget(wrap(const OverviewPage()));
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsWidgets);
    expect(find.text('No training data yet'), findsOneWidget);
    expect(find.text('Connect Zepp'), findsOneWidget);
    expect(find.text('Current power'), findsOneWidget);
    expect(find.text('30-day distance'), findsOneWidget);
    expect(find.text('Average pace'), findsOneWidget);
    expect(find.text('Races'), findsOneWidget);
  });

  testWidgets('compare switches windows and shows all metrics', (tester) async {
    await tester.pumpWidget(wrap(const ComparePage()));
    await tester.pumpAndSettle();

    // 窗口长度同时出现在切换按钮和跑力图的副标题里。
    expect(find.text('90 days'), findsWidgets);
    expect(find.text('Current power'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('Average pace'), findsOneWidget);
    // 统计条里的负荷标签带着「周均」；下面的负荷图在首屏之外，这时还没构建。
    expect(find.textContaining('Training load'), findsOneWidget);
    expect(find.text('Recovery'), findsWidgets);
    expect(find.textContaining('No upcoming race yet'), findsOneWidget);

    await tester.tap(find.text('180 days'));
    await tester.pumpAndSettle();
    expect(find.text('180 days'), findsWidgets);
    expect(find.textContaining('Training load'), findsOneWidget);
  });

  testWidgets('statistics page shows calendar periods and summary', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const StatisticsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Training stats'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('Month'), findsOneWidget);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Period summary'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Period summary'), findsOneWidget);
    expect(find.text('3 runs in total'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compare shows technical stats and training trend', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapAnalytics(const ComparePage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Power change'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Power change'), findsOneWidget);
    expect(find.text('Advanced'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Training trend'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Training trend'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cadence · Stride'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cadence · Stride'), findsOneWidget);
    expect(find.text('Cadence'), findsOneWidget);
    expect(find.text('176.4'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ground contact'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('245.0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Vertical stride ratio'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('7.6'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ground contact balance'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('49.0 : 51.0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Flight time'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('--'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compare shows sleep status and lactate threshold', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapAnalytics(const ComparePage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Current lactate threshold'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Current lactate threshold'), findsOneWidget);
    expect(find.text('171'), findsOneWidget);
    expect(find.text('4:55'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sleep status'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sleep status'), findsOneWidget);
    expect(find.text('7:00:00'), findsOneWidget);
    expect(find.text('23:55'), findsOneWidget);
    expect(find.text('07:15'), findsOneWidget);
    expect(find.text('92%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('technique compare shows two workout metric columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapAnalytics(
        const ComparePage(section: AnalysisSection.technical),
        workouts: fakeComparisonWorkouts(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<bool>),
        matching: find.text('Compare'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workout comparison'), findsOneWidget);
    expect(find.text('First workout'), findsOneWidget);
    expect(find.text('Second workout'), findsOneWidget);
    expect(find.text('Workout A'), findsOneWidget);
    expect(find.text('Workout B'), findsOneWidget);
    expect(find.text('176.0 spm'), findsNWidgets(2));
    expect(find.text('112.0 cm'), findsNWidgets(2));
    expect(find.text('245.0 ms'), findsNWidgets(2));
    expect(find.text('7.3 %'), findsNWidgets(2));
    expect(find.text('8.2 mm'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('technique compare asks for at least two workouts', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapAnalytics(
        const ComparePage(section: AnalysisSection.technical),
        workouts: const [],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<bool>),
        matching: find.text('Compare'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('At least two workouts are needed for comparison'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitness page shows the race adjustment empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapAnalytics(const ComparePage(section: AnalysisSection.fitness)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Race adjustment'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Race adjustment'), findsOneWidget);
    expect(
      find.text('Add a race to compare taper strategies.'),
      findsOneWidget,
    );
    expect(find.text('Add race'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitness page shows unvalidated race adjustment strategies', (
    tester,
  ) async {
    final race = RacePlan(
      id: 'r1',
      name: 'Test half marathon',
      date: DateTime.now().add(const Duration(days: 14)),
      distanceKm: 21.1,
      targetPaceSeconds: 300,
    );
    await RacePlanStore().save([race]);
    await tester.pumpWidget(
      wrapAnalytics(const ComparePage(section: AnalysisSection.fitness)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Race adjustment'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Full rest'), findsOneWidget);
    expect(find.text('Reduce volume 50%'), findsOneWidget);
    expect(find.text('Reduce volume 20%'), findsOneWidget);
    expect(find.text('Pending validation'), findsNWidgets(3));
    expect(
      find.textContaining('Recovery-time estimates are unavailable'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('power page explains the unavailable percentile', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapAnalytics(const ComparePage(section: AnalysisSection.power)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Percentile'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Percentile'), findsOneWidget);
    expect(find.textContaining('No comparable data yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('power page shows PB and six-month analysis views', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapAnalytics(const ComparePage(section: AnalysisSection.power)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Six-month power analysis'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Six-month power analysis'), findsOneWidget);
    final listButton = find.descendant(
      of: find.byType(SegmentedButton<bool>),
      matching: find.text('List'),
    );
    await tester.ensureVisible(listButton);
    await tester.pumpAndSettle();
    await tester.tap(listButton);
    await tester.pumpAndSettle();
    expect(find.text('Monthly average'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Personal records'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Personal records'), findsOneWidget);
    final records = find.byType(PersonalRecordsPanel);
    expect(
      find.descendant(of: records, matching: find.text('1.6K')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: records, matching: find.text('5K')),
      findsOneWidget,
    );
    expect(find.textContaining('2nd 22:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('six-month power analysis shows an explicit empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapAnalytics(
        const ComparePage(section: AnalysisSection.power),
        performancePowerTrend: const [],
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Six-month power analysis'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Not enough power history for a six-month analysis.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('race predictions show basis, source and range', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapAnalytics(const ComparePage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('5D running profile'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('5D running profile'), findsOneWidget);
    expect(find.text('Endurance'), findsOneWidget);
    expect(find.textContaining('Focus area:'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Race predictions'),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Prediction power 52.3'), findsOneWidget);
    expect(find.text('HR-based power'), findsOneWidget);
    expect(find.text('Result-based power'), findsOneWidget);
    expect(find.text('Result-based power trend'), findsOneWidget);
    expect(find.text('Basis'), findsOneWidget);
    expect(find.text('Predicted time'), findsOneWidget);
    expect(find.text('Confidence'), findsOneWidget);
    expect(find.text('21:30'), findsWidgets);
    expect(find.text('Power kinetics'), findsWidgets);
    expect(find.text('Model'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Advanced race predictions'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Advanced race predictions'), findsOneWidget);
    final openPrediction = find.text('Compare a goal time');
    await tester.ensureVisible(openPrediction);
    await tester.tap(openPrediction);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '20:00');
    await tester.pumpAndSettle();
    expect(
      find.text('Your target is faster than the predicted range'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('races shows the empty state and opens the form', (tester) async {
    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();

    expect(find.text('No race plans yet'), findsOneWidget);
    await tester.tap(find.text('Add race'));
    await tester.pumpAndSettle();

    expect(find.text('New race plan'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Race name'), findsOneWidget);
    expect(find.text('Target pace'), findsOneWidget);
  });

  testWidgets('settings shows account, sync and privacy entries', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const SettingsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('AI settings'), findsOneWidget);
    expect(find.text('Not connected'), findsWidgets);
    expect(find.text('Sync now'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Privacy'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Privacy'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('About'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('About'), findsOneWidget);
  });

  testWidgets('pages fit a narrow phone screen and the race form opens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final page in <Widget>[
      const OverviewPage(),
      const ComparePage(),
      const RacesPage(),
      const SettingsPage(),
    ]) {
      await tester.pumpWidget(wrap(page));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: page.runtimeType.toString(),
      );
    }

    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add race'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('New race plan'), findsOneWidget);
  });

  testWidgets('populated overview and compare fit a phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(wrapAnalytics(const OverviewPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Recent training'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.text('8.4 km'), findsOneWidget);
    expect(find.text('No training data yet'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Training state'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Training state'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('48.0'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('48.0'), findsWidgets);
    expect(find.text('128.4'), findsWidgets);
    expect(find.text('5:12'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Personal records'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Personal records'), findsOneWidget);
    expect(find.text('1.6K'), findsOneWidget);
    expect(find.text('3K'), findsOneWidget);
    expect(find.text('5K'), findsOneWidget);
    expect(find.text('10K'), findsOneWidget);
    expect(find.text('Half marathon'), findsOneWidget);
    expect(find.text('Marathon'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(wrapAnalytics(const ComparePage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('48.0').first,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('48.0'), findsWidgets);
    expect(find.text('128.4'), findsWidgets);
    expect(find.text('640'), findsWidgets);
    expect(find.text('72%'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Race predictions'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Race predictions'), findsOneWidget);
    expect(find.text('Result-based power'), findsOneWidget);
    expect(find.text('52.3'), findsOneWidget);
    expect(find.text('21:30'), findsWidgets);
    expect(find.text('Marathon'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Training pace zones'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Training pace zones'), findsOneWidget);
    expect(find.text('5:09–5:43/km'), findsOneWidget);
  });

  testWidgets('workouts page opens and handles an empty library', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const WorkoutsPage()));
    await tester.pumpAndSettle();
    expect(find.text('All workouts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout detail shows summary, splits and map privacy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutDetailProvider.overrideWith((ref, id) async => fakeDetail()),
        ],
        child: _app(const WorkoutDetailPage(workoutId: 'w1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Workout details'), findsOneWidget);
    expect(find.text('8.4'), findsOneWidget);
    expect(find.text('Instant power'), findsOneWidget);
    expect(find.text('51.2'), findsOneWidget);
    expect(find.text('112 cm'), findsOneWidget);
    expect(find.textContaining('Confidence High'), findsOneWidget);
    expect(find.text('Show map'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    await tester.tap(find.text('More metrics'));
    await tester.pumpAndSettle();
    expect(find.text('Less metrics'), findsOneWidget);
    expect(find.text('520 kcal'), findsOneWidget);
    expect(find.text('245 ms'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Km 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Km 1'), findsOneWidget);
    expect(find.text('Km 2'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Heart rate zones'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Heart rate zones'), findsOneWidget);
    expect(find.text('Z1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Include in power calculation'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Include in power calculation'), findsOneWidget);
  });

  testWidgets('race cards and review fit a phone screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final today = dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'race_plans_v1': jsonEncode([
        {
          'id': '1',
          'name': 'City Marathon',
          'date': formatIsoDate(today.add(const Duration(days: 20))),
          'distanceKm': 42.195,
          'targetPaceSeconds': 270,
        },
        {
          'id': '2',
          'name': 'Old Race',
          'date': formatIsoDate(today.subtract(const Duration(days: 10))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 300,
        },
      ]),
    });

    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('City Marathon'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Old Race'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Old Race'), findsOneWidget);
    expect(find.text('20 days to go'), findsOneWidget);
    expect(find.text('Finished'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Review'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.ensureVisible(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Race review'), findsOneWidget);
    expect(find.text('No workout found on race day.'), findsOneWidget);
  });

  testWidgets('overview renders in Chinese', (tester) async {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
    await tester.pumpWidget(
      wrapAnalytics(const OverviewPage(), locale: const Locale('zh')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('概览'), findsWidgets);
  });

  testWidgets('plan shows the week grid and the scheduled workout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapPlan(const PlanPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Plan'), findsWidgets);
    expect(find.text('1 sessions · 40:00'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Easy run'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Easy run'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);
    expect(find.text('Rest'), findsWidgets);
  });

  testWidgets('plan day editor shows steps and adds a repeat group', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = formatIsoDate(dateOnly(DateTime.now()));
    await tester.pumpWidget(wrapPlan(PlanDayPage(date: today)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Easy run'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Step 2'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Step 1'), findsOneWidget);
    expect(find.text('Step 2'), findsOneWidget);

    await tester.ensureVisible(find.text('Add repeat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add repeat'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Repeat'), findsOneWidget);
    expect(find.text('×3'), findsOneWidget);
  });

  testWidgets('ai page asks for a key before chatting', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapAi(const AiPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('AI Coach'), findsOneWidget);
    expect(find.text('Training coach'), findsOneWidget);
    expect(find.text('Plan builder'), findsOneWidget);
    expect(find.textContaining('not configured'), findsOneWidget);
    expect(find.text('Configure an API key first'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(find.text('API key'), findsOneWidget);
    expect(find.text('Enable AI'), findsOneWidget);
    expect(find.text('Test connection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('loadStateForDisplay falls back to latest point with non-null form', () {
    final points = [
      const rust.LoadStatePointDto(
        date: '2026-10-01',
        fitness: 40,
        fatigue: 38,
        form: 2.0,
      ),
      const rust.LoadStatePointDto(
        date: '2026-10-02',
        fitness: 39,
        fatigue: 34,
        form: 5.0,
      ),
      const rust.LoadStatePointDto(
        date: '2026-10-03',
        fitness: 38,
        fatigue: 31,
        form: null,
      ),
      const rust.LoadStatePointDto(
        date: '2026-10-04',
        fitness: 37,
        fatigue: 28,
        form: null,
      ),
    ];
    final displayed = loadStateForDisplay(points);
    expect(displayed?.date, '2026-10-02');
    expect(displayed?.form, 5.0);

    final allNull = [
      const rust.LoadStatePointDto(
        date: '2026-10-04',
        fitness: 37,
        fatigue: 28,
        form: null,
      ),
    ];
    expect(loadStateForDisplay(allNull)?.date, '2026-10-04');
    expect(loadStateForDisplay(const []), isNull);
  });
}
