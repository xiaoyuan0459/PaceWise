import 'dart:async';
import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pacebridge/app/palette.dart';
import 'package:pacebridge/data/advanced_auth.dart';
import 'package:pacebridge/l10n/app_localizations.dart';

const _primaryLoginUrl = 'https://watchface.zepp.com/';
const _fallbackLoginUrl = 'https://user.huami.com/privacy2/index.html';
const _loginTimeout = Duration(minutes: 15);

/// 第三方登录 host：高级数据只支持 Zepp 邮箱 / 手机号 + 密码。
const _thirdPartyHosts = [
  'google.com',
  'googleusercontent.com',
  'apple.com',
  'weixin.qq.com',
  'xiaomi.com',
  'facebook.com',
  'amazfit.com',
];

enum _LoginPhase {
  opening,
  waiting,
  verifying,
  blockedThirdParty,
  failed,
  done,
}

/// 高级数据网页登录。成功后返回 true。
class AdvancedLoginPage extends ConsumerStatefulWidget {
  const AdvancedLoginPage({super.key});

  @override
  ConsumerState<AdvancedLoginPage> createState() => _AdvancedLoginPageState();
}

class _AdvancedLoginPageState extends ConsumerState<AdvancedLoginPage> {
  InAppWebViewController? _controller;
  Timer? _poll;
  Timer? _timeout;
  Timer? _fallback;
  _LoginPhase _phase = _LoginPhase.opening;
  String _pageUrl = _primaryLoginUrl;
  String? _error;
  bool _scanning = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timeout = Timer(_loginTimeout, () => _fail('advancedLoginTimeout'));
    _fallback = Timer(const Duration(seconds: 90), _openFallbackIfStillOpening);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _timeout?.cancel();
    _fallback?.cancel();
    unawaited(_clearWebView());
    super.dispose();
  }

  void _openFallbackIfStillOpening() {
    if (!mounted || _finished) return;
    if (_phase != _LoginPhase.opening && _phase != _LoginPhase.waiting) return;
    if (!_pageUrl.startsWith('https://watchface.zepp.com')) return;
    unawaited(_controller?.loadUrl(urlRequest: URLRequest(url: WebUri(_fallbackLoginUrl))));
  }

  Future<void> _openFallback() async {
    await _controller?.loadUrl(urlRequest: URLRequest(url: WebUri(_fallbackLoginUrl)));
  }

  Future<void> _onPageReady(String url) async {
    _pageUrl = url;
    if (_phase == _LoginPhase.opening) {
      setState(() => _phase = _LoginPhase.waiting);
      _poll?.cancel();
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => _scan());
    }
    await _scan();
  }

  Future<void> _scan() async {
    if (_scanning || _finished || _controller == null) return;
    _scanning = true;
    try {
      final cookies = <Map<String, String>>[];
      try {
        final jar = await CookieManager.instance().getCookies(url: WebUri(_pageUrl));
        for (final cookie in jar) {
          cookies.add({'name': cookie.name, 'value': cookie.value});
        }
      } catch (_) {}
      var storage = <Map<String, String>>[];
      try {
        final raw = await _controller!.evaluateJavascript(source: _extractScript);
        if (raw != null) {
          final decoded = jsonDecode(raw.toString());
          if (decoded is Map) {
            final documentCookie = decoded['cookie'];
            if (documentCookie is String && documentCookie.isNotEmpty) {
              for (final part in documentCookie.split(';')) {
                final index = part.indexOf('=');
                if (index <= 0) continue;
                cookies.add({
                  'name': part.substring(0, index).trim(),
                  'value': part.substring(index + 1).trim(),
                });
              }
            }
            final stored = decoded['storage'];
            if (stored is String && stored.isNotEmpty) {
              final map = jsonDecode(stored);
              if (map is Map) {
                for (final entry in map.entries) {
                  storage.add({
                    'name': entry.key.toString(),
                    'value': entry.value.toString(),
                  });
                }
              }
            }
          }
        }
      } catch (_) {}

      if (cookies.isEmpty && storage.isEmpty) return;
      setState(() {
        _phase = _LoginPhase.verifying;
        _error = null;
      });
      final result = await scanAdvancedLogin(
        cookies: cookies,
        storage: storage,
        pageUrl: _pageUrl,
      );
      final decoded = jsonDecode(result);
      final state = decoded is Map ? decoded['state'] : null;
      if (state == 'connected') {
        _finish(true);
        return;
      }
      if (mounted && _phase == _LoginPhase.verifying) {
        setState(() => _phase = _LoginPhase.waiting);
      }
    } catch (error) {
      final text = '$error';
      if (text.contains('err.login.other_account') ||
          text.contains('err.login.credentials_rejected') ||
          text.contains('err.login.region_unreachable') ||
          text.contains('err.login.region_probe_failed') ||
          text.contains('err.login.store_failed')) {
        _fail(_errorKeyFor(text));
        return;
      }
      if (mounted && _phase == _LoginPhase.verifying) {
        setState(() => _phase = _LoginPhase.waiting);
      }
    } finally {
      _scanning = false;
    }
  }

  String _errorKeyFor(String text) {
    if (text.contains('err.login.other_account')) return 'advancedOtherAccount';
    if (text.contains('err.login.region_unreachable')) {
      return 'advancedRegionUnreachable';
    }
    return 'authFailed';
  }

  void _fail(String messageKey) {
    if (_finished) return;
    setState(() {
      _phase = _LoginPhase.failed;
      _error = messageKey;
    });
  }

  Future<void> _finish(bool success) async {
    if (_finished) return;
    _finished = true;
    _poll?.cancel();
    _timeout?.cancel();
    _fallback?.cancel();
    await _clearWebView();
    if (!mounted) return;
    Navigator.of(context).pop(success);
  }

  Future<void> _clearWebView() async {
    try {
      await InAppWebViewController.clearAllCache();
      await CookieManager.instance().deleteAllCookies();
    } catch (_) {}
  }

  Future<NavigationActionPolicy> _shouldOverride(URLRequest request) async {
    final uri = request.url;
    if (uri == null) return NavigationActionPolicy.ALLOW;
    if (uri.scheme != 'https') return NavigationActionPolicy.CANCEL;
    final host = uri.host.toLowerCase();
    if (_thirdPartyHosts.any((blocked) => host == blocked || host.endsWith('.$blocked'))) {
      if (mounted) {
        setState(() => _phase = _LoginPhase.blockedThirdParty);
      }
      return NavigationActionPolicy.CANCEL;
    }
    return NavigationActionPolicy.ALLOW;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final status = switch (_phase) {
      _LoginPhase.opening || _LoginPhase.waiting => l10n.advancedLoginWaiting,
      _LoginPhase.verifying => l10n.advancedRegionChecking,
      _LoginPhase.blockedThirdParty => l10n.advancedThirdPartyBlocked,
      _LoginPhase.failed => l10n.authFailed,
      _LoginPhase.done => l10n.authSuccess,
    };
    final statusColor = _phase == _LoginPhase.failed
        ? scheme.error
        : _phase == _LoginPhase.blockedThirdParty
        ? scheme.tertiary
        : AppPalette.power(context);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: wide ? 64 : 0,
        vertical: wide ? 40 : 0,
      ),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(wide ? 28 : 0),
      ),
      child: SizedBox(
        width: wide ? 820 : double.infinity,
        height: wide ? 760 : double.infinity,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppPalette.tint(statusColor, alpha: .14),
                    child: Icon(Icons.account_circle_outlined, color: statusColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.advancedLoginTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          status,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _finish(false),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.cancel,
                  ),
                ],
              ),
            ),
            if (_phase == _LoginPhase.blockedThirdParty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalette.tint(scheme.tertiary, alpha: .12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    l10n.advancedLoginHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  _localizedError(l10n, _error!),
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ),
            if (_phase == _LoginPhase.verifying)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(_primaryLoginUrl)),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  isInspectable: false,
                  supportZoom: true,
                  transparentBackground: false,
                ),
                onWebViewCreated: (controller) {
                  _controller = controller;
                },
                onLoadStop: (controller, url) {
                  unawaited(_onPageReady(url?.toString() ?? _pageUrl));
                },
                shouldOverrideUrlLoading: (controller, action) async {
                  return _shouldOverride(action.request);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: _openFallback,
                    icon: const Icon(Icons.open_in_browser, size: 18),
                    label: Text(l10n.advancedFallbackPage),
                  ),
                  const Spacer(),
                  if (_phase == _LoginPhase.failed)
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _phase = _LoginPhase.opening;
                          _error = null;
                          _finished = false;
                        });
                        unawaited(
                          _controller?.loadUrl(
                            urlRequest: URLRequest(url: WebUri(_primaryLoginUrl)),
                          ),
                        );
                      },
                      child: Text(l10n.retry),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _localizedError(AppLocalizations l10n, String key) => switch (key) {
    'advancedOtherAccount' => l10n.advancedOtherAccount,
    'advancedRegionUnreachable' => l10n.advancedRegionUnreachable,
    'advancedLoginTimeout' => l10n.advancedLoginTimeout,
    _ => l10n.authFailed,
  };
}

const _extractScript = r'''
(function(){
  try {
    var wanted = ['hm-user-login-info','hm_user_login_info','userid','user_id','apptoken','app_token','app-token','token_info','loginInfo','domains','cname','region','country_code','wf_baseUrl'];
    var out = {};
    [window.localStorage, window.sessionStorage].forEach(function(store){
      if (!store) return;
      for (var i = 0; i < store.length; i++) {
        var key = store.key(i);
        if (!key) continue;
        var lowered = key.toLowerCase();
        if (wanted.some(function(name){ return lowered.indexOf(name) !== -1; })) {
          if (!(key in out)) out[key] = store.getItem(key) || '';
        }
      }
    });
    return JSON.stringify({ cookie: document.cookie || '', storage: JSON.stringify(out) });
  } catch (e) {
    return JSON.stringify({ cookie: '', storage: '{}' });
  }
})();
''';
