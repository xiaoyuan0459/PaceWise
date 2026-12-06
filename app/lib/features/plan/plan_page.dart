import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/plan_snapshots.dart';
import 'package:pacebridge/features/plan/plan_snapshot_library.dart';
import 'package:pacebridge/features/plan/plan_template_library.dart';
import 'package:pacebridge/features/plan/plan_templates.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/training_quality.dart';
import 'package:pacebridge/widgets/ui.dart';

enum _TemplatePlanAction { saveAs, replace }

/// 课表：按周排训练，点某天进编辑，最后确认后整批推到 Zepp。
class PlanPage extends ConsumerStatefulWidget {
  const PlanPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  ConsumerState<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends ConsumerState<PlanPage> {
  bool _publishing = false;
  bool _showTemplates = false;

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

  Future<void> _showSavedPlans() => showPlanSnapshotsSheet(context);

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

  Future<void> _createPlan() async {
    final date = dateOnly(DateTime.now()).add(const Duration(days: 1));
    await context.push<void>('/plan/day/${formatIsoDate(date)}');
  }

  Future<void> _openTemplate(PlanTemplateKind kind) async {
    final use = await showPlanTemplateSheet(context, kind);
    if (use != true || !mounted) return;
    final l10n = AppLocalizations.of(context);
    await _useDocument(buildPlanTemplate(kind, l10n));
  }

  Future<void> _useDocument(PlanDraftDocument document) async {
    final l10n = AppLocalizations.of(context);
    final current = ref.read(planEditorProvider).asData?.value;
    final hasCurrent = current?.document.workouts.isNotEmpty ?? false;
    if (hasCurrent && current != null) {
      final action = await showDialog<_TemplatePlanAction>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.planTemplateSaveAsTitle),
          content: Text(l10n.planTemplateSaveAsBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_TemplatePlanAction.replace),
              child: Text(l10n.planTemplateReplace),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_TemplatePlanAction.saveAs),
              child: Text(l10n.planTemplateSaveAs),
            ),
          ],
        ),
      );
      if (action == null || !mounted) return;
      if (action == _TemplatePlanAction.saveAs) {
        await PlanSnapshotStore.save(
          name: l10n.planSnapshotDefaultName(formatShortDate(DateTime.now())),
          document: current.document,
        );
        ref.invalidate(planSnapshotsProvider);
      }
    }
    await ref.read(planEditorProvider.notifier).importDocument(document);
    if (!mounted) return;
    setState(() => _showTemplates = false);
    _toast(l10n.planTemplateLoaded);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final async = ref.watch(planEditorProvider);
    return PageScaffold(
      title: l10n.navPlan,
      embedded: widget.embedded,
      headerBottom: Material(
        color: tones.page,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tones.hairline)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpace.pageOf(context),
              vertical: 8,
            ),
            child: SegmentedButton<bool>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(l10n.planMyPlan)),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.planDefaultTemplates),
                ),
              ],
              selected: {_showTemplates},
              onSelectionChanged: (selection) =>
                  setState(() => _showTemplates = selection.first),
            ),
          ),
        ),
      ),
      actions: _showTemplates
          ? const []
          : [
              IconButton(
                tooltip: l10n.planRefresh,
                onPressed: async.isLoading
                    ? null
                    : () => ref.read(planEditorProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh, size: 20),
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
                    : const Icon(Icons.cloud_upload_outlined, size: 20),
              ),
              PopupMenuButton<String>(
                enabled: !_publishing,
                tooltip: l10n.planClearCloud,
                onSelected: (value) {
                  if (value == 'clear') _clearCloud();
                  if (value == 'saved') _showSavedPlans();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'saved',
                    child: Text(l10n.planSavedPlans),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text(l10n.planClearCloud),
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
      body: switch (async) {
        AsyncLoading() => const Center(child: CircularProgressIndicator()),
        AsyncError(:final error) => _ErrorView(
          message: '${l10n.planLoadFailed}\n$error',
          retryLabel: l10n.planRetry,
          onRetry: () => ref.read(planEditorProvider.notifier).refresh(),
        ),
        AsyncData(:final value) => _dataBody(context, value),
      },
    );
  }

  Widget _dataBody(BuildContext context, PlanEditorState state) {
    if (_showTemplates) {
      return PageBody(
        children: [
          PlanTemplateLibrary(
            onSelected: _openTemplate,
            onUseWarmup: _useDocument,
          ),
        ],
      );
    }
    if (state.document.workouts.isEmpty) {
      return PageBody(
        children: [
          _EmptyPlan(
            onCreate: _createPlan,
            onTemplates: () => setState(() => _showTemplates = true),
            onAi: () => openHub(context, '/ai'),
          ),
        ],
      );
    }
    return PageBody(children: _content(context, state));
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
      StaggerIn(
        index: 0,
        child: _SummaryPanel(
          document: document,
          duration: allTimed ? formatDuration(document.totalSeconds) : '--',
          onPublish: _publishing ? null : _publish,
        ),
      ),
      const SizedBox(height: AppSpace.item),
      const PlanReviewPanel(),
      if (overview?.uncertain == true) ...[
        const SizedBox(height: 12),
        _NoticeRow(icon: Icons.help_outline, text: l10n.planUncertain),
      ],
      if (blocking > 0) ...[
        const SizedBox(height: 12),
        _IssueBanner(count: blocking, onReview: () => _showIssues(check!)),
      ],
      const SizedBox(height: AppSpace.item),
      for (var week = 0; week < weeks; week++)
        _WeekBlock(
          start: start.add(Duration(days: week * 7)),
          status: overview?.weekStarting(
            formatIsoDate(start.add(Duration(days: week * 7))),
          ),
          uncertain: overview?.uncertain == true,
          days: [
            for (var day = 0; day < 7; day++)
              (
                date: start.add(Duration(days: week * 7 + day)),
                workout: document.workoutOn(
                  formatIsoDate(start.add(Duration(days: week * 7 + day))),
                ),
                issues: issuesOn(
                  formatIsoDate(start.add(Duration(days: week * 7 + day))),
                ),
              ),
          ],
          onOpen: (date) => context.push('/plan/day/${formatIsoDate(date)}'),
        ),
    ];
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({
    required this.onCreate,
    required this.onTemplates,
    required this.onAi,
  });

  final VoidCallback onCreate;
  final VoidCallback onTemplates;
  final VoidCallback onAi;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      child: Column(
        children: [
          EmptyState(
            title: l10n.planEmptyTitle,
            body: l10n.planEmptyHint,
            action: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.planCreate),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onTemplates,
                icon: const Icon(Icons.event_note_outlined, size: 18),
                label: Text(l10n.planStartTemplate),
              ),
              OutlinedButton.icon(
                onPressed: onAi,
                icon: const Icon(Icons.forum_outlined, size: 18),
                label: Text(l10n.planAskAi),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 课表概况和发布按钮。全页只有这一个主操作。
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.document,
    required this.duration,
    required this.onPublish,
  });

  final PlanDraftDocument document;
  final String duration;
  final VoidCallback? onPublish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      child: Row(
        children: [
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
                    color: tones.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: onPublish,
            icon: const Icon(Icons.cloud_upload_outlined, size: 18),
            label: Text(l10n.planPublish),
          ),
        ],
      ),
    );
  }
}

/// 一行提示：图标和一句话，不抢注意力。
class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: tones.textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// 会挡住发布的问题：底色是警示色的淡阶，左边一根同色的竖条。
class _IssueBanner extends StatelessWidget {
  const _IssueBanner({required this.count, required this.onReview});

  final int count;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      color: Color.alphaBlend(
        tones.negative.withValues(alpha: .08),
        tones.card,
      ),
      side: tones.negative.withValues(alpha: .3),
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Container(width: 3, height: 44, color: tones.negative),
          const SizedBox(width: 12),
          Icon(Icons.error_outline, size: 18, color: tones.negative),
          const SizedBox(width: 12),
          Expanded(child: Text(l10n.planIssuesBanner(count))),
          TextButton(onPressed: onReview, child: Text(l10n.planIssuesReview)),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

Color _sportColor(BuildContext context, PlanSport sport) => switch (sport) {
  PlanSport.running => AppPalette.power(context),
  PlanSport.cycling => AppPalette.distance(context),
  PlanSport.poolSwim || PlanSport.openWaterSwim => AppPalette.pace(context),
};

/// 一周：日期范围和同步状态，下面是七格（宽屏）或七行（窄屏）。
class _WeekBlock extends StatelessWidget {
  const _WeekBlock({
    required this.start,
    required this.status,
    required this.uncertain,
    required this.days,
    required this.onOpen,
  });

  final DateTime start;
  final PlanWeekStatusDraft? status;
  final bool uncertain;
  final List<
    ({DateTime date, PlanWorkoutDraft? workout, List<PlanIssueDraft> issues})
  >
  days;
  final ValueChanged<DateTime> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final end = start.add(const Duration(days: 6));
    final state = status?.state ?? 'not_sent';
    final (label, color) = uncertain || state == 'uncertain'
        ? (l10n.planWeekUncertain, tones.warning)
        : state == 'in_sync'
        ? (l10n.planWeekInSync, tones.positive)
        : (l10n.planWeekNotSent, tones.textMuted);
    final today = dateOnly(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatShortDate(start)} – ${formatShortDate(end)}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                StatusDot(color),
                const SizedBox(width: 6),
                Text(label, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < AppBreakpoints.twoColumn) {
                return Panel(
                  padding: EdgeInsets.zero,
                  child: RowList(
                    children: [
                      for (final day in days)
                        _DayRow(
                          date: day.date,
                          workout: day.workout,
                          issues: day.issues,
                          isToday: dateOnly(day.date) == today,
                          onTap: () => onOpen(day.date),
                        ),
                    ],
                  ),
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < days.length; index++) ...[
                    if (index > 0) const SizedBox(width: 4),
                    Expanded(
                      child: _DayCell(
                        date: days[index].date,
                        workout: days[index].workout,
                        issues: days[index].issues,
                        isToday: dateOnly(days[index].date) == today,
                        onTap: () => onOpen(days[index].date),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 一天里的内容：休息，或者一个运动圆点加名字和时长。
class _DayBody extends StatelessWidget {
  const _DayBody({required this.workout, this.issues = const []});

  final PlanWorkoutDraft? workout;
  final List<PlanIssueDraft> issues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final draft = workout;
    if (draft == null) {
      return Text(
        l10n.planRest,
        style: theme.textTheme.bodySmall?.copyWith(color: tones.textMuted),
      );
    }
    final meta = [
      _sportLabel(l10n, draft.sport),
      if (draft.timedOnly) formatDuration(draft.totalSeconds),
    ].join(' · ');
    final blocking = issues.any((issue) => issue.blocks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusDot(_sportColor(context, draft.sport)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                draft.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (issues.isNotEmpty)
              Icon(
                Icons.error_outline,
                size: 14,
                color: blocking ? tones.negative : tones.warning,
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          meta,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(color: tones.textMuted),
        ),
      ],
    );
  }
}

/// 宽屏周视图里的一格。
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.workout,
    required this.issues,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final PlanWorkoutDraft? workout;
  final List<PlanIssueDraft> issues;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          // 今天用强调色的浅底标出来，这是课表页唯一用强调色的地方。
          color: isToday ? tones.accentSoft : tones.raised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tones.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  planWeekdayShort(l10n, date),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isToday ? tones.accentInk : tones.textSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${date.day}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: isToday ? tones.accentInk : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _DayBody(workout: workout, issues: issues),
          ],
        ),
      ),
    );
  }
}

/// 窄屏周视图里的一行。
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.date,
    required this.workout,
    required this.issues,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final PlanWorkoutDraft? workout;
  final List<PlanIssueDraft> issues;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isToday ? tones.accentSoft : Colors.transparent,
      ),
      child: Pressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      planWeekdayShort(l10n, date),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isToday ? tones.accentInk : tones.textSecondary,
                      ),
                    ),
                    Text(
                      '${date.day}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: isToday ? tones.accentInk : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DayBody(workout: workout, issues: issues),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 16, color: tones.textMuted),
            ],
          ),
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
    final tones = AppTones.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tones.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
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
