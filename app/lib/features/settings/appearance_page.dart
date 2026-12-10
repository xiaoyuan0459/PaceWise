import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/appearance.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appearanceProvider);
    final current = settings.value ?? defaultAppearance;
    final editable = !settings.isLoading && !current.saving;
    final available = SystemAccentScope.isAvailable(context);
    final notifier = ref.read(appearanceProvider.notifier);
    final modes = [
      (ThemeMode.system, l10n.appearanceSystem, LucideIcons.monitor),
      (ThemeMode.light, l10n.appearanceLight, LucideIcons.sun),
      (ThemeMode.dark, l10n.appearanceDark, LucideIcons.moon),
    ];

    Future<void> save(Future<bool> result) async {
      if (await result || !context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.appearanceSaveFailed)));
    }

    return PageScaffold(
      title: l10n.appearanceTitle,
      maxWidth: 760,
      body: PageBody(
        children: [
          Panel(
            header: PanelHeader(title: l10n.appearanceTheme),
            padding: EdgeInsets.zero,
            child: RadioGroup<ThemeMode>(
              groupValue: current.mode,
              onChanged: (mode) {
                if (mode != null && mode != current.mode) {
                  save(notifier.setMode(mode));
                }
              },
              child: Column(
                children: [
                  for (final (mode, label, icon) in modes)
                    RadioListTile(
                      enabled: editable,
                      value: mode,
                      title: Text(label),
                      secondary: Icon(icon),
                      selected: current.mode == mode,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.section),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.unit),
            child: SwitchListTile(
              secondary: const Icon(LucideIcons.palette),
              title: Text(l10n.appearanceSystemAccent),
              subtitle: Text(
                available
                    ? l10n.appearanceSystemAccentHint
                    : l10n.appearanceSystemAccentUnavailable,
              ),
              value: available && current.systemAccent,
              onChanged: available && editable
                  ? (enabled) => save(notifier.setSystemAccent(enabled))
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
