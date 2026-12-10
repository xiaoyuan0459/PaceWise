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
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/overview/runner_hub_page.dart';
import 'package:pacebridge/features/plan/training_hub_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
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

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsWidgets);
    expect(find.text('AI settings'), findsOneWidget);
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);

    await tester.tap(find.text('AI settings'));
    await tester.pumpAndSettle();
    expect(find.text('AI settings page'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    expect(find.text('Data page'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('runner connection guidance expires and does not show again', (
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
    final guidance = find.text(
      'Connect Zepp to sync workouts, statistics and analysis.',
    );
    expect(guidance, findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(guidance, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(guidance, findsNothing);
    await tester.tap(find.text('Training'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Runner'),
      ),
    );
    await tester.pumpAndSettle();
    expect(guidance, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resizing keeps the selected runner tab across navigation modes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      appRouter.go('/overview');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStatusProvider.overrideWith((ref) async => null),
            advancedStatusProvider.overrideWith((ref) async => null),
            syncStateProvider.overrideWith((ref) async => const SyncState()),
          ],
          child: MaterialApp.router(
            theme: buildLightTheme(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 2);

      for (final width in [820.0, 1360.0, 390.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpAndSettle();
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 2);
        expect(
          find.byType(NavigationBar),
          width < AppBreakpoints.sidebar ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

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
    expect(find.byKey(const ValueKey('runner-summary')), findsNothing);

    await tester.tap(find.text('My status'));
    await tester.pumpAndSettle();
    final statusScrollable = find
        .descendant(
          of: find.byType(OverviewPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Current power'),
      300,
      scrollable: statusScrollable,
    );
    expect(find.text('Current power'), findsWidgets);
    expect(find.byKey(const ValueKey('runner-summary')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('analysis hub switches between fitness, power and technique', (
    tester,
  ) async {
    await tester.pumpWidget(wrapAnalytics(const AnalysisHubPage()));
    await tester.pumpAndSettle();
    final tabs = find.byType(TabBar);
    expect(
      find.descendant(of: tabs, matching: find.text('Fitness')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabs, matching: find.text('Power')),
      findsOneWidget,
    );
    final techniqueTab = find.descendant(
      of: tabs,
      matching: find.text('Technique'),
    );
    expect(techniqueTab, findsOneWidget);

    await tester.tap(techniqueTab);
    await tester.pumpAndSettle();
    expect(find.text('Cadence · Stride'), findsOneWidget);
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
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Open navigation menu'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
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
            path: '/settings/ai',
            builder: (context, state) => const PageScaffold(
              title: 'AI settings page',
              body: Center(child: Text('AI settings content')),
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
