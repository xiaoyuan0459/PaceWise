import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 调用 AI 时的可读错误：界面直接把 `message` 给用户看。
class AiException implements Exception {
  const AiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// OpenAI 兼容的对话接口（`/chat/completions`）。只依赖 `dart:io`，不引额外包。
///
/// 默认流式返回增量文本；服务端忽略 `stream` 直接回 JSON 时也能读出整段内容。
class AiClient {
  AiClient({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;

  /// 中断正在进行的请求。停止后这一轮的异常由调用方按「已停止」处理。
  void close() => _client.close(force: true);

  Uri endpoint(String baseUrl) {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final url = base.endsWith('/chat/completions')
        ? base
        : '$base/chat/completions';
    return Uri.parse(url);
  }

  Stream<String> streamChat({
    required String baseUrl,
    required String apiKey,
    required String model,
    required List<Map<String, String>> messages,
    double temperature = 0.4,
  }) async* {
    final request = await _client.postUrl(endpoint(baseUrl));
    request.headers.contentType = ContentType(
      'application',
      'json',
      charset: 'utf-8',
    );
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
    request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
    request.add(
      utf8.encode(
        jsonEncode({
          'model': model,
          'messages': messages,
          'temperature': temperature,
          'stream': true,
        }),
      ),
    );
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      final body = await response.transform(utf8.decoder).join();
      throw AiException(
        _describe(body, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    final mime = response.headers.contentType?.mimeType ?? '';
    if (!mime.contains('event-stream')) {
      final body = await response.transform(utf8.decoder).join();
      final text = _messageContent(body);
      if (text != null && text.isNotEmpty) yield text;
      return;
    }
    await for (final line in response
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      final trimmed = line.trim();
      if (!trimmed.startsWith('data:')) continue;
      final data = trimmed.substring(5).trim();
      if (data.isEmpty) continue;
      if (data == '[DONE]') return;
      final text = _deltaContent(data);
      if (text != null && text.isNotEmpty) yield text;
    }
  }

  /// 流式分片：`choices[0].delta.content`。
  String? _deltaContent(String data) {
    final chunk = _decode(data);
    final choice = _firstChoice(chunk);
    final delta = choice?['delta'];
    return delta is Map<String, dynamic> ? _text(delta['content']) : null;
  }

  /// 整段返回：`choices[0].message.content`。
  String? _messageContent(String body) {
    final chunk = _decode(body);
    final choice = _firstChoice(chunk);
    final message = choice?['message'];
    return message is Map<String, dynamic> ? _text(message['content']) : null;
  }

  Map<String, dynamic>? _decode(String text) {
    try {
      final decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _firstChoice(Map<String, dynamic>? chunk) {
    final choices = chunk?['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    return first is Map<String, dynamic> ? first : null;
  }

  String? _text(Object? content) {
    if (content is String) return content;
    // 少数兼容实现把 content 拆成分片数组。
    if (content is List) {
      return content
          .whereType<Map<String, dynamic>>()
          .map((part) => _text(part['text']))
          .whereType<String>()
          .join();
    }
    return null;
  }

  /// 把服务端错误压缩成一句给人看的话。
  String _describe(String body, int status) {
    final decoded = _decode(body);
    final error = decoded?['error'];
    if (error is Map<String, dynamic>) {
      final message = _text(error['message']);
      if (message != null && message.trim().isNotEmpty) return message.trim();
    }
    final message = _text(decoded?['message']);
    if (message != null && message.trim().isNotEmpty) return message.trim();
    final trimmed = body.trim();
    if (trimmed.isEmpty) return 'HTTP $status';
    return trimmed.length <= 200 ? trimmed : '${trimmed.substring(0, 200)}…';
  }
}
