import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/ai/ai_page.dart';
import 'package:pacebridge/features/ai/ai_settings_sheet.dart';
import 'package:pacebridge/features/compare/analysis_hub_page.dart';
import 'package:pacebridge/features/compare/compare_page.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/overview/runner_hub_page.dart';
import 'package:pacebridge/features/plan/plan_day_page.dart';
import 'package:pacebridge/features/plan/plan_page.dart';
import 'package:pacebridge/features/plan/plan_template_library.dart';
import 'package:pacebridge/features/plan/training_hub_page.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/features/settings/mcp_page.dart';
import 'package:pacebridge/features/settings/settings_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workout_detail_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';
import 'package:pacebridge/widgets/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart'
    show
        FakeAiSettingsNotifier,
        FakePlanNotifier,
        fakeComparisonWorkouts,
        fakeDetail,
        wrap,
        wrapAnalytics;

/// 布局矩阵：每种界面语言 × 几种窗口宽度 × 每个页面，用应用的真实主题，
/// 从头滚到底，不许出现任何布局溢出。
///
/// 改界面、加文案、加语言后都要过这一关：中文和英文的长短不一样，
/// 窄屏手机和宽屏桌面的排法也不一样，只看一种组合不够。
void main() {
  const locales = [Locale('zh'), Locale('en')];
  const sizes = [Size(360, 640), Size(390, 844), Size(1280, 800)];

  setUp(() {
    final today = dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'race_plans_v1': jsonEncode([
        {
          'id': '1',
          'name': '城市马拉松',
          'date': formatIsoDate(today.add(const Duration(days: 23))),
          'distanceKm': 42.195,
          'targetPaceSeconds': 298,
        },
        {
          'id': '2',
          'name': '春季半程马拉松',
          'date': formatIsoDate(today.subtract(const Duration(days: 31))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 330,
          'resultSeconds': 6400,
        },
      ]),
    });
  });

  Future<void> check(
    WidgetTester tester,
    String page,
    Widget Function(Locale locale, ThemeData theme) build, {
    List<String> Function(Locale locale)? tabs,
    Future<void> Function(WidgetTester tester, Locale locale)? prepare,
  }) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = buildLightTheme();
    for (final locale in locales) {
      for (final size in sizes) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey((locale, size)),
            child: build(locale, theme),
          ),
        );
        await tester.pumpAndSettle();
        await prepare?.call(tester, locale);
        final labels = tabs?.call(locale) ?? const <String>[];
        // Hub 逐个切换子标签；普通页面只检查当前正文。
        for (var tab = 0; tab < math.max(1, labels.length); tab++) {
          if (labels.isNotEmpty) {
            final finder = find
                .descendant(
                  of: find.byType(TabBar),
                  matching: find.text(labels[tab]),
                )
                .first;
            await tester.ensureVisible(finder);
            await tester.tap(finder);
            await tester.pumpAndSettle();
          }
          // 一路滚到底，首屏之外的问题也要抓到。Hub 的 IndexedStack
          // 会保留全部子页面，ListView 的顺序与标签顺序一致。
          for (var step = 0; step < 20; step++) {
            final lists = find.byType(ListView);
            if (lists.evaluate().isEmpty) break;
            final index = math.min(tab, lists.evaluate().length - 1);
            await tester.drag(lists.at(index), const Offset(0, -600));
            await tester.pumpAndSettle();
          }
        }
        final where =
            '$page ${locale.languageCode} ${size.width.toInt()}x${size.height.toInt()}';
        var errors = 0;
        Object? first;
        while (true) {
          final error = tester.takeException();
          if (error == null) break;
          first ??= error;
          errors++;
        }
        expect(errors, 0, reason: '$where: $first');
      }
    }
  }

  final today = formatIsoDate(dateOnly(DateTime.now()));

  testWidgets('overview fits every locale and width', (tester) async {
    await check(
      tester,
      'overview',
      (locale, theme) =>
          wrapAnalytics(const OverviewPage(), locale: locale, theme: theme),
    );
  });

  testWidgets('compare fits every locale and width', (tester) async {
    await check(
      tester,
      'compare',
      (locale, theme) =>
          wrapAnalytics(const ComparePage(), locale: locale, theme: theme),
    );
  });

  testWidgets('runner hub fits every locale, width and tab', (tester) async {
    await check(
      tester,
      'runner hub',
      (locale, theme) =>
          wrapAnalytics(const RunnerHubPage(), locale: locale, theme: theme),
      tabs: (locale) => locale.languageCode == 'zh'
          ? const ['运动记录', '我的状态', '运动统计']
          : const ['Workouts', 'My status', 'Statistics'],
    );
  });

  testWidgets('analysis hub fits every locale, width and tab', (tester) async {
    await check(
      tester,
      'analysis hub',
      (locale, theme) =>
          wrapAnalytics(const AnalysisHubPage(), locale: locale, theme: theme),
      tabs: (locale) => locale.languageCode == 'zh'
          ? const ['体能', '跑力', '技术']
          : const ['Fitness', 'Power', 'Technique'],
    );
  });

  testWidgets('training hub fits every locale, width and tab', (tester) async {
    await check(
      tester,
      'training hub',
      (locale, theme) => ProviderScope(
        overrides: [planEditorProviderOverride],
        child: wrapAnalytics(
          const TrainingHubPage(),
          locale: locale,
          theme: theme,
        ),
      ),
      tabs: (locale) => locale.languageCode == 'zh'
          ? const ['赛事', '日志', '课表']
          : const ['Races', 'Log', 'Plan'],
    );
  });

  testWidgets('technique compare fits every locale and width', (tester) async {
    await check(
      tester,
      'technique compare',
      (locale, theme) => wrapAnalytics(
        const ComparePage(section: AnalysisSection.technical),
        locale: locale,
        theme: theme,
        workouts: fakeComparisonWorkouts(),
      ),
      prepare: (tester, locale) async {
        final label = locale.languageCode == 'zh' ? '对比' : 'Compare';
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('statistics fits every locale and width', (tester) async {
    await check(
      tester,
      'statistics',
      (locale, theme) =>
          wrapAnalytics(const StatisticsPage(), locale: locale, theme: theme),
    );
  });

  testWidgets('races fit every locale and width', (tester) async {
    await check(
      tester,
      'races',
      (locale, theme) => wrap(const RacesPage(), locale: locale, theme: theme),
    );
  });

  testWidgets('workout detail fits every locale and width', (tester) async {
    await check(
      tester,
      'detail',
      (locale, theme) => ProviderScope(
        overrides: [
          workoutDetailProvider.overrideWith((ref, id) async => fakeDetail()),
        ],
        child: wrap(
          const WorkoutDetailPage(workoutId: 'w1'),
          locale: locale,
          theme: theme,
        ),
      ),
    );
  });

  testWidgets('workout list fits every locale and width', (tester) async {
    await check(
      tester,
      'workouts',
      (locale, theme) =>
          wrap(const WorkoutsPage(), locale: locale, theme: theme),
    );
  });

  testWidgets('plan fits every locale and width', (tester) async {
    await check(
      tester,
      'plan',
      (locale, theme) => ProviderScope(
        overrides: [planEditorProviderOverride],
        child: wrap(const PlanPage(), locale: locale, theme: theme),
      ),
    );
  });

  testWidgets('plan templates fit every locale and width', (tester) async {
    await check(
      tester,
      'plan templates',
      (locale, theme) => wrap(
        PageBody(
          children: [
            PlanTemplateLibrary(onSelected: (_) {}, onUseWarmup: (_) {}),
          ],
        ),
        locale: locale,
        theme: theme,
      ),
    );
  });

  testWidgets('plan day fits every locale and width', (tester) async {
    await check(
      tester,
      'plan day',
      (locale, theme) => ProviderScope(
        overrides: [planEditorProviderOverride],
        child: wrap(
          PlanDayPage(date: today),
          locale: locale,
          theme: theme,
        ),
      ),
    );
  });

  testWidgets('ai fits every locale and width', (tester) async {
    await check(
      tester,
      'ai',
      (locale, theme) => ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(FakeAiSettingsNotifier.new),
        ],
        child: wrap(const AiPage(), locale: locale, theme: theme),
      ),
    );
  });

  testWidgets('settings fit every locale and width', (tester) async {
    await check(
      tester,
      'settings',
      (locale, theme) =>
          wrap(const SettingsPage(), locale: locale, theme: theme),
    );
  });

  testWidgets('ai settings page fits every locale and width', (tester) async {
    await check(
      tester,
      'ai_settings',
      (locale, theme) => ProviderScope(
        overrides: [
          aiSettingsProvider.overrideWith(FakeAiSettingsNotifier.new),
        ],
        child: wrap(const AiSettingsPage(), locale: locale, theme: theme),
      ),
    );
  });

  testWidgets('mcp settings fit every locale and width', (tester) async {
    await check(
      tester,
      'mcp',
      (locale, theme) =>
          wrap(const McpSettingsPage(), locale: locale, theme: theme),
    );
  });
}

/// 课表编辑器用的是测试里的假课表。
final planEditorProviderOverride = planEditorProvider.overrideWith(
  FakePlanNotifier.new,
);
