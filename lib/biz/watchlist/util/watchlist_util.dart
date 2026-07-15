import 'package:flutter/material.dart';

import '../../../common/models/fund_models.dart';

/// 页面业务：校验输入、格式化输出
class WatchlistUtil {
  WatchlistUtil._();

  static final _codeRe = RegExp(r'^\d{6}$');

  /// 输入：原始代码 → 输出：校验错误文案；null 表示通过
  static String? validateFundCode(String raw) {
    final code = raw.trim();
    if (!_codeRe.hasMatch(code)) {
      return '请输入 6 位基金代码，例如 110022';
    }
    return null;
  }

  static String normalizeCode(String raw) => raw.trim();

  static String formatChangePercent(double value) {
    final sign = value >= 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  static String formatNav(double value) => value.toStringAsFixed(4);

  static Color trendColor(bool isUp) =>
      isUp ? const Color(0xFFE53935) : const Color(0xFF43A047);

  static String valuationSubtitle(FundValuation v) {
    final time = v.estimateTime.isEmpty ? v.navDate : v.estimateTime;
    return '净值 ${formatNav(v.nav)} · $time';
  }
}
