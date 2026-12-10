import 'package:flutter/widget_previews.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/ui.dart';

@Preview(group: 'PaceWise', name: 'Phone · Dark', size: Size(390, 720))
Widget trainingPhonePreview() =>
    const _TrainingPreview(locale: Locale('zh'), mode: ThemeMode.dark);

@Preview(group: 'PaceWise', name: 'Desktop · Light', size: Size(1080, 720))
Widget trainingDesktopPreview() =>
    const _TrainingPreview(locale: Locale('en'), mode: ThemeMode.light);

class _TrainingPreview extends StatelessWidget {
  const _TrainingPreview({required this.locale, required this.mode});

  final Locale locale;
  final ThemeMode mode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: mode,
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final points = [
          for (final (day, distance) in [
            7.4,
            10.2,
            5.8,
            12.6,
            8.2,
            14.6,
            11.8,
          ].indexed)
            ChartPoint(date: DateTime(2026, 1, day + 1), value: distance),
        ];
        return PageScaffold(
          title: l10n.navRunner,
          body: PageBody(
            children: [
              TrainingSurface(
                builder: (context) => StatRow(
                  perRow: 2,
                  children: [
                    StatTile(
                      label: l10n.statisticsDistance,
                      value: '70.6',
                      unit: 'km',
                    ),
                    StatTile(
                      label: l10n.averagePace,
                      value: '5:28',
                      unit: '/km',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.section),
              Panel(
                header: PanelHeader(
                  title: l10n.runnerStatistics,
                  icon: LucideIcons.chartColumn,
                ),
                child: TrendBarChart(
                  points: points,
                  valueFormatter: (value) => '${value.toStringAsFixed(1)} km',
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
