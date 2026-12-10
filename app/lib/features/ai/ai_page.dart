import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/features/ai/ai_chat_view.dart';
import 'package:pacebridge/features/ai/ai_overview_panel.dart';
import 'package:pacebridge/features/ai/ai_settings_sheet.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

/// AI 教练：选专家、授权数据、对话；生成的课表可以一键载入课表编辑器。
class AiPage extends ConsumerStatefulWidget {
  const AiPage({this.initialPrompt, this.analyzeWeek = false, super.key});

  final String? initialPrompt;
  final bool analyzeWeek;

  @override
  ConsumerState<AiPage> createState() => _AiPageState();
}

class _AiPageState extends ConsumerState<AiPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) _input.text = prompt;
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final message = text ?? _input.text;
    if (message.trim().isEmpty) return;
    _input.clear();
    await ref.read(aiChatProvider.notifier).send(message);
    if (mounted && _scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _clearChat() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aiClearChatTitle),
        content: Text(l10n.aiClearChatBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.aiClearChat),
          ),
        ],
      ),
    );
    if (confirmed == true) ref.read(aiChatProvider.notifier).clear();
  }

  Future<void> _openSettings(AiSettings settings) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const AiSettingsSheet(),
    );
  }

  Future<void> _importPlan(PlanDraftDocument plan) async {
    final l10n = AppLocalizations.of(context);
    final fitted = fitPlanToHorizon(plan);
    if (fitted.document == null) {
      _toast(l10n.aiPlanEmpty);
      return;
    }
    final document = fitted.document!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aiPlanImportTitle),
        content: Text(
          [
            l10n.aiPlanImportBody(document.workouts.length),
            if (fitted.dropped > 0) l10n.aiDroppedDays(fitted.dropped),
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.aiPlanImportConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(planEditorProvider.notifier).importDocument(document);
    if (!mounted) return;
    _toast(l10n.aiPlanImported);
    openHub(context, '/plan');
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(aiSettingsProvider).asData?.value;
    final chat = ref.watch(aiChatProvider);
    return PageScaffold(
      title: l10n.aiTitle,
      actions: [
        if (chat.messages.isNotEmpty)
          IconButton(
            tooltip: l10n.aiClearChat,
            onPressed: chat.sending ? null : _clearChat,
            icon: const Icon(Icons.delete_sweep_outlined, size: 20),
          ),
        IconButton(
          tooltip: l10n.aiSettingsTitle,
          onPressed: settings == null ? null : () => _openSettings(settings),
          icon: const Icon(Icons.tune, size: 20),
        ),
        const SizedBox(width: 4),
      ],
      body: Column(
        children: [
          if (settings != null) ...[
            _ExpertBar(
              settings: settings,
              onChanged: (expert) =>
                  ref.read(aiSettingsProvider.notifier).selectExpert(expert),
            ),
            _ScopeBar(
              settings: settings,
              onManage: () => _openSettings(settings),
            ),
          ],
          if (settings != null && !settings.ready)
            _SetupBanner(onConfigure: () => _openSettings(settings)),
          AiOverviewPanel(
            autoAnalyzeWeek: widget.analyzeWeek,
            maxHeight: chat.messages.isNotEmpty
                ? 136
                : MediaQuery.sizeOf(context).height < 720
                ? 188
                : 240,
          ),
          Expanded(
            child: AiChatList(
              chat: chat,
              scrollController: _scroll,
              onSample: _send,
              onImport: _importPlan,
            ),
          ),
          AiComposer(
            controller: _input,
            settings: settings,
            sending: chat.sending,
            onSend: _send,
            onStop: ref.read(aiChatProvider.notifier).stop,
          ),
        ],
      ),
    );
  }
}

class _ExpertBar extends StatelessWidget {
  const _ExpertBar({required this.settings, required this.onChanged});

  final AiSettings settings;
  final ValueChanged<AiExpert> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              for (final expert in AiExpert.values)
                Builder(
                  builder: (context) {
                    final selected = settings.expert == expert;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_expertLabel(l10n, expert)),
                        selected: selected,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.controlRadius,
                        ),
                        onSelected: (_) => onChanged(expert),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Text(
            _expertDescription(l10n, settings.expert),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ScopeBar extends StatelessWidget {
  const _ScopeBar({required this.settings, required this.onManage});

  final AiSettings settings;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final count = settings.scopes.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
      child: Row(
        children: [
          Icon(
            count == 0 ? Icons.lock_outline : Icons.verified_user_outlined,
            size: 16,
            color: count == 0 ? theme.colorScheme.error : tones.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              count == 0 ? l10n.aiScopeNone : l10n.aiScopeSummary(count),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(onPressed: onManage, child: Text(l10n.aiManageScopes)),
        ],
      ),
    );
  }
}

class _SetupBanner extends StatelessWidget {
  const _SetupBanner({required this.onConfigure});

  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.pageOf(context),
        vertical: 4,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            tones.accent.withValues(alpha: tones.isDark ? .14 : .08),
            tones.card,
          ),
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: tones.accent.withValues(alpha: .28)),
        ),
        child: Row(
          children: [
            ToneIconBadge(
              icon: Icons.key_outlined,
              color: tones.accentInk,
              size: 32,
              iconSize: 17,
              radius: 9,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.aiNotConfigured,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tones.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: onConfigure, child: Text(l10n.aiConfigure)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 文案映射
// ---------------------------------------------------------------------------

String _expertLabel(AppLocalizations l10n, AiExpert expert) => switch (expert) {
  AiExpert.coach => l10n.expertCoach,
  AiExpert.planner => l10n.expertPlanner,
  AiExpert.analyst => l10n.expertAnalyst,
  AiExpert.race => l10n.expertRace,
};

String _expertDescription(AppLocalizations l10n, AiExpert expert) =>
    switch (expert) {
      AiExpert.coach => l10n.expertCoachDesc,
      AiExpert.planner => l10n.expertPlannerDesc,
      AiExpert.analyst => l10n.expertAnalystDesc,
      AiExpert.race => l10n.expertRaceDesc,
    };
