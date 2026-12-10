import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/ai/ai_overview_panel.dart';
import 'package:pacebridge/features/plan/training_log_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show FakePlanNotifier, wrap, wrapAnalytics;

class ConfiguredAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async =>
      const AiSettings.defaults().copyWith(hasKey: true, enabled: true);
}

WeeklyAnalysis fakeAnalysis() => const WeeklyAnalysis(
  overview: 'A balanced week with steady aerobic running.',
  volume: 'Four runs covering 42 kilometres.',
  load: 'Training load stayed close to the previous week.',
  recovery: 'Sleep and recovery remained stable.',
  progressRisks: ['One hard session followed a poor sleep night.'],
  nextSteps: ['Keep one easy day before the next quality session.'],
  limitations: ['One night of sleep data is missing.'],
);

CachedWeeklyAnalysis cachedAnalysis({bool favorite = false}) =>
    CachedWeeklyAnalysis(
      endDate: '2026-12-04',
      generatedAt: DateTime(2026, 12, 4, 8),
      analysis: fakeAnalysis(),
      favorite: favorite,
    );

Widget analysisApp({bool autoAnalyzeWeek = false}) => ProviderScope(
  overrides: [
    aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
    latestWeeklyAnalysisProvider.overrideWith((ref) async => cachedAnalysis()),
    latestWeeklySummaryProvider.overrideWith((ref) async => null),
    recentWorkoutReviewsProvider.overrideWith((ref) async => []),
  ],
  child: wrap(AiOverviewPanel(autoAnalyzeWeek: autoAnalyzeWeek)),
);

Widget routerApp(GoRouter router) => MaterialApp.router(
  locale: const Locale('en'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  routerConfig: router,
);

rust.WorkoutSummaryDto todayWorkout() => rust.WorkoutSummaryDto(
  workoutId: 'w1',
  workoutType: 'run',
  startTimeMs: DateTime.now().millisecondsSinceEpoch,
  durationSeconds: 2700,
  distanceMeters: 8400,
  avgPaceSecPerKm: 321,
  avgHr: 148,
  trainingLoad: 62,
);

GoRouter logRouter(List<rust.WorkoutSummaryDto> workouts) => GoRouter(
  initialLocation: '/log',
  routes: [
    GoRoute(
      path: '/log',
      builder: (context, state) => ProviderScope(
        overrides: [
          planEditorProvider.overrideWith(FakePlanNotifier.new),
          workoutsInRangeProvider.overrideWith(
            (ref, range) async => workouts.where((workout) {
              final date = formatIsoDate(
                DateTime.fromMillisecondsSinceEpoch(workout.startTimeMs),
              );
              return date.compareTo(range.from) >= 0 &&
                  date.compareTo(range.to) <= 0;
            }).toList(),
          ),
        ],
        child: wrapAnalytics(TrainingLogPage(), workouts: workouts),
      ),
    ),
    GoRoute(
      path: '/workouts/:id',
      builder: (context, state) =>
          Text('workout:${state.pathParameters['id']}'),
    ),
    GoRoute(
      path: '/ai',
      builder: (context, state) => Text(state.uri.toString()),
    ),
  ],
);

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(
    tester.element(finder),
    alignment: 0.5,
    duration: Duration.zero,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  test('weekly analysis validates the fixed JSON shape', () {
    final analysis = WeeklyAnalysis.fromJson(fakeAnalysis().toJson());
    expect(analysis.overview, contains('balanced week'));
    expect(analysis.nextSteps, hasLength(1));
    expect(
      () => WeeklyAnalysis.fromJson({'overview': 'missing fields'}),
      throwsFormatException,
    );
  });

  test('weekly analysis cache round-trips and persists favorites', () async {
    final cached = cachedAnalysis();
    await AiAnalysisStore.saveWeeklyAnalysis(cached);
    expect(
      (await AiAnalysisStore.loadWeeklyAnalysis('2026-12-04'))
          ?.analysis
          .overview,
      cached.analysis.overview,
    );
    await AiAnalysisStore.setWeeklyAnalysisFavorite('2026-12-04', true);
    expect(
      (await AiAnalysisStore.loadWeeklyAnalysis('2026-12-04'))?.favorite,
      isTrue,
    );
    await AiAnalysisStore.setWeeklyAnalysisFavorite('2026-12-04', false);
    expect(
      (await AiAnalysisStore.loadWeeklyAnalysis('2026-12-04'))?.favorite,
      isFalse,
    );
  });

  test('weekly analysis generation requires workout authorization', () async {
    final settings = const AiSettings.defaults().copyWith(
      hasKey: true,
      scopes: {AiScope.heartRate},
    );
    await expectLater(
      const AiAnalysisService().generateWeeklyAnalysis(
        settings: settings,
        apiKey: 'test-key',
        variables: const {},
      ),
      throwsStateError,
    );
  });

  testWidgets('AI overview renders and favorites a weekly analysis', (
    tester,
  ) async {
    await AiAnalysisStore.saveWeeklyAnalysis(cachedAnalysis(favorite: true));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
          latestWeeklyAnalysisProvider.overrideWith(
            (ref) async => cachedAnalysis(favorite: true),
          ),
          latestWeeklySummaryProvider.overrideWith((ref) async => null),
          recentWorkoutReviewsProvider.overrideWith((ref) async => []),
        ],
        child: wrap(const AiOverviewPanel()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text(fakeAnalysis().overview), findsOneWidget);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('Next steps'), findsOneWidget);
    await reveal(tester, find.byTooltip('Remove favorite'));
    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pumpAndSettle();
    expect(
      (await AiAnalysisStore.loadWeeklyAnalysis('2026-12-04'))?.favorite,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'auto weekly analysis keeps an existing cache without requesting',
    (tester) async {
      await tester.pumpWidget(analysisApp(autoAnalyzeWeek: true));
      await tester.pumpAndSettle();
      expect(find.text(fakeAnalysis().overview), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('single-day log action opens the workout detail review', (
    tester,
  ) async {
    final router = logRouter([todayWorkout()]);
    await tester.pumpWidget(routerApp(router));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Single-day review'));
    await tester.tap(find.text('Single-day review'));
    await tester.pumpAndSettle();
    expect(find.text('workout:w1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seven-day log action opens the AI analysis route', (
    tester,
  ) async {
    final router = logRouter([todayWorkout()]);
    await tester.pumpWidget(routerApp(router));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Last 7 days'));
    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('/ai?analysis=7d'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekly summary log action is disabled without a complete week', (
    tester,
  ) async {
    final router = logRouter([todayWorkout()]);
    await tester.pumpWidget(routerApp(router));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Weekly summary'));
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Weekly summary'),
    );
    expect(button.onPressed, isNull);
    expect(
      find.text('No workouts in the last complete week yet.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
