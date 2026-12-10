import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai_analysis.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/overview/overview_list_panels.dart';
import 'package:pacebridge/features/overview/overview_panels.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/morning_guidance.dart';
import 'package:pacebridge/widgets/ui.dart';

export 'overview_list_panels.dart' show PersonalRecordsPanel;
export 'workout_row.dart' show WorkoutRow;

/// 概览：三个核心数字、训练状态主图、跑力趋势、个人纪录和最近的训练。
///
/// 宽屏上主图在左，赛事倒计时和跑力趋势在右；窄屏按这个顺序往下排。
class OverviewPage extends ConsumerStatefulWidget {
  const OverviewPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  ConsumerState<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends ConsumerState<OverviewPage> {
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPrivacyNoticeIfNeeded();
    });
  }

  Future<void> _showPrivacyNoticeIfNeeded() async {
    final shouldShow = await PrivacyNoticeStore.shouldShow();
    if (!mounted || !shouldShow) return;
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.privacyTitle),
        content: Text(l10n.privacyBody),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.privacyOk),
          ),
        ],
      ),
    );
    await PrivacyNoticeStore.markSeen();
  }

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      _toast(l10n.syncNotAuthorized);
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
      _toast(
        outcome.success
            ? '${l10n.syncDone} · ${outcome.records}'
            : '${l10n.syncFailed}: ${outcome.message ?? ''}',
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gap = AppSpace.sectionOf(context);
    final summary = ref.watch(metricSummaryProvider(30)).asData?.value;
    final auth = ref.watch(authStatusProvider).asData?.value;
    final powerTrend =
        ref
            .watch(metricTrendProvider((metric: 'power', days: 30)))
            .asData
            ?.value ??
        const [];
    final hasData = summary != null && summary.workouts > 0;
    final recentWorkouts =
        ref.watch(recentWorkoutsProvider(3)).asData?.value ?? const [];
    final records = widget.embedded
        ? null
        : ref.watch(personalRecordsProvider).asData?.value;
    final hasRecords =
        records?.records.any((record) => record.best != null) ?? false;
    final loadState =
        ref.watch(loadStateProvider(90)).asData?.value ?? const [];
    final racePlans =
        ref.watch(racePlansProvider).asData?.value ?? const <RacePlan>[];
    final upcomingRace = nearestUpcomingRace(racePlans);

    final sections = <Widget>[
      if (recentWorkouts.isNotEmpty) ...[
        StaggerIn(
          index: 0,
          child: OverviewRecentTrainingPanel(
            workouts: widget.embedded
                ? recentWorkouts.take(1).toList()
                : recentWorkouts,
            expanded: widget.embedded,
          ),
        ),
        SizedBox(height: gap),
      ],
      if (widget.embedded || !hasData)
        StaggerIn(index: 1, child: OverviewStatPanel(summary: summary)),
      if (hasData) ...[
        if (!widget.embedded) ...[
          SizedBox(height: gap),
          StaggerIn(index: 2, child: OverviewStatPanel(summary: summary)),
        ],
        SizedBox(height: gap),
        StaggerIn(
          index: 1,
          child: TwoColumn(
            leftFlex: 8,
            rightFlex: 5,
            left: OverviewFormPanel(points: loadState),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (upcomingRace != null) ...[
                  RaceCard(race: upcomingRace),
                  SizedBox(height: gap),
                ],
                OverviewPowerTrendPanel(points: powerTrend),
              ],
            ),
          ),
        ),
      ],
      if (hasData || auth?.authorized == true) ...[
        SizedBox(height: gap),
        const MorningGuidancePanel(),
      ],
      if (!hasData) ...[
        const SizedBox(height: 12),
        StaggerIn(
          index: 1,
          child: OverviewEmptyPanel(
            authorized: auth?.authorized ?? false,
            onConnect: () => context.push('/settings'),
            onSync: _syncing ? null : _sync,
          ),
        ),
        const SizedBox(height: 12),
        if (upcomingRace != null)
          RaceCard(race: upcomingRace)
        else
          OverviewEntryPanel(rows: [_racesRow(l10n, context)]),
      ],
      if (hasData) ...[
        if (hasRecords) ...[
          SizedBox(height: gap),
          StaggerIn(
            index: 3,
            child: PersonalRecordsPanel(records: records!.records),
          ),
        ],
        SizedBox(height: gap),
        OverviewEntryPanel(
          rows: [
            LinkRow(
              icon: Icons.bar_chart,
              title: l10n.statisticsTitle,
              subtitle: l10n.statisticsEntryNote,
              onTap: () => context.push('/statistics'),
            ),
            LinkRow(
              icon: Icons.compare_arrows,
              title: l10n.viewComparison,
              onTap: () => openHub(context, '/compare'),
            ),
            LinkRow(
              icon: Icons.forum_outlined,
              title: l10n.aiWeeklySummaryTitle,
              subtitle: l10n.aiWeeklySummaryEmptyBody,
              onTap: () => openHub(
                context,
                '/ai?prompt=${Uri.encodeQueryComponent(l10n.aiWeeklySummaryPrompt)}',
              ),
            ),
            if (upcomingRace == null) _racesRow(l10n, context),
          ],
        ),
      ],
      SizedBox(height: gap),
      const LocalOnlyNote(),
    ];

    return PageScaffold(
      title: l10n.navOverview,
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: l10n.syncNow,
          onPressed: _syncing ? null : _sync,
          icon: AnimatedSyncIcon(syncing: _syncing),
        ),
        const SizedBox(width: 4),
      ],
      body: PageBody(
        onRefresh: () async {
          if (auth?.authorized == true) {
            await _sync();
            return;
          }
          invalidateAnalytics(ref);
          ref.invalidate(racePlansProvider);
        },
        children: sections,
      ),
    );
  }

  LinkRow _racesRow(AppLocalizations l10n, BuildContext context) {
    return LinkRow(
      icon: Icons.flag_outlined,
      title: l10n.navRaces,
      subtitle: l10n.racesEntryNote,
      onTap: () => context.push('/races'),
    );
  }
}
