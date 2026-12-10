import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show wrap;

void main() {
  test('race plan round-trips finish time and derives finish pace', () {
    final race = RacePlan(
      id: 'r1',
      name: 'City Half',
      date: DateTime(2026, 11, 1),
      distanceKm: 21.1,
      targetPaceSeconds: 330,
      resultSeconds: 6330,
    );
    final restored = RacePlan.fromJson(
      jsonDecode(jsonEncode(race.toJson())) as Map<String, dynamic>,
    );
    expect(restored.resultSeconds, 6330);
    expect(restored.resultLabel, '1:45:30');
    expect(restored.resultPaceSeconds, 300);
  });

  testWidgets('race summary shows counts, best results and recent trend', (
    tester,
  ) async {
    final today = dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'race_plans_v1': jsonEncode([
        {
          'id': 'h1',
          'name': 'Half One',
          'date': formatIsoDate(today.subtract(const Duration(days: 30))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 330,
          'resultSeconds': 6400,
        },
        {
          'id': 'h2',
          'name': 'Half Two',
          'date': formatIsoDate(today.subtract(const Duration(days: 60))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 330,
          'resultSeconds': 6270,
        },
        {
          'id': 'f1',
          'name': 'Full One',
          'date': formatIsoDate(today.subtract(const Duration(days: 90))),
          'distanceKm': 42.195,
          'targetPaceSeconds': 300,
          'resultSeconds': 12720,
        },
        {
          'id': 'f2',
          'name': 'Full Two',
          'date': formatIsoDate(today.subtract(const Duration(days: 120))),
          'distanceKm': 42.195,
          'targetPaceSeconds': 300,
          'resultSeconds': 12480,
        },
      ]),
    });
    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Race summary'), findsOneWidget);
    expect(find.text('Half marathon'), findsOneWidget);
    expect(find.text('Marathon'), findsOneWidget);
    expect(find.text('1:44:30'), findsOneWidget);
    expect(find.text('3:28:00'), findsOneWidget);
    expect(find.text('Recent five results'), findsOneWidget);
    expect(find.byType(TrendLineChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('race summary keeps missing finish times explicit', (
    tester,
  ) async {
    final today = dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'race_plans_v1': jsonEncode([
        {
          'id': 'h1',
          'name': 'Half One',
          'date': formatIsoDate(today.subtract(const Duration(days: 30))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 330,
        },
      ]),
    });
    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();
    expect(find.text('No finish time recorded yet'), findsNWidgets(2));
    expect(find.text('Record finish times to see a trend'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a finished race exposes finish time input', (
    tester,
  ) async {
    final today = dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'privacy_notice_seen_v1': true,
      'race_plans_v1': jsonEncode([
        {
          'id': 'h1',
          'name': 'Half One',
          'date': formatIsoDate(today.subtract(const Duration(days: 30))),
          'distanceKm': 21.1,
          'targetPaceSeconds': 330,
          'resultSeconds': 6400,
        },
      ]),
    });
    await tester.pumpWidget(wrap(const RacesPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Edit'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Edit').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Finish time'), findsOneWidget);
    expect(find.text('1:46:40'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
