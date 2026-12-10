import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/bridge.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

/// 高级数据连接状态；未就绪时返回 null。
final advancedStatusProvider = FutureProvider<rust.AdvancedStatusDto?>((
  ref,
) async {
  return bridgeCall(() => rust.advancedStatus());
});

/// 把网页登录窗口读到的 cookie / storage 交给内核。返回 `no_credentials` 或
/// `connected`。
Future<String> scanAdvancedLogin({
  required List<Map<String, String>> cookies,
  required List<Map<String, String>> storage,
  required String pageUrl,
}) {
  return rust.advancedLoginScanJson(
    cookiesJson: _json(cookies),
    storageJson: _json(storage),
    pageUrl: pageUrl,
  );
}

Future<void> disconnectAdvanced() async {
  rust.advancedDisconnect();
}

String _json(List<Map<String, String>> pairs) {
  final items = pairs
      .where((pair) => pair['name']?.isNotEmpty ?? false)
      .map(
        (pair) =>
            '{"name":${_quote(pair['name']!)},"value":${_quote(pair['value'] ?? '')}}',
      )
      .join(',');
  return '[$items]';
}

String _quote(String value) {
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '"$escaped"';
}
