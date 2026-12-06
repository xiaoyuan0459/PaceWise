import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/features/ai/ai_overview_panel.dart';
import 'package:pacebridge/features/plan/training_hub_page.dart';
import 'package:pacebridge/features/plan/training_log_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show wrap, wrapAnalytics;

class ConfiguredAiSettingsNotifier extends AiSettingsNotifier {
  @override
  Future<AiSettings> build() async =>
      const AiSettings.defaults().copyWith(hasKey: true, enabled: true);
}

WeeklySummary fakeSummary() => const WeeklySummary(
  overview: 'A consistent week with two key sessions completed.',
  keySessions: ['Tuesday tempo', 'Sunday long run'],
  recovery: 'Sleep duration stayed near seven hours.',
  adherence: 'Completed 3 of 4 planned sessions.',
  progressRisks: ['Load rose modestly while recovery held.'],
  nextWeekFocus: ['Keep one easy day and one threshold day.'],
  limitations: ['One night of sleep data is missing.'],
);

CachedWeeklySummary cachedSummary() => CachedWeeklySummary(
  weekStart: '2026-11-23',
  generatedAt: DateTime(2026, 12, 4, 8),
  summary: fakeSummary(),
);

Widget summaryApp() => ProviderScope(
  overrides: [
    aiSettingsProvider.overrideWith(ConfiguredAiSettingsNotifier.new),
    latestWeeklySummaryProvider.overrideWith((ref) async => cachedSummary()),
    recentWorkoutReviewsProvider.overrideWith((ref) async => []),
  ],
  child: wrap(const AiOverviewPanel()),
);

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(
    tester.element(finder),
    alignment: 0.5,
    duration: Duration.zero,
  );
  await tester.pumpAndSettle();
}

Widget routerApp(GoRouter router) => MaterialApp.router(
  locale: const Locale('en'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  routerConfig: router,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  testWidgets('weekly summary collapses and expands', (tester) async {
    await tester.pumpWidget(summaryApp());
    await tester.pumpAndSettle();

    expect(find.text('Plan adherence'), findsOneWidget);
    await reveal(tester, find.text('Collapse'));
    await tester.tap(find.text('Collapse'));
    await tester.pumpAndSettle();
    expect(find.text('Plan adherence'), findsNothing);

    await reveal(tester, find.text('Expand'));
    await tester.tap(find.text('Expand'));
    await tester.pumpAndSettle();
    expect(find.text('Plan adherence'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekly summary opens the matching week in the training log', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/ai',
      routes: [
        GoRoute(path: '/ai', builder: (context, state) => summaryApp()),
        GoRoute(
          path: '/plan',
          builder: (context, state) => Text(state.uri.toString()),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('View week'));
    await tester.tap(find.text('View week'));
    await tester.pumpAndSettle();
    expect(find.text('/plan?tab=log&date=2026-11-23'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('training hub can open directly on the log tab', (tester) async {
    await tester.pumpWidget(
      wrapAnalytics(const TrainingHubPage(initialIndex: 1)),
    );
    await tester.pumpAndSettle();

    final tabs = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabs.controller!.index, 1);
    expect(find.text('Log'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('training log opens on the requested month and day', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapAnalytics(TrainingLogPage(initialDate: DateTime(2026, 11, 23))),
    );
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekly summary actions fit a narrow phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(summaryApp());
    await tester.pumpAndSettle();
    await reveal(tester, find.text('View week'));
    expect(find.text('View week'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
