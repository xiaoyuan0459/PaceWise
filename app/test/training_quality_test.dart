import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/training_quality.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/widgets/training_quality.dart';

import 'widget_test.dart' show fakeDetail, wrap;

WorkoutQualityDraft fakeQuality() {
  return WorkoutQualityDraft.fromJson({
    'workoutId': 'w1',
    'date': '2026-12-01',
    'plannedName': 'Easy run',
    'completion': 0.9,
    'completionBasis': 'duration',
    'paceCv': 0.03,
    'loadRatio': 1.1,
    'recoveryScore': 82,
    'feedbackRating': 4,
    'paceCvBasis': 'main_set',
    'mainSetSplits': 2,
    'splitSegments': [
      {'index': 1, 'segment': 'warmup'},
      {'index': 2, 'segment': 'main'},
    ],
    'quality': {
      'score': 88,
      'grade': 'good',
      'confidence': 'high',
      'components': [
        {'key': 'completion', 'score': 90, 'weight': 35},
        {'key': 'heart_rate', 'score': 100, 'weight': 25},
      ],
      'suggestions': ['maintain_progress'],
    },
  });
}

PlanReviewDraft fakeReview() {
  return PlanReviewDraft.fromJson({
    'from': '2026-11-04',
    'to': '2026-12-01',
    'plannedDays': 4,
    'completedDays': 3,
    'missedDays': 1,
    'extraDays': 1,
    'completionRate': 75.0,
    'volumeCompletion': 82.0,
    'averageQuality': 86.0,
    'score': 80,
    'grade': 'good',
    'confidence': 'medium',
    'insights': ['adherence_ok', 'extra_sessions'],
    'suggestions': ['keep_regular_schedule'],
    'days': [
      {
        'date': '2026-12-01',
        'verdict': 'done',
        'plannedName': 'Easy run',
        'actualWorkoutIds': ['w1'],
        'completion': 0.9,
        'qualityScore': 88,
      },
      {
        'date': '2026-11-30',
        'verdict': 'missed',
        'plannedName': 'Intervals',
        'actualWorkoutIds': [],
        'completion': 0.0,
        'qualityScore': null,
      },
    ],
  });
}

void main() {
  test('workout quality json keeps nested components and suggestions', () {
    final quality = fakeQuality();
    expect(quality.score, 88);
    expect(quality.grade, 'good');
    expect(quality.components.map((item) => item.key), [
      'completion',
      'heart_rate',
    ]);
    expect(quality.suggestions, ['maintain_progress']);
    expect(quality.paceCvBasis, 'main_set');
    expect(quality.mainSetSplits, 2);
    expect(quality.splitSegments.map((item) => item.segment), [
      'warmup',
      'main',
    ]);
  });

  test('plan review json keeps rates and day verdicts', () {
    final review = fakeReview();
    expect(review.score, 80);
    expect(review.completionRate, 75);
    expect(review.volumeCompletion, 82);
    expect(review.days.first.verdict, 'done');
    expect(review.days.last.qualityScore, isNull);
  });

  testWidgets('workout quality panel renders score and explanation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutQualityProvider.overrideWith((ref, id) async => fakeQuality()),
        ],
        child: wrap(const WorkoutQualityPanel(workoutId: 'w1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Training quality'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    expect(find.text('Completion'), findsOneWidget);
    expect(
      find.text(
        'Pacing stability uses the main set only; warm-up and cool-down are excluded.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Steady execution. Keep the current training rhythm.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout detail labels warm-up and main-set splits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutDetailProvider.overrideWith((ref, id) async => fakeDetail()),
          workoutQualityProvider.overrideWith((ref, id) async => fakeQuality()),
        ],
        child: wrap(const WorkoutDetailPage(workoutId: 'w1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Warm-up'), findsWidgets);
    expect(find.text('Main set'), findsWidgets);
    expect(find.text('Main-set pace'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plan review panel renders summary and day details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          planReviewProvider.overrideWith((ref, days) async => fakeReview()),
        ],
        child: wrap(const PlanReviewPanel()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Plan review'), findsOneWidget);
    expect(find.text('80'), findsWidgets);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('3 completed'), findsOneWidget);
    await tester.tap(find.text('View day-by-day review'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Easy run'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
