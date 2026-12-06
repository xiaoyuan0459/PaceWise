import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/features/plan/plan_page.dart';
import 'package:pacebridge/features/plan/training_log_page.dart';
import 'package:pacebridge/features/races/races_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/hub_page.dart';

/// 训练 Hub：赛事、日志、课表。
class TrainingHubPage extends ConsumerWidget {
  const TrainingHubPage({this.initialIndex = 0, this.logDate, super.key});

  final int initialIndex;
  final DateTime? logDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return HubPage(
      title: l10n.navTraining,
      initialIndex: initialIndex,
      labels: [l10n.trainingRaces, l10n.trainingLog, l10n.trainingPlan],
      children: [
        const RacesPage(embedded: true),
        TrainingLogPage(initialDate: logDate),
        const PlanPage(embedded: true),
      ],
    );
  }
}
