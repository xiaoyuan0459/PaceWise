import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

/// AI 教练：选专家、授权数据、对话；生成的课表可以一键载入课表编辑器。
class AiPage extends ConsumerStatefulWidget {
  const AiPage({super.key});

  @override
  ConsumerState<AiPage> createState() => _AiPageState();
}

class _AiPageState extends ConsumerState<AiPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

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
      builder: (_) => _AiSettingsSheet(settings: settings),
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
    context.go('/plan');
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.aiTitle),
        actions: [
          if (chat.messages.isNotEmpty)
            IconButton(
              tooltip: l10n.aiClearChat,
              onPressed: chat.sending ? null : _clearChat,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          IconButton(
            tooltip: l10n.aiSettingsTitle,
            onPressed: settings == null ? null : () => _openSettings(settings),
            icon: const Icon(Icons.tune),
          ),
          const SizedBox(width: 4),
        ],
      ),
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
                    final color = _expertColor(context, expert);
                    final selected = settings.expert == expert;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(
                          _expertIcon(expert),
                          size: 18,
                          color: selected ? color : null,
                        ),
                        label: Text(_expertLabel(l10n, expert)),
                        labelStyle: selected
                            ? theme.textTheme.labelLarge?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              )
                            : null,
                        selectedColor: color.withValues(alpha: .14),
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

Color _expertColor(BuildContext context, AiExpert expert) => switch (expert) {
  AiExpert.coach => AppPalette.power(context),
  AiExpert.planner => AppPalette.distance(context),
  AiExpert.analyst => AppPalette.pace(context),
  AiExpert.race => AppPalette.cadence(context),
};

class _ScopeBar extends StatelessWidget {
  const _ScopeBar({required this.settings, required this.onManage});

  final AiSettings settings;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = settings.scopes.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
      child: Row(
        children: [
          Icon(
            count == 0 ? Icons.lock_outline : Icons.verified_user_outlined,
            size: 16,
            color: count == 0
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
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
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Card(
        color: theme.colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            children: [
              Icon(
                Icons.key_outlined,
                color: theme.colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.aiNotConfigured,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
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
              child: OutlinedButton.icon(
                onPressed: () => onSample(sample),
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: Align(
                  alignment: Alignment.centerLeft,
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
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText(
          text,
          style: TextStyle(color: scheme.onPrimaryContainer),
        ),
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
    final text = content.trim();
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: failed
              ? scheme.errorContainer
              : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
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
              SelectableText(
                text,
                style: TextStyle(
                  color: failed ? scheme.onErrorContainer : null,
                ),
              ),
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
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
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
// 设置
// ---------------------------------------------------------------------------

class _AiSettingsSheet extends ConsumerStatefulWidget {
  const _AiSettingsSheet({required this.settings});

  final AiSettings settings;

  @override
  ConsumerState<_AiSettingsSheet> createState() => _AiSettingsSheetState();
}

class _AiSettingsSheetState extends ConsumerState<_AiSettingsSheet> {
  late final TextEditingController _baseUrl;
  late final TextEditingController _model;
  late final TextEditingController _goal;
  late final TextEditingController _custom;
  late final TextEditingController _key;
  late Set<AiScope> _scopes;
  late int _lookback;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _baseUrl = TextEditingController(text: widget.settings.baseUrl);
    _model = TextEditingController(text: widget.settings.model);
    _goal = TextEditingController(text: widget.settings.goal);
    _custom = TextEditingController(
      text: widget.settings.customFor(widget.settings.expert),
    );
    _key = TextEditingController();
    _scopes = {...widget.settings.scopes};
    _lookback = widget.settings.lookbackDays;
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _model.dispose();
    _goal.dispose();
    _custom.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!widget.settings.hasKey && _key.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.aiKeyRequired),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final next = widget.settings.copyWith(
      baseUrl: _baseUrl.text.trim(),
      model: _model.text.trim(),
      scopes: _scopes,
      lookbackDays: _lookback,
      goal: _goal.text.trim(),
      custom: {
        ...widget.settings.custom,
        widget.settings.expert: _custom.text.trim(),
      },
    );
    await ref
        .read(aiSettingsProvider.notifier)
        .save(next, apiKey: _key.text.trim().isEmpty ? null : _key.text);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.aiSaved),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = widget.settings;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.aiSettingsTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  FilledButton(onPressed: _save, child: Text(l10n.aiSave)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(
                    l10n.aiSettingsIntro,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _key,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: l10n.aiApiKey,
                      hintText: current.hasKey
                          ? l10n.aiApiKeySaved
                          : l10n.aiApiKeyHint,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _baseUrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.aiBaseUrl,
                      hintText: l10n.aiBaseUrlHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _model,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.aiModel,
                      hintText: l10n.aiModelHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _lookback,
                    decoration: InputDecoration(
                      labelText: l10n.aiLookback,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final days in const [14, 28, 56, 90])
                        DropdownMenuItem(
                          value: days,
                          child: Text('$days ${l10n.aiDays}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _lookback = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.aiDataScopes, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    l10n.aiDataScopesHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  for (final scope in AiScope.values)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_scopeLabel(l10n, scope)),
                      value: _scopes.contains(scope),
                      onChanged: (value) => setState(() {
                        if (value) {
                          _scopes.add(scope);
                        } else {
                          _scopes.remove(scope);
                        }
                      }),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _goal,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: l10n.aiGoal,
                      hintText: l10n.aiGoalHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _custom,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText:
                          '${l10n.aiCustom} · ${_expertLabel(l10n, current.expert)}',
                      hintText: l10n.aiCustomHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.aiDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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

String _scopeLabel(AppLocalizations l10n, AiScope scope) => switch (scope) {
  AiScope.workouts => l10n.aiScopeWorkouts,
  AiScope.load => l10n.aiScopeLoad,
  AiScope.performance => l10n.aiScopePerformance,
  AiScope.plan => l10n.aiScopePlan,
  AiScope.races => l10n.aiScopeRaces,
  AiScope.goal => l10n.aiScopeGoal,
};
