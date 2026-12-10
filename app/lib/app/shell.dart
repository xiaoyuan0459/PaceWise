import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/shell_nav.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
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
    final destinations = <ShellDestination>[
      (path: '/overview', icon: LucideIcons.footprints, label: l10n.navRunner),
      (path: '/ai', icon: LucideIcons.messagesSquare, label: l10n.navAi),
      (
        path: '/compare',
        icon: LucideIcons.chartNoAxesCombined,
        label: l10n.navAnalysis,
      ),
      (path: '/plan', icon: LucideIcons.calendarDays, label: l10n.navTraining),
    ];
    final syncError = ref.watch(syncStateProvider).asData?.value.lastError;
    final official = ref.watch(authStatusProvider);
    final advanced = ref.watch(advancedStatusProvider);
    final connected =
        (official.asData?.value?.authorized ?? false) ||
        (advanced.asData?.value?.configured ?? false);
    final parent = parentOf(location);
    final index = destinations.indexWhere(
      (item) => item.path == location || item.path == parent,
    );
    final primary = destinations.any((item) => item.path == location);
    final body = SafeArea(
      child: Column(
        children: [
          if (syncError != null && syncError.trim().isNotEmpty)
            SyncFailureBanner(
              message: syncError,
              retrying: _retryingSync,
              onRetry: _retrySync,
            ),
          Expanded(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): _goBack,
                const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
                    _goBack,
              },
              child: Focus(autofocus: true, child: widget.child),
            ),
          ),
        ],
      ),
    );
    void select(int index) => _selectDestination(destinations[index].path);

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasSidebar =
            constraints.maxWidth >= AppBreakpoints.sidebar &&
            constraints.maxHeight >= 360;
        return _guardBack(
          Scaffold(
            key: _scaffoldKey,
            drawer: AppDrawer(onSelect: _openSettingsPage),
            body: Row(
              children: [
                if (hasSidebar)
                  AppSidebar(
                    title: l10n.appTitle,
                    destinations: destinations,
                    index: index,
                    connected: connected,
                    connectedLabel: l10n.accountConnected,
                    disconnectedLabel: l10n.settingsNotConnected,
                    extended:
                        constraints.maxWidth >= AppBreakpoints.expandedSidebar,
                    settingsLabel: l10n.navSettings,
                    onOpenSettings: _openDrawer,
                    onSelect: select,
                  ),
                Expanded(
                  key: const ValueKey('shell-content'),
                  child: AppShellScope(
                    openDrawer: _openDrawer,
                    primary: primary,
                    hasSidebar: hasSidebar,
                    child: body,
                  ),
                ),
              ],
            ),
            bottomNavigationBar: !hasSidebar && primary
                ? AppBottomNavigation(
                    destinations: destinations,
                    index: index,
                    onSelect: select,
                  )
                : null,
          ),
        );
      },
    );
  }

  /// 外壳自己处理返回键。没有这一层时，内层导航器只有一页会把返回交给
  /// 系统，抽屉的历史记录被清掉之后应用直接退出。
  Widget _guardBack(Widget scaffold) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (_handleBack()) return;
      SystemNavigator.pop();
    },
    child: scaffold,
  );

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

  void _selectDestination(String path) {
    if (path != widget.location) {
      unawaited(HapticFeedback.selectionClick());
    }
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
