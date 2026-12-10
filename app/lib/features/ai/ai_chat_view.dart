import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/motion.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

class AiChatList extends StatelessWidget {
  const AiChatList({
    required this.chat,
    required this.scrollController,
    required this.onSample,
    required this.onImport,
    super.key,
  });

  final AiChatState chat;
  final ScrollController scrollController;
  final ValueChanged<String> onSample;
  final ValueChanged<PlanDraftDocument> onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body;
    if (chat.messages.isEmpty && !chat.sending) {
      final theme = Theme.of(context);
      final tones = AppTones.of(context);
      body = ListView(
        key: const ValueKey('empty'),
        padding: EdgeInsets.fromLTRB(
          AppSpace.pageOf(context),
          12,
          AppSpace.pageOf(context),
          24,
        ),
        children: [
          Panel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToneIconBadge(
                  icon: LucideIcons.messagesSquare,
                  color: tones.accentInk,
                  size: 40,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.aiEmptyTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.aiEmptyBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tones.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: RowList(
              children: [
                for (final sample in [
                  l10n.aiSampleStatus,
                  l10n.aiSamplePlan,
                  l10n.aiSampleAnalyze,
                ])
                  Pressable(
                    onTap: () => onSample(sample),
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          ToneIconBadge(
                            icon: LucideIcons.messageCircle,
                            color: tones.accentInk,
                            size: 30,
                            iconSize: 16,
                            radius: 8,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              sample,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            LucideIcons.arrowRightDir,
                            size: 18,
                            color: tones.accentInk,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.aiDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    } else {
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
      body = ListView.builder(
        key: const ValueKey('messages'),
        controller: scrollController,
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        itemCount: items.length,
        itemBuilder: (context, index) => items[index],
      );
    }
    return AnimatedSwitcher(
      duration: AppMotion.resolve(context, AppMotion.switchContent),
      child: body,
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
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 560),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            tones.accent.withValues(alpha: tones.isDark ? .24 : .12),
            tones.card,
          ),
          border: Border.all(color: tones.accent.withValues(alpha: .28)),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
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
                              LucideIcons.calendarDays,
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
                            icon: const Icon(LucideIcons.pencil, size: 18),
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

class AiComposer extends StatelessWidget {
  const AiComposer({
    required this.controller,
    required this.settings,
    required this.sending,
    required this.onSend,
    required this.onStop,
    super.key,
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
    final tones = AppTones.of(context);
    final enabled = settings?.ready ?? false;
    void send() {
      if (enabled && !sending && controller.text.trim().isNotEmpty) {
        onSend(controller.text);
      }
    }

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: tones.card,
          border: Border(top: BorderSide(color: tones.hairline)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpace.pageOf(context),
          8,
          AppSpace.pageOf(context),
          8,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(
                    LogicalKeyboardKey.enter,
                    control: true,
                  ): send,
                  const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                      send,
                },
                child: TextField(
                  controller: controller,
                  enabled: enabled && !sending,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: enabled
                        ? l10n.aiInputHint
                        : l10n.aiConfigureFirst,
                    contentPadding: const EdgeInsets.all(12),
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
                  : send,
              icon: AnimatedSwitcher(
                duration: AppMotion.resolve(context, AppMotion.fast),
                child: Icon(
                  sending ? LucideIcons.square : LucideIcons.arrowUp,
                  key: ValueKey(sending),
                ),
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
