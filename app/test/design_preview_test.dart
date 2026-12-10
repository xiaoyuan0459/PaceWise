import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/widgets/design_preview.dart';

void main() {
  testWidgets('preview chart exposes the selected sample to keyboard users', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final (size, preview, label) in [
      (const Size(390, 720), trainingPhonePreview, '图表读数'),
      (const Size(1080, 720), trainingDesktopPreview, 'Chart data'),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        KeyedSubtree(key: ValueKey(label), child: preview()),
      );
      await tester.pumpAndSettle();
      final chart = find.bySemanticsLabel(label);
      String reading() => tester.getSemantics(chart).getSemanticsData().value;
      expect(reading(), contains('11.8 km'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(reading(), contains('7.4 km'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(reading(), contains('10.2 km'));
      expect(tester.takeException(), isNull);
    }
  });
}
