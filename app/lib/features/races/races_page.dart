import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/races.dart';
import 'package:pacebridge/features/races/race_card.dart';
import 'package:pacebridge/features/races/race_sheets.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/charts.dart';
import 'package:pacebridge/widgets/equal_row.dart';
import 'package:pacebridge/widgets/ui.dart';

export 'package:pacebridge/features/races/race_sheets.dart';

/// 赛事计划：没结束的排在前面，带倒计时；已经结束的放在下面，可以复盘。
class RacesPage extends ConsumerWidget {
  const RacesPage({this.embedded = false, super.key});

  final bool embedded;

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    RacePlan? existing,
  }) async {
    final notifier = ref.read(racePlansProvider.notifier);
    final result = await showModalBottomSheet<RacePlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => RaceFormSheet(existing: existing),
    );
    if (result == null || !context.mounted) return;
    await notifier.upsert(result);
    if (!context.mounted) return;
    _toast(context, AppLocalizations.of(context).raceSaved);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RacePlan race,
  ) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(racePlansProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.raceDeleteTitle),
        content: Text(l10n.raceDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await notifier.remove(race.id);
    if (!context.mounted) return;
    _toast(context, l10n.raceDeleted);
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  List<Widget> _actions(BuildContext context, WidgetRef ref, RacePlan race) {
    final l10n = AppLocalizations.of(context);
    return [
      if (race.ended)
        TextButton.icon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => RaceReviewDialog(race: race),
          ),
          icon: const Icon(Icons.rate_review_outlined, size: 16),
          label: Text(l10n.raceReview),
        ),
      TextButton.icon(
        onPressed: () => _openForm(context, ref, existing: race),
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: Text(l10n.edit),
      ),
      IconButton(
        tooltip: l10n.delete,
        onPressed: () => _delete(context, ref, race),
        icon: const Icon(Icons.delete_outline, size: 18),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final races = ref.watch(racePlansProvider);
    final gap = AppSpace.sectionOf(context);
    Widget add() => FilledButton.icon(
      onPressed: () => _openForm(context, ref),
      icon: const Icon(Icons.add, size: 18),
      label: Text(l10n.raceAdd),
    );
    return PageScaffold(
      title: l10n.navRaces,
      embedded: embedded,
      actions: [
        IconButton(
          tooltip: l10n.raceAdd,
          icon: const Icon(Icons.add, size: 20),
          onPressed: () => _openForm(context, ref),
        ),
        const SizedBox(width: 4),
      ],
      body: races.when(
        data: (plans) {
          if (plans.isEmpty && !embedded) {
            return Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.emoji_events_outlined,
                  iconColor: AppTones.of(context).warning,
                  title: l10n.raceEmpty,
                  body: l10n.racesEntryNote,
                  action: add(),
                ),
              ),
            );
          }
          final upcoming = plans.where((race) => !race.ended).toList();
          final ended = plans.where((race) => race.ended).toList();
          return PageBody(
            children: [
              _RaceSummaryPanel(
                races: plans,
                onAdd: embedded ? () => _openForm(context, ref) : null,
              ),
              SizedBox(height: gap),
              if (plans.isEmpty)
                Panel(
                  child: EmptyState(
                    icon: Icons.emoji_events_outlined,
                    iconColor: AppTones.of(context).warning,
                    title: l10n.raceEmpty,
                    body: l10n.racesEntryNote,
                    action: add(),
                  ),
                )
              else if (embedded) ...[
                Text(
                  l10n.raceCountdownTitle,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpace.item),
                if (upcoming.isEmpty) Text(l10n.raceCountdownEmpty),
              ],
              for (var index = 0; index < upcoming.length; index++) ...[
                if (index > 0) SizedBox(height: gap),
                StaggerIn(
                  index: index,
                  child: RaceCard(
                    race: upcoming[index],
                    actions: _actions(context, ref, upcoming[index]),
                  ),
                ),
              ],
              if (ended.isNotEmpty) ...[
                SizedBox(height: gap),
                Text(
                  l10n.raceEnded,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: AppTones.of(context).textSecondary),
                ),
                const SizedBox(height: AppSpace.item),
                for (var index = 0; index < ended.length; index++) ...[
                  if (index > 0) SizedBox(height: gap),
                  RaceCard(
                    race: ended[index],
                    actions: _actions(context, ref, ended[index]),
                  ),
                ],
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(racePlansProvider),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.retry),
          ),
        ),
      ),
    );
  }
}

class _RaceSummaryPanel extends StatelessWidget {
  const _RaceSummaryPanel({required this.races, this.onAdd});

  final List<RacePlan> races;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final half = races.where(_isHalf).toList();
    final full = races.where(_isFull).toList();
    final results =
        races
            .where(
              (race) =>
                  race.resultSeconds != null && race.resultPaceSeconds != null,
            )
            .toList()
          ..sort((left, right) => left.date.compareTo(right.date));
    final recent = results.length > 5
        ? results.sublist(results.length - 5)
        : results;
    final bestHalf = _best(half);
    final bestFull = _best(full);
    return Panel(
      header: PanelHeader(
        title: l10n.raceSummaryTitle,
        icon: Icons.emoji_events_outlined,
        iconColor: AppPalette.medal(context),
        trailing: onAdd == null || races.isEmpty
            ? null
            : IconButton(
                tooltip: l10n.raceAdd,
                onPressed: onAdd,
                icon: const Icon(Icons.add, size: 20),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppPalette.softSurface(
                    context,
                    AppPalette.recovery(context),
                    alpha: .16,
                  ),
                  AppPalette.softSurface(
                    context,
                    AppPalette.medal(context),
                    alpha: .14,
                  ),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: AppPalette.medal(context).withValues(alpha: .26),
              ),
            ),
            child: Row(
              children: [
                ToneIconBadge(
                  icon: Icons.workspace_premium_rounded,
                  color: AppPalette.medal(context),
                  size: 40,
                  iconSize: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: BentoTile(
                          label: l10n.racePredictionHalf,
                          value: '${half.length}',
                          color: AppPalette.distance(context),
                          figureStyle: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BentoTile(
                          label: l10n.racePredictionMarathon,
                          value: '${full.length}',
                          color: AppPalette.power(context),
                          figureStyle: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          EqualHeightRow(
            gap: AppSpace.item,
            flexes: const [1, 1],
            children: [
              _PbCard(title: l10n.racePbHalf, race: bestHalf),
              _PbCard(title: l10n.racePbFull, race: bestFull),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.raceRecentResults, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Text(
              l10n.raceRecentResultsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tones.textSecondary,
              ),
            )
          else if (recent.length == 1)
            Text(
              '${recent.single.name} · ${recent.single.resultLabel}',
              style: theme.textTheme.bodyMedium,
            )
          else
            TrendLineChart(
              points: [
                for (final race in recent)
                  ChartPoint(
                    date: race.date,
                    value: race.resultPaceSeconds!.toDouble(),
                  ),
              ],
              smooth: true,
              height: 160,
              color: AppPalette.power(context),
              valueFormatter: formatPace,
              axisLabelFormatter: formatShortDate,
            ),
        ],
      ),
    );
  }

  bool _isHalf(RacePlan race) => (race.distanceKm - 21.0975).abs() <= .21;
  bool _isFull(RacePlan race) => (race.distanceKm - 42.195).abs() <= .42;

  RacePlan? _best(List<RacePlan> races) {
    final finished = races.where((race) => race.resultSeconds != null).toList()
      ..sort(
        (left, right) => left.resultSeconds!.compareTo(right.resultSeconds!),
      );
    return finished.isEmpty ? null : finished.first;
  }
}

class _PbCard extends StatelessWidget {
  const _PbCard({required this.title, required this.race});

  final String title;
  final RacePlan? race;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final hasPb = race != null;
    final pbColor = tones.warning;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasPb
            ? Color.alphaBlend(
                pbColor.withValues(alpha: tones.isDark ? .14 : .08),
                tones.card,
              )
            : tones.raised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasPb ? pbColor.withValues(alpha: .28) : tones.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ToneIconBadge(
                icon: Icons.emoji_events_rounded,
                color: hasPb ? pbColor : tones.textMuted,
                size: 26,
                iconSize: 15,
                radius: 7,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tones.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            race?.resultLabel ?? '--',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: race == null ? tones.textMuted : tones.accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            race == null
                ? l10n.racePbEmpty
                : '${race!.name} · ${formatPace(race!.resultPaceSeconds)}/km',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tones.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
