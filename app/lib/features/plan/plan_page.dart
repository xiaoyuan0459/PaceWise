import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

/// 课表：按周排训练，点某天进编辑，最后确认后整批推到 Zepp。
class PlanPage extends ConsumerStatefulWidget {
  const PlanPage({super.key});

  @override
  ConsumerState<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends ConsumerState<PlanPage> {
  bool _publishing = false;

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        (await ref.read(authStatusProvider.future))?.authorized ?? false;
    if (!authorized) {
      if (mounted) _toast(l10n.planPublishNeedsAuth);
      return;
    }
    if (ref.read(planEditorProvider).value == null) return;
    setState(() => _publishing = true);
    try {
      final notifier = ref.read(planEditorProvider.notifier);
      final preview = await notifier.preview();
      if (!preview.check.publishable) {
        if (mounted) await _showIssues(preview.check);
        return;
      }
      if (!mounted) return;
      final confirmed = await _showPreview(preview);
      if (confirmed != true || !mounted) return;

      final draft = await notifier.saveDraft();
      if (draft.draftId == null) {
        if (mounted) await _showIssues(draft.check);
        return;
      }
      var result = await notifier.publish(draft.draftId!, confirmClear: false);
      if (result.needsClearConfirmation) {
        if (!mounted) return;
        final clear = await _confirmClear();
        if (clear != true) return;
        result = await notifier.publish(draft.draftId!, confirmClear: true);
      }
      if (!mounted) return;
      await _showResult(result);
      await notifier.refresh();
    } catch (error) {
      if (mounted) _toast('${l10n.planPublishFailed} · $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<bool?> _showPreview(PlanPreviewDraft preview) {
    final l10n = AppLocalizations.of(context);
    final changed = preview.changed.toList();
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.planPublishConfirmTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.planPublishConfirmBody),
                const SizedBox(height: 12),
                if (changed.isEmpty)
                  Text(l10n.planPreviewEmpty)
                else
                  for (final day in changed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${_changeLabel(l10n, day.change)} '
                        '${formatShortDate(DateTime.parse(day.date))} · '
                        '${_changeNames(day)}',
                      ),
                    ),
                if (preview.check.warnings.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.planPreviewWarnings,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.planCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.planPublishNow),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmClear() {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: Text(l10n.planClearConfirmTitle),
        content: Text(l10n.planClearConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.planCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.planClearConfirm),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCloud() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.cloud_off_outlined),
        title: Text(l10n.planClearCloudTitle),
        content: Text(l10n.planClearCloudBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.planCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.planClearCloudConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _publishing = true);
    try {
      final notifier = ref.read(planEditorProvider.notifier);
      final result = await notifier.clearCloud(confirm: true);
      if (!mounted) return;
      if (result.outcome == 'send' && result.allDelivered) {
        _toast(l10n.planClearCloudDone);
      } else if (result.outcome != 'send') {
        _toast(l10n.planClearCloudPartial);
      } else {
        await _showResult(result);
      }
      await notifier.refresh();
    } catch (error) {
      if (mounted) _toast('${l10n.planPublishFailed} · $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _showIssues(PlanCheckDraft check) {
    final l10n = AppLocalizations.of(context);
    final document = ref.read(planEditorProvider).value?.document;
    final dates = (document?.workouts.values.toList() ?? [])
      ..sort((a, b) => a.date.compareTo(b.date));
    String? dateOf(PlanIssueDraft issue) {
      final index = issue.workout;
      if (index == null || index < 0 || index >= dates.length) return null;
      return dates[index].date;
    }

    final issues = [...check.blocking, ...check.warnings];
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.planIssuesTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final issue in issues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      [
                        if (dateOf(issue) != null)
                          formatShortDate(DateTime.parse(dateOf(issue)!)),
                        planIssueText(l10n, issue),
                      ].join(' · '),
                      style: TextStyle(
                        color: issue.blocks
                            ? Theme.of(dialogContext).colorScheme.error
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.planClose),
          ),
        ],
      ),
    );
  }

  Future<void> _showResult(PlanPublishResultDraft result) async {
    final l10n = AppLocalizations.of(context);
    if (result.outcome == 'invalid' && result.check != null) {
      await _showIssues(result.check!);
      return;
    }
    if (result.outcome == 'not_needed' || result.outcome == 'nothing_to_undo') {
      _toast(l10n.planNoChanges);
      return;
    }
    if (result.outcome != 'send') {
      _toast(l10n.planNoChanges);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          result.allDelivered ? Icons.cloud_done_outlined : Icons.cloud_off,
        ),
        title: Text(l10n.planPublished),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.allDelivered
                  ? l10n.planPublishedBody
                  : l10n.planPublishedPartial,
            ),
            if (result.records.length > 1) ...[
              const SizedBox(height: 10),
              for (final record in result.records)
                Text(
                  '${formatShortDate(DateTime.parse(record.windowStart))} · '
                  '${_recordStateLabel(l10n, record.state)}',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.planClose),
          ),
        ],
      ),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(planEditorProvider);
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: Text(l10n.navPlan),
          actions: [
            IconButton(
              tooltip: l10n.planRefresh,
              onPressed: async.isLoading
                  ? null
                  : () => ref.read(planEditorProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: l10n.planPublish,
              onPressed: _publishing ? null : _publish,
              icon: _publishing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
            ),
            PopupMenuButton<String>(
              enabled: !_publishing,
              onSelected: (value) {
                if (value == 'clear') _clearCloud();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'clear',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cloud_off_outlined),
                    title: Text(l10n.planClearCloud),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        ...switch (async) {
          AsyncLoading() => [
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          AsyncError(:final error) => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: _ErrorView(
                message: '${l10n.planLoadFailed}\n$error',
                retryLabel: l10n.planRetry,
                onRetry: () => ref.read(planEditorProvider.notifier).refresh(),
              ),
            ),
          ],
          AsyncData(:final value) => [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate(_content(context, value)),
              ),
            ),
          ],
        },
      ],
    );
  }

  List<Widget> _content(BuildContext context, PlanEditorState state) {
    final l10n = AppLocalizations.of(context);
    final document = state.document;
    final check = state.check;
    final overview = state.overview;
    final start = DateTime.parse(document.from);
    final weeks = (planHorizonDays / 7).ceil();
    final ordered = document.workouts.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final allTimed = ordered.every((workout) => workout.timedOnly);
    final blocking = check?.blocking.length ?? 0;

    List<PlanIssueDraft> issuesOn(String date) {
      if (check == null) return const [];
      return [
        for (final issue in check.issues)
          if (issue.workout != null &&
              issue.workout! >= 0 &&
              issue.workout! < ordered.length &&
              ordered[issue.workout!].date == date)
            issue,
      ];
    }

    return [
      _SummaryCard(
        document: document,
        duration: allTimed ? formatDuration(document.totalSeconds) : '--',
      ),
      if (overview?.uncertain == true) ...[
        const SizedBox(height: 12),
        _NoticeCard(icon: Icons.help_outline, text: l10n.planUncertain),
      ],
      if (blocking > 0) ...[
        const SizedBox(height: 12),
        _IssueBanner(count: blocking, onReview: () => _showIssues(check!)),
      ],
      if (document.workouts.isEmpty) ...[
        const SizedBox(height: 12),
        _NoticeCard(
          icon: Icons.calendar_today_outlined,
          text: l10n.planEmptyBody,
        ),
      ],
      const SizedBox(height: 8),
      for (var week = 0; week < weeks; week++) ...[
        _WeekHeader(
          start: start.add(Duration(days: week * 7)),
          status: overview?.weekStarting(
            formatIsoDate(start.add(Duration(days: week * 7))),
          ),
          uncertain: overview?.uncertain == true,
        ),
        for (var day = 0; day < 7; day++)
          _DayTile(
            date: start.add(Duration(days: week * 7 + day)),
            workout: document.workoutOn(
              formatIsoDate(start.add(Duration(days: week * 7 + day))),
            ),
            issues: issuesOn(
              formatIsoDate(start.add(Duration(days: week * 7 + day))),
            ),
            onTap: () => context.push(
              '/plan/day/${formatIsoDate(start.add(Duration(days: week * 7 + day)))}',
            ),
          ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _publishing ? null : _publish,
          icon: const Icon(Icons.cloud_upload_outlined),
          label: Text(l10n.planPublish),
        ),
      ),
    ];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.document, required this.duration});

  final PlanDraftDocument document;
  final String duration;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppPalette.tint(
                AppPalette.pace(context),
                alpha: .16,
              ),
              child: Icon(
                Icons.event_note_outlined,
                color: AppPalette.pace(context),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.planSummary(document.workoutCount, duration),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatShortDate(DateTime.parse(document.from))} – '
                    '${formatShortDate(DateTime.parse(document.to))}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _sportColor(BuildContext context, PlanSport sport) => switch (sport) {
  PlanSport.running => AppPalette.power(context),
  PlanSport.cycling => AppPalette.distance(context),
  PlanSport.poolSwim || PlanSport.openWaterSwim => AppPalette.pace(context),
};

class _SportPill extends StatelessWidget {
  const _SportPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({
    required this.start,
    required this.status,
    required this.uncertain,
  });

  final DateTime start;
  final PlanWeekStatusDraft? status;
  final bool uncertain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final end = start.add(const Duration(days: 6));
    final state = status?.state ?? 'not_sent';
    final label = uncertain
        ? l10n.planWeekUncertain
        : switch (state) {
            'in_sync' => l10n.planWeekInSync,
            'uncertain' => l10n.planWeekUncertain,
            _ => l10n.planWeekNotSent,
          };
    final color = uncertain || state == 'uncertain'
        ? scheme.tertiary
        : state == 'in_sync'
        ? scheme.primary
        : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${formatShortDate(start)} – ${formatShortDate(end)}',
              style: theme.textTheme.titleSmall,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.date,
    required this.workout,
    required this.issues,
    required this.onTap,
  });

  final DateTime date;
  final PlanWorkoutDraft? workout;
  final List<PlanIssueDraft> issues;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final blocking = issues.any((issue) => issue.blocks);
    final workout = this.workout;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 46,
                  child: Column(
                    children: [
                      Text(
                        planWeekdayShort(l10n, date),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${date.day}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: workout == null
                      ? Text(
                          l10n.planRest,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      : Builder(
                          builder: (context) {
                            final accent = _sportColor(context, workout.sport);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        workout.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    _SportPill(
                                      label: _sportLabel(l10n, workout.sport),
                                      color: accent,
                                    ),
                                    if (workout.timedOnly)
                                      Text(
                                        formatDuration(workout.totalSeconds),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                ),
                if (issues.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      Icons.error_outline,
                      size: 18,
                      color: blocking ? scheme.error : scheme.tertiary,
                    ),
                  ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IssueBanner extends StatelessWidget {
  const _IssueBanner({required this.count, required this.onReview});

  final int count;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 20, color: scheme.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.planIssuesBanner(count),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
            TextButton(onPressed: onReview, child: Text(l10n.planIssuesReview)),
          ],
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}

String _sportLabel(AppLocalizations l10n, PlanSport sport) => switch (sport) {
  PlanSport.running => l10n.planSportRunning,
  PlanSport.cycling => l10n.planSportCycling,
  PlanSport.poolSwim => l10n.planSportPoolSwim,
  PlanSport.openWaterSwim => l10n.planSportOpenWater,
};

String _changeLabel(AppLocalizations l10n, String change) => switch (change) {
  'added' => l10n.planChangeAdded,
  'removed' => l10n.planChangeRemoved,
  _ => l10n.planChangeReplaced,
};

String _changeNames(PlanDayPreviewDraft day) {
  if (day.change == 'added') return day.after.join('、');
  if (day.change == 'removed') return day.before.join('、');
  return '${day.before.join('、')} → ${day.after.join('、')}';
}

String _recordStateLabel(AppLocalizations l10n, String state) =>
    switch (state) {
      'sent' => l10n.planStateSent,
      'rejected' => l10n.planStateRejected,
      _ => l10n.planStateUnknown,
    };
