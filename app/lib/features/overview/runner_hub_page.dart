import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/power_level.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/hub_page.dart';

/// 跑者 Hub：运动记录、我的状态、运动统计。
class RunnerHubPage extends ConsumerStatefulWidget {
  const RunnerHubPage({super.key});

  @override
  ConsumerState<RunnerHubPage> createState() => _RunnerHubPageState();
}

class _RunnerHubPageState extends ConsumerState<RunnerHubPage> {
  bool _syncing = false;

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.syncNotAuthorized),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _syncing = true);
    try {
      final outcome = await performSync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      unawaited(runAutomaticAiAnalyses(ref));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome.success
                ? '${l10n.syncDone} · ${outcome.records}'
                : '${l10n.syncFailed}: ${outcome.message ?? ''}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HubPage(
      title: l10n.navRunner,
      labels: [l10n.runnerRecords, l10n.runnerStatus, l10n.runnerStatistics],
      belowTabs: const _RunnerSummaryPanel(),
      actions: [
        IconButton(
          tooltip: l10n.syncNow,
          onPressed: _syncing ? null : _sync,
          icon: _syncing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync, size: 20),
        ),
        const SizedBox(width: 4),
      ],
      children: const [
        WorkoutsPage(embedded: true),
        OverviewPage(embedded: true),
        StatisticsPage(embedded: true),
      ],
    );
  }
}

class _RunnerSummaryPanel extends ConsumerWidget {
  const _RunnerSummaryPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final auth = ref.watch(authStatusProvider).asData?.value;
    final power = ref.watch(headlinePowerProvider).asData?.value.value;
    final nickname = auth?.nickname?.trim();
    final userId = auth?.userId?.trim();
    final name = nickname != null && nickname.isNotEmpty
        ? nickname
        : userId != null && userId.isNotEmpty
        ? userId
        : l10n.settingsAccount;
    return Container(
      key: const ValueKey('runner-summary'),
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.pageOf(context),
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: tones.page,
        border: Border(bottom: BorderSide(color: tones.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.navRunner,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tones.textMuted,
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
                style: theme.textTheme.titleLarge?.copyWith(
                  color: power == null ? tones.textMuted : tones.accentInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: tones.raised,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tones.hairline),
            ),
            child: Text(
              powerLevelLabel(l10n, power),
              style: theme.textTheme.labelMedium?.copyWith(
                color: tones.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
