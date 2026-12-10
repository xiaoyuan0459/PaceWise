import 'package:go_router/go_router.dart';
import 'package:pacebridge/app/shell.dart';
import 'package:pacebridge/features/ai/ai_page.dart';
import 'package:pacebridge/features/ai/ai_settings_sheet.dart';
import 'package:pacebridge/features/compare/analysis_hub_page.dart';
import 'package:pacebridge/features/overview/runner_hub_page.dart';
import 'package:pacebridge/features/plan/plan_day_page.dart';
import 'package:pacebridge/features/plan/training_hub_page.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/features/settings/appearance_page.dart';
import 'package:pacebridge/features/settings/mcp_page.dart';
import 'package:pacebridge/features/settings/settings_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';

/// 四个主页面各自保留子标签和滚动位置；二级详情仍走独立 ShellRoute。
final appRouter = GoRouter(
  initialLocation: '/overview',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(location: state.uri.path, child: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/overview',
              builder: (context, state) => const RunnerHubPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/ai',
              builder: (context, state) => AiPage(
                initialPrompt: state.uri.queryParameters['prompt'],
                analyzeWeek: state.uri.queryParameters['analysis'] == '7d',
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/compare',
              builder: (context, state) => const AnalysisHubPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/plan',
              builder: (context, state) {
                final tab = state.uri.queryParameters['tab'];
                return TrainingHubPage(
                  initialIndex: switch (tab) {
                    'log' => 1,
                    'plan' => 2,
                    _ => 0,
                  },
                  logDate: DateTime.tryParse(
                    state.uri.queryParameters['date'] ?? '',
                  ),
                );
              },
            ),
          ],
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/settings',
          builder: (context, state) =>
              const SettingsPage(section: SettingsPageSection.account),
        ),
        GoRoute(
          path: '/settings/ai',
          builder: (context, state) => const AiSettingsPage(),
        ),
        GoRoute(
          path: '/settings/appearance',
          builder: (context, state) => const AppearancePage(),
        ),
        GoRoute(
          path: '/settings/data',
          builder: (context, state) =>
              const SettingsPage(section: SettingsPageSection.data),
        ),
        GoRoute(
          path: '/settings/about',
          builder: (context, state) =>
              const SettingsPage(section: SettingsPageSection.about),
        ),
        GoRoute(path: '/races', builder: (context, state) => const RacesPage()),
        GoRoute(
          path: '/statistics',
          builder: (context, state) => const StatisticsPage(),
        ),
        GoRoute(
          path: '/workouts',
          builder: (context, state) => const WorkoutsPage(),
        ),
        GoRoute(
          path: '/workouts/:id',
          builder: (context, state) =>
              WorkoutDetailPage(workoutId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/plan/day/:date',
          builder: (context, state) =>
              PlanDayPage(date: state.pathParameters['date']!),
        ),
        GoRoute(
          path: '/settings/mcp',
          builder: (context, state) => const McpSettingsPage(),
        ),
      ],
    ),
  ],
);
