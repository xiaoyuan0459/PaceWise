import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/mark.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 二级页面归属哪个主导航项；决定了侧栏高亮谁。
String? parentOf(String location) {
  if (location == '/races' || location.startsWith('/plan/')) return '/plan';
  if (location == '/statistics' || location.startsWith('/workouts')) {
    return '/overview';
  }
  return null;
}

/// 应用外壳。宽屏是四项侧栏，窄屏是四项底栏；二级页面在窄屏上不带底栏，
/// 靠标题栏的返回键回去。设置从左上角抽屉进入。
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _retryingSync = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeBackground());
    });
  }

  Future<void> _initializeBackground() async {
    await _syncOnStartup();
    if (!mounted) return;
    await runAutomaticAiAnalyses(ref);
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
    final destinations =
        <({String path, IconData icon, IconData selectedIcon, String label})>[
          (
            path: '/overview',
            icon: Icons.directions_run_outlined,
            selectedIcon: Icons.directions_run,
            label: l10n.navRunner,
          ),
          (
            path: '/ai',
            icon: Icons.forum_outlined,
            selectedIcon: Icons.forum,
            label: l10n.navAi,
          ),
          (
            path: '/compare',
            icon: Icons.analytics_outlined,
            selectedIcon: Icons.analytics,
            label: l10n.navAnalysis,
          ),
          (
            path: '/plan',
            icon: Icons.event_note_outlined,
            selectedIcon: Icons.event_note,
            label: l10n.navTraining,
          ),
        ];
    final syncError = ref.watch(syncStateProvider).asData?.value.lastError;
    final official = ref.watch(authStatusProvider).asData?.value;
    final advanced = ref.watch(advancedStatusProvider).asData?.value;
    final connected =
        (official?.authorized ?? false) || (advanced?.configured ?? false);
    final needsConnection =
        location == '/overview' ||
        location == '/compare' ||
        location == '/statistics' ||
        location == '/workouts' ||
        location.startsWith('/workouts/');
    final parent = parentOf(location);
    var index = 0;
    for (var i = 0; i < destinations.length; i++) {
      final path = destinations[i].path;
      if (location == path || parent == path) {
        index = i;
        break;
      }
    }
    final primary = destinations.any((item) => item.path == location);
    final body = AppShellScope(
      openDrawer: _openDrawer,
      child: SafeArea(
        child: Column(
          children: [
            if (syncError != null && syncError.trim().isNotEmpty)
              _SyncFailureBanner(
                message: syncError,
                retrying: _retryingSync,
                onRetry: _retrySync,
              )
            else if (needsConnection && !connected)
              _ConnectionBanner(
                onConnect: () => _openSettingsPage('/settings'),
              ),
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): _goBack,
                  const SingleActivator(
                    LogicalKeyboardKey.arrowLeft,
                    alt: true,
                  ): _goBack,
                },
                child: Focus(autofocus: true, child: widget.child),
              ),
            ),
          ],
        ),
      ),
    );
    final drawer = _AppDrawer(onSelect: _openSettingsPage);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppBreakpoints.sidebar) {
          return _guardBack(
            Scaffold(
              key: _scaffoldKey,
              drawer: drawer,
              body: Row(
                children: [
                  _Sidebar(
                    title: l10n.appTitle,
                    destinations: destinations,
                    index: index,
                    connected: connected,
                    connectedLabel: l10n.accountConnected,
                    disconnectedLabel: l10n.settingsNotConnected,
                    extended: constraints.maxWidth >= 1100,
                    onSelect: (value) =>
                        _selectDestination(destinations[value].path),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          );
        }
        if (!primary) {
          return _guardBack(
            Scaffold(key: _scaffoldKey, drawer: drawer, body: body),
          );
        }
        final tones = AppTones.of(context);
        return _guardBack(
          Scaffold(
            key: _scaffoldKey,
            drawer: drawer,
            body: body,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: tones.hairline)),
              ),
              child: NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (value) =>
                    _selectDestination(destinations[value].path),
                destinations: [
                  for (final destination in destinations)
                    NavigationDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.selectedIcon),
                      label: destination.label,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 外壳自己处理返回键。没有这一层时，内层导航器只有一页会把返回交给
  /// 系统，抽屉的历史记录被清掉之后应用直接退出。
  ///
  /// 只有最上面一页是外壳自己时才会走到这里；推在外壳上面的二级页面
  /// 各自处理返回。
  Widget _guardBack(Widget scaffold) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (_handleBack()) return;
      SystemNavigator.pop();
    },
    child: scaffold,
  );

  /// 返回键的顺序：先收抽屉，再退一级页面，再回到跨栏目跳转前的来处。
  /// 返回 true 表示已经处理；false 表示已经到顶。
  bool _handleBack() {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
      return true;
    }
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
      return true;
    }
    final origin = HubReturn.pop();
    if (origin != null) {
      context.go(origin);
      return true;
    }
    return false;
  }

  /// 底部导航和侧栏：换栏目。之前的来处不再有意义。
  void _selectDestination(String path) {
    HubReturn.clear();
    context.go(path);
  }

  Future<void> _retrySync() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _retryingSync = true);
    try {
      final outcome = await performSync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      if (outcome.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.syncDone} · ${outcome.records}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _retryingSync = false);
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _openSettingsPage(String path) {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isDrawerOpen) scaffold.closeDrawer();
    if (!mounted) return;
    context.push(path);
  }

  void _goBack() {
    _handleBack();
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner({required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Material(
      color: Color.alphaBlend(tones.accent.withValues(alpha: .06), tones.page),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Row(
          children: [
            Icon(Icons.link_outlined, size: 18, color: tones.accentInk),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsNotConnected,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tones.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.connectionBannerBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tones.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onConnect, child: Text(l10n.connectZepp)),
          ],
        ),
      ),
    );
  }
}

class _SyncFailureBanner extends StatelessWidget {
  const _SyncFailureBanner({
    required this.message,
    required this.retrying,
    required this.onRetry,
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
class _AppDrawer extends ConsumerWidget {
  const _AppDrawer({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final auth = ref.watch(authStatusProvider).asData?.value;
    final advanced = ref.watch(advancedStatusProvider).asData?.value;
    final power = ref.watch(headlinePowerProvider).asData?.value.value;
    final connected =
        (auth?.authorized ?? false) || (advanced?.configured ?? false);
    final nickname = auth?.nickname?.trim();
    final userId = auth?.userId?.trim();
    final name = nickname != null && nickname.isNotEmpty
        ? nickname
        : userId != null && userId.isNotEmpty
        ? userId
        : l10n.settingsAccount;
    final entries =
        <({IconData icon, String title, String? subtitle, String path})>[
          (
            icon: Icons.account_circle_outlined,
            title: l10n.settingsAccount,
            subtitle: connected
                ? l10n.accountConnected
                : l10n.settingsNotConnected,
            path: '/settings',
          ),
          (
            icon: Icons.folder_outlined,
            title: l10n.settingsData,
            subtitle: l10n.settingsPrivacy,
            path: '/settings/data',
          ),
          (
            icon: Icons.info_outline,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  const AppMark(size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.appTitle, style: theme.textTheme.titleMedium),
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
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatDecimal(power),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: tones.accentInk,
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
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final entry in entries)
                    ListTile(
                      leading: Icon(entry.icon, size: 20),
                      title: Text(entry.title),
                      subtitle: entry.subtitle == null
                          ? null
                          : Text(
                              entry.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      onTap: () => onSelect(entry.path),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  StatusDot(connected ? tones.positive : tones.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      connected
                          ? l10n.accountConnected
                          : l10n.settingsNotConnected,
                      style: theme.textTheme.labelMedium,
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

/// 桌面侧栏：标记和名字在上，四个导航行，连接状态在底。
///
/// 导航行 36 高、间隔 2，图标和文字各占一列。选中行是抬高一层的表面加一圈
/// 细描边，图标换实心。窗口不够宽时收成只有图标的 72 宽。
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.title,
    required this.destinations,
    required this.index,
    required this.connected,
    required this.connectedLabel,
    required this.disconnectedLabel,
    required this.extended,
    required this.onSelect,
  });

  final String title;
  final List<
    ({String path, IconData icon, IconData selectedIcon, String label})
  >
  destinations;
  final int index;
  final bool connected;
  final String connectedLabel;
  final String disconnectedLabel;
  final bool extended;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Container(
      width: extended ? 248 : 72,
      decoration: BoxDecoration(
        color: tones.sidebar,
        border: Border(right: BorderSide(color: tones.hairline)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 0),
              child: SizedBox(
                height: 36,
                child: Row(
                  children: [
                    if (!extended) const Spacer(),
                    const AppMark(size: 20),
                    if (extended) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ] else
                      const Spacer(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < destinations.length; i++) ...[
                    if (i > 0) const SizedBox(height: 2),
                    _NavRow(
                      label: destinations[i].label,
                      icon: destinations[i].icon,
                      selectedIcon: destinations[i].selectedIcon,
                      selected: i == index,
                      extended: extended,
                      onTap: () => onSelect(i),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  StatusDot(connected ? tones.positive : tones.textMuted),
                  const SizedBox(width: 8),
                  if (extended)
                    Expanded(
                      child: Text(
                        connected ? connectedLabel : disconnectedLabel,
                        style: theme.textTheme.labelMedium,
                      ),
                    )
                  else
                    const Spacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavRow extends StatefulWidget {
  const _NavRow({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  State<_NavRow> createState() => _NavRowState();
}

class _NavRowState extends State<_NavRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final surface = widget.selected
        ? tones.card
        : _hovered
        ? tones.textPrimary.withValues(alpha: .05)
        : Colors.transparent;
    final content = Row(
      children: [
        SizedBox(
          width: 20,
          child: Icon(
            widget.selected ? widget.selectedIcon : widget.icon,
            size: 18,
            color: widget.selected ? tones.accentInk : tones.textSecondary,
          ),
        ),
        if (widget.extended) ...[
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: widget.selected
                    ? tones.textPrimary
                    : tones.textSecondary,
                fontWeight: widget.selected ? FontWeight.w500 : null,
              ),
            ),
          ),
        ],
      ],
    );
    final row = widget.extended
        ? content
        : Center(child: SizedBox(width: 20, child: content));
    final hovered = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: AppMotion.base,
        curve: AppMotion.curve,
        height: 36,
        padding: EdgeInsets.symmetric(horizontal: widget.extended ? 10 : 0),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(8),
          border: widget.selected
              ? Border.all(color: tones.hairline)
              : Border.all(color: Colors.transparent),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: widget.onTap,
            splashColor: tones.textPrimary.withValues(alpha: .04),
            highlightColor: tones.textPrimary.withValues(alpha: .04),
            child: row,
          ),
        ),
      ),
    );
    return widget.extended
        ? hovered
        : Tooltip(message: widget.label, child: hovered);
  }
}
