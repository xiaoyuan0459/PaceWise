import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/overview/overview_page.dart'
    show WorkoutRow;
import 'package:pacebridge/features/workout/workouts_page.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

import 'widget_test.dart' show wrap;

List<rust.WorkoutSummaryDto> fakeFilterWorkouts() {
  final now = DateTime.now();
  final previousMonth = DateTime(now.year, now.month - 1, 15, 8);
  return [
    rust.WorkoutSummaryDto(
      workoutId: 'run-current',
      workoutType: 'run',
      startTimeMs: DateTime(now.year, now.month, 10, 8).millisecondsSinceEpoch,
      durationSeconds: 2700,
      distanceMeters: 8400,
      avgPaceSecPerKm: 321,
    ),
    rust.WorkoutSummaryDto(
      workoutId: 'strength-current',
      workoutType: 'strength',
      startTimeMs: DateTime(now.year, now.month, 9, 19).millisecondsSinceEpoch,
      durationSeconds: 1800,
    ),
    rust.WorkoutSummaryDto(
      workoutId: 'run-previous',
      workoutType: 'run',
      startTimeMs: previousMonth.millisecondsSinceEpoch,
      durationSeconds: 3600,
      distanceMeters: 12000,
      avgPaceSecPerKm: 300,
    ),
  ];
}

Widget buildPage(
  List<rust.WorkoutSummaryDto> workouts, {
  bool authorized = false,
  WorkoutPageLoader? loader,
  Future<SyncOutcome> Function()? syncRunner,
}) {
  return ProviderScope(
    overrides: [
      authStatusProvider.overrideWith(
        (ref) async => authorized
            ? const rust.AuthStatusDto(
                authorized: true,
                userId: 'u1',
                nickname: 'Test Runner',
                expiresAt: null,
                needsReauth: false,
              )
            : null,
      ),
      workoutMonthsProvider.overrideWith(
        (ref) async => [
          for (final month in {
            '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}',
            '${DateTime.now().year}-${(DateTime.now().month - 1).toString().padLeft(2, '0')}',
          })
            rust.WorkoutMonthSummaryDto(
              month: month,
              workouts: workouts.where((workout) {
                final date = DateTime.fromMillisecondsSinceEpoch(
                  workout.startTimeMs,
                );
                return '${date.year}-${date.month.toString().padLeft(2, '0')}' ==
                    month;
              }).length,
              distanceMeters: workouts
                  .where((workout) {
                    final date = DateTime.fromMillisecondsSinceEpoch(
                      workout.startTimeMs,
                    );
                    return '${date.year}-${date.month.toString().padLeft(2, '0')}' ==
                        month;
                  })
                  .fold<double>(
                    0,
                    (sum, workout) => sum + (workout.distanceMeters ?? 0),
                  ),
            ),
        ],
      ),
    ],
    child: wrap(
      WorkoutsPage(
        pageLoader:
            loader ??
            (limit, offset) => workouts.skip(offset).take(limit).toList(),
        syncRunner: syncRunner,
      ),
    ),
  );
}

Future<void> _openSearch(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Search workouts'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('workout search filters the loaded list', (tester) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));

    await _openSearch(tester);
    await tester.enterText(find.byType(TextField), 'strength');
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsOneWidget);
    expect(find.text('Strength'), findsOneWidget);
    expect(find.text('Run'), findsNothing);
  });

  testWidgets('workout type filter keeps only the selected type', (
    tester,
  ) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All sports'));
    await tester.pumpAndSettle();
    final strength = find.widgetWithText(MenuItemButton, 'Strength');
    await tester.ensureVisible(strength);
    await tester.tap(strength);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsOneWidget);
    expect(find.text('Strength'), findsNWidgets(2));
  });

  testWidgets('month filtering opens the selected group if it was collapsed', (
    tester,
  ) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    final material = MaterialLocalizations.of(
      tester.element(find.byType(WorkoutsPage)),
    );
    final now = DateTime.now();
    final label = material.formatMonthYear(DateTime(now.year, now.month - 1));
    await tester.scrollUntilVisible(
      find.text(label),
      160,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(find.text('12.0'), findsNothing);
    await tester.tap(find.text('All months'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, label));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsOneWidget);
    expect(find.text('12.0'), findsOneWidget);
  });

  testWidgets('clear filters restores all workouts and clears search text', (
    tester,
  ) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All sports'));
    await tester.pumpAndSettle();
    final strength = find.widgetWithText(MenuItemButton, 'Strength');
    await tester.ensureVisible(strength);
    await tester.tap(strength);
    await tester.pumpAndSettle();
    final month = DateTime.now();
    final material = MaterialLocalizations.of(
      tester.element(find.byType(WorkoutsPage)),
    );
    await tester.tap(find.text('All months'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        MenuItemButton,
        material.formatMonthYear(DateTime(month.year, month.month - 1)),
      ),
    );
    await tester.pumpAndSettle();
    await _openSearch(tester);
    await tester.enterText(find.byType(TextField), 'not a workout');
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNothing);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNothing);
    final clear = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Clear all filters',
    );
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));
    expect(find.text('All sports'), findsOneWidget);
    expect(find.text('All months'), findsOneWidget);
    expect(clear, findsNothing);
    await _openSearch(tester);
    expect(find.text('not a workout'), findsNothing);
  });

  testWidgets('month group collapses and expands', (tester) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));
    await tester.tap(find.byIcon(Icons.expand_more).first);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsOneWidget);
    await tester.tap(find.byIcon(Icons.expand_more).first);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));
  });

  testWidgets('empty workout list offers account connection', (tester) async {
    await tester.pumpWidget(buildPage([]));
    await tester.pumpAndSettle();
    expect(find.text('No workouts yet'), findsOneWidget);
    expect(find.text('Connect Zepp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('connected empty workout list syncs and reloads', (tester) async {
    final workouts = <rust.WorkoutSummaryDto>[];
    await tester.pumpWidget(
      buildPage(
        workouts,
        authorized: true,
        syncRunner: () async {
          workouts.addAll(fakeFilterWorkouts());
          return const SyncOutcome(success: true, days: 7, records: 3);
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sync now'), findsOneWidget);
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed workout page shows a retry action', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      buildPage(
        fakeFilterWorkouts(),
        loader: (limit, offset) {
          calls++;
          return calls == 1
              ? null
              : fakeFilterWorkouts().skip(offset).take(limit).toList();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load workouts. Try again'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutRow), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout filters show an explicit empty state', (tester) async {
    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();
    await _openSearch(tester);
    await tester.enterText(find.byType(TextField), 'no matching workout');
    await tester.pumpAndSettle();
    expect(find.text('No workouts match the current filters'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout search expands across a 320 pixel toolbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildPage(fakeFilterWorkouts()));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    final sport = find.widgetWithText(TextButton, 'All sports');
    final month = find.widgetWithText(TextButton, 'All months');
    final searchButton = find.byTooltip('Search workouts');
    final left = tester.getTopLeft(sport).dx;
    expect(tester.getCenter(sport).dy, closeTo(tester.getCenter(month).dy, 1));
    expect(
      tester.getCenter(month).dy,
      closeTo(tester.getCenter(searchButton).dy, 1),
    );
    expect(tester.getTopRight(sport).dx, lessThan(tester.getTopLeft(month).dx));
    expect(
      tester.getTopRight(month).dx,
      lessThan(tester.getTopLeft(searchButton).dx),
    );

    await _openSearch(tester);
    final input = find.byType(TextField);
    expect(tester.getTopLeft(input).dx, closeTo(left, 1));
    expect(tester.getTopRight(input).dx, closeTo(320 - left, 1));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    expect(sport, findsNothing);
    expect(month, findsNothing);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(input, findsNothing);
    expect(sport, findsOneWidget);
    expect(month, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a search can load later pages after the first page has no match',
    (tester) async {
      final run = fakeFilterWorkouts().first;
      final workouts = [
        for (var index = 0; index < 20; index++)
          rust.WorkoutSummaryDto(
            workoutId: 'run-$index',
            workoutType: 'run',
            startTimeMs: run.startTimeMs + index * 1000,
            durationSeconds: run.durationSeconds,
          ),
        fakeFilterWorkouts()[1],
      ];
      await tester.pumpWidget(buildPage(workouts));
      await tester.pumpAndSettle();

      await _openSearch(tester);
      await tester.enterText(find.byType(TextField), 'strength');
      await tester.pumpAndSettle();
      expect(find.text('No matches in the loaded workouts'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutRow), findsOneWidget);
      expect(find.text('Strength'), findsOneWidget);
    },
  );
}
