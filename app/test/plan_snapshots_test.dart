import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/plan_snapshots.dart';
import 'package:pacebridge/features/plan/plan_snapshot_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show FakePlanNotifier, fakePlanDocument, wrap;

Widget sheetLauncher() => Builder(
  builder: (context) => TextButton(
    onPressed: () => showPlanSnapshotsSheet(context),
    child: const Text('Open saved plans'),
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  test('saved plans persist and delete locally', () async {
    final snapshot = await PlanSnapshotStore.save(
      name: 'Saved plan',
      document: fakePlanDocument(),
    );
    final loaded = await PlanSnapshotStore.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, snapshot.id);
    expect(loaded.single.document.workoutCount, snapshot.document.workoutCount);

    await PlanSnapshotStore.delete(snapshot.id);
    expect(await PlanSnapshotStore.load(), isEmpty);
  });

  testWidgets('saved plans sheet loads a snapshot into the editor', (
    tester,
  ) async {
    await PlanSnapshotStore.save(
      name: 'Saved plan',
      document: fakePlanDocument(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
        child: wrap(sheetLauncher()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open saved plans'));
    await tester.pumpAndSettle();

    expect(find.text('Saved plan'), findsOneWidget);
    await tester.tap(find.text('Load'));
    await tester.pumpAndSettle();
    expect(find.text('Saved plan loaded'), findsOneWidget);
    expect(find.text('Saved plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved plans sheet deletes a snapshot after confirmation', (
    tester,
  ) async {
    final snapshot = await PlanSnapshotStore.save(
      name: 'Saved plan',
      document: fakePlanDocument(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [planEditorProvider.overrideWith(FakePlanNotifier.new)],
        child: wrap(sheetLauncher()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open saved plans'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete saved plan?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No saved plans'), findsOneWidget);
    expect(await PlanSnapshotStore.load(), isEmpty);
    expect(snapshot.id, isNotEmpty);
    expect(tester.takeException(), isNull);
  });
}
