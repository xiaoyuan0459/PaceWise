import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/router.dart';
import 'package:pacebridge/app/shell.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/features/compare/analysis_hub_page.dart';
import 'package:pacebridge/features/overview/runner_hub_page.dart';
import 'package:pacebridge/features/plan/training_hub_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show FakePlanNotifier, fakeDetail, wrapAnalytics;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  testWidgets('mobile shell has four destinations and opens settings drawer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _shellRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith((ref) async => null),
          advancedStatusProvider.overrideWith((ref) async => null),
          metricSummaryProvider.overrideWith((ref, days) async => null),
          syncStateProvider.overrideWith((ref) async => const SyncState()),
        ],
        child: MaterialApp.router(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Runner'), findsOneWidget);
    expect(find.text('AI'), findsOneWidget);
    expect(find.text('Analysis'), findsOneWidget);
    expect(find.text('Training'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsWidgets);
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('AI settings'), findsNothing);

    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    expect(find.text('Data page'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shell shows connection guidance only on data pages', (
    tester,
  ) async {
    final router = _shellRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith((ref) async => null),
          advancedStatusProvider.overrideWith((ref) async => null),
          metricSummaryProvider.overrideWith((ref, days) async => null),
          syncStateProvider.overrideWith((ref) async => const SyncState()),
        ],
        child: MaterialApp.router(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Connect Zepp'), findsOneWidget);

    router.go('/plan');
    await tester.pumpAndSettle();
    expect(find.text('Connect Zepp'), findsNothing);

    router.go('/overview');
    await tester.pumpAndSettle();
    expect(find.text('Connect Zepp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shell shows a sync failure banner without hiding the page', (
    tester,
  ) async {
    final router = _shellRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith((ref) async => null),
          advancedStatusProvider.overrideWith((ref) async => null),
          metricSummaryProvider.overrideWith((ref, days) async => null),
          syncStateProvider.overrideWith(
            (ref) async => const SyncState(lastError: 'Network unreachable'),
          ),
        ],
        child: MaterialApp.router(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sync failed'), findsOneWidget);
    expect(find.text('Network unreachable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Connect Zepp'), findsNothing);
    expect(find.text('Runner content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bottom navigation keeps the runner subtab after switching away',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStatusProvider.overrideWith((ref) async => null),
            advancedStatusProvider.overrideWith((ref) async => null),
            metricSummaryProvider.overrideWith((ref, days) async => null),
            recentWorkoutsProvider.overrideWith((ref, limit) async => []),
            workoutMonthsProvider.overrideWith((ref) async => []),
            planEditorProvider.overrideWith(FakePlanNotifier.new),
            syncStateProvider.overrideWith((ref) async => const SyncState()),
          ],
          child: MaterialApp.router(
            theme: buildLightTheme(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('My status'));
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('AI'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Runner'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('bottom navigation keeps the runner scroll position', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go('/overview');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith((ref) async => null),
          advancedStatusProvider.overrideWith((ref) async => null),
          metricSummaryProvider.overrideWith((ref, days) async => null),
          recentWorkoutsProvider.overrideWith((ref, limit) async => []),
          workoutMonthsProvider.overrideWith((ref) async => []),
          planEditorProvider.overrideWith(FakePlanNotifier.new),
          syncStateProvider.overrideWith((ref) async => const SyncState()),
        ],
        child: MaterialApp.router(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: appRouter,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('My status'));
    await tester.pumpAndSettle();
    final scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -320));
    await tester.pumpAndSettle();
    final before = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(before, greaterThan(0));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('AI'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Runner'),
      ),
    );
    await tester.pumpAndSettle();
    final after = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(after, closeTo(before, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('runner hub switches between records, status and statistics', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const RunnerHubPage()));
    await tester.pumpAndSettle();
    expect(find.text('Workouts'), findsOneWidget);
    expect(find.text('My status'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
    final summary = find.byKey(const ValueKey('runner-summary'));
    expect(summary, findsOneWidget);
    expect(
      find.descendant(of: summary, matching: find.text('Account')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.text('52.3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.text('Strong')),
      findsOneWidget,
    );

    await tester.tap(find.text('My status'));
    await tester.pumpAndSettle();
    expect(find.text('Current power'), findsWidgets);
    expect(summary, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('runner summary prefers the account nickname', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith(
            (ref) async => const rust.AuthStatusDto(
              authorized: true,
              userId: 'u1',
              nickname: 'Test Runner',
              expiresAt: null,
              needsReauth: false,
            ),
          ),
        ],
        child: wrapAnalytics(const RunnerHubPage()),
      ),
    );
    await tester.pumpAndSettle();
    final summary = find.byKey(const ValueKey('runner-summary'));
    expect(summary, findsOneWidget);
    expect(
      find.descendant(of: summary, matching: find.text('Test Runner')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('analysis hub switches between fitness, power and technique', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const AnalysisHubPage()));
    await tester.pumpAndSettle();
    expect(find.text('Fitness'), findsOneWidget);
    expect(find.text('Power'), findsOneWidget);
    expect(find.text('Technique'), findsOneWidget);

    await tester.tap(find.text('Technique'));
    await tester.pumpAndSettle();
    expect(find.text('Running technique'), findsOneWidget);
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    expect(find.text('Workout comparison'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('training hub switches between races, log and plan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
        child: wrapAnalytics(const TrainingHubPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Races'), findsOneWidget);
    expect(find.text('Log'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('Easy run'), findsOneWidget);
    expect(find.text('Actual vs planned'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout detail shows a back button and returns to runner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go('/overview');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStatusProvider.overrideWith((ref) async => null),
          advancedStatusProvider.overrideWith((ref) async => null),
          metricSummaryProvider.overrideWith((ref, days) async => null),
          recentWorkoutsProvider.overrideWith((ref, limit) async => []),
          workoutMonthsProvider.overrideWith((ref) async => []),
          workoutDetailProvider.overrideWith((ref, id) async => fakeDetail()),
          syncStateProvider.overrideWith((ref) async => const SyncState()),
        ],
        child: MaterialApp.router(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: appRouter,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final runnerContext = tester.element(find.byType(RunnerHubPage));
    runnerContext.push('/workouts/w1');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(RunnerHubPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

GoRouter _shellRouter() {
  return GoRouter(
    initialLocation: '/overview',
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/overview',
            builder: (context, state) => const PageScaffold(
              title: 'Runner page',
              body: Center(child: Text('Runner content')),
            ),
          ),
          GoRoute(
            path: '/ai',
            builder: (context, state) => const PageScaffold(
              title: 'AI page',
              body: Center(child: Text('AI content')),
            ),
          ),
          GoRoute(
            path: '/compare',
            builder: (context, state) => const PageScaffold(
              title: 'Analysis page',
              body: Center(child: Text('Analysis content')),
            ),
          ),
          GoRoute(
            path: '/plan',
            builder: (context, state) => const PageScaffold(
              title: 'Training page',
              body: Center(child: Text('Training content')),
            ),
          ),
          GoRoute(
            path: '/settings/data',
            builder: (context, state) => const PageScaffold(
              title: 'Data page',
              body: Center(child: Text('Data content')),
            ),
          ),
        ],
      ),
    ],
  );
}
