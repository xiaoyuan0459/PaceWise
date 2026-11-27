import 'package:go_router/go_router.dart';
import 'package:pacebridge/app/shell.dart';
import 'package:pacebridge/features/ai/ai_page.dart';
import 'package:pacebridge/features/compare/compare_page.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/plan/plan_day_page.dart';
import 'package:pacebridge/features/plan/plan_page.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/features/settings/mcp_page.dart';
import 'package:pacebridge/features/settings/settings_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';

final appRouter = GoRouter(
  initialLocation: '/overview',
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return AppShell(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(
          path: '/overview',
          builder: (context, state) => const OverviewPage(),
        ),
        GoRoute(
          path: '/compare',
          builder: (context, state) => const ComparePage(),
        ),
        GoRoute(path: '/plan', builder: (context, state) => const PlanPage()),
        GoRoute(path: '/ai', builder: (context, state) => const AiPage()),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
    ),
    GoRoute(
      path: '/settings/mcp',
      builder: (context, state) => const McpSettingsPage(),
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
  ],
);
