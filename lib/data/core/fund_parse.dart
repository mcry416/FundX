import 'dart:convert';

import 'package:dio/dio.dart';

import 'fund_data_exception.dart';

class FundParse {
  FundParse._();

  static String normalizeCode(String code) {
    final digits = code.trim().replaceAll(RegExp(r'\D'), '');
    if (digits.length != 6) {
      throw FundDataException('基金代码须为 6 位数字');
    }
    return digits;
  }

  static double? asDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  /// 兼容 Dio 未按 MIME 自动 jsonDecode 的情况（如东财 `text/plain`）
  static dynamic decodeJson(dynamic data) {
    if (data == null) return null;
    if (data is Map || data is List || data is num || data is bool) return data;
    if (data is! String) return data;
    final text = data.trim();
    if (text.isEmpty) return null;
    return jsonDecode(text);
  }

  static Map<String, dynamic>? asJsonMap(dynamic data) {
    final decoded = decodeJson(data);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }

  static Map<String, dynamic>? unwrapJsonp(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text == 'jsonpgz();' || text == 'jsonpgz(null);') {
      return null;
    }
    final start = text.indexOf('(');
    final end = text.lastIndexOf(')');
    if (start < 0 || end <= start) return null;
    final payload = text.substring(start + 1, end).trim();
    if (payload.isEmpty || payload == 'null') return null;
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return null;
  }

  static String clip(String text, [int max = 240]) {
    final t = text.replaceAll('\n', ' ');
    if (t.length <= max) return t;
    return '${t.substring(0, max)}…';
  }

  static String dioErrorMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return '网络超时，请检查网络后重试';
      case DioExceptionType.connectionError:
        return '网络连接失败（DNS/无网）: ${e.message}';
      case DioExceptionType.badResponse:
        return '接口 HTTP ${e.response?.statusCode}';
      case DioExceptionType.cancel:
        return '请求已取消';
      default:
        return '网络错误: ${e.message ?? e.type.name}';
    }
  }

  static String stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  /// A 股 secid：1=沪 0=深
  static String? toSecid(String code, String? market) {
    final c = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(c)) return null;
    final m = market?.trim();
    if (m == '1') return '1.$c';
    if (m == '0') return '0.$c';
    if (c.startsWith('6') || c.startsWith('9')) return '1.$c';
    return '0.$c';
  }
}
