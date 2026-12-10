import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/equal_row.dart';
import 'package:pacebridge/widgets/ui/surfaces.dart';

/// 空状态：软色图标徽章、标题、说明与主操作，不留苍白大片空白。
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.body,
    this.action,
    this.icon = Icons.directions_run_rounded,
    this.iconColor,
    super.key,
  });

  final String title;
  final String body;
  final Widget? action;
  final IconData icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          ToneIconBadge(
            icon: icon,
            color: iconColor ?? tones.accentInk,
            size: 46,
            iconSize: 22,
            radius: 14,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// 让主页标题栏能打开外层 Scaffold 的抽屉，而不必每个页面持有 ScaffoldState。
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    required this.openDrawer,
    required this.primary,
    this.hasSidebar = false,
    required super.child,
    super.key,
  });

  final VoidCallback openDrawer;
  final bool primary;
  final bool hasSidebar;

  static AppShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellScope>();

  @override
  bool updateShouldNotify(AppShellScope oldWidget) =>
      primary != oldWidget.primary || hasSidebar != oldWidget.hasSidebar;
}

/// 页面的壳：顶上一条标题栏，下面是内容。
///
/// 能往回退的时候自动带返回键；主页没有返回栈时显示抽屉菜单按钮。
/// [embedded] 用于 Hub 子标签，只保留正文，由外层 Hub 提供标题栏和标签栏。
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
    this.headerBottom,
    this.bottom,
    this.maxWidth,
    this.embedded = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;

  /// 紧跟在标题栏下方，常用于 Hub 子标签。
  final Widget? headerBottom;
  final Widget? bottom;

  /// 内容的最大宽度；设置这类表单页不需要铺满。
  final double? maxWidth;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    if (embedded) {
      return ColoredBox(
        color: tones.page,
        child: Column(
          children: [
            ?headerBottom,
            Expanded(child: body),
          ],
        ),
      );
    }
    // 外壳的二级页面挂在内层导航器里，那一层永远只有一页；能不能返回
    // 要问路由，而不是问最近的一个 Navigator。
    final router = GoRouter.maybeOf(context);
    final canPop = router?.canPop() ?? Navigator.of(context).canPop();
    void goBack() {
      if (router != null) {
        if (router.canPop()) router.pop();
        return;
      }
      Navigator.of(context).maybePop();
    }

    final shell = AppShellScope.maybeOf(context);
    return Scaffold(
      backgroundColor: tones.page,
      body: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tones.card,
              border: headerBottom == null
                  ? Border(bottom: BorderSide(color: tones.hairline))
                  : null,
            ),
            child: _PageWidth(
              maxWidth: maxWidth ?? AppBreakpoints.maxContent,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.pageOf(context),
                  vertical: AppSpace.unit,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: shell?.hasSidebar == true ? 56 : 48,
                  ),
                  child: Row(
                    children: [
                      if (canPop && shell?.primary != true) ...[
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: goBack,
                          icon: const Icon(LucideIcons.arrowLeftDir),
                        ),
                        const SizedBox(width: 4),
                      ] else if (shell != null && !shell.hasSidebar) ...[
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .openAppDrawerTooltip,
                          onPressed: shell.openDrawer,
                          icon: const Icon(LucideIcons.menu),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: shell?.hasSidebar == true
                                    ? theme.textTheme.headlineMedium
                                    : shell?.primary == true
                                    ? theme.textTheme.headlineSmall
                                    : theme.textTheme.titleLarge,
                              ),
                            ),
                            if (subtitle != null)
                              Text(subtitle!, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      if (actions.isNotEmpty)
                        const SizedBox(width: AppSpace.unit),
                      ...actions,
                    ],
                  ),
                ),
              ),
            ),
          ),
          ?headerBottom,
          Expanded(
            child: _PageWidth(
              maxWidth: maxWidth ?? AppBreakpoints.maxContent,
              child: body,
            ),
          ),
          ?bottom,
        ],
      ),
    );
  }
}

class _PageWidth extends StatelessWidget {
  const _PageWidth({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// 按下去轻轻缩一下的可点区域。
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onTap,
    required this.borderRadius,
    super.key,
  });

  final Widget child;
  final VoidCallback onTap;
  final BorderRadius borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return AnimatedScale(
      scale: _down && AppMotion.enabled(context) ? AppMotion.pressScale : 1,
      duration: AppMotion.resolve(context, AppMotion.fast),
      curve: AppMotion.curve,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onTap,
          focusColor: Theme.of(context).focusColor,
          onHighlightChanged: (down) => setState(() => _down = down),
          splashColor: tones.textPrimary.withValues(alpha: .04),
          highlightColor: tones.textPrimary.withValues(alpha: .04),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 逐行入场：前几行依次淡入上浮，再往下的行直接出现。
class StaggerIn extends StatefulWidget {
  const StaggerIn({required this.index, required this.child, super.key});

  final int index;
  final Widget child;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration:
        AppMotion.enter +
        AppMotion.stagger * math.min(widget.index, AppMotion.maxStaggered - 1),
  )..forward();

  late Animation<double> _curved = _buildCurve();

  Animation<double> _buildCurve() {
    final total = math.max(_controller.duration!.inMilliseconds, 1);
    final start = ((AppMotion.stagger * widget.index).inMilliseconds / total)
        .clamp(0.0, 0.85);
    return _controller.drive(
      CurveTween(curve: Interval(start, 1, curve: AppMotion.curve)),
    );
  }

  @override
  void didUpdateWidget(covariant StaggerIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _curved = _buildCurve();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotion.enabled(context) && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.index >= AppMotion.maxStaggered || !AppMotion.enabled(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curved.value,
        child: Transform.translate(
          offset: Offset(0, AppMotion.rise * (1 - _curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// 宽屏左右排，窄屏上下排。
class TwoColumn extends StatelessWidget {
  const TwoColumn({
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
    super.key,
  });

  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    final gap = AppSpace.sectionOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppBreakpoints.twoColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              SizedBox(height: gap),
              right,
            ],
          );
        }
        // 两栏等高，并排的卡片底边对齐。
        return EqualHeightRow(
          gap: gap,
          flexes: [leftFlex, rightFlex],
          children: [left, right],
        );
      },
    );
  }
}

/// 页面正文的滚动区，带统一的页边距，可选下拉刷新。
class PageBody extends StatelessWidget {
  const PageBody({required this.children, this.onRefresh, super.key});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final inset = AppSpace.pageOf(context);
    final list = ListView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        inset,
        AppSpace.sectionOf(context),
        inset,
        32,
      ),
      children: children,
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(
      color: AppTones.of(context).accent,
      onRefresh: onRefresh!,
      child: list,
    );
  }
}

/// 图表在窄屏上矮一点、宽屏上高一点。
double chartHeight(
  BuildContext context, {
  required double compact,
  required double wide,
}) =>
    MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar ? wide : compact;
