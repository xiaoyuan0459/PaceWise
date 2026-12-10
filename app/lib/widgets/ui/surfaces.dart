import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/widgets/metric_widgets.dart';

/// 卡片层级：内容、次级内容与强调。
enum PanelTone { surface, soft, accent }

/// 用表面明度和描边建立层级。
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
    this.tone = PanelTone.surface,
    this.onTap,
    super.key,
  });

  final Widget child;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final PanelTone tone;

  /// 描边色，默认由 [tone] 决定；需要提醒注意时可以覆盖。
  final Color? side;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final horizontal = AppSpace.cardOf(context);
    final inset =
        padding ??
        EdgeInsets.fromLTRB(
          horizontal,
          header == null ? horizontal : 8,
          horizontal,
          horizontal,
        );
    final edgeToEdge = padding == EdgeInsets.zero;
    final background = switch (tone) {
      PanelTone.surface => tones.card,
      PanelTone.soft => tones.raised,
      PanelTone.accent => Color.alphaBlend(
        tones.accent.withValues(alpha: tones.isDark ? .14 : .08),
        tones.card,
      ),
    };
    final border = tone == PanelTone.accent
        ? tones.accent.withValues(alpha: .32)
        : tones.hairline;
    return _Surface(
      color: color ?? background,
      side: side ?? border,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                16,
                horizontal,
                edgeToEdge ? 12 : 8,
              ),
              child: header,
            ),
          if (header != null && edgeToEdge) const Divider(height: 1),
          Padding(padding: inset, child: child),
          if (footer != null) ...[
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: 12,
              ),
              child: footer,
            ),
          ],
        ],
      ),
    );
  }
}

/// 卡片边框与点击反馈共用 Material 表面。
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
      duration: AppMotion.resolve(context, AppMotion.fast),
      curve: AppMotion.curve,
      child: Material(
        color: widget.color,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.panelRadius,
          side: BorderSide(color: widget.side),
        ),
        clipBehavior: Clip.antiAlias,
        child: widget.onTap == null
            ? widget.child
            : InkWell(
                borderRadius: AppRadius.panelRadius,
                onTap: widget.onTap,
                onHighlightChanged: (down) => setState(() => _down = down),
                splashColor: tones.textPrimary.withValues(alpha: .04),
                highlightColor: tones.textPrimary.withValues(alpha: .04),
                focusColor: Theme.of(context).focusColor,
                child: widget.child,
              ),
      ),
    );
  }
}

/// 软色底圆角图标徽章，FlClash 风格卡片与列表统一视觉锚点。
class ToneIconBadge extends StatelessWidget {
  const ToneIconBadge({
    required this.icon,
    this.color,
    this.size = 34,
    this.iconSize = 18,
    this.radius = 10,
    super.key,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final effective = color ?? tones.accentInk;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          effective.withValues(alpha: tones.isDark ? .20 : .13),
          tones.card,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize, color: effective),
    );
  }
}

/// 软底状态胶囊：用于训练状态、跑力等级、来源标签和摘要计数。
class TonePill extends StatelessWidget {
  const TonePill({
    required this.label,
    this.color,
    this.icon,
    this.compact = false,
    super.key,
  });

  final String label;
  final Color? color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final effective = color ?? tones.accentInk;
    final bg = Color.alphaBlend(
      effective.withValues(alpha: tones.isDark ? .20 : .12),
      tones.card,
    );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: effective.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: effective),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  (compact
                          ? Theme.of(context).textTheme.labelSmall
                          : Theme.of(context).textTheme.labelMedium)
                      ?.copyWith(color: effective, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片内的着色指标块，Bento 宫格和双栏对比共用。
class BentoTile extends StatelessWidget {
  const BentoTile({
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.color,
    this.delta,
    this.subtitle,
    this.emphasis = false,
    this.figureStyle,
    super.key,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? color;
  final Widget? delta;
  final String? subtitle;
  final bool emphasis;
  final TextStyle? figureStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final muted = value == '--';
    final effective = color ?? tones.accentInk;
    final bg = emphasis
        ? Color.alphaBlend(
            effective.withValues(alpha: tones.isDark ? .14 : .06),
            tones.card,
          )
        : tones.raised;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.controlRadius,
        border: Border.all(
          color: emphasis ? effective.withValues(alpha: .16) : tones.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: effective),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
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
                    style: (figureStyle ?? theme.textTheme.titleLarge)
                        ?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: muted
                              ? tones.textMuted
                              : emphasis
                              ? effective
                              : tones.textPrimary,
                        ),
                  ),
                ),
              ),
              if (unit != null && !muted) ...[
                SizedBox(width: unit!.startsWith('/') ? 1 : 4),
                Text(
                  unit!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textMuted,
                  ),
                ),
              ],
            ],
          ),
          if (delta != null) ...[const SizedBox(height: 4), delta!],
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tones.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 配速 / 心率区间彩色序号块（蓝 → 绿 → 青 → 琥珀 → 橙 → 红）。
class ZoneBadge extends StatelessWidget {
  const ZoneBadge({
    required this.label,
    required this.color,
    this.size = 24,
    super.key,
  });

  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final luminance = color.computeLuminance();
    final textColor = (luminance + .05) / .05 >= 1.05 / (luminance + .05)
        ? Colors.black
        : Colors.white;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

/// 卡片标题：可选左侧软底图标徽章，一行标题、下面一行说明，右边放操作或状态胶囊。
class PanelHeader extends StatelessWidget {
  const PanelHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    this.info,
    this.icon,
    this.iconColor,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;
  final Color? iconColor;

  /// 点开看指标定义的问号。
  final ({String title, String body})? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final heading = Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: iconColor ?? tones.textSecondary),
          const SizedBox(width: AppSpace.unit),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (subtitle != null)
                Text(subtitle!, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        if (info != null)
          MetricInfoButton(title: info!.title, body: info!.body),
      ],
    );
    final action = trailing;
    if (action == null) return heading;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(14) > 19) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppSpace.unit),
              action,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: AppSpace.unit),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .42),
              child: action,
            ),
          ],
        );
      },
    );
  }
}
