import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/l10n/app_localizations.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;
import 'package:url_launcher/url_launcher.dart';

enum AuthOutcome { success, denied, expired, failed, cancelled }

void showSettingsToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

/// 打开浏览器完成官方授权，并在对话框里轮询结果。
class AuthDialog extends StatefulWidget {
  const AuthDialog({super.key});

  @override
  State<AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<AuthDialog> {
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
    showSettingsToast(context, l10n.authLinkCopied);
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
