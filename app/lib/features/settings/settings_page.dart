import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/theme.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/data/analytics.dart';
import 'package:pacebridge/data/auth.dart';
import 'package:pacebridge/data/core.dart';
import 'package:pacebridge/data/format.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:pacebridge/data/sync.dart';
import 'package:pacebridge/features/auth/advanced_login_page.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/widgets/ui.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:url_launcher/url_launcher.dart';

enum SettingsPageSection { all, account, data, about }

class SettingsPage extends ConsumerWidget {
  const SettingsPage({this.section = SettingsPageSection.all, super.key});

  final SettingsPageSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appInfo = ref.watch(appInfoProvider);
    final groups = <Widget>[];
    void addGroup(Widget group) {
      if (groups.isNotEmpty) {
        groups.add(const SizedBox(height: AppSpace.section));
      }
      groups.add(StaggerIn(index: groups.length ~/ 2, child: group));
    }

    if (section == SettingsPageSection.all ||
        section == SettingsPageSection.account) {
      addGroup(
        _Group(
          children: const [
            _AccountTile(),
            _AdvancedAccountTile(),
            _SyncTile(),
            _SyncRangeTile(),
          ],
        ),
      );
    }
    if (section == SettingsPageSection.all ||
        section == SettingsPageSection.data) {
      addGroup(
        _Group(
          title: l10n.settingsData,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(l10n.settingsDataDir),
              subtitle: Text(
                appInfo.dataDir.isEmpty
                    ? l10n.settingsAppData
                    : appInfo.dataDir,
              ),
            ),
            const _DataMaintenanceTile(),
          ],
        ),
      );
      addGroup(_Group(children: const [_McpTile(), _PrivacyTile()]));
    }
    if (section == SettingsPageSection.all ||
        section == SettingsPageSection.about) {
      addGroup(
        _Group(
          children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.settingsAbout),
              subtitle: Text(
                '${l10n.version} 0.1.0 · schema ${appInfo.schemaVersion}',
              ),
            ),
          ],
        ),
      );
    }
    final title = switch (section) {
      SettingsPageSection.account => l10n.settingsAccount,
      SettingsPageSection.data => l10n.settingsData,
      SettingsPageSection.about => l10n.settingsAbout,
      SettingsPageSection.all => l10n.navSettings,
    };
    return PageScaffold(
      title: title,
      maxWidth: 760,
      body: PageBody(children: groups),
    );
  }
}

/// 一组设置项：一块卡片，组里的行用细线隔开。
class _Group extends StatelessWidget {
  const _Group({required this.children, this.title});

  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      header: title == null ? null : PanelHeader(title: title!),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const Divider(height: 1),
            children[index],
          ],
        ],
      ),
    );
  }
}

class _AccountTile extends ConsumerWidget {
  const _AccountTile();

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await showDialog<AuthOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AuthDialog(),
    );
    if (!context.mounted || outcome == null) return;
    if (outcome == AuthOutcome.success) {
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      _toast(context, l10n.authSuccess);
    } else if (outcome == AuthOutcome.denied) {
      _toast(context, l10n.authDenied);
    } else if (outcome == AuthOutcome.expired) {
      _toast(context, l10n.authExpired);
    } else if (outcome == AuthOutcome.failed) {
      _toast(context, l10n.authFailed);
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
    _toast(context, l10n.accountDisconnected);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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

    return ListTile(
      leading: Icon(
        connected ? Icons.account_circle : Icons.account_circle_outlined,
      ),
      title: Text(l10n.settingsAccount),
      subtitle: Text(subtitle),
      trailing: connected
          ? Icon(
              Icons.check_circle_outline,
              color: AppTones.of(context).positive,
            )
          : needsReauth
          ? Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
            )
          : const Icon(Icons.chevron_right),
      onTap: () =>
          connected ? _confirmDisconnect(context, ref) : _connect(context, ref),
    );
  }
}

class _SyncTile extends ConsumerStatefulWidget {
  const _SyncTile();

  @override
  ConsumerState<_SyncTile> createState() => _SyncTileState();
}

class _SyncTileState extends ConsumerState<_SyncTile> {
  bool _syncing = false;

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final authorized =
        ref.read(authStatusProvider).asData?.value?.authorized ?? false;
    if (!authorized) {
      _toast(context, l10n.syncNotAuthorized);
      return;
    }
    setState(() => _syncing = true);
    try {
      final outcome = await performSync();
      if (!mounted) return;
      ref.invalidate(syncStateProvider);
      ref.invalidate(authStatusProvider);
      invalidateAnalytics(ref);
      _toast(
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

    return ListTile(
      leading: const Icon(Icons.sync),
      title: Text(l10n.syncNow),
      subtitle: Text(subtitle),
      trailing: _syncing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(authorized ? Icons.chevron_right : Icons.lock_outline),
      onTap: authorized && !_syncing ? _sync : null,
    );
  }
}

class _AdvancedAccountTile extends ConsumerWidget {
  const _AdvancedAccountTile();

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
    _toast(context, l10n.authSuccess);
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
    if (context.mounted) _toast(context, l10n.accountDisconnected);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(advancedStatusProvider).asData?.value;
    final connected = status?.configured ?? false;
    final userId = status?.userId;
    final subtitle = connected
        ? (userId == null
              ? l10n.advancedConnectedAs('')
              : l10n.advancedConnectedAs(_mask(userId)))
        : l10n.advancedNotConnected;
    return ListTile(
      leading: const Icon(Icons.vpn_key_outlined),
      title: Text(l10n.advancedData),
      subtitle: Text(subtitle),
      trailing: connected
          ? Icon(
              Icons.check_circle_outline,
              color: AppTones.of(context).positive,
            )
          : const Icon(Icons.chevron_right),
      onTap: connected
          ? () => _disconnect(context, ref)
          : () => _connect(context, ref),
    );
  }

  String _mask(String userId) =>
      userId.length <= 4 ? userId : userId.substring(userId.length - 4);
}

class _SyncRangeTile extends ConsumerStatefulWidget {
  const _SyncRangeTile();

  @override
  ConsumerState<_SyncRangeTile> createState() => _SyncRangeTileState();
}

class _SyncRangeTileState extends ConsumerState<_SyncRangeTile> {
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
      _toast(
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
    final years = _years ?? SyncPrefs.defaultHistoryYears;
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.date_range),
          title: Text(l10n.syncRange),
          subtitle: Text(l10n.syncRangeHint),
          trailing: DropdownButton<int>(
            value: years,
            underline: const SizedBox.shrink(),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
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
                  : const Icon(Icons.history, size: 18),
              label: Text(l10n.syncHistoryNow),
            ),
          ),
        ),
      ],
    );
  }
}

class _DataMaintenanceTile extends ConsumerWidget {
  const _DataMaintenanceTile();

  Future<void> _import(BuildContext context) async {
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

  Future<void> _clear(BuildContext context) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appInfo = ref.watch(appInfoProvider);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.download_outlined),
          title: Text(l10n.importLibrary),
          subtitle: Text(l10n.importLibraryHint),
          onTap: () => _import(context),
        ),
        ListTile(
          leading: const Icon(Icons.folder_open),
          title: Text(l10n.openDataDir),
          onTap: appInfo.dataDir.isEmpty
              ? null
              : () {
                  if (Platform.isWindows) {
                    Process.run('explorer', [appInfo.dataDir]);
                  } else {
                    _toast(context, appInfo.dataDir);
                  }
                },
        ),
        ListTile(
          leading: Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(l10n.clearLocalData),
          onTap: () => _clear(context),
        ),
      ],
    );
  }
}

class _McpTile extends StatelessWidget {
  const _McpTile();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.extension_outlined),
      title: Text(l10n.mcpTitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/settings/mcp'),
    );
  }
}

class _PrivacyTile extends StatelessWidget {
  const _PrivacyTile();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.lock_outline),
      title: Text(l10n.settingsPrivacy),
      subtitle: Text(l10n.localOnly),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.lock_outline),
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

enum AuthOutcome { success, denied, expired, failed, cancelled }

/// 打开浏览器完成官方授权，并在对话框里轮询结果。
class _AuthDialog extends StatefulWidget {
  const _AuthDialog();

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  rust.AuthStartDto? _start;
  Timer? _pollTimer;
  Timer? _expiryTimer;
  bool _finished = false;
  bool _polling = false;
  bool _openFailed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _begin();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _expiryTimer?.cancel();
    super.dispose();
  }

  Future<void> _begin() async {
    final l10n = AppLocalizations.of(context);
    final rust.AuthStartDto start;
    try {
      start = rust.authStart();
    } catch (_) {
      if (mounted) {
        setState(() => _error = l10n.authStartFailed);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _start = start);
    _expiryTimer = Timer(
      Duration(seconds: start.expiresInSeconds.toInt()),
      () => _finish(AuthOutcome.expired),
    );
    try {
      final opened = await launchUrl(
        Uri.parse(start.url),
        mode: LaunchMode.externalApplication,
      );
      if (mounted && !opened) setState(() => _openFailed = true);
    } catch (_) {
      if (mounted) setState(() => _openFailed = true);
    }
    if (!mounted) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  Future<void> _poll() async {
    if (_polling || _finished) return;
    final start = _start;
    if (start == null) return;
    _polling = true;
    try {
      final result = rust.authPoll(
        state: start.state,
        claimSecret: start.claimSecret,
      );
      switch (result.status) {
        case 'ready':
          _finish(AuthOutcome.success);
          break;
        case 'denied':
          _finish(AuthOutcome.denied);
          break;
        case 'expired':
          _finish(AuthOutcome.expired);
          break;
        case 'failed':
          _finish(AuthOutcome.failed);
          break;
      }
    } catch (_) {
      // 网络抖动时继续轮询，等下一次结果。
    } finally {
      _polling = false;
    }
  }

  void _finish(AuthOutcome outcome) {
    if (_finished) return;
    _finished = true;
    _pollTimer?.cancel();
    _expiryTimer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _copyLink() async {
    final start = _start;
    if (start == null) return;
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: start.url));
    if (!mounted) return;
    _toast(context, l10n.authLinkCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.connectZepp),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 260, maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Text(
                _error!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              )
            else ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
              Text(l10n.authWaiting, style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                l10n.authHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_openFailed) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.authOpenFailed,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              if (_start != null) ...[
                const SizedBox(height: 10),
                Text(
                  _start!.url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        if (_start != null)
          TextButton.icon(
            onPressed: _copyLink,
            icon: const Icon(Icons.copy, size: 18),
            label: Text(l10n.authCopyLink),
          ),
        TextButton(
          onPressed: () => _finish(AuthOutcome.cancelled),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
