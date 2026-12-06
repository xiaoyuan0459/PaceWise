import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/ai_prompts.dart';
import 'package:pacebridge/data/morning_guidance.dart';
import 'package:pacebridge/features/ai/ai_overview_panel.dart';
import 'package:pacebridge/features/ai/ai_settings_sheet.dart';
import 'package:pacebridge/features/workout/workout_ai_review_panel.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show FakeAiSettingsNotifier, fakeDetail, wrap;
import 'widget_test.dart' as fixtures show fakeSummary, fakeWorkouts;

class ConfiguredAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async =>
      const AiSettings.defaults().copyWith(hasKey: true, enabled: true);
}

class NoWorkoutScopeAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async => const AiSettings.defaults().copyWith(
    hasKey: true,
    enabled: true,
    scopes: {AiScope.heartRate},
  );
}

WorkoutReview fakeReview() => const WorkoutReview(
  summary: 'Steady aerobic session with good execution.',
  evidence: ['Average pace 5:14/km', 'Average HR 148 bpm'],
  comparison: 'Similar to your last three easy runs.',
  assessment: 'Appropriate easy endurance load.',
  recommendations: ['Keep the next easy run conversational.'],
  limitations: ['No sleep data for this night.'],
);

WeeklySummary fakeSummary() => const WeeklySummary(
  overview: 'A consistent week with two key sessions completed.',
  keySessions: ['Tuesday tempo', 'Sunday long run'],
  recovery: 'Sleep duration stayed near seven hours.',
  adherence: 'Completed 3 of 4 planned sessions.',
  progressRisks: ['Load rose modestly while recovery held.'],
  nextWeekFocus: ['Keep one easy day and one threshold day.'],
  limitations: ['One night of sleep data is missing.'],
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  test('workout review validates the fixed JSON shape', () {
    final review = WorkoutReview.fromJson(fakeReview().toJson());
    expect(review.summary, contains('Steady aerobic'));
    expect(review.evidence, hasLength(2));
    expect(review.recommendations, hasLength(1));
    expect(
      () => WorkoutReview.fromJson({'summary': 'missing fields'}),
      throwsFormatException,
    );
  });

  test('weekly summary validates the fixed JSON shape', () {
    final summary = WeeklySummary.fromJson(fakeSummary().toJson());
    expect(summary.overview, contains('consistent week'));
    expect(summary.keySessions, hasLength(2));
    expect(
      () => WeeklySummary.fromJson({'overview': 'missing fields'}),
      throwsFormatException,
    );
  });

  test('AI settings persist automatic analysis options and prompts', () async {
    final store = AiSettingsStore();
    final settings = const AiSettings.defaults().copyWith(
      autoAnalyzeWorkouts: false,
      weeklySummaryEnabled: false,
      workoutReviewPrompt: 'workout prompt',
      weeklySummaryPrompt: 'weekly prompt',
    );
    await store.save(settings);
    final loaded = await store.load();
    expect(loaded.autoAnalyzeWorkouts, isFalse);
    expect(loaded.weeklySummaryEnabled, isFalse);
    expect(loaded.workoutReviewPrompt, 'workout prompt');
    expect(loaded.weeklySummaryPrompt, 'weekly prompt');
  });

  test('AI lookback days are clamped to the supported range', () {
    expect(
      aiLookbackDays(const AiSettings.defaults().copyWith(lookbackDays: 3)),
      7,
    );
    expect(
      aiLookbackDays(const AiSettings.defaults().copyWith(lookbackDays: 90)),
      60,
    );
    expect(
      aiLookbackDays(const AiSettings.defaults().copyWith(lookbackDays: 28)),
      28,
    );
  });

  test('AI workout lookback filtering respects dates and running types', () {
    final today = DateTime(2026, 12, 4);
    rust.WorkoutSummaryDto workout(String id, DateTime date, String type) =>
        rust.WorkoutSummaryDto(
          workoutId: id,
          workoutType: type,
          startTimeMs: date.millisecondsSinceEpoch,
          durationSeconds: 2700,
        );
    final workouts = [
      workout('today', today, 'run'),
      workout('six-days', today.subtract(const Duration(days: 6)), 'trail_run'),
      workout('seven-days', today.subtract(const Duration(days: 7)), 'run'),
      workout('strength', today, 'strength'),
    ];
    final filtered = filterAiWorkouts(
      workouts,
      end: today,
      days: 7,
      runningOnly: true,
    );
    expect(filtered.map((item) => item.workoutId), ['today', 'six-days']);
  });

  test('AI training goal is only exposed when authorized', () {
    const settings = AiSettings.defaults();
    expect(buildAiTrainingGoal(settings), isEmpty);
    expect(
      buildAiTrainingGoal(
        settings.copyWith(goal: '  Build a half-marathon base  '),
      ),
      'Build a half-marathon base',
    );
    expect(
      buildAiTrainingGoal(
        settings.copyWith(
          goal: 'Private goal',
          scopes: {...settings.scopes}..remove(AiScope.goal),
        ),
      ),
      isEmpty,
    );
    expect(defaultWorkoutReviewPrompt, contains('{training_goal}'));
    expect(defaultWeeklySummaryPrompt, contains('{training_goal}'));
    expect(defaultWeeklyAnalysisPrompt, contains('{training_goal}'));
  });

  test('legacy AI scopes migrate heart rate and recovery', () async {
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'ai_scopes_v1': ['workouts', 'load'],
    });
    final loaded = await AiSettingsStore().load();
    expect(
      loaded.scopes,
      containsAll([
        AiScope.workouts,
        AiScope.heartRate,
        AiScope.load,
        AiScope.recovery,
      ]),
    );
    expect(loaded.scopes, isNot(contains(AiScope.performance)));
  });

  test(
    'disabled heart rate and recovery scopes stay disabled after reload',
    () async {
      final settings = const AiSettings.defaults().copyWith(
        scopes: {AiScope.workouts, AiScope.load},
      );
      await AiSettingsStore().save(settings);
      final loaded = await AiSettingsStore().load();
      expect(loaded.scopes, isNot(contains(AiScope.heartRate)));
      expect(loaded.scopes, isNot(contains(AiScope.recovery)));
    },
  );

  test('AI context and analysis packs omit unauthorized fields', () {
    final workout = rust.WorkoutSummaryDto(
      workoutId: 'w1',
      workoutType: 'run',
      startTimeMs: DateTime(2026, 12, 3, 8).millisecondsSinceEpoch,
      durationSeconds: 2700,
      distanceMeters: 8400,
      avgPaceSecPerKm: 321,
      avgHr: 148,
      trainingLoad: 62,
      instantPower: 51.2,
    );
    final minimalLine = buildWorkoutContextLine(
      workout,
      includeHeartRate: false,
      includeLoad: false,
      includePower: false,
    );
    expect(minimalLine, isNot(contains('心率')));
    expect(minimalLine, isNot(contains('负荷')));
    expect(minimalLine, isNot(contains('即时跑力')));

    final fullLine = buildWorkoutContextLine(
      workout,
      includeHeartRate: true,
      includeLoad: true,
      includePower: true,
    );
    expect(fullLine, contains('心率'));
    expect(fullLine, contains('负荷'));
    expect(fullLine, contains('即时跑力'));

    final settings = const AiSettings.defaults().copyWith(
      scopes: {AiScope.workouts},
    );
    final workoutData = buildWorkoutData(fakeDetail(), settings);
    expect(workoutData, contains('距离'));
    expect(workoutData, isNot(contains('平均心率')));
    expect(workoutData, isNot(contains('即时跑力')));
    expect(workoutData, isNot(contains('训练负荷')));

    final weekData = buildWeekData(
      fixtures.fakeWorkouts(),
      fixtures.fakeSummary(),
      settings,
    );
    expect(weekData, contains('总距离'));
    expect(weekData, isNot(contains('总负荷')));
    expect(weekData, isNot(contains('当前跑力')));
    expect(weekData, isNot(contains('恢复比例')));

    final baseline = buildBaselineData(fixtures.fakeSummary(), settings);
    expect(baseline, contains('距离'));
    expect(baseline, isNot(contains('当前跑力')));
    expect(baseline, isNot(contains('训练负荷')));
  });

  test(
    'running evidence sends heart rate and derived load only when authorized',
    () {
      const payload = '''
{"roadRuns":1,"treadmillRuns":0,"roadMovingSeconds":1800,"paceReference":"training",
 "paceZones":[{"key":"easy","seconds":1500,"measuredTrimp":24.5,"heartRateSeconds":1500}],
 "thresholdHrDate":"2026-10-01","thresholdHr":165,"heartRateSeconds":[1500,0,0],
 "roadStability":[{"weekStart":"2026-10-05","workouts":1,"medianCvPct":2.0}],
 "treadmillStability":[],"durabilitySamples":1,"medianDecouplingPct":6.2}
''';
      final settings = const AiSettings.defaults().copyWith(
        scopes: {AiScope.workouts, AiScope.performance},
      );
      final evidence = buildAuthorizedRunningEvidence(payload, settings);
      expect(evidence, contains('CV 中位数'));
      expect(evidence, contains('easy 1500 秒'));
      expect(evidence, isNot(contains('TRIMP')));
      expect(evidence, isNot(contains('阈值心率')));
      expect(evidence, isNot(contains('解耦')));

      final full = buildAuthorizedRunningEvidence(
        payload,
        settings.copyWith(
          scopes: {...settings.scopes, AiScope.load, AiScope.heartRate},
        ),
      );
      expect(full, contains('TRIMP 24.5'));
      expect(full, contains('165.0 bpm'));
      expect(full, contains('解耦中位数 6.2%'));
    },
  );

  test('analysis generation requires workout authorization', () async {
    final settings = const AiSettings.defaults().copyWith(
      hasKey: true,
      scopes: {AiScope.heartRate},
    );
    const service = AiAnalysisService();
    await expectLater(
      service.generateWorkoutReview(
        settings: settings,
        apiKey: 'test-key',
        detail: fakeDetail(),
      ),
      throwsStateError,
    );
    await expectLater(
      service.generateWeeklySummary(
        settings: settings,
        apiKey: 'test-key',
        variables: const {},
      ),
      throwsStateError,
    );
  });

  test('morning guidance only exposes the data scopes granted to AI', () {
    const sleep = '''
{"value":420,"baseline":430,"baselineNights":25,"lastWeekMedian":435,
 "outsideUsualToday":false,"outsideUsualLastWeek":false}
''';
    const hrv = '''
{"value":61,"baseline":65,"baselineNights":25,"lastWeekMedian":64,
 "outsideUsualToday":false,"outsideUsualLastWeek":false}
''';
    final data = MorningGuidance.decode('''
{"date":"2026-10-05","latestSleepDate":"2026-10-05","sleepMinutes":$sleep,
 "awakeMinutes":$sleep,"hrvMs":$hrv,"restingHr":$hrv,"restingHrSource":"sleep_rhr",
 "load":{"date":"2026-10-04","longTerm":40,"shortTerm":51,"longTermChange7d":3,
         "aboveUsual":true,"fresh":true},
 "runningPower":{"date":"2026-10-04","value":46,"change7d":0.5,
                 "latestEffortDate":"2026-10-03","trendSoftens":false},
 "completedWorkouts":1,"action":"review_completed"}
''');
    final settings = const AiSettings.defaults().copyWith(
      scopes: {AiScope.recovery},
    );
    final recovery = buildAuthorizedMorningEvidence(data, settings);
    expect(recovery, contains('主睡眠'));
    expect(recovery, isNot(contains('睡眠 HRV')));
    expect(recovery, isNot(contains('静息心率')));
    expect(recovery, isNot(contains('短期疲劳')));
    expect(recovery, isNot(contains('心率跑力')));
    expect(recovery, isNot(contains('今日已记录')));
    expect(recovery, isNot(contains('本机建议')));
    final allowed = buildAuthorizedMorningEvidence(
      data,
      settings.copyWith(
        scopes: {
          AiScope.recovery,
          AiScope.heartRate,
          AiScope.load,
          AiScope.workouts,
          AiScope.performance,
        },
      ),
    );
    expect(allowed, contains('61.0 ms'));
    expect(allowed, contains('截至 2026-10-04 的长期负荷'));
    expect(allowed, contains('今日已有训练记录'));
  });

  test(
    'analysis cache round-trips workout reviews and weekly summaries',
    () async {
      final review = CachedWorkoutReview(
        workoutId: 'w1',
        generatedAt: DateTime(2026, 12, 4, 8),
        review: fakeReview(),
      );
      await AiAnalysisStore.saveWorkoutReview(review);
      expect(
        (await AiAnalysisStore.loadWorkoutReview('w1'))?.review.summary,
        review.review.summary,
      );
      expect(await AiAnalysisStore.recentWorkoutReviews(), hasLength(1));

      final summary = CachedWeeklySummary(
        weekStart: '2026-11-23',
        generatedAt: DateTime(2026, 12, 4, 8),
        summary: fakeSummary(),
      );
      await AiAnalysisStore.saveWeeklySummary(summary);
      expect(
        (await AiAnalysisStore.loadLatestWeeklySummary())?.weekStart,
        '2026-11-23',
      );
    },
  );

  test('legacy analysis caches default to not favorite', () {
    final reviewJson = CachedWorkoutReview(
      workoutId: 'w1',
      generatedAt: DateTime(2026, 12, 4, 8),
      review: fakeReview(),
    ).toJson()..remove('favorite');
    final summaryJson = CachedWeeklySummary(
      weekStart: '2026-11-23',
      generatedAt: DateTime(2026, 12, 4, 8),
      summary: fakeSummary(),
    ).toJson()..remove('favorite');

    expect(CachedWorkoutReview.fromJson(reviewJson).favorite, isFalse);
    expect(CachedWeeklySummary.fromJson(summaryJson).favorite, isFalse);
  });

  test(
    'favorite state persists for workout reviews and weekly summaries',
    () async {
      final review = CachedWorkoutReview(
        workoutId: 'w1',
        generatedAt: DateTime(2026, 12, 4, 8),
        review: fakeReview(),
      );
      await AiAnalysisStore.saveWorkoutReview(review);
      await AiAnalysisStore.setWorkoutReviewFavorite('w1', true);
      expect((await AiAnalysisStore.loadWorkoutReview('w1'))?.favorite, isTrue);
      await AiAnalysisStore.setWorkoutReviewFavorite('w1', false);
      expect(
        (await AiAnalysisStore.loadWorkoutReview('w1'))?.favorite,
        isFalse,
      );

      final summary = CachedWeeklySummary(
        weekStart: '2026-11-23',
        generatedAt: DateTime(2026, 12, 4, 8),
        summary: fakeSummary(),
      );
      await AiAnalysisStore.saveWeeklySummary(summary);
      await AiAnalysisStore.setWeeklySummaryFavorite('2026-11-23', true);
      expect(
        (await AiAnalysisStore.loadWeeklySummary('2026-11-23'))?.favorite,
        isTrue,
      );
      await AiAnalysisStore.setWeeklySummaryFavorite('2026-11-23', false);
      expect(
        (await AiAnalysisStore.loadWeeklySummary('2026-11-23'))?.favorite,
        isFalse,
      );
    },
  );

  testWidgets('workout review shows disabled state and settings entry', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(FakeAiSettingsNotifier.new),
        ],
        child: wrap(
          WorkoutAiReviewPanel(workoutId: 'w1', detail: fakeDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI workout review'), findsOneWidget);
    expect(find.textContaining('AI analysis is off'), findsOneWidget);
    expect(find.text('Open AI settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout review blocks generation without workout scope', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(NoWorkoutScopeAiSettingsNotifier.new),
        ],
        child: wrap(
          WorkoutAiReviewPanel(workoutId: 'w1', detail: fakeDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate review'));
    await tester.pumpAndSettle();
    expect(
      find.text('Authorize workout records before generating analysis'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AI settings sheet shows separate heart rate and recovery scopes',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          ],
          child: wrap(const AiSettingsSheet()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Heart rate'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Heart rate'), findsOneWidget);
      expect(find.text('Sleep and recovery'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cached workout review renders and toggles evidence', (
    tester,
  ) async {
    final cached = CachedWorkoutReview(
      workoutId: 'w1',
      generatedAt: DateTime(2026, 12, 4, 8),
      review: fakeReview(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          workoutReviewProvider.overrideWith((ref, id) async => cached),
        ],
        child: wrap(
          WorkoutAiReviewPanel(workoutId: 'w1', detail: fakeDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(fakeReview().summary), findsOneWidget);
    expect(find.text('Average pace 5:14/km'), findsNothing);
    await tester.tap(find.text('Evidence'));
    await tester.pumpAndSettle();
    expect(find.text('Average pace 5:14/km'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite workout review shows and toggles the star', (
    tester,
  ) async {
    final cached = CachedWorkoutReview(
      workoutId: 'w1',
      generatedAt: DateTime(2026, 12, 4, 8),
      review: fakeReview(),
      favorite: true,
    );
    await AiAnalysisStore.saveWorkoutReview(cached);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          workoutReviewProvider.overrideWith((ref, id) async => cached),
        ],
        child: wrap(
          WorkoutAiReviewPanel(workoutId: 'w1', detail: fakeDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pumpAndSettle();
    expect((await AiAnalysisStore.loadWorkoutReview('w1'))?.favorite, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI overview renders cached weekly summary', (tester) async {
    final cached = CachedWeeklySummary(
      weekStart: '2026-11-23',
      generatedAt: DateTime(2026, 12, 4, 8),
      summary: fakeSummary(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          latestWeeklySummaryProvider.overrideWith((ref) async => cached),
          recentWorkoutReviewsProvider.overrideWith((ref) async => []),
        ],
        child: wrap(const AiOverviewPanel()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Weekly summary'), findsOneWidget);
    expect(find.text(fakeSummary().overview), findsOneWidget);
    expect(find.text('Plan adherence'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI overview shows favorite summary and recent review markers', (
    tester,
  ) async {
    final cached = CachedWeeklySummary(
      weekStart: '2026-11-23',
      generatedAt: DateTime(2026, 12, 4, 8),
      summary: fakeSummary(),
      favorite: true,
    );
    final recent = CachedWorkoutReview(
      workoutId: 'w1',
      generatedAt: DateTime(2026, 12, 4, 8),
      review: fakeReview(),
      favorite: true,
    );
    await AiAnalysisStore.saveWeeklySummary(cached);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          latestWeeklySummaryProvider.overrideWith((ref) async => cached),
          recentWorkoutReviewsProvider.overrideWith((ref) async => [recent]),
        ],
        child: wrap(const AiOverviewPanel()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(fakeReview().summary),
      240,
      scrollable: find.byType(Scrollable),
    );
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    await tester.ensureVisible(find.byTooltip('Remove favorite'));
    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pumpAndSettle();
    expect(
      (await AiAnalysisStore.loadWeeklySummary('2026-11-23'))?.favorite,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });
}
