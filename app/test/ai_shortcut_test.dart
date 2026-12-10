import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/ai/ai_page.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/plan/training_log_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart'
    show FakePlanNotifier, fakeComparisonWorkouts, wrapAi, wrapAnalytics;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  testWidgets('AI page shows an initial prompt from a shortcut', (
    tester,
  ) async {
    const prompt = 'Analyze my last 7 days of training.';
    await tester.pumpWidget(wrapAi(const AiPage(initialPrompt: prompt)));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, prompt);
    expect(tester.takeException(), isNull);
  });

  testWidgets('runner overview links to the weekly summary shortcut', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const OverviewPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Weekly summary'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Weekly summary'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('training log opens AI with seven-day analysis enabled', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/log',
      routes: [
        GoRoute(
          path: '/log',
          builder: (context, state) => ProviderScope(
            overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
            child: wrapAnalytics(
              const TrainingLogPage(),
              workouts: fakeComparisonWorkouts(),
            ),
          ),
        ),
        GoRoute(
          path: '/ai',
          builder: (context, state) => wrapAi(
            AiPage(
              initialPrompt: state.uri.queryParameters['prompt'],
              analyzeWeek: state.uri.queryParameters['analysis'] == '7d',
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Last 7 days'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    final page = tester.widget<AiPage>(find.byType(AiPage));
    expect(page.analyzeWeek, isTrue);
    expect(page.initialPrompt, isNull);
    expect(tester.takeException(), isNull);
  });
}
