import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/widgets/equal_row.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';

/// 卡片：表面色、一圈细描边、16 圆角，没有阴影。
///
/// 卡片自带一层 [Material]，里面的列表行和水波都画在它上面。
/// [header] 贴着上沿，[footer] 贴着下沿；两者的左右内边距和 [padding] 一致。
class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.header,
    this.footer,
    this.padding,
    this.color,
    this.side,
    this.onTap,
    super.key,
  });

  final Widget child;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  /// 描边色，默认是细线；要提醒注意的卡片可以换成语义色。
  final Color? side;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final horizontal = AppSpace.pageOf(context);
    final inset = padding ?? EdgeInsets.all(AppSpace.cardOf(context));
    return _Surface(
      color: color ?? tones.card,
      side: side ?? tones.hairline,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 12),
              child: header,
            ),
          if (header != null) const Divider(height: 1),
          Padding(padding: inset, child: child),
          if (footer != null) ...[
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 12),
              child: footer,
            ),
          ],
        ],
      ),
    );
  }
}

/// 卡片的表面：一层带描边的 Material。可点按时水波画在这层上，按下去轻轻缩一下。
class _Surface extends StatefulWidget {
  const _Surface({
    required this.color,
    required this.side,
    required this.child,
    this.onTap,
  });

  final Color color;
  final Color side;
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_Surface> createState() => _SurfaceState();
}

class _SurfaceState extends State<_Surface> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return AnimatedScale(
      scale: _down && AppMotion.enabled(context) ? AppMotion.pressScale : 1,
      duration: AppMotion.fast,
      curve: AppMotion.curve,
      child: Material(
        color: widget.color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.panelRadius,
          side: BorderSide(color: widget.side),
        ),
        child: widget.onTap == null
            ? widget.child
            : InkWell(
                onTap: widget.onTap,
                onHighlightChanged: (down) => setState(() => _down = down),
                splashColor: tones.textPrimary.withValues(alpha: .04),
                highlightColor: tones.textPrimary.withValues(alpha: .04),
                child: widget.child,
              ),
      ),
    );
  }
}

/// 卡片标题：一行标题，下面一行说明，右边放操作或图例。
class PanelHeader extends StatelessWidget {
  const PanelHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    this.info,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// 点开看指标定义的问号。
  final ({String title, String body})? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    // 标题最多占五分之三，右边的文字最多占五分之二，放不下就各自换行；
    // 剩下的空间落在两者之间，所以短文字仍然靠右。
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null)
          Flexible(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: trailing,
              ),
            ),
          ),
        if (info != null) ...[
          const SizedBox(width: 4),
          MetricInfoButton(title: info!.title, body: info!.body),
        ],
      ],
    );
  }
}

/// 一个数字：标签、数值、单位，下面一行变化。
///
/// 只有全页最重要的那个数字用 [emphasis] 上强调色，其余都是文字色。
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    this.unit,
    this.delta,
    this.emphasis = false,
    this.figureStyle,
    super.key,
  });

  final String label;
  final String value;
  final String? unit;
  final Widget? delta;
  final bool emphasis;

  /// 需要更大或更小的数字时覆盖。
  final TextStyle? figureStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final muted = value == '--';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium,
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (figureStyle ?? theme.textTheme.headlineSmall)?.copyWith(
                  color: muted
                      ? tones.textMuted
                      : emphasis
                      ? tones.accentInk
                      : tones.textPrimary,
                ),
              ),
            ),
            if (unit != null && !muted) ...[
              // 「/km」紧跟数字，「km」前面留一点空。
              SizedBox(width: unit!.startsWith('/') ? 1 : 4),
              Text(unit!, style: theme.textTheme.labelMedium),
            ],
          ],
        ),
        if (delta != null) ...[const SizedBox(height: 4), delta!],
      ],
    );
  }
}

/// 一行里排几个等宽的统计，窄屏自动换成两列。
class StatRow extends StatelessWidget {
  const StatRow({required this.children, this.perRow = 3, super.key});

  final List<Widget> children;
  final int perRow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 120 * perRow
            ? math.min(perRow, children.length)
            : math.min(2, children.length);
        return Wrap(
          runSpacing: 16,
          children: [
            for (final child in children)
              SizedBox(width: constraints.maxWidth / columns, child: child),
          ],
        );
      },
    );
  }
}

/// 状态点：连接状态、同步状态这类「活着」的信号。
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {this.size = 6, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// 图例：一个圆点加名字；虚线的图例画成一小段线。
class LegendDot extends StatelessWidget {
  const LegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
    super.key,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: dashed ? 14 : 8,
          height: dashed ? 2 : 8,
          decoration: BoxDecoration(
            color: color,
            shape: dashed ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: dashed ? BorderRadius.circular(1) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: tones.textSecondary),
        ),
      ],
    );
  }
}

/// 空状态：一句话说清还缺什么，再给一个动作。不用大图标撑场面。
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.body,
    this.action,
    super.key,
  });

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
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
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// 让主页标题栏能打开外层 Scaffold 的抽屉，而不必每个页面持有 ScaffoldState。
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    required this.openDrawer,
    required super.child,
    super.key,
  });

  final VoidCallback openDrawer;

  static AppShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellScope>();

  @override
  bool updateShouldNotify(AppShellScope oldWidget) => false;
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
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar;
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
    final content = maxWidth == null
        ? body
        : Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth!),
              child: body,
            ),
          );
    return Scaffold(
      backgroundColor: tones.page,
      body: Column(
        children: [
          Container(
            height: wide ? 64 : 56,
            padding: EdgeInsets.symmetric(horizontal: AppSpace.pageOf(context)),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tones.hairline)),
            ),
            child: Row(
              children: [
                if (canPop) ...[
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: goBack,
                    icon: const Icon(Icons.arrow_back, size: 20),
                  ),
                  const SizedBox(width: 4),
                ] else if (shell != null) ...[
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .openAppDrawerTooltip,
                    onPressed: shell.openDrawer,
                    icon: const Icon(Icons.menu, size: 20),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: wide
                        ? theme.textTheme.headlineSmall
                        : theme.textTheme.titleLarge,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textMuted,
                      ),
                    ),
                  ),
                ...actions,
              ],
            ),
          ),
          ?headerBottom,
          Expanded(child: content),
          ?bottom,
        ],
      ),
    );
  }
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
      duration: AppMotion.fast,
      curve: AppMotion.curve,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onTap,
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
    final start =
        (AppMotion.stagger * widget.index).inMilliseconds /
        math.max(_controller.duration!.inMilliseconds, 1);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: AppMotion.curve),
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) => Opacity(
        opacity: curved.value,
        child: Transform.translate(
          offset: Offset(0, AppMotion.rise * (1 - curved.value)),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 「较上期」的变化；没有可比数据时是一条短横。
class DeltaOrDash extends StatelessWidget {
  const DeltaOrDash({required this.delta, super.key});

  final DeltaInfo? delta;

  @override
  Widget build(BuildContext context) {
    final info = delta;
    if (info == null) {
      return Text(
        '—',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppTones.of(context).textMuted),
      );
    }
    return DeltaText(label: info.label, tone: info.tone);
  }
}

/// 一行入口：图标、标题、说明、箭头。几行叠在一起时用细线隔开。
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: tones.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tones.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 16, color: tones.textMuted),
          ],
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

/// 页面正文的滚动区，带统一的页边距。
class PageBody extends StatelessWidget {
  const PageBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final inset = AppSpace.pageOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        inset,
        AppSpace.sectionOf(context),
        inset,
        32,
      ),
      children: children,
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

/// 一行里用细线隔开的几行。
class RowList extends StatelessWidget {
  const RowList({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) const Divider(height: 1),
          children[index],
        ],
      ],
    );
  }
}

/// 标签在上、数值在下的网格。宽度决定列数：3、4 或 6。
class StatGrid extends StatelessWidget {
  const StatGrid({required this.items, super.key});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 640 ? 6 : (width >= 400 ? 4 : 3);
        return Wrap(
          runSpacing: 16,
          children: [
            for (final (label, value) in items)
              SizedBox(
                width: width / columns,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: value == '--' ? tones.textMuted : null,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
