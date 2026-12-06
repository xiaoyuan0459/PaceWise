import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/features/compare/compare_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/hub_page.dart';

/// 分析 Hub：体能、跑力、技术。
class AnalysisHubPage extends ConsumerWidget {
  const AnalysisHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return HubPage(
      title: l10n.navAnalysis,
      labels: [
        l10n.analysisFitness,
        l10n.analysisPower,
        l10n.analysisTechnical,
      ],
      children: const [
        ComparePage(section: AnalysisSection.fitness, embedded: true),
        ComparePage(section: AnalysisSection.power, embedded: true),
        ComparePage(section: AnalysisSection.technical, embedded: true),
      ],
    );
  }
}
