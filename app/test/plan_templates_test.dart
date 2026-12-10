import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/plan_snapshots.dart';
import 'package:pacebridge/features/plan/plan_page.dart';
import 'package:pacebridge/features/plan/plan_templates.dart';
import 'package:pacebridge/l10n/app_localizations_en.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show FakeEmptyPlanNotifier, FakePlanNotifier, wrap;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  test(
    'single template creates one complete session inside the editor window',
    () {
      final document = buildPlanTemplate(
        PlanTemplateKind.single,
        AppLocalizationsEn(),
        start: DateTime(2026, 12, 4),
      );
      expect(document.from, '2026-12-05');
      expect(document.to, '2027-01-01');
      expect(document.workouts.length, 1);
      final workout = document.workouts.values.single;
      expect(workout.steps.length, 3);
      expect(workout.totalSeconds, 50 * 60);
    },
  );

  test('short template creates three sessions per week for four weeks', () {
    final document = buildPlanTemplate(
      PlanTemplateKind.short,
      AppLocalizationsEn(),
      start: DateTime(2026, 12, 4),
    );
    expect(document.workouts.length, 12);
    expect(
      document.workouts.values.every((workout) => workout.timedOnly),
      isTrue,
    );
  });

  test(
    'half and full templates load four sessions per week into the editor',
    () {
      for (final kind in [PlanTemplateKind.half, PlanTemplateKind.full]) {
        final document = buildPlanTemplate(
          kind,
          AppLocalizationsEn(),
          start: DateTime(2026, 12, 4),
        );
        expect(document.workouts.length, 16);
        expect(
          document.workouts.values.every(
            (workout) => workout.steps.length == 3,
          ),
          isTrue,
        );
      }
    },
  );

  testWidgets('empty plan offers create, template and AI entries', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakeEmptyPlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My plan'), findsOneWidget);
    expect(find.text('Templates'), findsOneWidget);
    expect(find.text('No plan yet'), findsOneWidget);
    expect(find.text('Create plan'), findsOneWidget);
    expect(find.text('Start from a template'), findsOneWidget);
    expect(find.text('Ask AI to build a plan'), findsOneWidget);

    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    expect(find.text('Single session'), findsOneWidget);
    expect(find.text('5–10K'), findsOneWidget);
    expect(find.text('Half marathon'), findsOneWidget);
    expect(find.text('Marathon'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Auxiliary sessions'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Auxiliary sessions'), findsOneWidget);
    expect(find.text('Dynamic warmup'), findsOneWidget);
    expect(find.text('Strength training'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('template preview loads a copy into an empty plan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakeEmptyPlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Single session'));
    await tester.pumpAndSettle();

    expect(find.text('Period'), findsOneWidget);
    expect(find.text('Weekly structure'), findsOneWidget);
    expect(find.text('Use this template'), findsOneWidget);
    await tester.tap(find.text('Use this template'));
    await tester.pumpAndSettle();

    expect(find.text('Template loaded into the editor'), findsOneWidget);
    expect(find.text('No plan yet'), findsNothing);
    expect(find.text('Easy run'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auxiliary warmup preview loads one running session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakeEmptyPlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Dynamic warmup'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Dynamic warmup'));
    await tester.pumpAndSettle();
    expect(find.text('Use this warmup'), findsOneWidget);
    expect(find.text('Easy jog'), findsOneWidget);
    await tester.tap(find.text('Use this warmup'));
    await tester.pumpAndSettle();
    expect(find.text('Template loaded into the editor'), findsOneWidget);
    expect(find.text('Dynamic warmup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auxiliary strength plan is reference only', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakeEmptyPlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Strength training'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Strength training'));
    await tester.pumpAndSettle();
    expect(find.text('Squats · 3 × 10'), findsOneWidget);
    expect(find.textContaining('Reference only.'), findsOneWidget);
    expect(find.text('Use this warmup'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('using a template with an existing plan defaults to save as', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Half marathon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this template'));
    await tester.pumpAndSettle();

    expect(find.text('Save the current plan?'), findsOneWidget);
    final saveAs = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save as new plan'),
    );
    expect(saveAs.onPressed, isNotNull);
    await tester.tap(find.text('Save as new plan'));
    await tester.pumpAndSettle();
    expect(find.text('Template loaded into the editor'), findsOneWidget);
    expect(await PlanSnapshotStore.load(), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('replacing a template does not save the current plan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
        child: wrap(const PlanPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Half marathon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace current plan'));
    await tester.pumpAndSettle();

    expect(find.text('Template loaded into the editor'), findsOneWidget);
    expect(await PlanSnapshotStore.load(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
