import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class PlanEmptyView extends StatelessWidget {
  const PlanEmptyView({
    required this.onCreate,
    required this.onTemplates,
    required this.onAi,
    super.key,
  });

  final VoidCallback onCreate;
  final VoidCallback onTemplates;
  final VoidCallback onAi;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Panel(
      child: Column(
        children: [
          EmptyState(
            icon: LucideIcons.calendarDays,
            iconColor: tones.accentInk,
            title: l10n.planEmptyTitle,
            body: l10n.planEmptyHint,
            action: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(LucideIcons.plus, size: 18),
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
                icon: const Icon(LucideIcons.calendarDays, size: 18),
                label: Text(l10n.planStartTemplate),
              ),
              OutlinedButton.icon(
                onPressed: onAi,
                icon: const Icon(LucideIcons.messagesSquare, size: 18),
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
class PlanSummaryPanel extends StatelessWidget {
  const PlanSummaryPanel({
    required this.document,
    required this.duration,
    required this.onPublish,
    this.manage,
    super.key,
  });

  final PlanDraftDocument document;
  final String duration;
  final VoidCallback? onPublish;
  final Widget? manage;

  @override
  Widget build(BuildContext context) => TrainingSurface(builder: _summary);

  Widget _summary(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final info = Row(
      children: [
        ToneIconBadge(
          icon: LucideIcons.calendarDays,
          color: tones.accentInk,
          size: 38,
          iconSize: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.planSummary(document.workoutCount, duration),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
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
      ],
    );
    final publish = FilledButton.icon(
      onPressed: onPublish,
      icon: const Icon(LucideIcons.cloudUpload, size: 18),
      label: Text(l10n.planPublish),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 440 ||
            MediaQuery.textScalerOf(context).scale(14) > 19) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              info,
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: publish),
                  ?manage,
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: info),
            const SizedBox(width: 12),
            publish,
            ?manage,
          ],
        );
      },
    );
  }
}

/// 一行提示：图标和一句话，不抢注意力。
class PlanNoticeRow extends StatelessWidget {
  const PlanNoticeRow({required this.icon, required this.text, super.key});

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
class PlanIssueBanner extends StatelessWidget {
  const PlanIssueBanner({
    required this.count,
    required this.onReview,
    super.key,
  });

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
          Icon(LucideIcons.circleAlert, size: 18, color: tones.negative),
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

String _sportLabel(AppLocalizations l10n, PlanSport sport) => switch (sport) {
  PlanSport.running => l10n.planSportRunning,
  PlanSport.cycling => l10n.planSportCycling,
  PlanSport.poolSwim => l10n.planSportPoolSwim,
  PlanSport.openWaterSwim => l10n.planSportOpenWater,
};

/// 一周：日期范围和同步状态，下面是七格（宽屏）或七行（窄屏）。
class PlanWeekBlock extends StatelessWidget {
  const PlanWeekBlock({
    required this.start,
    required this.status,
    required this.uncertain,
    required this.days,
    required this.onOpen,
    super.key,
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TonePill(label: label, color: color, compact: true),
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
                LucideIcons.circleAlert,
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
          color: isToday ? tones.accentSoft : tones.raised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isToday
                ? tones.accent.withValues(alpha: .35)
                : tones.hairline,
          ),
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
              Icon(
                LucideIcons.chevronRightDir,
                size: 16,
                color: tones.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlanErrorView extends StatelessWidget {
  const PlanErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    super.key,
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
