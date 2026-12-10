import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

void main() {
  testWidgets('AnimatedIndexedStack keeps state and sets offstage tabs', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => setState(() => index = index == 0 ? 1 : 0),
                  child: const Text('Switch'),
                ),
                Expanded(
                  child: AnimatedIndexedStack(
                    index: index,
                    children: const [
                      _ScrollBox(label: 'Tab A'),
                      _ScrollBox(label: 'Tab B'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tab A · 0'), findsOneWidget);
    expect(find.text('Tab B · 0'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -180));
    await tester.pumpAndSettle();
    final before = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .pixels;
    expect(before, greaterThan(0));

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(find.text('Tab B · 0'), findsOneWidget);
    expect(find.text('Tab A · 0'), findsNothing);

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    final after = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .pixels;
    expect(after, closeTo(before, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AnimatedSyncIcon settles cleanly when syncing stops or motion disabled',
    (tester) async {
      var syncing = true;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            theme: buildLightTheme(),
            home: Scaffold(
              body: Column(
                children: [
                  AnimatedSyncIcon(syncing: syncing),
                  TextButton(
                    onPressed: () => setState(() => syncing = false),
                    child: const Text('Stop'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.sync_rounded), findsOneWidget);

      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.sync_rounded), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: const Scaffold(
                body: Center(child: AnimatedSyncIcon(syncing: true)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PowerArcGauge and ScoreRing settle under normal and reduced motion',
    (tester) async {
      for (final disableAnimations in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(),
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: disableAnimations),
                child: const Scaffold(
                  body: Column(
                    children: [
                      PowerArcGauge(value: 45.2, badge: '进阶'),
                      ScoreRing(score: 86, caption: '质量'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('45.2'), findsOneWidget);
        expect(find.text('86'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}

class _ScrollBox extends StatelessWidget {
  const _ScrollBox({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 30,
      itemBuilder: (context, i) =>
          SizedBox(height: 48, child: Text('$label · $i')),
    );
  }
}
