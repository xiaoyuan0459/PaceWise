import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/plan_snapshots.dart';
import 'package:pacebridge/features/plan/plan_sections.dart';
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
    final PlanEditorState current;
    try {
      current = await ref.read(planEditorProvider.future);
    } catch (_) {
      if (mounted) _toast(l10n.planLoadFailed);
      return;
    }
    if (!mounted) return;
    if (current.document.workouts.isNotEmpty) {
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
    final manage = PopupMenuButton<String>(
      enabled: !_publishing,
      tooltip: l10n.planManage,
      onSelected: (value) {
        if (value == 'clear') _clearCloud();
        if (value == 'saved') _showSavedPlans();
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'saved', child: Text(l10n.planSavedPlans)),
        PopupMenuItem(value: 'clear', child: Text(l10n.planClearCloud)),
      ],
    );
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
              manage,
              const SizedBox(width: 4),
            ],
      body: _showTemplates
          ? PageBody(
              children: [
                PlanTemplateLibrary(
                  onSelected: _openTemplate,
                  onUseWarmup: _useDocument,
                ),
              ],
            )
          : switch (async) {
              AsyncLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              AsyncError(:final error) => PlanErrorView(
                message: '${l10n.planLoadFailed}\n$error',
                retryLabel: l10n.planRetry,
                onRetry: () => ref.read(planEditorProvider.notifier).refresh(),
              ),
              AsyncData(:final value) => _dataBody(context, value, manage),
            },
    );
  }

  Widget _dataBody(BuildContext context, PlanEditorState state, Widget manage) {
    if (state.document.workouts.isEmpty) {
      return PageBody(
        children: [
          if (widget.embedded)
            Align(alignment: AlignmentDirectional.centerEnd, child: manage),
          PlanEmptyView(
            onCreate: _createPlan,
            onTemplates: () => setState(() => _showTemplates = true),
            onAi: () => openHub(context, '/ai'),
          ),
        ],
      );
    }
    return PageBody(children: _content(context, state, manage));
  }

  List<Widget> _content(
    BuildContext context,
    PlanEditorState state,
    Widget manage,
  ) {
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
        child: PlanSummaryPanel(
          document: document,
          duration: allTimed ? formatDuration(document.totalSeconds) : '--',
          onPublish: _publishing ? null : _publish,
          manage: widget.embedded ? manage : null,
        ),
      ),
      const SizedBox(height: AppSpace.item),
      const PlanReviewPanel(),
      if (overview?.uncertain == true) ...[
        const SizedBox(height: 12),
        PlanNoticeRow(icon: Icons.help_outline, text: l10n.planUncertain),
      ],
      if (blocking > 0) ...[
        const SizedBox(height: 12),
        PlanIssueBanner(count: blocking, onReview: () => _showIssues(check!)),
      ],
      const SizedBox(height: AppSpace.item),
      for (var week = 0; week < weeks; week++)
        PlanWeekBlock(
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
