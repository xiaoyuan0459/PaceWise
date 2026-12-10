import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/router.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart'
    show
        FakePlanNotifier,
        fakeLactateThreshold,
        fakeLoadState,
        fakePerformance,
        fakePeriodStats,
        fakeRecords,
        fakeSleepSummary,
        fakeSummary,
        fakeTrend,
        fakeWorkouts,
        fakeZones;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
    HubReturn.clear();
  });

  group('HubReturn', () {
    test('remembers where a cross-hub jump started and pops it once', () {
      HubReturn.push('/overview', '/compare');
      HubReturn.push('/compare', '/plan?tab=log');

      expect(HubReturn.pop(), '/compare');
      expect(HubReturn.pop(), '/overview');
      expect(HubReturn.pop(), isNull);
    });

    test('ignores jumps inside the same hub and ping-pong repeats', () {
      HubReturn.push('/overview', '/overview?tab=1');
      expect(HubReturn.pop(), isNull);

      HubReturn.push('/overview', '/compare');
      HubReturn.push('/overview', '/plan');
      expect(HubReturn.pop(), '/overview');
      expect(HubReturn.pop(), isNull);
    });

    test('clearing drops every remembered origin', () {
      HubReturn.push('/overview', '/compare');
      HubReturn.clear();
      expect(HubReturn.pop(), isNull);
    });
  });

  /// 起一个手机宽度的完整应用；返回读取当前路由的函数。
  Future<String Function()> pumpApp(
    WidgetTester tester, {
    bool withData = false,
  }) async {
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
          metricSummaryProvider.overrideWith(
            (ref, days) async => withData ? fakeSummary() : null,
          ),
          metricTrendProvider.overrideWith((ref, query) async {
            return switch (query.metric) {
              'power' => fakeTrend(48, .2),
              _ => const <rust.TrendPointDto>[],
            };
          }),
          performanceSummaryProvider.overrideWith(
            (ref) async => fakePerformance(),
          ),
          personalRecordsProvider.overrideWith((ref) async => fakeRecords()),
          trainingZonesProvider.overrideWith((ref) async => fakeZones()),
          loadStateProvider.overrideWith((ref, days) async => fakeLoadState()),
          sleepSummaryProvider.overrideWith(
            (ref, days) async => fakeSleepSummary(),
          ),
          lactateThresholdProvider.overrideWith(
            (ref) async => fakeLactateThreshold(),
          ),
          periodStatsProvider.overrideWith(
            (ref, query) async => fakePeriodStats(query.period),
          ),
          recentWorkoutsProvider.overrideWith(
            (ref, limit) async => withData ? fakeWorkouts() : [],
          ),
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
    return () => appRouter.routerDelegate.currentConfiguration.uri.toString();
  }

  testWidgets('back closes the drawer instead of leaving the app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final locationOf = await pumpApp(tester);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('About'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('About'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(locationOf(), '/overview');
    expect(tester.takeException(), isNull);
  });

  testWidgets('back from a cross-hub entry returns to the origin', (
    tester,
  ) async {
    final locationOf = await pumpApp(tester, withData: true);

    await tester.tap(find.text('My status'));
    await tester.pumpAndSettle();
    final entry = find.text('View comparison');
    await tester.scrollUntilVisible(
      entry,
      240,
      scrollable: find
          .descendant(
            of: find.byType(OverviewPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(locationOf(), '/compare');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(locationOf(), '/overview');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back at the top of a hub is handed to the system', (
    tester,
  ) async {
    final locationOf = await pumpApp(tester);

    // 只在按返回键的这一小段里拦截平台通道，记下交给系统的方法名。
    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );

    expect(locationOf(), '/overview');
    expect(platformCalls, contains('SystemNavigator.pop'));
  });
}
