import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/overview/overview_page.dart';
import 'package:pacebridge/features/statistics/statistics_page.dart';
import 'package:pacebridge/features/workout/workouts_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/hub_page.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 跑者 Hub：运动记录、我的状态、运动统计。
class RunnerHubPage extends ConsumerStatefulWidget {
  const RunnerHubPage({super.key});

  @override
  ConsumerState<RunnerHubPage> createState() => _RunnerHubPageState();
}

class _RunnerHubPageState extends ConsumerState<RunnerHubPage> {
  bool _syncing = false;
  bool _connectionNoticeExpired = false;
  Timer? _connectionNoticeTimer;

  @override
  void dispose() {
    _connectionNoticeTimer?.cancel();
    super.dispose();
  }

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
    final official = ref.watch(authStatusProvider);
    final advanced = ref.watch(advancedStatusProvider);
    final sync = ref.watch(syncStateProvider);
    final showConnectionNotice =
        !_connectionNoticeExpired &&
        official.hasValue &&
        advanced.hasValue &&
        sync.hasValue &&
        official.value?.authorized != true &&
        advanced.value?.configured != true &&
        (sync.value?.lastError?.trim().isEmpty ?? true);
    if (showConnectionNotice) {
      _connectionNoticeTimer ??= Timer(const Duration(seconds: 10), () {
        setState(() => _connectionNoticeExpired = true);
      });
    }
    return HubPage(
      title: l10n.navRunner,
      labels: [l10n.runnerRecords, l10n.runnerStatus, l10n.runnerStatistics],
      belowTabs: showConnectionNotice
          ? MaterialBanner(
              content: Text(l10n.connectionBannerBody),
              backgroundColor: AppTones.of(context).page,
              actions: [
                TextButton(
                  onPressed: () => context.push('/settings'),
                  child: Text(l10n.connectZepp),
                ),
              ],
            )
          : null,
      actions: [
        IconButton(
          tooltip: l10n.syncNow,
          onPressed: _syncing ? null : _sync,
          icon: AnimatedSyncIcon(syncing: _syncing),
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
