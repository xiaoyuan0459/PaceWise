import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/ai_client.dart';
import 'package:pacebridge/features/ai/ai_settings_sections.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';

/// 独立 AI 设置页：由设置菜单进入。
class AiSettingsPage extends ConsumerWidget {
  const AiSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(aiSettingsProvider);
    return settings.when(
      data: (value) => _AiSettingsForm(settings: value, asPage: true),
      loading: () => PageScaffold(
        title: l10n.aiSettingsTitle,
        maxWidth: 760,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => PageScaffold(
        title: l10n.aiSettingsTitle,
        maxWidth: 760,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.loadFailed),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(aiSettingsProvider),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// AI 配置保留为 AI 页设置按钮打开的弹层。
class AiSettingsSheet extends ConsumerWidget {
  const AiSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(aiSettingsProvider);
    return settings.when(
      data: (value) => _AiSettingsForm(settings: value, asPage: false),
      loading: () => const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.loadFailed),
            const SizedBox(height: 8),
            Text('$error'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.invalidate(aiSettingsProvider),
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiSettingsForm extends ConsumerStatefulWidget {
  const _AiSettingsForm({required this.settings, required this.asPage});

  final AiSettings settings;
  final bool asPage;

  @override
  ConsumerState<_AiSettingsForm> createState() => _AiSettingsFormState();
}

class _AiSettingsFormState extends ConsumerState<_AiSettingsForm> {
  late final TextEditingController _baseUrl;
  late final TextEditingController _model;
  late final TextEditingController _goal;
  late final TextEditingController _custom;
  late final TextEditingController _workoutReviewPrompt;
  late final TextEditingController _weeklySummaryPrompt;
  late final TextEditingController _key;
  late Set<AiScope> _scopes;
  late int _lookback;
  late bool _enabled;
  late bool _autoAnalyzeWorkouts;
  late bool _weeklySummaryEnabled;
  bool _obscure = true;
  bool _saving = false;
  bool _testing = false;
  String? _testMessage;

  @override
  void initState() {
    super.initState();
    _baseUrl = TextEditingController(text: widget.settings.baseUrl);
    _model = TextEditingController(text: widget.settings.model);
    _goal = TextEditingController(text: widget.settings.goal);
    _custom = TextEditingController(
      text: widget.settings.customFor(widget.settings.expert),
    );
    _workoutReviewPrompt = TextEditingController(
      text: widget.settings.workoutReviewPrompt,
    );
    _weeklySummaryPrompt = TextEditingController(
      text: widget.settings.weeklySummaryPrompt,
    );
    _key = TextEditingController();
    _scopes = {...widget.settings.scopes};
    _lookback = widget.settings.lookbackDays;
    _enabled = widget.settings.enabled;
    _autoAnalyzeWorkouts = widget.settings.autoAnalyzeWorkouts;
    _weeklySummaryEnabled = widget.settings.weeklySummaryEnabled;
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _model.dispose();
    _goal.dispose();
    _custom.dispose();
    _workoutReviewPrompt.dispose();
    _weeklySummaryPrompt.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_enabled && !widget.settings.hasKey && _key.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.aiKeyRequired),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final next = widget.settings.copyWith(
        enabled: _enabled,
        baseUrl: _baseUrl.text.trim(),
        model: _model.text.trim(),
        scopes: _scopes,
        lookbackDays: _lookback,
        goal: _goal.text.trim(),
        custom: {
          ...widget.settings.custom,
          widget.settings.expert: _custom.text.trim(),
        },
        autoAnalyzeWorkouts: _autoAnalyzeWorkouts,
        weeklySummaryEnabled: _weeklySummaryEnabled,
        workoutReviewPrompt: _workoutReviewPrompt.text.trim(),
        weeklySummaryPrompt: _weeklySummaryPrompt.text.trim(),
      );
      await ref
          .read(aiSettingsProvider.notifier)
          .save(next, apiKey: _key.text.trim().isEmpty ? null : _key.text);
      if (!mounted) return;
      _key.clear();
      if (!widget.asPage) {
        Navigator.of(context).pop();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.aiSaved),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteKey() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aiDeleteKeyTitle),
        content: Text(l10n.aiDeleteKeyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.aiDeleteKey),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref
        .read(aiSettingsProvider.notifier)
        .save(widget.settings.copyWith(enabled: false), apiKey: '');
    if (!mounted) return;
    setState(() {
      _enabled = false;
      _key.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.aiKeyDeleted),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _testConnection() async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(aiSettingsProvider.notifier);
    final key = _key.text.trim().isNotEmpty
        ? _key.text.trim()
        : await notifier.readKey();
    if (key == null || key.isEmpty) {
      setState(() => _testMessage = l10n.aiKeyRequired);
      return;
    }
    setState(() {
      _testing = true;
      _testMessage = null;
    });
    final client = AiClient();
    var received = false;
    try {
      await for (final chunk in client.streamChat(
        baseUrl: _baseUrl.text.trim(),
        apiKey: key,
        model: _model.text.trim(),
        messages: const [
          {'role': 'user', 'content': 'Reply with OK.'},
        ],
      )) {
        if (chunk.trim().isNotEmpty) {
          received = true;
          break;
        }
      }
    } catch (_) {
      received = false;
    } finally {
      client.close();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testMessage = received ? l10n.aiTestSuccess : l10n.aiTestFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final current = widget.settings;
    const sectionGap = AppSpace.card;
    final body = PageBody(
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.aiSettingsIntro,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tones.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.aiEnabled),
                subtitle: Text(l10n.aiEnabledHint),
                value: _enabled,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _enabled = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: sectionGap),
        Panel(
          header: PanelHeader(title: l10n.aiApiKey),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _key,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: current.hasKey
                      ? l10n.aiApiKeySaved
                      : l10n.aiApiKeyHint,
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _testing ? null : _testConnection,
                    icon: _testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering, size: 18),
                    label: Text(
                      _testing ? l10n.aiTesting : l10n.aiTestConnection,
                    ),
                  ),
                  if (current.hasKey)
                    TextButton.icon(
                      onPressed: _saving || _testing ? null : _deleteKey,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(l10n.aiDeleteKey),
                    ),
                ],
              ),
              if (_testMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _testMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _testMessage == l10n.aiTestSuccess
                        ? tones.positive
                        : tones.negative,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: sectionGap),
        AiModelAndEndpointCard(
          baseUrl: _baseUrl,
          model: _model,
          lookback: _lookback,
          disabled: _saving,
          onLookbackChanged: (value) => setState(() => _lookback = value),
        ),
        const SizedBox(height: sectionGap),
        AiScopesCard(
          scopes: _scopes,
          disabled: _saving,
          onToggle: (scope, enabled) => setState(() {
            if (enabled) {
              _scopes.add(scope);
            } else {
              _scopes.remove(scope);
            }
          }),
        ),
        const SizedBox(height: sectionGap),
        AiPersonalPromptsCard(
          goal: _goal,
          custom: _custom,
          expert: current.expert,
        ),
        const SizedBox(height: sectionGap),
        AiAutomationCard(
          autoAnalyzeWorkouts: _autoAnalyzeWorkouts,
          weeklySummaryEnabled: _weeklySummaryEnabled,
          disabled: _saving,
          onAutoAnalyzeChanged: (value) =>
              setState(() => _autoAnalyzeWorkouts = value),
          onWeeklySummaryChanged: (value) =>
              setState(() => _weeklySummaryEnabled = value),
        ),
        const SizedBox(height: sectionGap),
        AiPromptTemplatesCard(
          workoutReviewPrompt: _workoutReviewPrompt,
          weeklySummaryPrompt: _weeklySummaryPrompt,
          disabled: _saving,
        ),
      ],
    );

    if (widget.asPage) {
      return PageScaffold(
        title: l10n.aiSettingsTitle,
        maxWidth: 760,
        actions: [
          FilledButton(
            onPressed: _saving || _testing ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text(l10n.aiSave),
          ),
        ],
        body: body,
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.aiSettingsTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  FilledButton(
                    onPressed: _saving || _testing ? null : _save,
                    child: Text(l10n.aiSave),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
