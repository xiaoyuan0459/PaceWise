import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

enum DeltaTone { positive, negative, neutral }

/// 「较上期」的变化：变好是绿，变差是红，持平是灰。
///
/// 支持胶囊模式用于主卡焦点读数，列表里用简洁着色文字加微箭头。
class DeltaText extends StatelessWidget {
  const DeltaText({
    required this.label,
    required this.tone,
    this.badge = false,
    super.key,
  });

  final String label;
  final DeltaTone tone;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final color = switch (tone) {
      DeltaTone.positive => tones.positive,
      DeltaTone.negative => tones.negative,
      DeltaTone.neutral => tones.textMuted,
    };
    final icon = switch (tone) {
      DeltaTone.positive => Icons.trending_up_rounded,
      DeltaTone.negative => Icons.trending_down_rounded,
      DeltaTone.neutral => null,
    };
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    if (!badge) return row;
    final bg = switch (tone) {
      DeltaTone.positive => tones.positiveSoft,
      DeltaTone.negative => tones.negativeSoft,
      DeltaTone.neutral => tones.raised,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: row,
    );
  }
}

/// 指标标题旁的问号：点开显示定义和计算口径。
class MetricInfoButton extends StatelessWidget {
  const MetricInfoButton({required this.title, required this.body, super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: const Icon(Icons.help_outline, size: 16),
      tooltip: l10n.metricInfoAction,
      constraints: const BoxConstraints.tightFor(
        width: AppSpace.touchTarget,
        height: AppSpace.touchTarget,
      ),
      padding: EdgeInsets.zero,
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 图表位置的空状态，高度和真实图表一致，切换周期时页面不跳。
class ChartEmpty extends StatelessWidget {
  const ChartEmpty({this.height = 168, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: tones.raised.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: tones.hairline),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: height < 96
              ? Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 16,
                      color: tones.textMuted,
                    ),
                    Text(
                      l10n.metricNoData,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tones.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: tones.sunken,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.bar_chart_rounded,
                        size: 18,
                        color: tones.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.metricNoData,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tones.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
