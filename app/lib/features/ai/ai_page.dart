import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/hub_return.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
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
          AiOverviewPanel(autoAnalyzeWeek: widget.analyzeWeek),
          Expanded(
            child: _ChatList(
              chat: chat,
              scrollController: _scroll,
              onSample: _send,
              onImport: _importPlan,
            ),
          ),
          _Composer(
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
                        avatar: Icon(_expertIcon(expert), size: 18),
                        label: Text(_expertLabel(l10n, expert)),
                        selected: selected,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Card(
        color: AppTones.of(context).raised,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              const Icon(Icons.key_outlined, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.aiNotConfigured)),
              TextButton(onPressed: onConfigure, child: Text(l10n.aiConfigure)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatList extends StatelessWidget {
  const _ChatList({
    required this.chat,
    required this.scrollController,
    required this.onSample,
    required this.onImport,
  });

  final AiChatState chat;
  final ScrollController scrollController;
  final ValueChanged<String> onSample;
  final ValueChanged<PlanDraftDocument> onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (chat.messages.isEmpty && !chat.sending) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          Text(
            l10n.aiEmptyTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.aiEmptyBody,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final sample in [
            l10n.aiSampleStatus,
            l10n.aiSamplePlan,
            l10n.aiSampleAnalyze,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => onSample(sample),
                  style: const ButtonStyle(alignment: Alignment.centerLeft),
                  child: Text(sample),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            l10n.aiDisclaimer,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }
    final items = <Widget>[
      if (chat.sending)
        _AssistantBubble(
          content: chat.streaming,
          thinking: l10n.aiThinking,
          onImport: onImport,
          l10n: l10n,
        ),
      for (final message in chat.messages.reversed)
        if (message.fromUser)
          _UserBubble(text: message.content)
        else
          _AssistantBubble(
            content: message.content,
            failed: message.failed,
            plan: message.plan,
            onImport: onImport,
            l10n: l10n,
          ),
    ];
    return ListView.builder(
      controller: scrollController,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      itemCount: items.length,
      itemBuilder: (context, index) => items[index],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tones = AppTones.of(context);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: tones.raised,
          borderRadius: BorderRadius.circular(12),
        ),
        child: SelectableText(text),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({
    required this.content,
    required this.onImport,
    required this.l10n,
    this.thinking,
    this.plan,
    this.failed = false,
  });

  final String content;
  final String? thinking;
  final PlanDraftDocument? plan;
  final bool failed;
  final ValueChanged<PlanDraftDocument> onImport;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tones = AppTones.of(context);
    final text = content.trim();
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: failed
              ? Color.alphaBlend(
                  tones.negative.withValues(alpha: .1),
                  tones.card,
                )
              : tones.card,
          border: Border.all(
            color: failed
                ? tones.negative.withValues(alpha: .4)
                : tones.hairline,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (text.isEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(thinking ?? ''),
                ],
              )
            else
              SelectableText(text),
            if (plan != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  color: scheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.event_note_outlined,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.aiPlanReady(plan!.workouts.length),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: () => onImport(plan!),
                            icon: const Icon(Icons.edit_calendar, size: 18),
                            label: Text(l10n.aiPlanImport),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.settings,
    required this.sending,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final AiSettings? settings;
  final bool sending;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final enabled = settings?.ready ?? false;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled && !sending,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: enabled ? l10n.aiInputHint : l10n.aiConfigureFirst,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: sending ? l10n.aiStop : l10n.aiSend,
              onPressed: !enabled
                  ? null
                  : sending
                  ? onStop
                  : () => onSend(controller.text),
              icon: Icon(
                sending ? Icons.stop_rounded : Icons.arrow_upward_rounded,
              ),
              style: IconButton.styleFrom(
                backgroundColor: sending
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.primary,
                foregroundColor: sending
                    ? theme.colorScheme.onErrorContainer
                    : theme.colorScheme.onPrimary,
              ),
            ),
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

IconData _expertIcon(AiExpert expert) => switch (expert) {
  AiExpert.coach => Icons.fitness_center,
  AiExpert.planner => Icons.event_note_outlined,
  AiExpert.analyst => Icons.insights,
  AiExpert.race => Icons.flag_outlined,
};
