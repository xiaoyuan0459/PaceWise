import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/deltas.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';
import 'package:pacebridge/widgets/ui/scaffold_and_motion.dart';
import 'package:pacebridge/widgets/ui/surfaces.dart';

/// 一个数字：标签、数值、单位，下面一行变化。
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    this.unit,
    this.delta,
    this.emphasis = false,
    this.figureStyle,
    this.accentColor,
    super.key,
  });

  final String label;
  final String value;
  final String? unit;
  final Widget? delta;
  final bool emphasis;
  final Color? accentColor;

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
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  maxLines: 1,
                  style: (figureStyle ?? theme.textTheme.headlineSmall)
                      ?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: muted
                            ? tones.textMuted
                            : emphasis
                            ? (accentColor ?? tones.accentInk)
                            : (accentColor ?? tones.textPrimary),
                      ),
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
          runSpacing: 20,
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

/// 平滑填充进度条：初见时顺滑填满，系统关闭动效时直达终值。
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    required this.color,
    this.minHeight = 7,
    this.trackColor,
    super.key,
  });

  final double value;
  final Color color;
  final double minHeight;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final clamped = value.clamp(0.0, 1.0).toDouble();
    final bg = trackColor ?? tones.sunken;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: clamped),
        duration: AppMotion.resolve(context, AppMotion.chart),
        curve: AppMotion.curve,
        builder: (context, animatedValue, _) => LinearProgressIndicator(
          value: animatedValue,
          minHeight: minHeight,
          backgroundColor: bg,
          color: color,
        ),
      ),
    );
  }
}

/// 「较上期」的变化；没有可比数据时是一条短横。
class DeltaOrDash extends StatelessWidget {
  const DeltaOrDash({required this.delta, this.badge = false, super.key});

  final DeltaInfo? delta;
  final bool badge;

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
    return DeltaText(label: info.label, tone: info.tone, badge: badge);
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
            ToneIconBadge(
              icon: icon,
              color: tones.accentInk,
              size: 32,
              iconSize: 17,
              radius: 9,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
          runSpacing: 20,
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
                        fontFeatures: const [FontFeature.tabularFigures()],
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

/// 训练平衡可视化条 + 教练解读横幅：避免用户只面对体能/疲劳/状态三个冷冰冰的数字。
class LoadCoachBanner extends StatelessWidget {
  const LoadCoachBanner({
    required this.message,
    required this.color,
    this.fitness,
    this.fatigue,
    super.key,
  });

  final String message;
  final Color color;
  final double? fitness;
  final double? fatigue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final fit = fitness;
    final fat = fatigue;
    final ratio = (fit != null && fat != null && fit + fat > 0)
        ? (fit / (fit + fat)).clamp(0.15, 0.85)
        : 0.5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: tones.isDark ? .16 : .09),
          tones.raised,
        ),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: color.withValues(alpha: .24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StatusDot(color, size: 7),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (fit != null && fat != null) ...[
            const SizedBox(height: 8),
            AnimatedProgressBar(value: ratio, color: color, minHeight: 5),
          ],
        ],
      ),
    );
  }
}
