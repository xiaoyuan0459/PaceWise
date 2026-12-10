import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/appearance.dart';
import 'package:pacebridge/app/mark.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

typedef ShellDestination = ({String path, IconData icon, String label});

final _sidebarTheme = buildDarkTheme();

class SyncFailureBanner extends StatelessWidget {
  const SyncFailureBanner({
    required this.message,
    required this.retrying,
    required this.onRetry,
    super.key,
  });

  final String message;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Material(
      color: Color.alphaBlend(
        tones.negative.withValues(alpha: .08),
        tones.page,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: tones.negative),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.syncFailed,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.negative,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tones.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: retrying ? null : onRetry,
              child: retrying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

/// 左侧抽屉：只放产品实际拥有的设置入口，不在抽屉内展开表单。
class AppDrawer extends ConsumerWidget {
  const AppDrawer({required this.onSelect, super.key});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final auth = ref.watch(authStatusProvider).asData?.value;
    final advanced = ref.watch(advancedStatusProvider).asData?.value;
    final power = ref.watch(headlinePowerProvider).asData?.value.value;
    final ai = ref.watch(aiSettingsProvider).asData?.value;
    final connected =
        (auth?.authorized ?? false) || (advanced?.configured ?? false);
    final nickname = auth?.nickname?.trim();
    final userId = auth?.userId?.trim();
    final name = nickname != null && nickname.isNotEmpty
        ? nickname
        : userId != null && userId.isNotEmpty
        ? userId
        : l10n.settingsNotConnected;
    final aiSubtitle = ai == null || !ai.hasKey
        ? l10n.settingsAiSubtitleUnconfigured
        : !ai.enabled
        ? l10n.settingsAiSubtitleDisabled
        : l10n.settingsAiSubtitleReady(
            ai.model.trim().isEmpty ? 'OpenAI' : ai.model.trim(),
          );
    final entries =
        <
          ({
            IconData icon,
            Color color,
            String title,
            String subtitle,
            String path,
          })
        >[
          (
            icon: LucideIcons.circleUserRound,
            color: tones.accentInk,
            title: l10n.settingsAccount,
            subtitle: connected
                ? l10n.accountConnected
                : l10n.settingsNotConnected,
            path: '/settings',
          ),
          (
            icon: LucideIcons.messagesSquare,
            color: AppPalette.load(context),
            title: l10n.aiSettingsTitle,
            subtitle: aiSubtitle,
            path: '/settings/ai',
          ),
          (
            icon: LucideIcons.folderOpen,
            color: tones.info,
            title: l10n.settingsData,
            subtitle: l10n.settingsSectionData,
            path: '/settings/data',
          ),
          (
            icon: LucideIcons.palette,
            color: tones.textSecondary,
            title: l10n.appearanceTitle,
            subtitle: l10n.appearanceTheme,
            path: '/settings/appearance',
          ),
          (
            icon: LucideIcons.info,
            color: tones.textSecondary,
            title: l10n.settingsAbout,
            subtitle: '${l10n.version} 0.1.0',
            path: '/settings/about',
          ),
        ];
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tones.raised,
                borderRadius: BorderRadius.circular(AppRadius.panel),
                border: Border.all(color: tones.hairline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tones.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tones.hairline),
                    ),
                    child: const Center(child: AppMark(size: 20)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tones.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatDecimal(power),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: tones.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.currentPower,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tones.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                l10n.navSettings,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tones.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                children: [
                  for (var index = 0; index < entries.length; index++) ...[
                    if (index > 0) const SizedBox(height: 8),
                    _DrawerMenuTile(
                      icon: entries[index].icon,
                      color: entries[index].color,
                      title: entries[index].title,
                      subtitle: entries[index].subtitle,
                      onTap: () => onSelect(entries[index].path),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  StatusDot(
                    connected ? tones.positive : tones.textMuted,
                    size: 7,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      connected
                          ? l10n.accountConnected
                          : l10n.settingsNotConnected,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: connected ? tones.positive : tones.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.localOnly,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tones.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerMenuTile extends StatelessWidget {
  const _DrawerMenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ToneIconBadge(
                  icon: icon,
                  color: color,
                  size: 34,
                  iconSize: 18,
                  radius: 10,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tones.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, size: 18, color: tones.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 手持设备的导航与桌面侧栏共用同一套目的地与图标。
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    required this.destinations,
    required this.index,
    required this.onSelect,
    super.key,
  });

  final List<ShellDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final labelHeight = MediaQuery.textScalerOf(context).scale(12);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: tones.cardShadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.all(Radius.circular(24)),
                side: BorderSide(color: tones.hairline),
              ),
              color: tones.card,
              clipBehavior: Clip.antiAlias,
              child: NavigationBar(
                height: 64 + (labelHeight - 12).clamp(0, 36),
                backgroundColor: Colors.transparent,
                animationDuration: AppMotion.resolve(context, AppMotion.fast),
                selectedIndex: index,
                onDestinationSelected: onSelect,
                destinations: [
                  for (final destination in destinations)
                    NavigationDestination(
                      icon: Icon(destination.icon),
                      label: destination.label,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    required this.title,
    required this.destinations,
    required this.index,
    required this.connected,
    required this.connectedLabel,
    required this.disconnectedLabel,
    required this.extended,
    required this.settingsLabel,
    required this.onOpenSettings,
    required this.onSelect,
    super.key,
  });

  final String title;
  final List<ShellDestination> destinations;
  final int index;
  final bool connected;
  final String connectedLabel;
  final String disconnectedLabel;
  final bool extended;
  final String settingsLabel;
  final VoidCallback onOpenSettings;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Theme(
    data: SystemAccentScope.darkThemeOf(context) ?? _sidebarTheme,
    child: Builder(builder: _navigation),
  );

  Widget _navigation(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final status = connected ? connectedLabel : disconnectedLabel;
    return Container(
      width: extended ? AppBreakpoints.sidebarWidth : AppBreakpoints.railWidth,
      decoration: BoxDecoration(
        color: tones.sidebar,
        border: BorderDirectional(end: BorderSide(color: tones.hairline)),
      ),
      child: SafeArea(
        right: false,
        child: FocusTraversalGroup(
          child: CustomScrollView(
            primary: false,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpace.unit),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.unit,
                          vertical: AppSpace.card,
                        ),
                        child: Row(
                          mainAxisAlignment: extended
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            Semantics(
                              label: extended ? null : title,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: tones.accentSoft,
                                  borderRadius: AppRadius.controlRadius,
                                ),
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Center(child: AppMark(size: 21)),
                                ),
                              ),
                            ),
                            if (extended) ...[
                              const SizedBox(width: AppSpace.unit),
                              Expanded(
                                child: Text(
                                  title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      for (var i = 0; i < destinations.length; i++) ...[
                        if (i > 0) const SizedBox(height: 4),
                        _NavRow(
                          label: destinations[i].label,
                          icon: destinations[i].icon,
                          selected: i == index,
                          extended: extended,
                          onTap: () => onSelect(i),
                        ),
                      ],
                      const Spacer(),
                      const Divider(),
                      const SizedBox(height: AppSpace.unit),
                      _NavRow(
                        label: settingsLabel,
                        icon: LucideIcons.settings2,
                        extended: extended,
                        onTap: onOpenSettings,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpace.unit),
                        child: Tooltip(
                          message: status,
                          excludeFromSemantics: true,
                          child: Semantics(
                            label: status,
                            excludeSemantics: true,
                            child: Row(
                              mainAxisAlignment: extended
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              children: [
                                StatusDot(
                                  connected ? tones.positive : tones.textMuted,
                                ),
                                if (extended) ...[
                                  const SizedBox(width: AppSpace.unit),
                                  Expanded(
                                    child: Text(
                                      status,
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.label,
    required this.icon,
    required this.extended,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final foreground = selected ? tones.accentInk : tones.textSecondary;
    final row = Semantics(
      button: true,
      selected: selected,
      label: extended ? null : label,
      child: Material(
        color: selected ? tones.accentSoft : Colors.transparent,
        borderRadius: AppRadius.controlRadius,
        child: InkWell(
          borderRadius: AppRadius.controlRadius,
          onTap: onTap,
          focusColor: theme.focusColor,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.touchTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: foreground),
                  if (extended) ...[
                    const SizedBox(width: AppSpace.unit),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: foreground,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    if (selected)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: tones.accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: const SizedBox(width: 3, height: 16),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return extended
        ? row
        : Tooltip(message: label, excludeFromSemantics: true, child: row);
  }
}
