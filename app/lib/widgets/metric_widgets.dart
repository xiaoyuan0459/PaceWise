import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

enum DeltaTone { positive, negative, neutral }

/// 「较上期」的变化：变好是绿，变差是红，持平是灰。
///
/// 只是一行小字，不做胶囊。一屏里可能同时有十几个变化，胶囊会盖过数字本身。
class DeltaText extends StatelessWidget {
  const DeltaText({required this.label, required this.tone, super.key});

  final String label;
  final DeltaTone tone;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    final color = switch (tone) {
      DeltaTone.positive => tones.positive,
      DeltaTone.negative => tones.negative,
      DeltaTone.neutral => tones.textMuted,
    };
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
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
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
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
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          l10n.metricNoData,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: tones.textMuted,
          ),
        ),
      ),
    );
  }
}
