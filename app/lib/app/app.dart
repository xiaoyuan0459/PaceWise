import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/appearance.dart';
import 'package:pacebridge/app/router.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

class PaceBridgeApp extends ConsumerWidget {
  const PaceBridgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider).value ?? defaultAppearance;
    return DynamicColorBuilder(
      builder: (light, dark) {
        final darkTheme = appearance.systemAccent
            ? buildDarkTheme(systemAccent: dark)
            : _darkTheme;
        return SystemAccentScope(
          available: light != null && dark != null,
          darkTheme: darkTheme,
          child: MaterialApp.router(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: appearance.systemAccent
                ? buildLightTheme(systemAccent: light)
                : _lightTheme,
            darkTheme: darkTheme,
            themeMode: appearance.mode,
            routerConfig: appRouter,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
      },
    );
  }
}

final _lightTheme = buildLightTheme();
final _darkTheme = buildDarkTheme();
