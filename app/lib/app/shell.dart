import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncOnStartup());
  }

  /// 启动后静默补一次增量；失败不打扰用户，下次手动同步会把空档补回来。
  Future<void> _syncOnStartup() async {
    final outcome = await autoSyncOnStartup();
    if (outcome == null || !mounted) return;
    ref.invalidate(syncStateProvider);
    ref.invalidate(authStatusProvider);
    invalidateAnalytics(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final location = widget.location;
    final child = widget.child;
    final destinations =
        <({String path, IconData icon, IconData selectedIcon, String label})>[
          (
            path: '/overview',
            icon: Icons.insights_outlined,
            selectedIcon: Icons.insights,
            label: l10n.navOverview,
          ),
          (
            path: '/compare',
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart,
            label: l10n.navCompare,
          ),
          (
            path: '/plan',
            icon: Icons.event_note_outlined,
            selectedIcon: Icons.event_note,
            label: l10n.navPlan,
          ),
          (
            path: '/ai',
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome,
            label: l10n.navAi,
          ),
          (
            path: '/settings',
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings,
            label: l10n.navSettings,
          ),
        ];
    final selected = destinations.indexWhere(
      (destination) => location.startsWith(destination.path),
    );
    final index = selected < 0 ? 0 : selected;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final extended = constraints.maxWidth >= 1200;
        final body = SafeArea(
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): _goBack,
              const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
                  _goBack,
            },
            child: Focus(autofocus: true, child: child),
          ),
        );
        if (wide) {
          final official = ref.watch(authStatusProvider).asData?.value;
          final advanced = ref.watch(advancedStatusProvider).asData?.value;
          final connected =
              (official?.authorized ?? false) || (advanced?.configured ?? false);
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  extended: extended,
                  minExtendedWidth: 220,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  onDestinationSelected: (value) =>
                      context.go(destinations[value].path),
                  leading: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 20),
                    child: extended
                        ? Row(
                            children: [
                              Icon(
                                Icons.insights,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.appTitle,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          )
                        : Icon(
                            Icons.insights,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                  ),
                  trailing: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: extended
                        ? Text(
                            connected
                                ? l10n.accountConnected
                                : l10n.settingsNotConnected,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: connected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                ),
                          )
                        : Icon(
                            connected ? Icons.cloud_done : Icons.cloud_off,
                            color: connected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                  ),
                  destinations: [
                    for (final destination in destinations)
                      NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (value) =>
                context.go(destinations[value].path),
            destinations: [
              for (final destination in destinations)
                NavigationDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: destination.label,
                ),
            ],
          ),
        );
      },
    );
  }

  void _goBack() {
    final router = GoRouter.of(context);
    if (router.canPop()) router.pop();
  }
}
