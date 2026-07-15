import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../common/util/fund_log.dart';

class DeepseekException implements Exception {
  DeepseekException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// DeepSeek Chat Completions（SSE 流式）
class DeepseekClient {
  DeepseekClient(this._dio);

  static const baseUrl = 'https://api.deepseek.com';
  static const model = 'deepseek-chat';

  final Dio _dio;

  /// 流式对话：每收到一段 content delta 就回调 [onDelta]
  Future<void> streamChat({
    required String apiKey,
    required List<Map<String, String>> messages,
    required void Function(String delta) onDelta,
    CancelToken? cancelToken,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw DeepseekException('未配置 DeepSeek API Key，请先在设置中填写');
    }

    FundLog.i('deepseek stream start messages=${messages.length}');
    try {
      final res = await _dio.post<ResponseBody>(
        '$baseUrl/chat/completions',
        data: {
          'model': model,
          'messages': messages,
          'stream': true,
          'temperature': 0.7,
        },
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            'Authorization': 'Bearer ${apiKey.trim()}',
            'Content-Type': 'application/json',
            'Accept': 'text/event-stream',
          },
          receiveTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(seconds: 30),
        ),
        cancelToken: cancelToken,
      );

      final body = res.data;
      if (body == null) throw DeepseekException('DeepSeek 空响应');

      final buffer = StringBuffer();
      await for (final chunk in body.stream) {
        buffer.write(utf8.decode(chunk, allowMalformed: true));
        final text = buffer.toString();
        final parts = text.split('\n');
        // 保留最后一行（可能不完整）
        buffer
          ..clear()
          ..write(parts.isEmpty ? '' : parts.last);

        for (var i = 0; i < parts.length - 1; i++) {
          final line = parts[i].trimRight();
          if (line.isEmpty) continue;
          if (!line.startsWith('data:')) continue;
          final payload = line.substring(5).trim();
          if (payload.isEmpty) continue;
          if (payload == '[DONE]') {
            FundLog.i('deepseek stream done');
            return;
          }
          try {
            final json = jsonDecode(payload) as Map<String, dynamic>;
            final choices = json['choices'];
            if (choices is! List || choices.isEmpty) continue;
            final delta = choices.first['delta'];
            if (delta is! Map) continue;
            final content = delta['content'];
            if (content is String && content.isNotEmpty) {
              onDelta(content);
            }
          } catch (e) {
            FundLog.w('deepseek sse parse skip: $e');
          }
        }
      }
      FundLog.i('deepseek stream closed');
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        FundLog.i('deepseek stream cancelled');
        return;
      }
      final msg = _dioMessage(e);
      FundLog.e('deepseek stream failed', error: e);
      throw DeepseekException(msg);
    }
  }

  String _dioMessage(DioException e) {
    final code = e.response?.statusCode;
    final data = e.response?.data;
    String body = '';
    if (data is ResponseBody) {
      body = 'HTTP $code';
    } else if (data != null) {
      body = data.toString();
      if (body.length > 200) body = '${body.substring(0, 200)}…';
    }
    if (code == 401) return 'API Key 无效或未授权';
    if (code == 402) return '账户余额不足';
    if (code == 429) return '请求过于频繁，请稍后再试';
    if (code != null) return 'DeepSeek HTTP $code${body.isEmpty ? '' : ': $body'}';
    return 'DeepSeek 网络错误: ${e.message ?? e.type.name}';
  }
}
