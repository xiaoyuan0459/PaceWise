import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/data/plan_snapshots.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

Future<void> showPlanSnapshotsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const PlanSnapshotsSheet(),
  );
}

class PlanSnapshotsSheet extends ConsumerWidget {
  const PlanSnapshotsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshots = ref.watch(planSnapshotsProvider);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.planSavedPlans,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: snapshots.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(planSnapshotsProvider),
                  child: Text(l10n.retry),
                ),
              ),
              data: (items) => items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyState(
                        title: l10n.planSnapshotsEmptyTitle,
                        body: l10n.planSnapshotsEmptyBody,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        for (var index = 0; index < items.length; index++) ...[
                          if (index > 0) const SizedBox(height: AppSpace.item),
                          _SnapshotCard(
                            snapshot: items[index],
                            onLoad: () => _load(context, ref, items[index]),
                            onDelete: () => _delete(context, ref, items[index]),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _load(
    BuildContext context,
    WidgetRef ref,
    PlanSnapshot snapshot,
  ) async {
    final l10n = AppLocalizations.of(context);
    await ref
        .read(planEditorProvider.notifier)
        .importDocument(snapshot.document);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.planSnapshotLoaded),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    PlanSnapshot snapshot,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.planSnapshotDeleteTitle),
        content: Text(l10n.planSnapshotDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.planSnapshotDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await PlanSnapshotStore.delete(snapshot.id);
    if (!context.mounted) return;
    ref.invalidate(planSnapshotsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.planSnapshotDeleted),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.snapshot,
    required this.onLoad,
    required this.onDelete,
  });

  final PlanSnapshot snapshot;
  final VoidCallback onLoad;
  final VoidCallback onDelete;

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
                Text(snapshot.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${formatShortDate(snapshot.savedAt)} · '
                  '${l10n.workoutsCount(snapshot.document.workoutCount)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tones.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton(onPressed: onLoad, child: Text(l10n.planSnapshotLoad)),
          IconButton(
            tooltip: l10n.planSnapshotDelete,
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
        ],
      ),
    );
  }
}
