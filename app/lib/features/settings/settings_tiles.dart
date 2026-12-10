import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/auth/advanced_login_page.dart';
import 'package:pacebridge/features/settings/settings_auth_dialog.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:pacebridge/widgets/ui.dart';

/// 设置页统一列表行：34px 徽章、12px 间距、标题与说明严格对齐。
class SettingsMenuRow extends StatelessWidget {
  const SettingsMenuRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AppTones.of(context);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ToneIconBadge(
              icon: icon,
              color: iconColor,
              size: 34,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? tones.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tones.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

class SettingsAccountTile extends ConsumerWidget {
  const SettingsAccountTile({super.key});

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await showDialog<AuthOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AuthDialog(),
    );
    if (!context.mounted || outcome == null) return;
    if (outcome == AuthOutcome.success) {
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      showSettingsToast(context, l10n.authSuccess);
    } else if (outcome == AuthOutcome.denied) {
      showSettingsToast(context, l10n.authDenied);
    } else if (outcome == AuthOutcome.expired) {
      showSettingsToast(context, l10n.authExpired);
    } else if (outcome == AuthOutcome.failed) {
      showSettingsToast(context, l10n.authFailed);
    }
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.accountDisconnectTitle),
        content: Text(l10n.accountDisconnectBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.accountDisconnect),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      rust.authDisconnect();
    } catch (_) {}
    ref.invalidate(authStatusProvider);
    if (!context.mounted) return;
    showSettingsToast(context, l10n.accountDisconnected);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final status = ref.watch(authStatusProvider).asData?.value;
    final connected = status?.authorized ?? false;
    final needsReauth = status?.needsReauth ?? false;
    final nickname = status?.nickname;
    final name = nickname != null && nickname.trim().isNotEmpty
        ? nickname
        : status?.userId;
    final subtitle = connected
        ? (name == null ? l10n.authSuccess : l10n.accountConnectedAs(name))
        : needsReauth
        ? l10n.accountNeedsReauth
        : l10n.settingsNotConnected;

    return SettingsMenuRow(
      icon: connected
          ? LucideIcons.circleUserRound
          : LucideIcons.circleUserRound,
      iconColor: connected
          ? tones.positive
          : needsReauth
          ? Theme.of(context).colorScheme.error
          : tones.accentInk,
      title: l10n.settingsAccount,
      subtitle: subtitle,
      trailing: connected
          ? Icon(LucideIcons.circleCheck, color: tones.positive, size: 20)
          : needsReauth
          ? Icon(
              LucideIcons.circleAlert,
              color: Theme.of(context).colorScheme.error,
              size: 20,
            )
          : Icon(LucideIcons.chevronRightDir, size: 18, color: tones.textMuted),
      onTap: () =>
          connected ? _confirmDisconnect(context, ref) : _connect(context, ref),
    );
  }
}

class SettingsSyncTile extends ConsumerStatefulWidget {
  const SettingsSyncTile({super.key});

  @override
  ConsumerState<SettingsSyncTile> createState() => _SettingsSyncTileState();
}

class _SettingsSyncTileState extends ConsumerState<SettingsSyncTile> {
  bool _syncing = false;

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      showSettingsToast(context, l10n.syncNotAuthorized);
      return;
    }
    setState(() => _syncing = true);
    try {
      final outcome = await performSync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      showSettingsToast(
        context,
        outcome.success
            ? '${l10n.syncDone} · ${outcome.records}'
            : '${l10n.syncFailed}: ${outcome.message ?? ''}',
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final authorized =
        ref.watch(authStatusProvider).asData?.value?.authorized ?? false;
    final syncState = ref.watch(syncStateProvider).asData?.value;
    final lastSync = syncState?.lastSync;
    final subtitle = !authorized
        ? l10n.syncNotAuthorized
        : _syncing
        ? l10n.syncing
        : lastSync == null
        ? l10n.syncWindowFirst
        : '${l10n.lastSyncAt(formatShortDateTime(lastSync))} · ${l10n.syncWindowIncremental}';

    return SettingsMenuRow(
      icon: LucideIcons.refreshCw,
      iconColor: authorized ? tones.info : tones.textMuted,
      title: l10n.syncNow,
      subtitle: subtitle,
      trailing: _syncing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              authorized
                  ? LucideIcons.chevronRightDir
                  : LucideIcons.lockKeyhole,
              size: 18,
              color: tones.textMuted,
            ),
      onTap: authorized && !_syncing ? _sync : null,
    );
  }
}

class SettingsAdvancedAccountTile extends ConsumerWidget {
  const SettingsAdvancedAccountTile({super.key});

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AdvancedLoginPage(),
    );
    if (ok != true || !context.mounted) return;
    ref.invalidate(advancedStatusProvider);
    ref.invalidate(authStatusProvider);
    invalidateAnalytics(ref);
    showSettingsToast(context, l10n.authSuccess);
    unawaited(performSync());
  }

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.advancedDisconnect),
        content: Text(l10n.accountDisconnectBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.accountDisconnect),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await disconnectAdvanced();
    } catch (_) {}
    ref.invalidate(advancedStatusProvider);
    if (context.mounted) showSettingsToast(context, l10n.accountDisconnected);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final status = ref.watch(advancedStatusProvider).asData?.value;
    final connected = status?.configured ?? false;
    final userId = status?.userId;
    final subtitle = connected
        ? (userId == null
              ? l10n.advancedConnectedAs('')
              : l10n.advancedConnectedAs(_mask(userId)))
        : l10n.advancedNotConnected;
    return SettingsMenuRow(
      icon: LucideIcons.keyRound,
      iconColor: connected ? tones.positive : tones.warning,
      title: l10n.advancedData,
      subtitle: subtitle,
      trailing: connected
          ? Icon(LucideIcons.circleCheck, color: tones.positive, size: 20)
          : Icon(LucideIcons.chevronRightDir, size: 18, color: tones.textMuted),
      onTap: connected
          ? () => _disconnect(context, ref)
          : () => _connect(context, ref),
    );
  }

  String _mask(String userId) =>
      userId.length <= 4 ? userId : userId.substring(userId.length - 4);
}

class SettingsSyncRangeTile extends ConsumerStatefulWidget {
  const SettingsSyncRangeTile({super.key});

  @override
  ConsumerState<SettingsSyncRangeTile> createState() =>
      _SettingsSyncRangeTileState();
}

class _SettingsSyncRangeTileState extends ConsumerState<SettingsSyncRangeTile> {
  int? _years;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    SyncPrefs.historyYears().then((value) {
      if (mounted) setState(() => _years = value);
    });
  }

  Future<void> _historySync() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _syncing = true);
    try {
      final outcome = await performHistorySync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      invalidateAnalytics(ref);
      showSettingsToast(
        context,
        outcome.success
            ? '${l10n.syncHistoryDone} · ${outcome.records}'
            : '${l10n.syncFailed}: ${outcome.message ?? ''}',
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final years = _years ?? SyncPrefs.defaultHistoryYears;
    return Column(
      children: [
        SettingsMenuRow(
          icon: LucideIcons.calendarDays,
          iconColor: tones.info,
          title: l10n.syncRange,
          subtitle: l10n.syncRangeHint,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: tones.raised,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tones.hairline),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: years,
                isDense: true,
                items: [
                  for (final option in SyncPrefs.historyYearOptions)
                    DropdownMenuItem(
                      value: option,
                      child: Text(l10n.syncRangeYears(option)),
                    ),
                ],
                onChanged: (value) async {
                  if (value == null) return;
                  setState(() => _years = value);
                  await SyncPrefs.setHistoryYears(value);
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(62, 0, 16, 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _syncing ? null : _historySync,
              icon: _syncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.history, size: 18),
              label: Text(l10n.syncHistoryNow),
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsAiTile extends ConsumerWidget {
  const SettingsAiTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final ai = ref.watch(aiSettingsProvider).asData?.value;
    final subtitle = ai == null || !ai.hasKey
        ? l10n.settingsAiSubtitleUnconfigured
        : !ai.enabled
        ? l10n.settingsAiSubtitleDisabled
        : l10n.settingsAiSubtitleReady(
            ai.model.trim().isEmpty ? 'OpenAI' : ai.model.trim(),
          );
    return SettingsMenuRow(
      icon: LucideIcons.messagesSquare,
      iconColor: AppPalette.load(context),
      title: l10n.aiSettingsTitle,
      subtitle: subtitle,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: () => context.push('/settings/ai'),
    );
  }
}

Future<void> _importLibrary(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  String? source;
  try {
    if (Platform.isWindows) {
      source = await getDirectoryPath(confirmButtonText: l10n.importLibrary);
    } else {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'ZeppBridge', extensions: ['db']),
        ],
      );
      source = file?.path;
    }
  } catch (_) {}
  if (source == null || !context.mounted) return;
  await DataMaintenancePrefs.setPendingImport(source);
  if (!context.mounted) return;
  await _restartPrompt(context, l10n.importPendingRestart);
}

Future<void> _clearLocalData(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.clearLocalData),
      content: Text(l10n.clearLocalDataBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.clearLocalData),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await DataMaintenancePrefs.setPendingClear(true);
  if (!context.mounted) return;
  await _restartPrompt(context, l10n.clearLocalDataBody);
}

Future<void> _restartPrompt(BuildContext context, String message) async {
  final l10n = AppLocalizations.of(context);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.settingsData),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.close),
        ),
        if (Platform.isWindows)
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await Process.start(
                Platform.resolvedExecutable,
                const [],
                mode: ProcessStartMode.detached,
              );
              exit(0);
            },
            child: Text(l10n.retry),
          ),
      ],
    ),
  );
}

class SettingsImportDataTile extends StatelessWidget {
  const SettingsImportDataTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return SettingsMenuRow(
      icon: LucideIcons.download,
      iconColor: tones.accentInk,
      title: l10n.importLibrary,
      subtitle: l10n.importLibraryHint,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: () => _importLibrary(context),
    );
  }
}

class SettingsOpenDataDirTile extends ConsumerWidget {
  const SettingsOpenDataDirTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final appInfo = ref.watch(appInfoProvider);
    final enabled = appInfo.dataDir.isNotEmpty;
    return SettingsMenuRow(
      icon: LucideIcons.folderOpen,
      iconColor: enabled ? tones.info : tones.textMuted,
      title: l10n.openDataDir,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: !enabled
          ? null
          : () {
              if (Platform.isWindows) {
                Process.run('explorer', [appInfo.dataDir]);
              } else {
                showSettingsToast(context, appInfo.dataDir);
              }
            },
    );
  }
}

class SettingsClearLocalDataTile extends StatelessWidget {
  const SettingsClearLocalDataTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    return SettingsMenuRow(
      icon: LucideIcons.trash2,
      iconColor: errorColor,
      title: l10n.clearLocalData,
      subtitle: l10n.settingsClearDataHint,
      titleColor: errorColor,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: () => _clearLocalData(context),
    );
  }
}

class SettingsDataMaintenanceTile extends StatelessWidget {
  const SettingsDataMaintenanceTile({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SettingsImportDataTile(),
        Divider(height: 1, indent: 62, endIndent: 16),
        SettingsOpenDataDirTile(),
        Divider(height: 1, indent: 62, endIndent: 16),
        SettingsClearLocalDataTile(),
      ],
    );
  }
}

class SettingsMcpTile extends StatelessWidget {
  const SettingsMcpTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return SettingsMenuRow(
      icon: LucideIcons.puzzle,
      iconColor: tones.accentInk,
      title: l10n.mcpTitle,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: () => context.push('/settings/mcp'),
    );
  }
}

class SettingsPrivacyTile extends StatelessWidget {
  const SettingsPrivacyTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tones = AppTones.of(context);
    return SettingsMenuRow(
      icon: LucideIcons.lockKeyhole,
      iconColor: tones.positive,
      title: l10n.settingsPrivacy,
      subtitle: l10n.localOnly,
      trailing: Icon(
        LucideIcons.chevronRightDir,
        size: 18,
        color: tones.textMuted,
      ),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(LucideIcons.lockKeyhole),
            title: Text(l10n.privacySectionTitle),
            content: Text(l10n.privacySectionBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.close),
              ),
            ],
          ),
        );
      },
    );
  }
}
