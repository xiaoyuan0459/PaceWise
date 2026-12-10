import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/app.dart';
import 'package:pacebridge/app/router.dart';
import 'package:pacebridge/features/settings/appearance_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('manual appearance survives reopening at large text sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    final platform = tester.binding.platformDispatcher;
    platform.localeTestValue = const Locale('en');
    platform.platformBrightnessTestValue = Brightness.light;
    platform.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(platform.clearLocaleTestValue);
    addTearDown(platform.clearPlatformBrightnessTestValue);
    addTearDown(platform.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});

    Future<void> openAppearance() async {
      appRouter.go('/settings/appearance');
      await tester.pumpWidget(const ProviderScope(child: PaceBridgeApp()));
      await tester.pumpAndSettle();
    }

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(AppearancePage))).brightness;

    await openAppearance();
    expect(brightness(), Brightness.light);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await openAppearance();
    expect(brightness(), Brightness.dark);
    await tester.tap(find.text('Follow system'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(tester.takeException(), isNull);
  });
}
