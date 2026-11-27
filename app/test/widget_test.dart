import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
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

Widget _app(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
  return ProviderScope(child: _app(child, locale: locale));
}

Widget wrapPlan(Widget child, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
    child: _app(child, locale: locale),
  );
}

Widget wrapAi(Widget child, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [aiSettingsProvider.overrideWith(FakeAiSettingsNotifier.new)],
    child: _app(child, locale: locale),
  );
}

class FakeAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async => const AiSettings.defaults();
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

Widget wrapAnalytics(Widget child, {Locale locale = const Locale('en')}) {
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
      performancePowerTrendProvider.overrideWith(
        (ref, days) async => [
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
      recentWorkoutsProvider.overrideWith((ref, limit) async => fakeWorkouts()),
    ],
    child: _app(child, locale: locale),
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
        source: 'recent',
        confidence: 'high',
      ),
      rust.RacePredictionDto(
        distanceMeters: 10000,
        timeSeconds: 2680,
        paceSecPerKm: 268,
        lowSeconds: 2640,
        highSeconds: 2720,
        source: 'recent',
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

rust.PersonalRecordsDto fakeRecords() {
  return rust.PersonalRecordsDto(
    runsScanned: 42,
    records: [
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
      ),
      rust.TechnicalZoneStatsDto(
        key: 'marathon',
        workouts: 3,
        cadenceSpm: 181.2,
        strideCm: 115.6,
      ),
      rust.TechnicalZoneStatsDto(key: 'threshold', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'anaerobic', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'interval', workouts: 0),
      rust.TechnicalZoneStatsDto(key: 'repetition', workouts: 0),
    ],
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

    expect(find.text('90 days'), findsOneWidget);
    expect(find.text('Current power'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('Average pace'), findsOneWidget);
    expect(find.text('Training load'), findsOneWidget);
    expect(find.text('Recovery'), findsOneWidget);
    expect(find.textContaining('No upcoming race yet'), findsOneWidget);

    await tester.tap(find.text('180 days'));
    await tester.pumpAndSettle();
    expect(find.text('180 days'), findsOneWidget);
    expect(find.text('Training load'), findsOneWidget);
  });

  testWidgets('statistics page shows calendar periods and summary', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const StatisticsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Training stats'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    expect(find.text('Period summary'), findsOneWidget);
    expect(find.text('3 runs in total'), findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('Month'), findsOneWidget);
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
    expect(find.text('Power level'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Training trend'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Training trend'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cadence and stride'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cadence and stride'), findsOneWidget);
    expect(find.text('176.4'), findsOneWidget);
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
      find.text('Race predictions'),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('HR power'), findsOneWidget);
    expect(find.text('Result power'), findsOneWidget);
    expect(find.text('Result power trend'), findsOneWidget);
    expect(find.text('Basis'), findsOneWidget);
    expect(find.text('Predicted time'), findsOneWidget);
    expect(find.text('Confidence'), findsOneWidget);
    expect(find.text('21:30'), findsWidgets);
    expect(find.text('Recent effort'), findsWidgets);
    expect(find.text('Model'), findsWidgets);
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
    expect(find.text('48.0'), findsWidgets);
    expect(find.text('128.4'), findsWidgets);
    expect(find.text('5:12'), findsWidgets);
    expect(find.text('Training state'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Personal records'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Personal records'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Recent training'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent training'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.text('8.4 km'), findsOneWidget);
    expect(find.text('No training data yet'), findsNothing);

    await tester.pumpWidget(wrapAnalytics(const ComparePage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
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
    expect(find.text('Result power'), findsOneWidget);
    expect(find.text('52.3'), findsOneWidget);
    expect(find.text('21:30'), findsWidgets);
    expect(find.text('Marathon'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Training pace zones'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Training pace zones'), findsOneWidget);
    expect(find.text('5:09–5:43 /km'), findsOneWidget);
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
    expect(find.text('Include in power calculation'), findsOneWidget);
    expect(find.text('112 cm'), findsOneWidget);
    expect(find.textContaining('Confidence High'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Show map'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Show map'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Km 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Km 1'), findsOneWidget);
    expect(find.text('Km 2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Heart rate zones'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Heart rate zones'), findsOneWidget);
    expect(find.text('Z1'), findsOneWidget);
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
    expect(find.text('Old Race'), findsOneWidget);
    expect(find.text('20 days to go'), findsOneWidget);
    expect(find.text('Finished'), findsWidgets);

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
  });
}
